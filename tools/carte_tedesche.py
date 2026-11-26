"""Ritaglia i 4 mazzi di German Engineering (modulo TTS) in carte singole: assets/carte/tedesche/<colore>_<i>.webp"""
import sys
from PIL import Image
SRC = '/home/claude/src/Mods/Images/'
FOGLI = {
    'bianco': 'httpssteamusercontentaakamaihdnetugc23334971029694388397C066D6A3FB8C9A326BDFA5F0980E8D72676B045.png',
    'azzurro': 'httpssteamusercontentaakamaihdnetugc2333497102969447799A2335ACDC370A68FFABCD95458F95FBBFF901ED5.png',
    'verde': 'httpssteamusercontentaakamaihdnetugc2333497102969445091CDC14F93B88456861E813EE67817E3820BE48F32.png',
    'arancio': 'httpssteamusercontentaakamaihdnetugc2333497102969458161264F8F4A39406043813D931E50A2FB5C97C5DA1F.png',
}
for col, f in FOGLI.items():
    im = Image.open(SRC + f).convert('RGB')
    W, H = im.size
    cw, ch = W / 4, H / 5
    for i in range(18):
        c, r = i % 4, i // 4
        crop = im.crop((round(c * cw) + 3, round(r * ch) + 3, round((c + 1) * cw) - 3, round((r + 1) * ch) - 3))
        crop.resize((260, 400), Image.LANCZOS).save(f'assets/carte/tedesche/{col}_{i}.webp', quality=86)
print('ok')
import glob
DORSI = {'bianco': '377B5C03', 'azzurro': 'CB648E5F', 'verde': 'C79CDE93', 'arancio': 'C653A0D9'}
for col, h in DORSI.items():
    f = glob.glob(SRC + '*' + h + '*')[0]
    Image.open(f).convert('RGB').resize((260, 400), Image.LANCZOS).save(f'assets/carte/tedesche/{col}_retro.webp', quality=86)
