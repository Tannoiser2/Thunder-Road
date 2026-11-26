#!/usr/bin/env python3
"""Rifà in italiano la grafica originale di Thunder Road: Vendetta (dal modulo TTS).

Per ogni carta/plancia si cancellano i testi inglesi (maschera dei pixel del testo + ricostruzione dello
sfondo con cv2.inpaint) e si scrive il testo italiano con font simili all'originale (Barlow Condensed).

Uso: python3 tools/grafica_italiana.py <cartella Mods del modulo TTS> <cartella di uscita>
"""
import os, sys, json
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
FONT = R + '/assets/font/'
TITOLO = FONT + 'BarlowCondensed-ExtraBoldItalic.ttf'
NERO_IT = FONT + 'BarlowCondensed-BlackItalic.ttf'
CORPO = FONT + 'BarlowCondensed-Medium.ttf'
CORPO_B = FONT + 'BarlowCondensed-SemiBold.ttf'
GRASSETTO = FONT + 'BarlowCondensed-Bold.ttf'


def font(f, n):
    return ImageFont.truetype(f, n)


def maschera_testo(arr, box, chiaro=True, soglia=None, escludi_saturi=True):
    """maschera dei pixel di testo dentro box (x0,y0,x1,y1)"""
    x0, y0, x1, y1 = [int(v) for v in box]
    h, w = arr.shape[:2]
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(w, x1), min(h, y1)
    m = np.zeros((h, w), np.uint8)
    reg = arr[y0:y1, x0:x1, :3].astype(np.float32)
    hsv = cv2.cvtColor(reg.astype(np.uint8), cv2.COLOR_RGB2HSV).astype(np.float32)
    s = hsv[:, :, 1] / 255.0
    v = hsv[:, :, 2] / 255.0
    if chiaro:
        t = soglia if soglia is not None else 0.55
        sel = (v > t) & (s < 0.45)
    else:
        t = soglia if soglia is not None else 0.32
        sel = v < t
    if escludi_saturi and chiaro:
        sat = ((s > 0.5) & (v > 0.45)).astype(np.uint8)
        sat = cv2.dilate(sat, np.ones((25, 25), np.uint8))
        sel = sel & (sat == 0)
    m[y0:y1, x0:x1] = sel.astype(np.uint8) * 255
    return m


def cancella(img, maschere, raggio=7, dil=7):
    arr = np.array(img.convert('RGB'))
    m = np.zeros(arr.shape[:2], np.uint8)
    for mm in maschere:
        m = np.maximum(m, mm)
    m = cv2.dilate(m, np.ones((dil, dil), np.uint8))
    out = cv2.inpaint(arr, m, raggio, cv2.INPAINT_TELEA)
    res = Image.fromarray(out)
    if img.mode == 'RGBA':
        res.putalpha(img.getchannel('A'))
    return res


def a_capo(testo, f, larghezza, draw):
    righe = []
    for par in testo.split('\n'):
        parole = par.split(' ')
        r = ''
        for p in parole:
            prova = (r + ' ' + p).strip()
            if draw.textlength(prova, font=f) <= larghezza or not r:
                r = prova
            else:
                righe.append(r)
                r = p
        righe.append(r)
    return righe


def scrivi(img, box, testo, ff, size, colore, allinea='sx', interlinea=1.08, min_size=10, una_riga=False, ombra=None, centra_v=False):
    """scrive il testo nel riquadro, rimpicciolendo il font finché ci sta"""
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    n = size
    while n >= min_size:
        f = font(ff, n)
        if una_riga:
            righe = [testo]
            if d.textlength(testo, font=f) > (x1 - x0):
                n -= 1
                continue
        else:
            righe = a_capo(testo, f, x1 - x0, d)
        alt = len(righe) * n * interlinea
        if alt <= (y1 - y0) or n == min_size:
            break
        n -= 1
    f = font(ff, n)
    alt = len(righe) * n * interlinea
    y = y0 + ((y1 - y0) - alt) / 2 if centra_v else y0
    for r in righe:
        lw = d.textlength(r, font=f)
        if allinea == 'centro':
            x = x0 + (x1 - x0 - lw) / 2
        elif allinea == 'dx':
            x = x1 - lw
        else:
            x = x0
        if ombra:
            d.text((x + ombra[0], y + ombra[1]), r, font=f, fill=ombra[2])
        d.text((x, y), r, font=f, fill=colore)
        y += n * interlinea
    return n


def ruvido(img, box, seme=1):
    """un po' di usura sui testi nuovi, come la stampa originale"""
    rng = np.random.default_rng(seme)
    arr = np.array(img)
    x0, y0, x1, y1 = [int(v) for v in box]
    reg = arr[y0:y1, x0:x1]
    rumore = rng.random(reg.shape[:2]) < 0.035
    reg[rumore, :3] = (reg[rumore, :3] * 0.55).astype(np.uint8)
    arr[y0:y1, x0:x1] = reg
    return Image.fromarray(arr)


# ------------------------------------------------------------------ testi da scripts/dati.gd
def testi_dati():
    import re
    src = open(R + '/scripts/dati.gd', encoding='utf-8').read()
    def blocco(nome):
        i = src.index('const %s := {' % nome)
        j = src.index('\n}\n', i)
        return src[i:j]
    out = {}
    for nome in ['POTENZIAMENTI', 'DURATURI', 'COMANDI']:
        b = blocco(nome)
        d = {}
        for m in re.finditer(r'"(\w+)": \{"nome": "((?:[^"\\]|\\.)*)"(?:, "n": \d+)?, "testo": "((?:[^"\\]|\\.)*)"\}', b):
            d[m.group(1)] = {'nome': m.group(2), 'testo': m.group(3)}
        out[nome] = d
    b = blocco('CAPI')
    capi = {}
    for m in re.finditer(r'"(\w+)": \{"nome": "([^"]*)", "titolo": "([^"]*)", "stelle": (\d), "img": "[^"]*",\s*"potere": "([^"]*)", "testo": "([^"]*)",\s*"comandi": (\[[^\n]*\])\}', b):
        capi[m.group(1)] = {'nome': m.group(2), 'titolo': m.group(3), 'potere': m.group(5), 'testo': m.group(6),
                            'comandi': json.loads(m.group(7))}
    out['CAPI'] = capi
    return out


ORDINE_POT = ["sacchi", "computer", "cingoli", "cannone", "mitragliatrice", "paraurti", "sospensioni", "battistrada",
              "fumogeno", "stabilita", "stealth", "telaio", "pomello", "deformabile", "bottone", "rampino", "spingarda", "mine", "olio",
              "fantasma", "posteriori", "radar", "spazzaneve", "spoiler", "rollbar", "corazza", "booster"]
ORDINE_DUR = ["airbag", "cavi", "volano", "alternatore", "esposto", "attrezzi", "parabrezza", "perdita_nitro", "gomme", "cambio", "telaio"]


def foglio(img, k, col=10, rig=7):
    w, h = img.size[0] / col, img.size[1] / rig
    return img.crop((int((k % col) * w), int((k // col) * h), int((k % col + 1) * w), int((k // col + 1) * h)))


ICONE_POT = {"cannone": (440, 700, 690, 810), "spingarda": (470, 630, 700, 905), "posteriori": (460, 640, 700, 830),
             "mine": (440, 830, 700, 1000), "olio": (440, 830, 700, 1000)}


def potenziamenti(mods, out, T):
    sheet = Image.open(immagine(mods, 92)).convert('RGBA')
    for k, chiave in enumerate(ORDINE_POT):
        c = foglio(sheet, k).convert('RGB')
        W, H = c.size
        arr = np.array(c)
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        m = np.zeros(arr.shape[:2], np.uint8)
        y0, y1 = 603, 1012
        m[y0:y1, 12:W - 12] = (hsv[y0:y1, 12:W - 12, 2] > 85).astype(np.uint8) * 255
        icona = ICONE_POT.get(chiave)
        icona_x = W
        if icona:
            m[icona[1]:icona[3], icona[0]:icona[2]] = 0
            icona_x = icona[0]
        c = cancella(c, [m], raggio=11, dil=11)
        t = T['POTENZIAMENTI'][chiave]
        scrivi(c, (38, 612, W - 30, 712), t['nome'].upper(), TITOLO, 84, (236, 221, 190), una_riga=True)
        scrivi(c, (40, 735, min(W - 36, icona_x - 12), 1000), t['testo'], CORPO, 44, (236, 221, 190), interlinea=1.12)
        c.save(out + '/pot_%s.webp' % chiave, quality=86)


def duraturi(mods, out, T):
    sheet = Image.open(immagine(mods, 95)).convert('RGBA')
    for k, chiave in enumerate(ORDINE_DUR):
        c = foglio(sheet, k).convert('RGB')
        W, H = c.size
        arr = np.array(c)
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        m = np.zeros(arr.shape[:2], np.uint8)
        m[565:1005, 15:W - 15] = (hsv[565:1005, 15:W - 15, 2] < 110).astype(np.uint8) * 255
        c = cancella(c, [m], raggio=9, dil=9)
        t = T['DURATURI'][chiave]
        scrivi(c, (40, 575, W - 30, 670), t['nome'].upper(), NERO_IT, 80, (28, 12, 12), una_riga=True)
        scrivi(c, (42, 680, W - 36, 995), t['testo'], CORPO, 48, (28, 12, 12), interlinea=1.1)
        c.save(out + '/dur_%s.webp' % chiave, quality=86)


# ------------------------------------------------------------------ plance delle auto e dei comandi
PLANCE = {0: ("azzurro", "S"), 1: ("azzurro", "M"), 2: ("azzurro", "L"), 3: ("bianco", "L"), 4: ("bianco", "M"), 5: ("bianco", "S"),
          6: ("arancio", "L"), 7: ("arancio", "M"), 8: ("arancio", "S"), 9: ("verde", "L"), 10: ("verde", "M"), 11: ("verde", "S")}
COMANDI_IMG = {12: "arancio", 13: "verde", 14: "bianco", 15: "azzurro"}
TAGLIA_IT = {"S": "PICCOLA", "M": "MEDIA", "L": "GRANDE"}
MODELLO = {"S": "DOOM BUGGY", "M": "AVENGER", "L": "ELIMINATOR"}


BOX_PLANCIA = {
    "S": {"taglia": (236, 292, 534, 368), "modello": (232, 366, 534, 434), "any": (846, 478, 954, 542), "fine": (846, 688, 960, 808), "inerzia": (1296, 496, 1428, 604)},
    "M": {"taglia": (206, 296, 554, 374), "modello": (276, 372, 484, 434), "any": (846, 478, 954, 542), "fine": (846, 698, 960, 808), "inerzia": (1332, 494, 1474, 604)},
    "L": {"taglia": (246, 296, 520, 374), "modello": (246, 372, 520, 434), "any": (846, 480, 954, 546), "fine": (846, 694, 960, 806), "inerzia": (1356, 494, 1494, 606)},
}


def colore_medio(arr, m):
    sel = m > 0
    if sel.sum() < 10:
        return (230, 230, 230)
    return tuple(int(x) for x in np.median(arr[sel][:, :3], axis=0))


def plance(mods, out):
    for i, (col, tg) in PLANCE.items():
        img = Image.open(immagine(mods, i)).convert('RGBA')
        arr = np.array(img.convert('RGB'))
        B = BOX_PLANCIA[tg]
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        def mk(box, scuro):
            x0, y0, x1, y1 = box
            m = np.zeros(arr.shape[:2], np.uint8)
            reg = hsv[y0:y1, x0:x1, 2]
            if scuro:
                fondo = np.median(reg)
                m[y0:y1, x0:x1] = (reg < fondo * 0.72).astype(np.uint8) * 255
            else:
                m[y0:y1, x0:x1] = (reg > 120).astype(np.uint8) * 255
            return m
        def espandi(b, dy=12):
            return (b[0], b[1] - dy, b[2], b[3] + dy)
        mm = {"taglia": mk(B["taglia"], True), "modello": mk(B["modello"], True), "any": mk(espandi(B["any"]), False),
              "fine": mk(B["fine"], False), "inerzia": mk(B["inerzia"], False)}
        colori = {k: colore_medio(arr, v) for k, v in mm.items()}
        colori["taglia"] = (24, 30, 52)
        colori["modello"] = tuple(int(x * 0.62) for x in arr[250, 300])
        # la fascia colorata in alto: si ricopre con il suo colore
        fondo = tuple(int(x) for x in np.median(arr[250:280, 180:600].reshape(-1, 3), axis=0))
        c = cancella(img, [mm["any"], mm["fine"], mm["inerzia"]], raggio=6, dil=7)
        d = ImageDraw.Draw(c)
        x0 = min(B["taglia"][0], B["modello"][0]) - 10
        d.rectangle((x0, B["taglia"][1] - 6, max(B["taglia"][2], B["modello"][2]) + 14, B["modello"][3] + 4), fill=fondo + (255,))
        c = ruvido(c, (x0, B["taglia"][1] - 6, max(B["taglia"][2], B["modello"][2]) + 14, B["modello"][3] + 4), seme=i)
        x0, y0, x1, y1 = B["taglia"]
        scrivi(c, (x0 - 6, y0, x1 + 40, y1), TAGLIA_IT[tg], GRASSETTO, 82, colori["taglia"], una_riga=True, centra_v=True)
        x0, y0, x1, y1 = B["modello"]
        scrivi(c, (x0 - 6, y0, x1 + 40, y1), MODELLO[tg], NERO_IT, 60, colori["modello"], una_riga=True, centra_v=True)
        scrivi(c, (812, B["any"][1], 992, B["any"][3]), "QUALSIASI", GRASSETTO, 56, colori["any"], allinea='centro', una_riga=True, centra_v=True)
        x0, y0, x1, y1 = B["fine"]
        scrivi(c, (x0 - 6, y0, x1 + 6, y1), "FINE\nMOSSA", GRASSETTO, 56, colori["fine"], allinea='centro', centra_v=True, interlinea=1.0)
        x0, y0, x1, y1 = B["inerzia"]
        scrivi(c, (x0 - 14, y0, x1 + 14, y1), "+1\nINERZIA", GRASSETTO, 54, colori["inerzia"], allinea='centro', centra_v=True, interlinea=1.0)
        c.save(out + '/plancia_%s_%s.webp' % (col, tg), quality=88)


QUADRANTI_BASE = [("derapata", (500, 548, 878, 840), "dx", "Ignora un'auto o un relitto in uno spazio in cui entri in questo turno."),
                  ("nitro", (896, 548, 1400, 840), "sx", "Prima di muovere, aumenta il dado di quest'auto del valore del dado nitro."),
                  ("attacco", (500, 940, 878, 1225), "dx", "Prima di muovere, fai un turno con il tuo elicottero."),
                  ("ripara", (896, 940, 1400, 1225), "sx", "Prima di muovere, togli un segnalino danno da una delle tue auto.")]
NOMI_CMD = {"derapata": "DERAPATA", "nitro": "NITRO", "attacco": "ATTACCO AEREO", "ripara": "RIPARA"}


def comandi(mods, out):
    for i, col in COMANDI_IMG.items():
        img = Image.open(immagine(mods, i)).convert('RGBA')
        arr = np.array(img.convert('RGB'))
        mm = [maschera_testo(arr, (730, 320, 1070, 425), chiaro=True, soglia=0.6, escludi_saturi=False)]
        hsvq = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        for q in QUADRANTI_BASE:
            x0, y0, x1, y1 = q[1]
            reg = hsvq[y0:y1, x0:x1, 2].astype(np.float32)
            fondo = np.median(reg)
            mq = np.zeros(arr.shape[:2], np.uint8)
            mq[y0:y1, x0:x1] = (np.abs(reg - fondo) > 62).astype(np.uint8) * 255
            mm.append(mq)
        col_testo = colore_medio(arr, mm[-1])
        col_titolo = col_testo if np.mean(col_testo) > 128 else (70, 26, 16)
        any_box = (275, 1215, 485, 1372)
        mm.append(maschera_testo(arr, any_box, chiaro=False, soglia=0.0) * 0)
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        ma = np.zeros(arr.shape[:2], np.uint8)
        ma[any_box[1]:any_box[3], any_box[0]:any_box[2]] = (hsv[any_box[1]:any_box[3], any_box[0]:any_box[2], 2] > 110).astype(np.uint8) * 255
        col_any = colore_medio(arr, ma)
        mm.append(ma)
        c = cancella(img, mm, raggio=7, dil=7)
        scrivi(c, any_box, "1-6", GRASSETTO, 76, col_any, allinea='centro', una_riga=True, centra_v=True)
        scrivi(c, (700, 322, 1100, 420), "AUTO", GRASSETTO, 92, (240, 232, 214), allinea='centro', una_riga=True)
        tit = tuple(int(x * 0.45) for x in arr[700, 700])
        for nome, box, al, testo in QUADRANTI_BASE:
            x0, y0, x1, y1 = box
            scrivi(c, (x0, y0, x1, y0 + 66), NOMI_CMD[nome], NERO_IT, 62, col_titolo, allinea=al, una_riga=True)
            scrivi(c, (x0, y0 + 76, x1, y1), testo, CORPO, 50, col_testo, allinea=al, interlinea=1.08)
        c.save(out + '/comandi_%s.webp' % col, quality=88)


# ------------------------------------------------------------------ gettoni
PERICOLI_IMG = {16: "fango", 17: "olio", 18: "strada", 19: "relitto", 20: "mina", 82: "verme", 83: "terremoto", 84: "fuoco",
                85: "rampa", 86: "trappola", 87: "vetro"}
PERICOLI_SCRITTA = {"relitto": "RELITTO", "mina": "MINA", "verme": "VERME DELLE SABBIE", "terremoto": "TERREMOTO"}
DANNI_IMG = {21: "ammaccatura", 22: "decollo", 23: "schegge", 24: "stordito", 25: "sbandata1", 26: "sbandata5", 27: "sbandata4",
             28: "sbandata2", 29: "sbandata0", 30: "sbandata3", 80: "duraturo", 81: "fiamme"}
DANNI_SCRITTA = {"ammaccatura": "AMMACCATURA", "decollo": "DECOLLO", "schegge": "SCHEGGE", "stordito": "STORDITO", "duraturo": "EFFETTO\nDURATURO",
                 "fiamme": "IN FIAMME"}


def gettoni(mods, out):
    for i, k in PERICOLI_IMG.items():
        img = Image.open(immagine(mods, i)).convert('RGBA')
        W, H = img.size
        fronte = img.crop((W // 2 - 20, 0, W, H))
        retro = img.crop((0, 0, W // 2 + 20, H))
        if k in PERICOLI_SCRITTA:
            arr = np.array(fronte.convert('RGB'))
            hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
            m = np.zeros(arr.shape[:2], np.uint8)
            fw, fh = fronte.size
            ya = {"mina": 0.585, "relitto": 0.55}.get(k, 0.55)
            reg = hsv[int(fh * ya):int(fh * 0.80), int(fw * 0.10):int(fw * 0.84)]
            # resta il disegno sopra: solo la fascia della scritta
            yb = {"relitto": 0.70, "mina": 0.70}.get(k, 0.80)
            reg = hsv[int(fh * ya):int(fh * yb), int(fw * 0.10):int(fw * 0.84)]
            m[int(fh * ya):int(fh * yb), int(fw * 0.10):int(fw * 0.84)] = ((reg[:, :, 2] > 60)).astype(np.uint8) * 255
            fronte = cancella(fronte, [m], raggio=5, dil=7)
            scrivi(fronte, (int(fw * 0.12), int(fh * (ya + 0.01)), int(fw * 0.82), int(fh * 0.79)), PERICOLI_SCRITTA[k], GRASSETTO,
                   int(fh * 0.13), (232, 30, 30), allinea='centro', centra_v=True)
        fronte.save(out + '/pericolo_%s.webp' % k, quality=88)
        if i == 16:
            retro.save(out + '/pericolo_retro.webp', quality=88)
    for i, k in DANNI_IMG.items():
        img = Image.open(immagine(mods, i)).convert('RGBA')
        W, H = img.size
        fronte = img.crop((int(W * 0.5), 0, W, H))
        retro = img.crop((0, 0, int(W * 0.5), H))
        fw, fh = fronte.size
        key = k if not k.startswith("sbandata") else "sbandata"
        arr = np.array(fronte.convert('RGB'))
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        x0, y0, x1, y1 = int(fw * 0.08), int(fh * 0.07), int(fw * 0.97), int(fh * 0.41 if key == "duraturo" else fh * 0.40)
        m = np.zeros(arr.shape[:2], np.uint8)
        reg = hsv[y0:y1, x0:x1]
        m[y0:y1, x0:x1] = ((reg[:, :, 1] < 90) & (reg[:, :, 2] > 120)).astype(np.uint8) * 255
        fronte = cancella(fronte, [m], raggio=5, dil=7)
        scritta = DANNI_SCRITTA.get(key, "SBANDATA")
        scrivi(fronte, (x0 + 10, y0 + 6, x1 - 18, y1), scritta, GRASSETTO, int(fh * (0.12 if "\n" in scritta else 0.2)), (236, 228, 210),
               allinea='centro', centra_v=True)
        fronte.save(out + '/danno_%s.webp' % k, quality=88)
        if i == 21:
            retro.save(out + '/danno_retro.webp', quality=88)
    # danno lieve, gettone comando, fuoco, eliminata
    Image.open(immagine(mods, 98)).convert('RGBA').save(out + '/danno_lieve.webp', quality=88)
    Image.open(immagine(mods, 97)).convert('RGBA').save(out + '/gettone_comando.webp', quality=88)
    f = Image.open(immagine(mods, 69)).convert('RGBA')
    f.thumbnail((600, 450))
    f.save(out + '/gettone_fuoco.webp', quality=88)
    e = Image.open(immagine(mods, 101)).convert('RGBA')
    arr = np.array(e.convert('RGB'))
    W, H = e.size
    hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
    m = np.zeros(arr.shape[:2], np.uint8)
    m[int(H * 0.1):int(H * 0.9), int(W * 0.25):int(W * 0.98)] = ((hsv[int(H * 0.1):int(H * 0.9), int(W * 0.25):int(W * 0.98), 1] < 110) | (hsv[int(H * 0.1):int(H * 0.9), int(W * 0.25):int(W * 0.98), 2] < 90)).astype(np.uint8) * 255
    e = cancella(e, [m], raggio=5, dil=9)
    scrivi(e, (int(W * 0.31), int(H * 0.2), int(W * 0.96), int(H * 0.82)), "ELIMINATA", GRASSETTO, int(H * 0.55), (250, 246, 240), allinea='centro', una_riga=True, centra_v=True)
    e.save(out + '/eliminata.webp', quality=88)
    Image.open(immagine(mods, 96)).convert('RGB').save(out + '/dur_retro.webp', quality=86)
    Image.open(immagine(mods, 93)).convert('RGB').save(out + '/pot_retro.webp', quality=86)


# ------------------------------------------------------------------ capisquadra
CAPI_IMG = {'vamp': 70, 'joe': 71, 'abigail': 72, 'asha': 73, 'betty': 74, 'bumpo': 75, 'cris': 76, 'wong': 77, 'emberco': 78,
            'boudreaux': 79, 'cruft': 94}
SOTTOTITOLI = {'vamp': (0.44, 0.495, 0.757, 0.524), 'joe': (0.37, 0.50, 0.64, 0.525), 'abigail': (0.365, 0.472, 0.71, 0.4975),
               'asha': (0.426, 0.472, 0.743, 0.496), 'betty': (0.46, 0.473, 0.672, 0.496), 'bumpo': (0.358, 0.507, 0.651, 0.533),
               'cris': (0.335, 0.519, 0.723, 0.543), 'wong': (0.49, 0.50, 0.745, 0.527), 'emberco': (0.513, 0.468, 0.781, 0.494),
               'boudreaux': (0.551, 0.483, 0.736, 0.507), 'cruft': (0.37, 0.462, 0.77, 0.493)}
TESTI_CMD_CAPI = {
    "attacco": "Metti il tuo elicottero in uno spazio vuoto e spara con lui.",
    "nitro": "Quest'auto guadagna mosse pari al valore di questo dado.",
    "derapata": "Ignora il primo scontro che la tua auto avrebbe in questo turno.",
    "ripara": "Togli un segnalino danno da una delle tue auto.",
}


def capi(mods, out, T):
    for k, i in CAPI_IMG.items():
        img = Image.open(immagine(mods, i)).convert('RGB')
        W, H = img.size
        arr = np.array(img)
        hsv = cv2.cvtColor(arr, cv2.COLOR_RGB2HSV)
        def rel(b):
            return (int(b[0] * W), int(b[1] * H), int(b[2] * W), int(b[3] * H))
        def chiari(b, v=140, s_max=110):
            x0, y0, x1, y1 = rel(b)
            m = np.zeros(arr.shape[:2], np.uint8)
            reg = hsv[y0:y1, x0:x1]
            m[y0:y1, x0:x1] = ((reg[:, :, 2] > v) & (reg[:, :, 1] < s_max)).astype(np.uint8) * 255
            return m
        cap = T['CAPI'][k]
        potere_box = (0.11, 0.095, 0.43, 0.205 if k == 'wong' else 0.30)
        quad = [(0.14, 0.605, 0.478, 0.742), (0.495, 0.605, 0.86, 0.742), (0.14, 0.742, 0.478, 0.895), (0.495, 0.742, 0.86, 0.895)]
        mm = [chiari(potere_box, v=115)] + [chiari(q, v=150) for q in quad]
        # sottotitolo colorato sotto il nome
        sotto = rel(SOTTOTITOLI[k])
        sx0, sy0, sx1, sy1 = sotto
        sx0 -= 8; sy0 -= 8; sx1 += 8; sy1 += 8
        r2 = hsv[sy0:sy1, sx0:sx1]
        fondo_v = np.median(r2[:, :, 2])
        m = np.zeros(arr.shape[:2], np.uint8)
        m[sy0:sy1, sx0:sx1] = ((r2[:, :, 1] > 70) | (np.abs(r2[:, :, 2].astype(np.float32) - fondo_v) > 45)).astype(np.uint8) * 255
        col_sotto = colore_medio(arr, m)
        mm.append(m)
        c = cancella(img, mm, raggio=8, dil=9)
        crema = (236, 230, 214)
        x0, y0, x1, y1 = rel(potere_box)
        hT = int(H * 0.034)
        righe_t = 2 if len(cap['potere']) > 18 else 1
        scrivi(c, (x0, y0, x1, y0 + (hT + 8) * righe_t), cap['potere'].upper(), TITOLO, hT, crema, una_riga=righe_t == 1, interlinea=0.95)
        scrivi(c, (x0, y0 + hT * righe_t + int(H * 0.008), x1, y1), cap['testo'], CORPO, int(H * 0.021), crema, interlinea=1.12)
        scrivi(c, (sotto[0] - int(W * 0.06), sotto[1] - 4, sotto[2] + int(W * 0.02), sotto[3] + 4), cap['titolo'].upper(), TITOLO,
               int((sotto[3] - sotto[1]) * 1.15), col_sotto, allinea='dx', una_riga=True, centra_v=True)
        for qi, cm in enumerate(cap['comandi']):
            x0, y0, x1, y1 = rel(quad[qi])
            al = 'dx' if qi % 2 == 0 else 'sx'
            pad = int(W * 0.012)
            if al == 'dx':
                x1 -= pad
            else:
                x0 += pad
            nome = T['COMANDI'][cm[0]]['nome'].upper()
            testo = TESTI_CMD_CAPI.get(cm[0], T['COMANDI'][cm[0]]['testo'])
            ht = int(H * 0.030)
            scrivi(c, (x0, y0 + int(H * 0.012), x1, y0 + int(H * 0.012) + ht + 6), nome, TITOLO, ht, crema, allinea=al, una_riga=True)
            scrivi(c, (x0, y0 + int(H * 0.012) + ht + int(H * 0.008), x1, y1 - int(H * 0.008)), testo, CORPO, int(H * 0.019), crema,
                   allinea=al, interlinea=1.1)
        c.thumbnail((1000, 1700))
        c.save(out + '/capo_%s.webp' % k, quality=88)


_IMM = None


def immagine(mods, i):
    global _IMM
    if _IMM is None:
        _IMM = sorted(os.listdir(mods + '/Images'))
    return mods + '/Images/' + _IMM[i]


if __name__ == '__main__':
    mods, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    T = testi_dati()
    quali = sys.argv[3:] or ['pot', 'dur']
    if 'pot' in quali:
        potenziamenti(mods, out, T)
    if 'dur' in quali:
        duraturi(mods, out, T)
    if 'plance' in quali:
        plance(mods, out)
    if 'comandi' in quali:
        comandi(mods, out)
    if 'gettoni' in quali:
        gettoni(mods, out)
    if 'capi' in quali:
        capi(mods, out, T)
