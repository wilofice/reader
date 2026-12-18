import importlib.machinery
import importlib.util
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

loader = importlib.machinery.SourceFileLoader('rep', str(Path(__file__).resolve().parents[1] / 'rep'))
spec = importlib.util.spec_from_loader(loader.name, loader)
app = importlib.util.module_from_spec(spec)
loader.exec_module(app)


class RepetiteurTests(unittest.TestCase):
    def test_long_sentence_splits_at_comma_with_word_limit(self):
        script = ("N’ajoute de l’autonomie IA que là où les règles fixes cassent, "
                  "et verrouille chaque étape critique avec des journaux d’exécution et une validation humaine.")
        chunks = app.split_script(script)
        self.assertEqual([len(chunk.split()) for chunk in chunks], [11, 13])
        self.assertTrue(chunks[0].endswith(','))
        self.assertEqual(' '.join(chunks), script)

    def test_resize_keeps_current_words_and_replaces_audio_cache(self):
        text = 'un deux trois quatre cinq six sept huit neuf dix onze douze treize quatorze quinze'
        chunks = app.split_script(text)
        screen = Mock()
        screen.getmaxyx.return_value = (30, 120)
        screen.getch.side_effect = [app.curses.KEY_RIGHT, ord('-'), ord('q')]
        audio = Mock(model='test', error='', status='Prêt')
        with patch.object(app.curses, 'curs_set'):
            app.run(screen, chunks, audio, text)
        resized = audio.replace_chunks.call_args.args[0]
        self.assertTrue(all(len(chunk.split()) <= 12 for chunk in resized))
        self.assertIn('quatorze', resized[audio.play.call_args.args[0]])

    def test_sentences_and_paragraphs_preserve_script(self):
        script = 'Bonjour ! Voici le principe. Puis la suite ?\n\nDernier passage.'
        chunks = app.split_script(script, sentences=2)
        self.assertEqual(chunks, ['Bonjour ! Voici le principe.', 'Puis la suite ?', 'Dernier passage.'])
        self.assertEqual(' '.join(script.split()), ' '.join(' '.join(chunks).split()))

    def test_keyboard_replay_next_previous_and_quit(self):
        screen = Mock()
        screen.getmaxyx.return_value = (30, 120)
        screen.getch.side_effect = [app.curses.KEY_UP, app.curses.KEY_DOWN, ord(' '),
                                   app.curses.KEY_RIGHT, app.curses.KEY_LEFT, ord('q')]
        audio = Mock(model='phonon:40m-fr', error='', status='Prêt')
        with patch.object(app.curses, 'curs_set'):
            app.run(screen, ['Premier.', 'Deuxième.'], audio)
        self.assertEqual([call.args[0] for call in audio.play.call_args_list], [0, 0, 0, 0, 1, 0])
        self.assertEqual(audio.poll.call_count, 6)
        rendered_lines = [call.args[2] for call in screen.addnstr.call_args_list if len(call.args) >= 3]
        self.assertTrue(any(line.startswith(' 50% Premier.') for line in rendered_lines))
        self.assertTrue(any(line.startswith('100% Deuxième.') for line in rendered_lines))

    def test_empty_script_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'vide'):
            app.split_script('  ')
