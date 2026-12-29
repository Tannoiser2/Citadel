#!/usr/bin/env python3
"""Prepara tutta la grafica del gioco dal modulo TTS di Citadels (estratto in una cartella).

- carte dei quartieri e dei personaggi ritagliate dai fogli originali, con nomi e testi rifatti in italiano
  sulla grafica originale (il testo inglese viene cancellato ricostruendo la pergamena sotto);
- gettoni dei personaggi, minacce, mandati, moneta, icone dei tipi di quartiere;
- copertina, logo, tavolo e pergamena dell'interfaccia.

Uso: python3 tools/prepara_grafica.py <cartella con Mods/>
"""
import json, os, re, sys, math, random
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dati_carte import QUARTIERI, PERSONAGGI

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TTS = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/tts_raw"
IMG = os.path.join(TTS, "Mods", "Images")
OUT = os.path.join(R, "assets", "img")
FONT = os.path.join(R, "assets", "font")
for d in ["carte", "personaggi", "gettoni", "icone", "stemmi"]:
    os.makedirs(os.path.join(OUT, d), exist_ok=True)

J = json.load(open(os.path.join(TTS, "Mods", "Workshop", "2111162398.json"), encoding="utf-8"))


def locale(url):
    k = re.sub(r"[^A-Za-z0-9]", "", url)
    for f in os.listdir(IMG):
        if f.rsplit(".", 1)[0] == k:
            return os.path.join(IMG, f)
    # TTS salva i vecchi indirizzi cloud-3.steamusercontent.com con il nome del nuovo server
    m = re.search(r"ugc/(\d+)/([0-9A-F]+)", url)
    if m:
        for f in os.listdir(IMG):
            if f.rsplit(".", 1)[0].endswith(m.group(1) + m.group(2)):
                return os.path.join(IMG, f)
    raise FileNotFoundError(url)


def trova(nick):
    """Prima immagine (diffusa) dell'oggetto con questo nome."""
    def giro(objs):
        for o in objs:
            if o.get("Nickname") == nick:
                u = (o.get("CustomMesh") or {}).get("DiffuseURL") or (o.get("CustomImage") or {}).get("ImageURL")
                if u:
                    return u
            r = giro(o.get("ContainedObjects", []))
            if r:
                return r
    return giro(J["ObjectStates"])


F_NOME = os.path.join(FONT, "Alegreya_800.ttf")
F_TESTO = os.path.join(FONT, "Alegreya_500.ttf")
F_SC = os.path.join(FONT, "AlegreyaSC_700.ttf")
INK = (32, 24, 18)


def cancella(im, box, soglia=120, gonfia=4):
    """Toglie il testo scuro dentro box ricostruendo lo sfondo (inpainting)."""
    a = np.array(im.convert("RGB"))
    x0, y0, x1, y1 = box
    reg = a[y0:y1, x0:x1]
    lum = reg.astype(int).sum(axis=2) / 3
    # inchiostro: più scuro dello sfondo vicino (stimato con una mediana larga), così si prendono anche i bordi sfumati
    fondo = cv2.medianBlur(reg.astype(np.uint8), 41).astype(int).sum(axis=2) / 3
    m = ((lum < soglia) | (fondo - lum > 16)).astype(np.uint8) * 255
    m = cv2.dilate(m, np.ones((3, 3), np.uint8), iterations=gonfia)
    full = np.zeros(a.shape[:2], np.uint8)
    full[y0:y1, x0:x1] = m
    out = cv2.inpaint(cv2.cvtColor(a, cv2.COLOR_RGB2BGR), full, 7, cv2.INPAINT_TELEA)
    # ammorbidisce le toppe con una sfocatura leggera solo dove c'era il testo
    blur = cv2.GaussianBlur(out, (0, 0), 2.2)
    mm = cv2.GaussianBlur(full, (0, 0), 3).astype(float)[..., None] / 255
    out = (out * (1 - mm) + blur * mm).astype(np.uint8)
    return Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB))


def parole(t):
    """Testo con **grassetto** -> lista di (parola, grassetto)."""
    out = []
    for i, pezzo in enumerate(re.split(r"\*\*", t)):
        if pezzo[:1] in ".,;:" and out:
            # la punteggiatura dopo il grassetto resta attaccata alla parola
            w0, b0 = out[-1]
            out[-1] = (w0 + pezzo[0], b0)
            pezzo = pezzo[1:]
        for w in pezzo.split():
            out.append((w.upper() if i % 2 else w, i % 2 == 1))
    return out


def scrivi_blocco(d, box, testo, px, centro=True, col=INK, interl=1.18):
    """Scrive il testo a capo dentro box, rimpicciolendolo finché ci sta. Ritorna l'altezza usata."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    while px > 10:
        fn = ImageFont.truetype(F_TESTO, px)
        fb = ImageFont.truetype(F_SC, int(px * .92))
        righe, riga, lw = [], [], 0
        sp = d.textlength(" ", font=fn)
        for wd, b in parole(testo):
            f = fb if b else fn
            ww = d.textlength(wd, font=f)
            if riga and lw + sp + ww > w:
                righe.append((riga, lw))
                riga, lw = [], 0
            lw += (sp if riga else 0) + ww
            riga.append((wd, f, ww))
        if riga:
            righe.append((riga, lw))
        alt = len(righe) * px * interl
        if alt <= h:
            break
        px -= 1
    y = y0 + (h - alt) / 2
    for riga, lw in righe:
        x = x0 + ((w - lw) / 2 if centro else 0)
        for wd, f, ww in riga:
            d.text((x, y + (px * .06 if f is not fn else 0)), wd, font=f, fill=col)
            x += ww + sp
        y += px * interl
    return alt


def scrivi_nome(d, box, nome, px):
    x0, y0, x1, y1 = box
    while px > 12:
        f = ImageFont.truetype(F_NOME, px)
        bb = d.textbbox((0, 0), nome, font=f)
        if bb[2] - bb[0] <= x1 - x0:
            break
        px -= 1
    bb = d.textbbox((0, 0), nome, font=f)
    x = x0 + (x1 - x0 - (bb[2] - bb[0])) / 2 - bb[0]
    y = y0 + (y1 - y0 - (bb[3] - bb[1])) / 2 - bb[1]
    d.text((x, y), nome, font=f, fill=INK)


def foglio(url, nx, ny):
    S = Image.open(locale(url)).convert("RGB")
    W, H = S.size
    cw, ch = W / nx, H / ny
    return lambda i: S.crop((round((i % nx) * cw), round((i // nx) * ch), round((i % nx + 1) * cw), round((i // nx + 1) * ch)))


def deck_urls(nick):
    def giro(objs):
        for o in objs:
            if o.get("Nickname") == nick and o.get("CustomDeck"):
                v = list(o["CustomDeck"].values())[0]
                return v["FaceURL"], v["BackURL"]
            r = giro(o.get("ContainedObjects", []))
            if r:
                return r
    return giro(J["ObjectStates"])


def carte_quartieri():
    fu, bu = deck_urls("District Cards")
    prendi = foglio(fu, 7, 7)
    for q in QUARTIERI:
        qid, en, nome, tipo, costo, copie, idx, testo = q
        c = prendi(idx).resize((670, 1051), Image.LANCZOS)
        c = cancella(c, (150, 940, 640, 1030), soglia=110, gonfia=3)
        top = cima_riquadro(c) if testo else 800
        if testo:
            c = cancella(c, (48, top + 4, 625, 918), soglia=135, gonfia=3)
        d = ImageDraw.Draw(c)
        scrivi_nome(d, (172, 948, 622, 1022), nome, 62)
        if testo:
            scrivi_blocco(d, (66, top + 10, 606, 912), testo, 31)
        c.resize((560, 878), Image.LANCZOS).save(os.path.join(OUT, "carte", qid + ".webp"), quality=86)
    dorso = prendi(48).resize((560, 878), Image.LANCZOS)
    dorso.save(os.path.join(OUT, "carte", "dorso.webp"), quality=86)


def cima_riquadro(c):
    """Dove comincia la pergamena del testo: alcune carte ce l'hanno più alta."""
    a = np.array(c.convert("RGB")).astype(int)
    top = 900
    buchi = 0
    for y in range(900, 560, -1):
        # la mediana della riga ignora le lettere: resta chiara finché si è sulla pergamena
        r = a[y, 80:590]
        lum = np.median(r.sum(axis=1) / 3)
        caldo = np.median(r[:, 0] - r[:, 2])
        if lum < 165 or caldo < 15:
            buchi += 1
            if buchi > 3:
                break
        else:
            buchi = 0
            top = y
    return top


def carte_personaggi():
    fu, bu = deck_urls("Abbot") or deck_urls("Tax Collector")
    prendi = foglio(fu, 4, 7)
    for p in PERSONAGGI:
        pid, en, nome, rango, idx, testo = p
        c = prendi(idx).resize((816, 1414), Image.LANCZOS)
        c = cancella(c, (196, 30, 770, 140), soglia=110, gonfia=3)
        c = cancella(c, (40, 1112, 760, 1352), soglia=140, gonfia=3)
        d = ImageDraw.Draw(c)
        scrivi_nome(d, (205, 34, 760, 130), nome, 78)
        parti = testo.split("|")
        box = (78, 1122, 738, 1340)
        if len(parti) == 1:
            scrivi_blocco(d, box, parti[0], 36)
        else:
            # due riquadri separati da un filetto, come sulle carte originali
            px = 36
            while px > 16:
                fn = ImageFont.truetype(F_TESTO, px)
                h1 = _alto(d, parti[0], box[2] - box[0], px)
                h2 = _alto(d, parti[1], box[2] - box[0], px)
                if h1 + h2 + px * .9 <= box[3] - box[1]:
                    break
                px -= 1
            tot = h1 + h2 + px * .9
            y = box[1] + (box[3] - box[1] - tot) / 2
            scrivi_blocco(d, (box[0], int(y), box[2], int(y + h1) + 2), parti[0], px)
            ym = y + h1 + px * .45
            d.line((box[0] + 90, ym, box[2] - 90, ym), fill=(120, 96, 60), width=2)
            d.ellipse((408 - 6, ym - 6, 408 + 6, ym + 6), outline=(120, 96, 60), width=2)
            scrivi_blocco(d, (box[0], int(ym + px * .45), box[2], int(ym + px * .45 + h2) + 2), parti[1], px)
        c.resize((520, 901), Image.LANCZOS).save(os.path.join(OUT, "personaggi", pid + ".webp"), quality=86)
    prendi(27).resize((520, 901), Image.LANCZOS).save(os.path.join(OUT, "personaggi", "dorso.webp"), quality=86)


def _alto(d, testo, w, px):
    fn = ImageFont.truetype(F_TESTO, px)
    fb = ImageFont.truetype(F_SC, int(px * .92))
    righe, lw = 1, 0
    sp = d.textlength(" ", font=fn)
    for wd, b in parole(testo):
        ww = d.textlength(wd, font=fb if b else fn)
        if lw and lw + sp + ww > w:
            righe += 1
            lw = 0
        lw += (sp if lw else 0) + ww
    return righe * px * 1.18


def trasparente(im, soglia=34):
    """Rende trasparente lo sfondo grigio uniforme partendo dagli angoli."""
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    mask = np.zeros((h + 2, w + 2), np.uint8)
    img = cv2.cvtColor(a[..., :3], cv2.COLOR_RGB2BGR).copy()
    for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        cv2.floodFill(img, mask, p, (0, 0, 0), (soglia,) * 3, (soglia,) * 3, cv2.FLOODFILL_MASK_ONLY | cv2.FLOODFILL_FIXED_RANGE | (255 << 8))
    m = mask[1:-1, 1:-1] > 0
    a[m, 3] = 0
    al = cv2.GaussianBlur((a[..., 3]).astype(np.float32), (0, 0), .8)
    a[..., 3] = np.clip(al, 0, 255).astype(np.uint8)
    return Image.fromarray(a)


def ritaglia_vuoto(im):
    bb = im.getchannel("A").getbbox()
    return im.crop(bb) if bb else im


def gettoni():
    for p in PERSONAGGI:
        pid, en = p[0], p[1]
        im = Image.open(locale(trova(en))).convert("RGB")
        w, h = im.size
        dx = im.crop((int(w * .52), 0, w, int(h * .84)))
        t = ritaglia_vuoto(trasparente(dx))
        t.thumbnail((300, 360), Image.LANCZOS)
        t.save(os.path.join(OUT, "gettoni", pid + ".webp"), quality=88)
    # minacce: il volto è il lato coperto, dietro il velo vuoto o con la rosa
    urls = []
    def giro(objs):
        for o in objs:
            if o.get("Nickname") in ("Threat", "Warrant"):
                urls.append((o["Nickname"], o["CustomMesh"]["DiffuseURL"]))
            giro(o.get("ContainedObjects", []))
    giro(J["ObjectStates"])
    visti = set()
    minacce, mandati = [], []
    for n, u in urls:
        if u in visti:
            continue
        visti.add(u)
        (minacce if n == "Threat" else mandati).append(Image.open(locale(u)).convert("RGB"))

    def meta(im, lato):
        w, h = im.size
        x0 = 0 if lato == 0 else int(w * .5)
        r = im.crop((x0, 0, x0 + int(w * .5), int(h * .84)))
        t = ritaglia_vuoto(trasparente(r))
        t.thumbnail((260, 300), Image.LANCZOS)
        return t

    def rosso_quanto(t):
        a = np.array(t.convert("RGB")).astype(int)
        return ((a[..., 0] > 150) & (a[..., 1] < 80) & (a[..., 2] < 80)).mean()

    sx = [meta(m, 0) for m in minacce]
    sx.sort(key=rosso_quanto)
    sx[0].save(os.path.join(OUT, "gettoni", "minaccia_vuota.webp"), quality=88)
    sx[-1].save(os.path.join(OUT, "gettoni", "minaccia_fiore.webp"), quality=88)
    meta(minacce[0], 1).save(os.path.join(OUT, "gettoni", "minaccia.webp"), quality=88)
    mx = [meta(m, 0) for m in mandati]
    mx.sort(key=rosso_quanto)
    mx[0].save(os.path.join(OUT, "gettoni", "mandato_vuoto.webp"), quality=88)
    mx[-1].save(os.path.join(OUT, "gettoni", "mandato_firmato.webp"), quality=88)
    meta(mandati[0], 1).save(os.path.join(OUT, "gettoni", "mandato.webp"), quality=88)


def icone():
    fu, bu = deck_urls("District Cards")
    prendi = foglio(fu, 7, 7)
    for tipo, idx in [("nobile", 4), ("religioso", 41), ("commerciale", 40), ("militare", 46), ("speciale", 0)]:
        c = prendi(idx).resize((670, 1051), Image.LANCZOS)
        e = c.crop((34, 914, 152, 1032)).convert("RGBA")
        e = e.resize((236, 236), Image.LANCZOS)
        m = Image.new("L", e.size, 0)
        ImageDraw.Draw(m).ellipse((6, 6, 230, 230), fill=255)
        m = m.filter(ImageFilter.GaussianBlur(1.2))
        e.putalpha(m)
        e.resize((128, 128), Image.LANCZOS).save(os.path.join(OUT, "icone", tipo + ".png"))
    # moneta: la faccia sinistra della moneta d'oro del modulo
    im = Image.open(locale(trova("Gold"))).convert("RGB")
    w, h = im.size
    x0, y0, x1, y1 = int(w * .02), int(h * .47), int(w * .5), int(h * .995)
    mo = im.crop((x0, y0, x1, y1)).convert("RGBA").resize((256, 256), Image.LANCZOS)
    m = Image.new("L", mo.size, 0)
    ImageDraw.Draw(m).ellipse((3, 3, 253, 253), fill=255)
    mo.putalpha(m.filter(ImageFilter.GaussianBlur(1)))
    mo.resize((128, 128), Image.LANCZOS).save(os.path.join(OUT, "icone", "oro.png"))
    corona()
    carta_icona()


def corona():
    """Corona d'oro disegnata, con le gemme dei colori dei quartieri."""
    S = 512
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = [(70, 400), (442, 400), (470, 170), (370, 290), (256, 110), (142, 290), (42, 170)]
    ombra = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).polygon([(x + 8, y + 12) for x, y in base], fill=(0, 0, 0, 140))
    im.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(10)))
    d.polygon(base, fill=(214, 160, 40), outline=(90, 55, 10))
    # riflessi
    for k in range(40):
        y = 120 + k * 7
        d.line([(60, y), (452, y)], fill=(255, 220, 110, 0))
    grad = Image.new("RGBA", (S, S))
    gd = ImageDraw.Draw(grad)
    for y in range(S):
        t = y / S
        gd.line([(0, y), (S, y)], fill=(int(255 - 70 * t), int(225 - 110 * t), int(120 - 90 * t), 255))
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).polygon(base, fill=255)
    im.paste(grad, (0, 0), m)
    d = ImageDraw.Draw(im)
    d.polygon(base, outline=(90, 55, 10), width=10)
    d.rectangle((70, 360, 442, 430), fill=(190, 135, 30), outline=(90, 55, 10), width=8)
    for x, c in [(130, (60, 110, 200)), (210, (200, 40, 40)), (302, (40, 150, 70)), (382, (140, 60, 170))]:
        d.ellipse((x - 22, 373, x + 22, 417), fill=c, outline=(70, 40, 5), width=5)
    for x, y in [(42, 170), (256, 110), (470, 170)]:
        d.ellipse((x - 26, y - 26, x + 26, y + 26), fill=(250, 215, 90), outline=(90, 55, 10), width=7)
    im.resize((160, 160), Image.LANCZOS).save(os.path.join(OUT, "icone", "corona.png"))


def carta_icona():
    """Piccola icona di una carta coperta (per contare le carte in mano)."""
    d0 = Image.open(os.path.join(OUT, "carte", "dorso.webp")).convert("RGBA")
    d0.thumbnail((90, 140), Image.LANCZOS)
    S = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    m = Image.new("L", d0.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, d0.size[0] - 1, d0.size[1] - 1), 8, fill=255)
    d0.putalpha(m)
    sh = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((64 - d0.size[0] // 2 + 4, 64 - d0.size[1] // 2 + 5, 64 + d0.size[0] // 2 + 4, 64 + d0.size[1] // 2 + 5), 9, fill=(0, 0, 0, 120))
    S.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3)))
    S.alpha_composite(d0, (64 - d0.size[0] // 2, 64 - d0.size[1] // 2))
    S.save(os.path.join(OUT, "icone", "carta.png"))


def rumore(w, h, scala, seme):
    rng = np.random.default_rng(seme)
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(5):
        s = max(2, int(scala / (2 ** o)))
        g = rng.random((h // s + 2, w // s + 2))
        g = cv2.resize(g, (w + s * 2, h + s * 2), interpolation=cv2.INTER_CUBIC)[:h, :w]
        out += g * amp
        amp *= .5
    return (out - out.min()) / (out.max() - out.min())


def tavolo():
    """Tavolo di legno scuro con un panno, come una taverna medievale."""
    W, H = 1920, 1080
    n1 = rumore(W, H, 260, 1)
    n2 = rumore(W, H, 40, 2)
    y = np.arange(H)[:, None]
    x = np.arange(W)[None, :]
    venature = np.sin(x / 9.0 + n1 * 18 + np.sin(y / 230.0) * 3) * .5 + .5
    assi = ((y // 270) % 2) * .06
    v = .55 * venature + .30 * n2 + .15 * n1 + assi
    c0 = np.array([46, 28, 16])
    c1 = np.array([112, 70, 38])
    img = c0 + (c1 - c0) * v[..., None]
    for k in range(1, 5):
        img[k * 270 - 2:k * 270 + 2] *= .45
    # vignettatura
    cx, cy = W / 2, H / 2
    dd = np.sqrt(((x - cx) / cx) ** 2 + ((y - cy) / cy) ** 2)
    img *= np.clip(1.08 - .42 * dd ** 1.6, .35, 1)[..., None]
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "tavolo.webp"), quality=84)


def pergamena():
    W, H = 1024, 1024
    n1 = rumore(W, H, 300, 5)
    n2 = rumore(W, H, 30, 6)
    v = .65 * n1 + .35 * n2
    c0 = np.array([226, 205, 160])
    c1 = np.array([248, 234, 200])
    img = c0 + (c1 - c0) * v[..., None]
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "pergamena.webp"), quality=86)


def copertina():
    """Panorama della città con quattro illustrazioni dei quartieri e il logo."""
    fu, bu = deck_urls("District Cards")
    prendi = foglio(fu, 7, 7)
    W, H = 1920, 1080
    out = Image.new("RGB", (W, H))
    scelte = [15, 30, 4, 5, 24, 18]   # Porto, Palazzo, Castello, Cattedrale, Mercato, Torre d'Avorio
    sw = W / len(scelte)
    # ogni striscia larga (H*530/790) si sovrappone alla vicina
    for k, i in enumerate(scelte):
        c = prendi(i).resize((670, 1051), Image.LANCZOS).crop((140, 0, 670, 790))
        hh = int(H * 1.04)
        c = c.resize((int(hh * 530 / 790), hh), Image.LANCZOS)
        c = c.crop((0, (hh - H) // 2, c.size[0], (hh - H) // 2 + H))
        m = Image.new("L", c.size, 255)
        md = ImageDraw.Draw(m)
        fade = int(sw * .35)
        for x in range(fade):
            md.line([(x, 0), (x, H)], fill=int(255 * x / fade))
        out.paste(c, (int(k * sw - (sw * .35 if k else 0)), 0), m if k else None)
    out = ImageEnhance.Color(out).enhance(1.08)
    a = np.array(out).astype(float)
    y = np.arange(H)[:, None]
    x = np.arange(W)[None, :]
    dd = np.sqrt(((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2)
    a *= np.clip(1.15 - .55 * dd ** 1.8, .25, 1)[..., None]
    a[:int(H * .45)] *= np.linspace(.55, 1, int(H * .45))[:, None, None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "copertina.webp"), quality=84)
    logo()


def logo():
    S = (1400, 420)
    im = Image.new("RGBA", S, (0, 0, 0, 0))
    f = ImageFont.truetype(os.path.join(FONT, "CinzelDecorative_900.ttf"), 250)
    t = "Citadels"
    d = ImageDraw.Draw(im)
    bb = d.textbbox((0, 0), t, font=f)
    x = (S[0] - (bb[2] - bb[0])) / 2 - bb[0]
    y = (S[1] - (bb[3] - bb[1])) / 2 - bb[1] - 10
    ombra = Image.new("RGBA", S, (0, 0, 0, 0))
    ImageDraw.Draw(ombra).text((x + 8, y + 12), t, font=f, fill=(0, 0, 0, 200))
    im.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(9)))
    m = Image.new("L", S, 0)
    ImageDraw.Draw(m).text((x, y), t, font=f, fill=255)
    bordo = m.filter(ImageFilter.MaxFilter(15))
    im.paste((50, 22, 8, 255), (0, 0), bordo)
    grad = Image.new("RGBA", S)
    gd = ImageDraw.Draw(grad)
    for yy in range(S[1]):
        tt = abs(yy - S[1] * .42) / (S[1] * .5)
        gd.line([(0, yy), (S[0], yy)], fill=(int(255 - 50 * tt), int(232 - 110 * tt), int(150 - 120 * tt), 255))
    im.paste(grad, (0, 0), m)
    luce = Image.new("L", S, 0)
    ImageDraw.Draw(luce).text((x - 2, y - 3), t, font=f, fill=90)
    luce = Image.composite(luce, Image.new("L", S, 0), m.filter(ImageFilter.MinFilter(5)))
    im.paste((255, 250, 220, 255), (0, 0), luce)
    im.save(os.path.join(OUT, "logo.webp"), quality=90)


def stemmi():
    """Otto stemmi araldici, uno per colore di giocatore, con un simbolo diverso."""
    COL = [(40, 90, 170), (190, 40, 40), (40, 130, 70), (210, 160, 30), (120, 60, 150), (30, 140, 150), (210, 100, 30), (90, 90, 100)]
    f = ImageFont.truetype(os.path.join(FONT, "Cinzel_900.ttf"), 1)
    for k, c in enumerate(COL):
        S = 256
        im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        scudo = [(28, 20), (228, 20), (228, 120), (200, 190), (128, 240), (56, 190), (28, 120)]
        sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(sh).polygon([(x + 5, y + 7) for x, y in scudo], fill=(0, 0, 0, 130))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6)))
        d.polygon(scudo, fill=c)
        chiaro = tuple(min(255, int(v * 1.35 + 40)) for v in c)
        # partizione diversa per ogni stemma
        if k % 4 == 0:
            d.polygon([(128, 20), (228, 20), (228, 120), (200, 190), (128, 240)], fill=chiaro)
        elif k % 4 == 1:
            d.rectangle((28, 95, 228, 140), fill=chiaro)
        elif k % 4 == 2:
            d.polygon([(28, 20), (80, 20), (228, 170), (228, 120), (200, 190), (175, 215)], fill=chiaro)
        else:
            for i in range(3):
                d.polygon([(48 + i * 60, 30), (88 + i * 60, 30), (68 + i * 60, 70)], fill=chiaro)
        d.polygon(scudo, outline=(60, 40, 12), width=9)
        d.line(scudo + [scudo[0]], fill=(225, 185, 80), width=4)
        im.resize((160, 160), Image.LANCZOS).save(os.path.join(OUT, "stemmi", "%d.png" % k))


if __name__ == "__main__":
    import shutil
    carte_quartieri()
    print("quartieri ok")
    carte_personaggi()
    print("personaggi ok")
    gettoni()
    print("gettoni ok")
    icone()
    print("icone ok")
    tavolo()
    pergamena()
    copertina()
    stemmi()
    print("fatto")
