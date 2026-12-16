import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components

// mi-glyph · hoja de atajos al estilo Glyph (Super + F1). Lee ~/mi-glyph/atajos/ATAJOS.md: cada "## Sección" es una
// tarjeta y cada fila de tabla, una línea con sus teclas. Escribe para buscar; Esc o Super + F1 la cierran.
// Para agregar o cambiar atajos edita ATAJOS.md: se vuelve a leer cada vez que se abre.
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    function open() { filtro.text = ""; hoja.reload(); flick.contentY = 0; shown = true; filtro.forceActiveFocus(); }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    onVisibleChanged: if (visible) filtro.forceActiveFocus()

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "glyph-atajos"

    property string md: ""
    FileView {
        id: hoja
        path: Quickshell.env("HOME") + "/mi-glyph/atajos/ATAJOS.md"
        printErrors: false
        onLoaded: root.md = text()
    }

    readonly property var secciones: {
        const bt = String.fromCharCode(96);
        const re = new RegExp(bt + "([^" + bt + "]+)" + bt, "g");
        const out = [];
        let cur = null;
        for (const raw of root.md.split("\n")) {
            const l = raw.trim();
            if (l.startsWith("## ")) { cur = { titulo: l.slice(3).trim(), filas: [] }; out.push(cur); continue; }
            if (!cur || !l.startsWith("|") || /^\|\s*:?-/.test(l)) continue;
            const c = l.split("|").slice(1, -1).map(x => x.trim());
            if (c.length < 2) continue;
            const teclas = [];
            let m;
            re.lastIndex = 0;
            while ((m = re.exec(c[0])) !== null) teclas.push(m[1]);
            if (!teclas.length && /^(atajo|acción|accion|tecla)/i.test(c[0])) continue;
            cur.filas.push({ teclas: teclas, texto: teclas.length ? "" : c[0].replace(/\*\*/g, ""), que: c[1].replace(/\*\*/g, "").split(bt).join("") });
        }
        return out.filter(s => s.filas.length);
    }
    readonly property string q: filtro.text.trim().toLowerCase()
    readonly property var vistas: {
        if (!q) return secciones;
        return secciones.map(s => ({ titulo: s.titulo, filas: s.titulo.toLowerCase().includes(q) ? s.filas
                    : s.filas.filter(f => (f.teclas.join(" ") + " " + f.texto + " " + f.que).toLowerCase().includes(q)) }))
                        .filter(s => s.filas.length);
    }
    // tres columnas parejas: cada sección va a la columna más corta
    readonly property var columnas: {
        const cols = [[], [], []], alto = [0, 0, 0];
        for (const s of vistas) {
            let k = 0;
            for (let i = 1; i < 3; i++) if (alto[i] < alto[k]) k = i;
            cols[k].push(s);
            alto[k] += 2 + s.filas.length;
        }
        return cols;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.isGlass("panels") ? Theme.fade(Theme.bg, 0.42) : Theme.scrim
        opacity: root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    GlassWall {
        id: vidrio
        active: Theme.isGlass("panels") && root.visible
        screenName: root.screen?.name ?? ""
        screenW: stage.width
        screenH: stage.height
    }

    Stage {
        id: stage
        Rectangle {
            id: panel
            width: Math.min(1560, stage.width - 120)
            height: Math.min(stage.height - 120, 108 + cuerpo.height + 34)
            x: (stage.width - width) / 2
            y: (stage.height - height) / 2 + 24 * (1 - root.t)
            opacity: root.t
            radius: Theme.corner(44)
            color: vidrio.ready ? "transparent" : Theme.surf("panels", false)
            border { width: vidrio.ready ? 0 : 1; color: Theme.rim("panels") }
            Glass { wall: vidrio; part: "panels"; rad: panel.radius; rx: panel.x; ry: panel.y; sw: stage.width; sh: stage.height }
            MouseArea { anchors.fill: parent }

            Lb { x: 42; y: 46; text: "atajos de teclado"; px: 12; color: Theme.fg }
            Lb { x: 42; y: 66; text: "escribe para buscar · esc para cerrar"; px: 9 }
            Rectangle {
                x: parent.width - width - 34
                y: 30
                width: 460
                height: 52
                radius: Theme.corner(26)
                color: Theme.tile("panels")
                TextInput {
                    id: filtro
                    x: 24
                    width: parent.width - 48
                    anchors.verticalCenter: parent.verticalCenter
                    font { family: Theme.ui; pixelSize: 17 }
                    color: Theme.fg
                    selectionColor: Theme.s3
                    clip: true
                    Keys.onEscapePressed: root.close()
                    Text { visible: !filtro.text; anchors.verticalCenter: parent.verticalCenter; text: "buscar: volumen, captura, ventana…"; font: filtro.font; color: Theme.mute }
                }
            }

            Flickable {
                id: flick
                x: 34
                y: 108
                width: parent.width - 68
                height: parent.height - 108 - 30
                contentHeight: cuerpo.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Row {
                    id: cuerpo
                    spacing: 20
                    Repeater {
                        model: root.columnas
                        Column {
                            id: columna
                            required property var modelData
                            width: (flick.width - 40) / 3
                            spacing: 20
                            Repeater {
                                model: columna.modelData
                                Tarjeta { width: columna.width }
                            }
                        }
                    }
                }
            }
        }
    }

    // una sección: título y sus filas (teclas como teclitas, a la derecha qué hacen)
    component Tarjeta: Rectangle {
        id: tj
        required property var modelData
        height: col.height + 44
        radius: Theme.corner(28)
        color: Theme.tile("panels")
        Column {
            id: col
            x: 22
            y: 22
            width: parent.width - 44
            spacing: 12
            Lb { text: tj.modelData.titulo; px: 11 }
            Repeater {
                model: tj.modelData.filas
                Item {
                    id: fila
                    required property var modelData
                    width: col.width
                    height: Math.max(teclas.height, que.implicitHeight)
                    Flow {
                        id: teclas
                        width: parent.width * 0.5
                        spacing: 5
                        Text { visible: !!fila.modelData.texto; width: parent.width; wrapMode: Text.WordWrap; text: fila.modelData.texto; font { family: Theme.ui; pixelSize: 14 } color: Theme.grey }
                        Repeater {
                            model: fila.modelData.teclas
                            Row {
                                id: combo
                                required property var modelData
                                required property int index
                                spacing: 4
                                Text { visible: combo.index > 0; anchors.verticalCenter: parent.verticalCenter; text: "·"; color: Theme.mute; font.pixelSize: 14 }
                                Repeater {
                                    model: combo.modelData.split(" + ")
                                    Rectangle {
                                        id: tecla
                                        required property var modelData
                                        width: k.implicitWidth + 16
                                        height: 26
                                        radius: Theme.corner(8)
                                        color: Theme.fade(Theme.fg, 0.07)
                                        border { width: 1; color: Theme.fade(Theme.fg, 0.14) }
                                        Text { id: k; anchors.centerIn: parent; text: tecla.modelData; font { family: Theme.mono; pixelSize: 13 } color: Theme.fg }
                                    }
                                }
                            }
                        }
                    }
                    Text {
                        id: que
                        x: parent.width * 0.5 + 12
                        width: parent.width * 0.5 - 12
                        anchors.verticalCenter: parent.verticalCenter
                        wrapMode: Text.WordWrap
                        text: fila.modelData.que
                        font { family: Theme.ui; pixelSize: 14 }
                        color: Theme.grey
                    }
                }
            }
        }
    }
}
