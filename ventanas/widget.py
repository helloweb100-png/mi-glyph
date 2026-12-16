#!/usr/bin/env python3
# mi-glyph · widgets animados para las ventanas-widget (Super + Ctrl + W). Solo Python, sin programas extra.
#   widget.py reloj   → la hora en puntos grandes (estilo Glyph), la fecha y los segundos en una fila de puntos
#   widget.py lluvia  → lluvia de caracteres tipo "matrix", del color de tu fondo
#   widget.py barras  → barras de música que siempre se mueven (con cava; en silencio hacen su ola)
#   widget.py lava    → lámpara de lava / plasma: burbujas que se juntan y se separan
# Se cierran con q, Esc o Super + C. Los colores salen de tu fondo (los mismos que el dock y el login).
import glob, os, random, select, signal, sys, termios, time, tty


def hexrgb(h):
    h = h.strip().lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def colores():
    acento, fg, bg = (255, 100, 92), (255, 238, 235), (24, 9, 8)
    f = sorted(glob.glob("/usr/local/share/mi-glyph-login/acento-*"))  # lo pone Glyph al cambiar de fondo
    if f:
        try:
            acento = hexrgb(f[-1].rsplit("-", 1)[1])
        except ValueError:
            pass
    try:
        for linea in open(os.path.expanduser("~/.config/demonshot/kitty.conf")):  # colores de la terminal de Glyph
            k, _, v = linea.strip().partition(" ")
            if k == "foreground":
                fg = hexrgb(v)
            elif k == "background":
                bg = hexrgb(v)
    except (OSError, ValueError):
        pass
    return acento, fg, bg


def mezcla(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def color(rgb):
    return "\x1b[38;2;%d;%d;%dm" % rgb


def ir(fila, col):
    return "\x1b[%d;%dH" % (fila + 1, col + 1)


out = sys.stdout
fd = sys.stdin.fileno()
viejo = termios.tcgetattr(fd) if os.isatty(fd) else None


def escribir(s):
    out.write(s)
    out.flush()


def salir(*_):
    for p in globals().get("hijos", []):
        p.terminate()
    escribir("\x1b[0m\x1b[?25h\x1b[?1049l")
    if viejo:
        termios.tcsetattr(fd, termios.TCSADRAIN, viejo)
    sys.exit(0)


def esperar(seg):
    """Duerme seg segundos; si tocas q o Esc, se cierra."""
    if not viejo:
        time.sleep(seg)
        return
    listo, _, _ = select.select([fd], [], [], seg)
    if listo:
        tecla = os.read(fd, 32)
        if tecla[:1] in (b"q", b"Q", b"\x1b"):
            salir()


def tam():
    s = os.get_terminal_size()
    return s.columns, s.lines


# ── reloj ──────────────────────────────────────────────────────────────────────
DIG = {
    "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
    "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
    "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
    ":": ["0", "0", "1", "0", "1", "0", "0"],
}
DIAS = ["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"]
MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre",
         "octubre", "noviembre", "diciembre"]


def reloj():
    acento, fg, bg = colores()
    tenue, apagado = mezcla(fg, bg, 0.55), mezcla(fg, bg, 0.82)
    antes = None
    while True:
        ahora = time.localtime()
        texto = "%d:%02d" % ((ahora.tm_hour % 12) or 12, ahora.tm_min)
        cols, filas = tam()
        if (cols, filas) != antes:
            escribir("\x1b[2J")
            antes = (cols, filas)
        ancho_px = sum(len(DIG[ch][0]) for ch in texto) + len(texto) - 1
        esc = max(1, min((cols - 2) // (ancho_px * 2), (filas - 5) // 7))  # tamaño: lo que quepa
        ancho, alto = ancho_px * 2 * esc, 7 * esc
        x0, y0 = max(0, (cols - ancho) // 2), max(0, (filas - alto - 4) // 2)
        partes = []
        for fy in range(7):
            for sy in range(esc):
                fila = y0 + fy * esc + sy
                linea, x = [], 0
                for ch in texto:
                    c = acento if ch == ":" else fg
                    for bit in DIG[ch][fy]:
                        punto = (color(c) + "●" + " ") if bit == "1" else "  "
                        linea.append(punto * esc)
                    linea.append("  " * esc)
                partes.append(ir(fila, x0) + "".join(linea))
        # fecha y segundos
        fecha = "%s · %d de %s · %s" % (DIAS[ahora.tm_wday], ahora.tm_mday, MESES[ahora.tm_mon - 1], "pm" if ahora.tm_hour >= 12 else "am")
        fecha = fecha.upper()
        if len(fecha) * 2 - 1 <= cols:  # con aire entre letras si cabe
            fecha = " ".join(fecha)
        fecha = fecha[:cols]
        yf = y0 + alto + 1
        partes.append(ir(yf, 0) + "\x1b[2K" + ir(yf, max(0, (cols - len(fecha)) // 2)) + color(tenue) + fecha)
        n = max(10, min(60, (cols - 4) // 2))
        lleno = round(ahora.tm_sec / 59 * n)
        fila_seg = "".join((color(acento) + "● ") if i < lleno else (color(apagado) + "· ") for i in range(n))
        partes.append(ir(yf + 2, max(0, (cols - n * 2) // 2)) + fila_seg)
        escribir("".join(partes))
        esperar(1.0 - (time.time() % 1.0) + 0.01)


# ── lluvia ─────────────────────────────────────────────────────────────────────
CARACTERES = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ$+-*/=%#&<>[]{}?!"


def lluvia():
    acento, fg, bg = colores()
    cabeza, cuerpo, tenue = mezcla(acento, fg, 0.7), acento, mezcla(acento, bg, 0.6)
    antes, gotas, rejilla = None, [], {}

    def nueva(filas, arriba=True):
        return {"y": -random.randint(0, filas) if arriba else random.randint(-filas, filas),
                "largo": random.randint(max(4, filas // 3), max(5, filas)), "paso": random.randint(1, 3), "cuenta": 0}

    while True:
        cols, filas = tam()
        if (cols, filas) != antes:
            escribir("\x1b[2J")
            antes = (cols, filas)
            gotas = [nueva(filas, False) for _ in range(0, cols, 2)]
            rejilla = {}
        partes = []
        for i, g in enumerate(gotas):
            x = i * 2
            g["cuenta"] += 1
            if g["cuenta"] < g["paso"]:
                continue
            g["cuenta"] = 0
            y = g["y"]
            if 0 <= y - 1 < filas and (x, y - 1) in rejilla:  # la cabeza de antes pasa a ser cuerpo
                partes.append(ir(y - 1, x) + color(cuerpo) + rejilla[(x, y - 1)])
            if 0 <= y < filas:
                ch = random.choice(CARACTERES)
                rejilla[(x, y)] = ch
                partes.append(ir(y, x) + color(cabeza) + ch)
            yd = y - int(g["largo"] * 0.6)  # la cola se apaga
            if 0 <= yd < filas and (x, yd) in rejilla:
                partes.append(ir(yd, x) + color(tenue) + rejilla[(x, yd)])
            yb = y - g["largo"]  # y se borra
            if 0 <= yb < filas:
                rejilla.pop((x, yb), None)
                partes.append(ir(yb, x) + " ")
            g["y"] += 1
            if yb >= filas:
                gotas[i] = nueva(filas)
        for _ in range(2):  # algún carácter cambia solo, como en la peli
            if rejilla:
                (x, y), _ = random.choice(list(rejilla.items()))
                ch = random.choice(CARACTERES)
                rejilla[(x, y)] = ch
                partes.append(ir(y, x) + color(cuerpo) + ch)
        if partes:
            escribir("".join(partes))
        esperar(0.05)


# ── barras: como las de abajo de tu pantalla — siguen tu música y, en silencio, nunca se quedan quietas ──
TRAZOS = " ▁▂▃▄▅▆▇█"
hijos = []


def barras():
    import subprocess, threading, math
    acento, fg, bg = colores()
    datos = {"v": [], "t": 0.0}
    conf = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "mi-glyph-barras-%d.conf" % os.getpid())

    def lanzar(n):
        for p in hijos:
            p.terminate()
        hijos.clear()
        with open(conf, "w") as fh:
            fh.write("[general]\nbars = %d\nframerate = 30\n[input]\nmethod = pipewire\nsource = auto\n"
                     "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 1000\n"
                     "bar_delimiter = 59\nframe_delimiter = 10\n[smoothing]\nnoise_reduction = 70\n" % n)
        try:
            p = subprocess.Popen(["cava", "-p", conf], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
        except OSError:
            return
        hijos.append(p)

        def leer():
            for linea in p.stdout:
                try:
                    datos["v"] = [int(x) / 1000 for x in linea.strip().rstrip(";").split(";") if x]
                    datos["t"] = time.time()
                except ValueError:
                    pass
        threading.Thread(target=leer, daemon=True).start()

    antes, n, falsas, golpes, zonas = None, 0, [], [], []
    t0 = time.time()
    while True:
        cols, filas = tam()
        if (cols, filas) != antes:
            escribir("\x1b[2J")
            antes = (cols, filas)
            n = max(4, (cols + 1) // 3)
            falsas, golpes = [0.0] * n, [0.0] * n
            zonas = [{"c": random.random(), "v": random.uniform(-0.2, 0.2), "a": random.uniform(0.45, 0.95),
                      "w": random.uniform(0.06, 0.16)} for _ in range(4)]
            lanzar(n)
        t = time.time() - t0
        # ola "de video": zonas que se pasean de orilla a orilla, más golpes sueltos, como las barras de abajo
        for z in zonas:
            z["c"] += z["v"] / 30
            if z["c"] < 0 or z["c"] > 1:
                z["v"] = -z["v"]
                z["c"] = min(1, max(0, z["c"]))
            if random.random() < 0.01:
                z["v"], z["a"] = random.uniform(-0.25, 0.25), random.uniform(0.45, 0.95)
        if random.random() < 0.35:
            golpes[random.randrange(n)] = random.uniform(0.5, 1.0)
        for i in range(n):
            x = i / max(1, n - 1)
            obj = max(z["a"] * math.exp(-((x - z["c"]) / z["w"]) ** 2) for z in zonas)
            obj = max(obj, golpes[i]) * (0.75 + 0.25 * math.sin(t * 3 + i * 0.7)) + 0.04
            golpes[i] *= 0.82
            falsas[i] += (obj - falsas[i]) * (0.45 if obj > falsas[i] else 0.12)
        reales = datos["v"] if time.time() - datos["t"] < 1.0 and len(datos["v"]) == n else []
        suena = bool(reales) and sum(reales) > 0.02 * n
        alturas = [max(min(1, 1.2 * reales[i]), falsas[i] * 0.25) if suena else falsas[i] * 0.7 for i in range(n)]
        x0 = max(0, (cols - (n * 3 - 1)) // 2)
        partes = ["\x1b[H"]
        for r in range(filas):
            nivel = filas - r  # 1 = la fila de abajo
            k = nivel / filas
            c = mezcla(mezcla(acento, bg, 0.55), acento, min(1, k * 1.6)) if k < 0.7 else mezcla(acento, fg, (k - 0.7) * 1.6)
            linea = []
            for h in alturas:
                alto = h * filas
                if alto >= nivel:
                    linea.append("██")
                elif alto > nivel - 1:
                    linea.append(TRAZOS[max(1, int((alto - nivel + 1) * 8))] * 2)
                else:
                    linea.append("  ")
            partes.append(ir(r, 0) + " " * x0 + color(c) + " ".join(linea))
        escribir("".join(partes))
        esperar(1 / 30)


# ── lava: una lámpara de lava / plasma (como "lavat"): burbujas que se juntan y se separan solas ──
def lava():
    import math
    acento, fg, bg = colores()
    tonos = [mezcla(acento, bg, 0.5), acento, mezcla(acento, fg, 0.3), mezcla(acento, fg, 0.55)]
    antes, bolas = None, []
    t0 = time.time()
    while True:
        cols, filas = tam()
        alto = filas * 2  # medio carácter de alto = un "pixel" cuadrado
        if (cols, filas) != antes:
            escribir("\x1b[2J")
            antes = (cols, filas)
            base = min(cols, alto)
            bolas = [{"x": random.uniform(0.2, 0.8) * cols, "y": random.uniform(0.2, 0.8) * alto,
                      "vx": random.uniform(-0.5, 0.5), "vy": random.uniform(-0.6, 0.6),
                      "r": random.uniform(0.09, 0.16) * base, "f": random.uniform(0, 6.3)} for _ in range(6)]
        t = time.time() - t0
        for b in bolas:
            b["x"] += b["vx"]
            b["y"] += b["vy"]
            if not 0 < b["x"] < cols:
                b["vx"] = -b["vx"]
            if not 0 < b["y"] < alto:
                b["vy"] = -b["vy"]
            b["rr"] = (b["r"] * (0.85 + 0.15 * math.sin(t * 0.8 + b["f"]))) ** 2
        def tono(x, y):
            f = 0.0
            for b in bolas:
                dx, dy = x - b["x"], y - b["y"]
                f += b["rr"] / (dx * dx + dy * dy + 0.5)
            if f < 0.85:
                return -1
            return 0 if f < 1.0 else 1 if f < 1.7 else 2 if f < 3.2 else 3
        partes = ["\x1b[H"]
        for r in range(filas):
            linea, ultimo = [ir(r, 0)], None
            for x in range(cols):
                a, b = tono(x + 0.5, r * 2 + 0.5), tono(x + 0.5, r * 2 + 1.5)
                if a < 0 and b < 0:
                    if ultimo is not None:
                        linea.append("\x1b[0m")
                        ultimo = None
                    linea.append(" ")
                    continue
                if a == b:
                    clave, txt = (a, None), "█"
                elif b < 0:
                    clave, txt = (a, None), "▀"
                elif a < 0:
                    clave, txt = (b, None), "▄"
                else:
                    clave, txt = (a, b), "▀"
                if clave != ultimo:
                    linea.append("\x1b[0m" + color(tonos[clave[0]]) + ("\x1b[48;2;%d;%d;%dm" % tonos[clave[1]] if clave[1] is not None else ""))
                    ultimo = clave
                linea.append(txt)
            linea.append("\x1b[0m")
            partes.append("".join(linea))
        escribir("".join(partes))
        esperar(1 / 12)


if __name__ == "__main__":
    for s in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
        signal.signal(s, salir)
    if viejo:
        tty.setcbreak(fd)
    escribir("\x1b[?1049h\x1b[?25l\x1b[2J")
    try:
        {"reloj": reloj, "lluvia": lluvia, "barras": barras, "lava": lava}.get(sys.argv[1] if len(sys.argv) > 1 else "", reloj)()
    finally:
        salir()
