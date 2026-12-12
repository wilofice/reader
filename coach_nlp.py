"""Détection précise des verbes français via spaCy pour mc et mcv."""

import json
import re
import sys

import spacy

MODEL_CANDIDATES = ('fr_core_news_md', 'fr_core_news_sm')


def load_nlp():
    for name in MODEL_CANDIDATES:
        try:
            return spacy.load(name, disable=['ner', 'textcat'])
        except OSError:
            continue
    raise RuntimeError('Modèle spaCy français absent (fr_core_news_md ou fr_core_news_sm).')


def verb_indices_for_units(units, nlp=None):
    if nlp is None:
        nlp = load_nlp()
    result = []
    for unit, doc in zip(units, nlp.pipe(units)):
        verb_spans = [
            (tok.idx, tok.idx + len(tok.text))
            for tok in doc
            if tok.pos_ in ('VERB', 'AUX')
        ]
        indices = []
        for word_idx, match in enumerate(re.finditer(r'\S+', unit)):
            w_start, w_end = match.span()
            if any(v_start < w_end and v_end > w_start for v_start, v_end in verb_spans):
                indices.append(word_idx)
        result.append(indices)
    return result


def main():
    payload = json.loads(sys.stdin.read() or '{}')
    units = payload.get('units', [])
    print(json.dumps({'verb_indices': verb_indices_for_units(units)}))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
