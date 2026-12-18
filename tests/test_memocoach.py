import importlib.machinery
import importlib.util
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

loader = importlib.machinery.SourceFileLoader('mc', str(Path(__file__).resolve().parents[1] / 'mc'))
spec = importlib.util.spec_from_loader(loader.name, loader)
app = importlib.util.module_from_spec(spec)
loader.exec_module(app)


class MemoCoachTests(unittest.TestCase):
    def test_fin_hides_last_words_per_sentence_preserving_punctuation(self):
        units = app.split_units('Bonjour monde ! Deuxième ligne ici.')
        self.assertEqual(units, ['Bonjour monde !', 'Deuxième ligne ici.'])
        rendered, hidden, total = app.render_units(units, level=1, method='fin')
        self.assertEqual(rendered, ['Bonjour _____ !', 'Deuxième ligne ___.'])
        self.assertEqual((hidden, total), (2, 5))

    def test_splits_on_commas_and_semicolons(self):
        units = app.split_units('Un, deux ; trois : — suite et 3,5. Quatre !')
        self.assertEqual(units, ['Un,', 'deux ;', 'trois :', '— suite et 3,5.', 'Quatre !'])

    def test_debut_and_initiales_mask_expected_words(self):
        units = app.split_units('Bonjour tout le monde')
        rendered_debut, hidden, total = app.render_units(units, level=2, method='debut')
        self.assertEqual(rendered_debut, ['_______ ____ le monde'])
        self.assertEqual((hidden, total), (2, 4))

        rendered_init, _, _ = app.render_units(units, level=2, method='initiales')
        self.assertEqual(rendered_init, ['Bonjour tout l_ m____'])

    def test_aleatoire_is_reversible_and_complete(self):
        units = app.split_units('Un deux trois quatre')
        orders = app.build_random_orders(units, seed=7)
        _, h1, t1 = app.render_units(units, level=2, method='aleatoire', random_orders=orders)
        _, h2, t2 = app.render_units(units, level=4, method='aleatoire', random_orders=orders)
        self.assertEqual((h1, t1), (2, 4))
        self.assertEqual((h2, t2), (4, 4))

    def test_lignes_and_peek_and_sentence_splitting(self):
        units = app.split_units('Première phrase. Deuxième phrase !', by_sentence=True)
        self.assertEqual(units, ['Première phrase.', 'Deuxième phrase !'])
        rendered, hidden, total = app.render_units(units, level=1, method='lignes')
        self.assertEqual(rendered, ['Première phrase.', '________ ______ !'])
        self.assertEqual((hidden, total), (2, 4))

        peeked, p_hidden, _ = app.render_units(units, level=1, method='lignes', peek=True)
        self.assertEqual(peeked, units)
        self.assertEqual(p_hidden, 0)

    def test_interactive_keys_hide_reveal_peek_method_and_quit(self):
        screen = Mock()
        screen.getmaxyx.return_value = (24, 100)
        screen.getch.side_effect = [
            ord('+'),
            ord('+'),
            ord('-'),
            ord('v'),
            ord(' '),  # sort de l'aperçu sans incrémenter
            ord('m'),  # passe à debut
            ord('r'),  # reset palier 0
            ord('q'),
        ]
        with patch.object(app.curses, 'curs_set'):
            app.run(screen, 'Un deux trois\nQuatre cinq six')
        self.assertEqual(screen.getch.call_count, 8)

    def test_verbes_mode_hides_only_verbs(self):
        units = app.split_units('Écoutez ces deux phrases. Si vous hésitez, rejouez le passage.')
        rendered, hidden, total = app.render_units(units, level=2, method='verbes')
        self.assertEqual(rendered, ['_______ ces deux phrases.', 'Si vous _______,', '_______ le passage.'])
        self.assertEqual((hidden, total), (3, 3))

    def test_verbes_distinguishes_noun_vs_verb_homographs(self):
        units = app.split_units('La porte est ouverte, je porte un livre.')
        rendered, hidden, total = app.render_units(units, level=5, method='verbes')
        self.assertTrue(rendered[0].startswith('La porte '))
        self.assertEqual(rendered[1], 'je _____ un livre.')
        self.assertGreaterEqual(hidden, 2)

    def test_wrap_rendered_units_adds_line_progress_percentage(self):
        lines = app.wrap_rendered_units(['Première.', 'Deuxième.'], 80)
        self.assertEqual(lines, [' 50% Première.', '', '100% Deuxième.'])

    def test_empty_text_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'vide'):
            app.split_units('   \n  ')
