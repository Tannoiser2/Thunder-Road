#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font (niente quadratini).

Uso: python3 tools/controlla_glifi.py
Legge le stringhe di scripts/*.gd e della pagina dei telefoni e le confronta con Rubik Dirt (titoli)
e Barlow Condensed (testi).
Esce con errore se manca qualcosa.
"""
import glob, json, os, re, sys
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testi = []
for f in glob.glob(R + '/scripts/*.gd'):
    src = open(f, encoding='utf-8').read()
    src = '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
    testi += re.findall(r'"((?:[^"\\]|\\.)*)"', src)
for f in [R + '/web/js/telefono.js', R + '/web/shell.html', R + '/web/telefono.html']:
    src = open(f, encoding='utf-8').read()
    src = re.sub(r'(?m)^\s*//[^\n]*', '', src)
    testi += re.findall(r"'((?:[^'\\]|\\.)*)'", src)
    testi += re.findall(r'`([^`]*)`', src, re.S)
    testi += re.findall(r'>([^<>{}]+)<', src)
# i nomi delle tessere finiscono nei testi
for v in json.load(open(R + '/assets/dati/tessere.json', encoding='utf-8'))['lati'].values():
    testi.append(v['it'])
caratteri = set(''.join(testi)) - set('\n\t\r')
errori = 0
for font in ['BarlowCondensed-Bold.ttf', 'BarlowCondensed-Medium.ttf', 'BarlowCondensed-ExtraBoldItalic.ttf']:
    cmap = TTFont(R + '/assets/font/' + font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    if manca:
        print(f'{font}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(c):04X}' for c in manca))
        errori += 1
    else:
        print(f'{font}: tutti i {len(caratteri)} caratteri presenti')
# i titoli in Rubik Dirt: solo lettere maiuscole, cifre e punteggiatura semplice
cmap = TTFont(R + '/assets/font/RubikDirt-Regular.ttf').getBestCmap()
titoli = set("THUNDER ROAD TUTORIAL Registro della corsa Nuova corsa Gioca online Regole in breve Stanza online Carta Fine della corsa")
manca = sorted(ch for ch in titoli if ord(ch) not in cmap and ord(ch) > 32)
if manca:
    print('RubikDirt: mancano', manca)
    errori += 1
sys.exit(1 if errori else 0)
