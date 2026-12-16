pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// mi-glyph: espectro para la barra de música (musica/Musica.qml). Es un cava aparte del de Glyph (ese da 8 barras al
// widget): 96 barras en estéreo, bajos al centro, valores 0…1. Corre solo mientras la barra está encendida y algo suena
Singleton {
    id: root

    property bool active: false
    readonly property int n: 96 // igual que "bars" en espectro.conf
    property var bars: Array(n).fill(0)

    Process {
        id: proc
        running: root.active
        command: ["cava", "-p", Qt.resolvedUrl("espectro.conf").toString().replace("file://", "")]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";"), out = new Array(root.n);
                for (let i = 0; i < root.n; i++) out[i] = Math.min(1, (+v[i] || 0) / 1000);
                root.bars = out;
            }
        }
        // se cerró solo (p. ej. reinicio del audio) y debería correr: otra vez en 3 s
        onRunningChanged: if (!running) { root.bars = Array(root.n).fill(0); if (root.active) again.start(); }
    }
    Timer { id: again; interval: 3000; onTriggered: if (root.active) proc.running = true }
}
