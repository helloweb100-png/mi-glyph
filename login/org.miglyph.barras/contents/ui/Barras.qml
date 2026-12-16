import QtQuick

// mi-glyph · barras rectas en espejo desde el centro, como un visualizador de video: cada barra sube rápido y baja
// despacio, más altas al medio, con un "bombo" que empuja las del centro. ~30 cuadros por segundo
Item {
    id: b
    property color color: "#00AAF3"
    property int n: 96
    property var v: []
    property var crudo: []
    property var meta: []
    property real t: 0
    readonly property int mitad: n / 2
    readonly property real x0: width * 0.04
    readonly property real cx: width / 2
    readonly property real hueco: width * 0.006
    readonly property real ancho: Math.max(1, (cx - hueco - x0) / mitad)
    readonly property real suelo: height * 0.94

    Timer { interval: 33; repeat: true; running: b.visible; onTriggered: { b.t += 0.033; b.paso(); } }

    property var focos: []
    function paso() {
        const n = b.n, m = n / 2;
        if (crudo.length !== n) { crudo = new Array(n).fill(0); meta = new Array(n).fill(0); }
        if (!focos.length) for (let k = 0; k < 4; k++) focos.push({ lado: k % 2, p: Math.random() * m, v: (Math.random() - 0.5) * 0.8, a: 0.3 + 0.6 * Math.random() });
        // focos: zonas que se pasean por cada lado (también hasta las orillas) y levantan las barras cercanas
        for (const f of focos) {
            f.v = Math.max(-0.7, Math.min(0.7, f.v + (Math.random() - 0.5) * 0.2));
            f.p += f.v;
            if (f.p < 0) { f.p = 0; f.v = Math.abs(f.v); }
            if (f.p > m - 1) { f.p = m - 1; f.v = -Math.abs(f.v); }
            f.a = Math.max(0.2, Math.min(1, f.a + (Math.random() - 0.5) * 0.1));
        }
        const golpe = Math.pow(Math.max(0, Math.sin(b.t * Math.PI * 2 * 0.95)), 10);
        const c = crudo, o = meta;
        for (let i = 0; i < n; i++) {
            const lado = i < m ? 0 : 1, d = lado === 0 ? m - 1 - i : i - m;
            if (Math.random() < 0.3) {
                let x = (0.25 + 0.3 * Math.exp(-d / 22)) * (0.15 + 0.75 * Math.random());
                for (const f of focos) if (f.lado === lado) { const q = (d - f.p) / 5; x += f.a * 0.65 * Math.exp(-q * q) * (0.5 + 0.5 * Math.random()); }
                x += golpe * 0.4 * Math.exp(-d / 6);
                if (Math.random() < 0.025) x += 0.55 * Math.random(); // chispazo suelto en cualquier lado
                o[i] = Math.min(1, x);
            }
            c[i] += (o[i] - c[i]) * (o[i] > c[i] ? 0.55 : 0.09);
        }
        const f = new Array(n);
        for (let i = 0; i < n; i++) {
            const izq = i < m;
            const a = (izq ? i > 0 : i > m) ? c[i - 1] : c[i];
            const z = (izq ? i < m - 1 : i < n - 1) ? c[i + 1] : c[i];
            f[i] = 0.2 * a + 0.6 * c[i] + 0.2 * z;
        }
        v = f;
    }

    Repeater {
        model: b.n
        Rectangle {
            required property int index
            readonly property bool izq: index < b.mitad
            readonly property real val: b.v[index] ?? 0
            x: (izq ? b.x0 + index * b.ancho : b.cx + b.hueco + (index - b.mitad) * b.ancho) + (b.ancho - width) / 2
            width: Math.max(2, b.ancho * 0.55)
            height: Math.max(2, val * b.suelo)
            y: b.suelo - height
            color: b.color
            opacity: 0.28 + 0.55 * val
        }
    }
}
