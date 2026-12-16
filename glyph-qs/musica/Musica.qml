import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// mi-glyph · barra de música: barras finas en espejo desde el centro, del color de acento (sale del fondo).
// Siempre se mueven: sin música, un espectro que sube y baja como en un video; con música, bailan con lo que suena.
// Va sobre el fondo, detrás de las ventanas (como en un escritorio con visualizador), sin atrapar clics.
// Cuando una ventana la tapa se queda quieta para no gastar. En medio, la canción. Super + B la enciende o apaga.
PanelWindow {
    id: root

    property bool on: true
    readonly property bool encima: false                     // true = encima de las ventanas (siempre a la vista)
    readonly property real velocidad: 1                      // de la ola sin música: 0.5 más lenta, 2 más rápida
    // tapada por una ventana normal (no flotante) en el escritorio de esta pantalla: entonces no se anima
    readonly property bool covered: Hyprland.monitorFor(root.screen)?.activeWorkspace?.toplevels.values.some(t => !(t.lastIpcObject?.floating ?? false)) ?? false
    readonly property bool anima: on && (encima || !covered)
    readonly property bool baila: anima && Espectro.active
    property real t: 0
    Timer { interval: 33; repeat: true; running: root.anima; onTriggered: { root.t += 0.033 * root.velocidad; root.paso(); } } // ~30 cuadros/s
    // mi-glyph · sin música: cada barra sube rápido y baja despacio (como un visualizador de video). Zonas que se pasean
    // por cada lado (hasta las orillas), chispazos sueltos y un "bombo" al medio. Un poco suavizado entre vecinas
    property var falsas: []
    property var crudo: []
    property var meta: []
    property var focos: []
    function paso() {
        const n = Espectro.n, m = n / 2;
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
        const golpe = Math.pow(Math.max(0, Math.sin(root.t * Math.PI * 2 * 0.95)), 10);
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
        falsas = f;
    }
    readonly property real alto: 165                         // alto máximo de las barras (px del lienzo 1920×1080)
    readonly property real tarjeta: 0 // mi-glyph: sin tarjeta de la canción; las barras van de lado a lado
    readonly property real screenW: (root.screen?.width ?? 1920) / Theme.s
    readonly property bool barSide: Theme.state.barAt !== "top" && !Theme.state.dockWidget // mi-glyph: sin barra si el dock es widget

    anchors { left: true; right: true; bottom: true }
    implicitHeight: Math.ceil((alto + 24) * Theme.s)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: on
    WlrLayershell.layer: encima ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "glyph-musica"
    mask: Region {} // los clics pasan a lo que esté detrás

    Stage {
        id: lienzo
        readonly property real x0: root.barSide ? 84 : 24 // a la izquierda, el bar de Glyph
        readonly property real x1: width - 24
        readonly property real cx: (x0 + x1) / 2
        readonly property real hueco: root.tarjeta ? root.tarjeta / 2 + 18 : 4
        readonly property int mitad: Espectro.n / 2
        readonly property real paso: Math.max(1, (cx - hueco - x0) / mitad)
        readonly property real ancho: Math.max(2, paso * 0.55)
        readonly property real suelo: height - 10

        Repeater {
            model: Espectro.n
            Rectangle {
                required property int index
                readonly property bool izq: index < lienzo.mitad
                readonly property int d: izq ? lienzo.mitad - 1 - index : index - lienzo.mitad // distancia al centro
                readonly property real calma: root.falsas[index] ?? 0 // sin música: espectro "de video" (ver paso())
                readonly property real v: root.baila ? Math.max(Math.min(1, 1.25 * (Espectro.bars[index] ?? 0)), calma * 0.3) : calma
                x: (izq ? lienzo.x0 + index * lienzo.paso
                        : lienzo.cx + lienzo.hueco + (index - lienzo.mitad) * lienzo.paso) + (lienzo.paso - width) / 2
                width: lienzo.ancho
                height: v * root.alto
                y: lienzo.suelo - height
                visible: height > 1
                radius: 0 // mi-glyph: líneas rectas
                color: Theme.accent
                opacity: 0.24 + 0.5 * v
            }
        }
    }
}
