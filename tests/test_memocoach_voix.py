import importlib.machinery
import importlib.util
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

loader = importlib.machinery.SourceFileLoader(
    'mcv', str(Path(__file__).resolve().parents[1] / 'mcv')
)
spec = importlib.util.spec_from_loader(loader.name, loader)
app = importlib.util.module_from_spec(spec)
loader.exec_module(app)


class MemoCoachVoixTests(unittest.TestCase):
    def test_presenter_arrows_control_audio_without_changing_level(self):
        screen = Mock()
        screen.getmaxyx.return_value = (24, 120)
        screen.getch.side_effect = [app.curses.KEY_UP, app.curses.KEY_DOWN,
                                   app.curses.KEY_RIGHT, app.curses.KEY_LEFT,
                                   app.curses.KEY_NPAGE, app.curses.KEY_PPAGE, ord('q')]
        audio = Mock(model='test', voice='default', rate=0.88, error='', status='Prêt')
        with patch.object(app.curses, 'curs_set'):
            app.run(screen, 'Bonjour ici. Bonsoir là.', audio, level=0)
        self.assertEqual([call.args[0] for call in audio.speak.call_args_list],
                         ['Bonjour ici.', 'Bonjour ici.', 'Bonjour ici.', 'Bonsoir là.',
                          'Bonjour ici.', 'Bonsoir là.', 'Bonjour ici.'])

    def test_raw_presenter_sequences_restore_polling(self):
        for sequence, expected in [('\x1b[A', app.curses.KEY_UP),
                                   ('\x1bOB', app.curses.KEY_DOWN),
                                   ('\x1b[C', app.curses.KEY_RIGHT),
                                   ('\x1b[D', app.curses.KEY_LEFT),
                                   ('\x1b[5~', app.curses.KEY_PPAGE),
                                   ('\x1b[6~', app.curses.KEY_NPAGE)]:
            screen = Mock()
            screen.getch.side_effect = [ord(char) for char in sequence]
            self.assertEqual(app.read_voice_key(screen), expected)
            screen.timeout.assert_called_with(100)

    def test_extract_voice_steps_for_fin_groups_consecutive_hidden_words(self):
        units = app.split_units('Je vous montre comment mieux préparer une vidéo.')
        steps = app.extract_voice_steps(units, level=2, method='fin')
        self.assertEqual(len(steps), 1)
        self.assertEqual(steps[0]['prompt'], 'Je vous montre comment mieux préparer')
        self.assertEqual(steps[0]['answer'], 'une vidéo')

    def test_extract_voice_steps_for_verbes_splits_at_each_verb(self):
        units = app.split_units('Je vous montre comment mieux préparer une vidéo.')
        steps = app.extract_voice_steps(units, level=2, method='verbes')
        self.assertEqual(
            steps,
            [
                {'unit_idx': 0, 'prompt': 'Je vous', 'answer': 'montre'},
                {'unit_idx': 0, 'prompt': 'comment mieux', 'answer': 'préparer'},
                {'unit_idx': 0, 'prompt': 'une vidéo.', 'answer': ''},
            ],
        )

    def test_interactive_voice_flow_next_say_word_replay_and_quit(self):
        screen = Mock()
        screen.getmaxyx.return_value = (24, 100)
        screen.getch.side_effect = [
            ord('d'),  # dire le mot manquant
            ord('b'),  # dire le mot manquant (raccourci b)
            ord('['),  # ralentir
            ord('w'),  # changer de voix
            ord(' '),  # étape suivante
            ord('r'),  # réécouter
            ord('q'),  # quitter
        ]
        audio = Mock(model='phonon:40m-fr', voice='default', rate=0.88, error='', status='Prêt')
        with patch.object(app.curses, 'curs_set'):
            app.run(screen, 'Je vous montre comment préparer.', audio, method='verbes', level=2)
        spoken = [call.args[0] for call in audio.speak.call_args_list]
        self.assertEqual(spoken, ['Je vous', 'montre', 'montre', 'Je vous', 'Je vous', 'comment', 'comment'])
        self.assertEqual(audio.rate, 0.83)
        self.assertEqual(audio.voice, 'Coralie')
        rendered_lines = [call.args[2] for call in screen.addnstr.call_args_list if len(call.args) >= 3]
        self.assertTrue(any(line.startswith('▶ 100% ') for line in rendered_lines))
