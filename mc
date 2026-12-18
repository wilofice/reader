#!/usr/bin/env python3
"""Mémoriser un texte ou un script par masquage progressif (inspiré de MemoCoach)."""

import argparse
import curses
import json
from pathlib import Path
import random
import re
import subprocess
import sys
import textwrap

from saved_texts import clipboard_text


METHODS = (
    ('fin', 'Fin de phrase', 'Cache le dernier mot visible de chaque phrase'),
    ('debut', 'Début de phrase', 'Cache le premier mot visible de chaque phrase'),
    ('aleatoire', 'Aléatoire', 'Cache un mot au hasard par phrase'),
    ('initiales', 'Premières lettres', 'Ne garde que l’initiale des mots cachés'),
    ('lignes', 'Phrases entières', 'Cache une phrase entière de plus à chaque palier'),
    ('verbes', 'Verbes uniquement', 'Ne cache que les verbes, phrase par phrase'),
)
METHOD_KEYS = [item[0] for item in METHODS]
METHOD_INFO = {key: (label, desc) for key, label, desc in METHODS}

WORD_TOKEN_RE = re.compile(r'^([^\w]*)(.*?)([^\w]*)$', re.UNICODE)

NON_VERB_WORDS = {
    'aussi', 'autre', 'autres', 'avant', 'avec', 'bien', 'bon', 'bonne', 'bons', 'bonnes',
    'caméra', 'car', 'ce', 'ceci', 'cela', 'celle', 'celles', 'celui', 'cependant', 'ces',
    'cet', 'cette', 'ceux', 'chaque', 'chez', 'chose', 'choses', 'comme', 'comment', 'dans',
    'de', 'dehors', 'déjà', 'demain', 'depuis', 'derrière', 'des', 'deux', 'devant', 'donc',
    'dont', 'du', 'dès', 'écouteur', 'elle', 'elles', 'en', 'encore', 'enfant', 'enfants',
    'ensuite', 'entre', 'et', 'fois', 'grand', 'grande', 'grands', 'grandes', 'guère', 'hier',
    'ici', 'il', 'ils', 'important', 'importante', 'instant', 'jamais', 'je', 'jusque', 'la',
    'le', 'les', 'leur', 'leurs', 'lors', 'lui', 'là', 'ma', 'maintenant', 'mais', 'mal',
    'me', 'même', 'mêmes', 'mes', 'mieux', 'moi', 'moins', 'mon', 'mot', 'mots', 'ne', 'ni',
    'non', 'nos', 'notre', 'nous', 'on', 'or', 'ou', 'où', 'par', 'parce', 'parfois', 'pas',
    'passage', 'passages', 'pendant', 'petit', 'petite', 'petits', 'petites', 'peu', 'phrase',
    'phrases', 'plus', 'plusieurs', 'pour', 'pourquoi', 'pourtant', 'premier', 'première',
    'principe', 'principes', 'prêt', 'prête', 'prêts', 'prêtes', 'puis', 'quand', 'quatre',
    'que', 'quel', 'quelle', 'quelles', 'quels', 'qui', 'quoi', 'rien', 'sa', 'sans', 'se',
    'selon', 'ses', 'si', 'simple', 'simples', 'soi', 'son', 'sous', 'souvent', 'suivant',
    'suivante', 'sur', 'ta', 'tandis', 'tant', 'te', 'temps', 'tes', 'toi', 'ton', 'toujours',
    'tous', 'tout', 'toute', 'toutes', 'trois', 'très', 'tu', 'un', 'une', 'unes', 'uns',
    'vers', 'vidéo', 'vidéos', 'voici', 'voilà', 'vos', 'votre', 'vous', 'y', 'ça',
    'aujourd’hui', "aujourd'hui", 'nez', 'rez', 'assez', 'atelier', 'cahier', 'dossier',
    'escalier', 'fichier', 'métier', 'papier', 'quartier', 'sentier', 'dernier', 'entier',
    'léger', 'cher', 'fer', 'mer', 'air', 'hiver', 'plaisir', 'loisir', 'avenir', 'soir',
    'noir', 'miroir', 'tiroir', 'livre', 'nombre', 'membre', 'chambre', 'ombre', 'arbre',
    'titre', 'centre', 'lettre', 'fenêtre', 'maître', 'propre', 'pauvre', 'double', 'triple',
    'possible', 'impossible', 'utile', 'inutile', 'facile', 'difficile', 'histoire', 'mémoire',
    'victoire', 'gloire', 'foire', 'armoire', 'heure', 'fleur', 'cœur', 'sœur', 'peur',
    'erreur', 'valeur', 'couleur', 'chaleur', 'douleur', 'auteur', 'acteur', 'lecteur',
    'moteur', 'ordinateur', 'français', 'anglais', 'mauvais', 'palais', 'relais', 'délais',
    'trait', 'portrait', 'extrait',
}

AUX_OR_IRREG_VERBS = {
    'suis', 'es', 'est', 'sommes', 'êtes', 'sont', 'étais', 'était', 'étions', 'étiez',
    'étaient', 'fus', 'fut', 'furent', 'serai', 'seras', 'sera', 'serons', 'serez', 'seront',
    'serais', 'serait', 'serions', 'seriez', 'seraient', 'sois', 'soit', 'soyons', 'soyez',
    'soient', 'été', 'être', 'étant',
    'ai', 'as', 'a', 'avons', 'avez', 'ont', 'avais', 'avait', 'avions', 'aviez', 'avaient',
    'eus', 'eut', 'eurent', 'aurai', 'auras', 'aura', 'aurons', 'aurez', 'auront', 'aurais',
    'aurait', 'aurions', 'auriez', 'auraient', 'aie', 'aies', 'ait', 'ayons', 'ayez', 'aient',
    'eu', 'eue', 'eues', 'avoir', 'ayant',
    'vais', 'vas', 'va', 'allons', 'allez', 'vont', 'allais', 'allait', 'allions', 'alliez',
    'allaient', 'irai', 'iras', 'ira', 'irons', 'irez', 'iront', 'irais', 'irait', 'irions',
    'iriez', 'iraient', 'allé', 'allée', 'allés', 'allées', 'aller', 'allant',
    'fais', 'fait', 'faisons', 'faites', 'font', 'faisais', 'faisait', 'faisions', 'faisiez',
    'faisaient', 'ferai', 'feras', 'fera', 'ferons', 'ferez', 'feront', 'ferais', 'ferait',
    'ferions', 'feriez', 'feraient', 'fasse', 'fasses', 'fassions', 'fassiez', 'fassent',
    'faire', 'faisant',
    'peux', 'peut', 'pouvons', 'pouvez', 'peuvent', 'pourrai', 'pourras', 'pourra',
    'pourrons', 'pourrez', 'pourront', 'pourrais', 'pourrait', 'puisse', 'puisses', 'puissent',
    'veux', 'veut', 'voulons', 'voulez', 'veulent', 'voudrai', 'voudras', 'voudra',
    'voudrons', 'voudrez', 'voudront', 'voudrais', 'voudrait',
    'dois', 'doit', 'devons', 'devez', 'doivent', 'devrai', 'devras', 'devra', 'devrais',
    'devrait', 'faut', 'fallait', 'faudra', 'faudrait',
    'sais', 'sait', 'savons', 'savez', 'savent', 'saurai', 'saura', 'saurais', 'saurait',
    'viens', 'vient', 'venons', 'venez', 'viennent', 'tiens', 'tient', 'tenons', 'tenez',
    'tiennent', 'prends', 'prend', 'prenons', 'prenez', 'prennent', 'mets', 'met', 'mettons',
    'mettez', 'mettent', 'vois', 'voit', 'voyons', 'voyez', 'voient', 'dis', 'dit', 'disons',
    'dites', 'disent', 'lis', 'lit', 'lisons', 'lisez', 'lisent', 'écris', 'écrit', 'écrivons',
    'écrivez', 'écrivent',
}

SUBJECT_OR_CLITIC = {
    'je', 'tu', 'il', 'elle', 'on', 'nous', 'vous', 'ils', 'elles', 'qui',
    'ne', 'me', 'te', 'se', 'le', 'la', 'les', 'lui', 'leur', 'y',
}
DETERMINERS = {
    'le', 'la', 'les', 'un', 'une', 'des', 'du', 'au', 'aux', 'mon', 'ton', 'son',
    'ma', 'ta', 'sa', 'mes', 'tes', 'ses', 'notre', 'votre', 'nos', 'vos', 'leur',
    'leurs', 'ce', 'cet', 'cette', 'ces', 'chaque',
}
ELIDED_VERB_PREFIXES = ("j'", "j’", "n'", "n’", "m'", "m’", "t'", "t’", "s'", "s’", "c'", "c’", "qu'", "qu’", "l'", "l’")


def is_french_verb(tokens, idx):
    """Heuristique légère pour identifier un verbe français en contexte."""
    _, core, _, is_word = tokens[idx]
    if not is_word:
        return False
    word = core.lower()
    has_elision = False
    for prefix in ELIDED_VERB_PREFIXES:
        if word.startswith(prefix) and len(word) > len(prefix):
            word = word[len(prefix):]
            has_elision = True
            break
    if word in NON_VERB_WORDS or len(word) < 2:
        return False
    if word in AUX_OR_IRREG_VERBS:
        # Éviter « un fait », « le pouvoir », « un savoir » précédés d'un déterminant seul.
        if idx > 0 and tokens[idx - 1][1].lower() in DETERMINERS and word in {'fait', 'pouvoir', 'devoir', 'savoir', 'être', 'avoir'}:
            return False
        return True

    prev_word = tokens[idx - 1][1].lower() if idx > 0 else ''
    prev_word = prev_word.split("'")[-1].split("’")[-1]

    # Déterminant devant le mot -> probablement un nom, sauf pronom objet (le/la/les + infinitif).
    if prev_word in DETERMINERS and not has_elision:
        if not (prev_word in {'le', 'la', 'les'} and word.endswith('er') and not word.endswith('ier') and len(word) > 4):
            return False

    # Terminaisons verbales très fiables en français.
    if word.endswith(('ez', 'erai', 'eras', 'era', 'erons', 'erez', 'eront', 'erais', 'erait', 'eraient')):
        return True
    if word.endswith(('ons', 'ions', 'iez')) and not word.endswith(('tions', 'sions', 'xions')):
        return True
    if word.endswith(('ais', 'ait', 'aient')) and len(word) > 4:
        return True
    if word.endswith('ant') and len(word) > 4:
        return True
    if word.endswith(('er', 'ir', 're')) and len(word) > 3:
        return True

    # Contexte sujet / clitique / négation devant une forme conjuguée courante (-e, -es, -ent, -t, -s).
    if (has_elision or prev_word in SUBJECT_OR_CLITIC) and word.endswith(('e', 'es', 'ent', 't', 's')):
        return True
    return False


def split_units(text, by_sentence=True):
    """Découpe le texte en unités (phrases et clauses sur , ; par défaut, ou lignes non vides)."""
    cleaned = text.replace('\r\n', '\n').replace('\r', '\n').strip()
    if not cleaned:
        raise ValueError('Le texte est vide.')
    units = []
    for raw_line in cleaned.split('\n'):
        line = ' '.join(raw_line.split())
        if not line:
            continue
        if by_sentence:
            parts = re.split(r'(?<=[.!?…,;])\s+(?=[«"“\w])', line)
            units.extend(part.strip() for part in parts if part.strip())
        else:
            units.append(line)
    if not units:
        raise ValueError('Le texte est vide.')
    return units


def parse_unit_tokens(unit):
    """Retourne la liste des tokens (prefix, core, suffix, is_word) d'une unité."""
    tokens = []
    for raw in unit.split():
        match = WORD_TOKEN_RE.match(raw)
        if match:
            prefix, core, suffix = match.groups()
        else:
            prefix, core, suffix = '', raw, ''
        is_word = bool(core and any(ch.isalnum() for ch in core))
        tokens.append((prefix, core, suffix, is_word))
    return tokens


def mask_word(core, initials=False):
    """Masque un mot en conservant éventuellement sa première lettre."""
    if initials and len(core) > 1:
        return core[0] + '_' * (len(core) - 1)
    return '_' * len(core)


def build_random_orders(units, seed=42):
    """Génère un ordre aléatoire déterministe des indices de mots pour chaque unité."""
    rng = random.Random(seed)
    orders = []
    for unit in units:
        word_indices = [i for i, (_, _, _, is_word) in enumerate(parse_unit_tokens(unit)) if is_word]
        shuffled = list(word_indices)
        rng.shuffle(shuffled)
        orders.append(shuffled)
    return orders


_VERB_CACHE = {}


def detect_verbs_for_units(units):
    """Détecte les indices de verbes par unité via spaCy (.venv-coach), sinon heuristique."""
    key = tuple(units)
    if key in _VERB_CACHE:
        return _VERB_CACHE[key]
    venv_python = Path(__file__).resolve().with_name('.venv-coach') / 'bin' / 'python'
    nlp_script = Path(__file__).resolve().with_name('coach_nlp.py')
    if venv_python.is_file() and nlp_script.is_file():
        try:
            proc = subprocess.run(
                [str(venv_python), str(nlp_script)],
                input=json.dumps({'units': list(units)}),
                text=True,
                capture_output=True,
                timeout=15,
            )
            if proc.returncode == 0 and proc.stdout:
                data = json.loads(proc.stdout)
                raw = data.get('verb_indices')
                if isinstance(raw, list) and len(raw) == len(units):
                    result = [list(idxs) for idxs in raw]
                    _VERB_CACHE[key] = result
                    return result
        except (OSError, ValueError, subprocess.SubprocessError):
            pass
    result = [
        [i for i in range(len(tokens)) if is_french_verb(tokens, i)]
        for tokens in (parse_unit_tokens(u) for u in units)
    ]
    _VERB_CACHE[key] = result
    return result


def max_level_for(units, method):
    """Retourne le palier maximal pour une méthode donnée."""
    if method == 'lignes':
        return len(units)
    if method == 'verbes':
        verb_lists = detect_verbs_for_units(units)
        counts = [len(v) for v in verb_lists]
        return max(counts) if counts else 0
    counts = [sum(1 for _, _, _, is_word in parse_unit_tokens(u) if is_word) for u in units]
    return max(counts) if counts else 0


def render_units(units, level, method='fin', initials=False, peek=False, random_orders=None):
    """Rend les unités avec masquage selon le palier et la méthode.

    Retourne (lignes_rendues, mots_caches, mots_totaux).
    """
    if method not in METHOD_INFO:
        raise ValueError(f'Méthode inconnue : {method}')
    use_initials = initials or (method == 'initiales')
    total_words = 0
    hidden_words = 0
    rendered = []

    if method == 'aleatoire' and random_orders is None:
        random_orders = build_random_orders(units)
    verb_lists = detect_verbs_for_units(units) if method == 'verbes' else None

    for unit_idx, unit in enumerate(units):
        tokens = parse_unit_tokens(unit)
        word_positions = [i for i, (_, _, _, is_word) in enumerate(tokens) if is_word]
        if method == 'verbes':
            verb_positions = verb_lists[unit_idx]
            total_words += len(verb_positions)
            if peek or level <= 0:
                hidden_set = set()
            else:
                hidden_set = set(verb_positions[:level])
        else:
            total_words += len(word_positions)
            if peek or level <= 0:
                hidden_set = set()
            elif method == 'lignes':
                hide_line = unit_idx >= max(0, len(units) - level)
                hidden_set = set(word_positions) if hide_line else set()
            elif method == 'debut':
                hidden_set = set(word_positions[:level])
            elif method == 'aleatoire':
                order = random_orders[unit_idx]
                hidden_set = set(order[:level])
            else:  # 'fin' ou 'initiales'
                hidden_set = set(word_positions[-level:])

        hidden_words += len(hidden_set)
        out_tokens = []
        for idx, (prefix, core, suffix, is_word) in enumerate(tokens):
            if is_word and idx in hidden_set:
                out_tokens.append(prefix + mask_word(core, initials=use_initials) + suffix)
            else:
                out_tokens.append(prefix + core + suffix)
        rendered.append(' '.join(out_tokens))

    return rendered, hidden_words, total_words


def wrap_rendered_units(rendered_units, width):
    """Découpe les unités rendues à la largeur du terminal, avec pourcentage par ligne."""
    wrap_width = max(12, width)
    lines = []
    total = len(rendered_units)
    for idx, unit in enumerate(rendered_units):
        line_pct = int(round((idx + 1) / total * 100)) if total else 0
        prefix = f'{line_pct:3d}% '
        wrapped = textwrap.wrap(prefix + unit, wrap_width, break_long_words=False, break_on_hyphens=False)
        lines.extend(wrapped or [prefix])
        if idx < total - 1:
            lines.append('')
    return lines


def run(screen, text, method='fin', step=1, by_sentence=True, initials=False, seed=42):
    """Boucle interactive curses de mémorisation."""
    screen.keypad(True)
    try:
        curses.curs_set(0)
    except curses.error:
        pass

    units = split_units(text, by_sentence=by_sentence)
    random_orders = build_random_orders(units, seed=seed)
    level = 0
    peek = False
    scroll = 0

    while True:
        max_lvl = max_level_for(units, method)
        level = max(0, min(max_lvl, level))
        rendered, hidden_count, total_count = render_units(
            units, level, method=method, initials=initials, peek=peek, random_orders=random_orders
        )

        screen.erase()
        height, width = screen.getmaxyx()

        def put(y, msg, attr=0):
            if 0 <= y < height:
                try:
                    screen.addnstr(y, 2, msg, max(0, width - 4), attr)
                except curses.error:
                    pass

        label, _ = METHOD_INFO[method]
        pct = int(round((hidden_count / total_count) * 100)) if total_count else 0
        mode_tag = ' · initiales' if (initials or method == 'initiales') else ''
        peek_tag = ' · APERÇU (touche pour remasquer)' if peek else ''
        sent_tag = ' · lignes' if not by_sentence else ''
        put(0, f'MEMOCOACH · {label}{mode_tag}{sent_tag}', curses.A_BOLD)
        unit_noun = 'verbes' if method == 'verbes' else 'mots'
        put(
            1,
            f'Palier {level}/{max_lvl} · {hidden_count}/{total_count} {unit_noun} cachés ({pct}%) · pas {step}{peek_tag}',
        )
        bar_len = max(1, min(60, width - 4))
        filled = int((hidden_count / total_count) * bar_len) if total_count else 0
        put(2, '█' * filled + '░' * (bar_len - filled))

        body_top = 4
        body_height = max(1, height - 8)
        wrapped = wrap_rendered_units(rendered, width - 6)
        max_scroll = max(0, len(wrapped) - body_height)
        scroll = max(0, min(max_scroll, scroll))

        for offset in range(body_height):
            line_idx = scroll + offset
            if line_idx >= len(wrapped):
                break
            put(body_top + offset, wrapped[line_idx])

        if max_scroll > 0:
            put(height - 4, f'Défilement : lignes {scroll + 1}-{min(len(wrapped), scroll + body_height)}/{len(wrapped)} (↑/↓)')
        elif level == max_lvl and max_lvl > 0 and not peek:
            put(height - 4, 'Tout est masqué : récitez de mémoire, ou 0/r pour réinitialiser.')

        put(height - 2, '+/→ cacher · -/← révéler · 1-6 méthodes · v aperçu · i initiales · r reset · q quitter')
        screen.refresh()

        key = screen.getch()
        if peek:
            peek = False
            if key in (ord('v'), ord('V'), ord(' '), ord('\t')):
                continue

        if key in (ord('q'), ord('Q'), 27):
            return
        if key in (ord('+'), ord('='), curses.KEY_RIGHT, ord('\n'), 10, 13, ord(' ')):
            level = min(max_lvl, level + step)
        elif key in (ord('-'), ord('_'), curses.KEY_LEFT, curses.KEY_BACKSPACE, 127, 8):
            level = max(0, level - step)
        elif key in (ord('v'), ord('V'), ord('\t')):
            peek = True
        elif key in (ord('i'), ord('I')):
            initials = not initials
        elif key in (ord('0'), ord('r'), ord('R')):
            level = 0
        elif key in (ord('*'), ord('c'), ord('C')):
            level = max_lvl
        elif key in (ord('s'), ord('S')):
            by_sentence = not by_sentence
            units = split_units(text, by_sentence=by_sentence)
            random_orders = build_random_orders(units, seed=seed)
            level = 0
            scroll = 0
        elif key in (ord('m'), ord('M')):
            idx = (METHOD_KEYS.index(method) + 1) % len(METHOD_KEYS)
            method = METHOD_KEYS[idx]
            level = min(level, max_level_for(units, method))
        elif key in (ord('1'), ord('2'), ord('3'), ord('4'), ord('5'), ord('6')):
            method = METHOD_KEYS[key - ord('1')]
            level = min(level, max_level_for(units, method))
        elif key == curses.KEY_DOWN:
            scroll = min(max_scroll, scroll + 1)
        elif key == curses.KEY_UP:
            scroll = max(0, scroll - 1)
        elif key == curses.KEY_NPAGE:
            scroll = min(max_scroll, scroll + body_height)
        elif key == curses.KEY_PPAGE:
            scroll = max(0, scroll - body_height)


def load_text(args):
    """Charge le texte depuis un fichier, le presse-papiers, l'exemple ou stdin."""
    if args.clipboard:
        return clipboard_text()
    if args.example:
        example_path = Path(__file__).resolve().with_name('EXEMPLE-REPETITEUR.txt')
        if example_path.is_file():
            return example_path.read_text(encoding='utf-8-sig')
        return (
            "Aujourd’hui, je vous montre comment mieux préparer une vidéo.\n"
            "Le principe est simple : travailler un petit passage à la fois."
        )
    if args.file:
        return args.file.expanduser().read_text(encoding='utf-8-sig')
    if sys.stdin.isatty():
        print('Collez le texte, puis Entrée et Ctrl-D sur une ligne vide.', flush=True)
    return sys.stdin.read()


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group()
    source.add_argument('file', nargs='?', type=Path, help='texte ou script UTF-8')
    source.add_argument('-c', '--clipboard', action='store_true', help='lire le presse-papiers')
    source.add_argument('--paste', action='store_true', help='coller puis terminer par Ctrl-D')
    source.add_argument('--example', action='store_true', help='charger le texte d’exemple')
    parser.add_argument('-m', '--method', choices=METHOD_KEYS, default='fin', help='méthode de masquage (défaut : fin)')
    parser.add_argument('-w', '--step', type=int, default=1, help='mots cachés par palier et par phrase (défaut : 1)')
    parser.add_argument('--lines', action='store_true', help='découper par lignes plutôt que phrase par phrase')
    parser.add_argument('-i', '--initials', action='store_true', help='garder la première lettre des mots cachés')
    parser.add_argument('--level', type=int, default=0, help='palier initial pour --list (défaut : 0)')
    parser.add_argument('--list', action='store_true', help='afficher le texte masqué sans interface curses')
    args = parser.parse_args(argv)

    if args.step < 1:
        parser.error('--step doit être au moins égal à 1')
    if args.level < 0:
        parser.error('--level doit être positif ou nul')

    try:
        text = load_text(args)
        by_sentence = not args.lines
        units = split_units(text, by_sentence=by_sentence)
        if args.list:
            rendered, hidden_count, total_count = render_units(
                units, args.level, method=args.method, initials=args.initials
            )
            unit_noun = 'verbes' if args.method == 'verbes' else 'mots'
            print(f'[{METHOD_INFO[args.method][0]} · palier {args.level} · {hidden_count}/{total_count} {unit_noun} cachés]\n')
            for line in rendered:
                print(line)
                print()
            return 0
        if not sys.stdout.isatty():
            raise ValueError('L’interface nécessite un terminal ; utilisez --list pour la sortie texte.')
        if not sys.stdin.isatty():
            sys.stdin = open('/dev/tty', encoding='utf-8')
            import os
            os.dup2(sys.stdin.fileno(), 0)
        curses.wrapper(
            run,
            text,
            method=args.method,
            step=args.step,
            by_sentence=by_sentence,
            initials=args.initials,
        )
        return 0
    except (OSError, ValueError, curses.error) as error:
        print(f'memocoach : {error}', file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 0


if __name__ == '__main__':
    raise SystemExit(main())
