#!/usr/bin/env python3
"""Writes the list of app texts for the admin panel ("App texts").

Run it from the main folder after a change in app/lib/core/l10n/so.dart:
    python3 tools/app_texts.py
With --check it changes nothing and fails when the list is old.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / 'app/lib/core/l10n/so.dart'
TARGET = ROOT / 'backend/resources/app-texts.json'

# Texts the server itself sends as push messages.
SERVER = {
    'push.weekly.title': 'Toddobaadkaaga',
    'push.weekly.body': 'Toddobaadkan waxaad heshay :points dhibcood. Sii wad!',
    'push.plus_expiring.title': 'EngliSom Plus',
    'push.plus_expiring.body': 'EngliSom Plus-kaagu wuxuu dhamaanayaa 3 maalmood gudahood.',
}


def read() -> str:
    source = SOURCE.read_text(encoding='utf-8')
    text = r"""(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")"""
    found = re.findall(r"_t\(\s*'(\w+)',\s*" + text + r',?\s*\)', source)
    texts = {key: (a or b).replace("\\'", "'") for key, a, b in found}
    if len(texts) != len(re.findall(r'static String get ', source)):
        sys.exit('Some texts in so.dart could not be read.')
    return json.dumps(dict(sorted({**texts, **SERVER}.items())), ensure_ascii=False, indent=4) + '\n'


if __name__ == '__main__':
    new = read()
    if '--check' in sys.argv:
        if not TARGET.exists() or TARGET.read_text(encoding='utf-8') != new:
            sys.exit('The list is old. Run: python3 tools/app_texts.py')
        print('OK')
    else:
        TARGET.write_text(new, encoding='utf-8')
        print(f'{len(json.loads(new))} texts written to {TARGET.relative_to(ROOT)}')
