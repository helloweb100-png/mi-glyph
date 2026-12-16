import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs
import qs.components
import qs.settings
import qs.services
import Quickshell.Io

// быстрые настройки: Super+A или клик по трею. Панель 470 у правого края, прижата к низу, выезжает справа: часы, пилюли Wi-Fi/Bluetooth,
// круглые плитки, слайдеры (залитое — белая пилюля, пустое — точки), мини-плеер, уведомления. Окна за ней гаснут на 35%
PanelWindow {
    id: root

    signal powerRequested
    signal settingsRequested
    signal portalRequested

    property bool open: false
    // peeked — открыта наведением на правый край (Hot): клавиатуру не забирает, курсор ушёл с панели — закрывается сама
    property bool peeked: false
    function toggle() { peeked = false; open = !open; }
    function close() { open = false; }
    // клик внутри — панель приколота: дальше закрывается как обычно (esc, мимо), наведение её больше не решает
    function pin() { peeked = false; }
    function peek() {
        if (open) return;
        peeked = true;
        open = true;
    }
    // открытый список: "wifi" | "bt" — под пилюлями (Picker), "rec" — под плитками (Rec), "" — ничего
    property string pick: ""
    onOpenChanged: if (open) Sys.earRun([]); else pick = ""
    // курсор 500мс вне панели и полосы Hot — закрываем. seen: Hyprland не отдаёт курсор свежей поверхности, пока мышь не сдвинется —
    // до первого движения неизвестно, где он, и панель ждёт (иначе у неподвижного курсора открывалась и тут же закрывалась)
    Timer { interval: 500; running: root.open && root.peeked && seen.hovered && !keep.hovered && !edge.hovered; onTriggered: root.close() }

    property real t: open ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && !peeked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "glyph-quick"

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var net: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // mi-glyph · panel a todo lo alto: de arriba (bajo el dock si está arriba) hasta abajo, sin taparlo
    readonly property real arriba: 14 + (Theme.state.barAt === "top" && Theme.scr(root.screen?.name, "bar") ? 62 : 0) // mi-glyph: bajo el dock delgado
    Binding { target: SysStats; property: "quick"; value: root.open }
    // mi-glyph · panel cyberpunk: casi negro (el fondo de tu paleta a la mitad), líneas de un pelo
    readonly property color fondo: Qt.rgba(Theme.bg.r * 0.5, Theme.bg.g * 0.5, Theme.bg.b * 0.5, 1)
    readonly property color linea: Theme.fade(Theme.fg, 0.08)
    readonly property color celda: Theme.fade(Theme.fg, 0.025)
    // mi-glyph · procesos que más RAM gastan (sumados por nombre: las pestañas de Zen cuentan juntas). Solo con el panel abierto, cada 2 s
    property var procesos: []
    function gb(b) { return b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : Math.round(b / 1048576) + " MB"; }
    Process {
        id: psProc
        command: ["ps", "-eo", "comm=,rss="]
        stdout: StdioCollector {
            onStreamFinished: {
                const suma = {};
                for (const l of text.split("\n")) {
                    const m = l.trim().match(/^(.*\S)\s+(\d+)$/);
                    if (m) suma[m[1]] = (suma[m[1]] ?? 0) + parseInt(m[2]) * 1024;
                }
                root.procesos = Object.keys(suma).map(n => ({ n, ram: suma[n] })).sort((a, b) => b.ram - a.ram).slice(0, 6);
            }
        }
    }
    Timer { interval: 2000; running: root.open; repeat: true; triggeredOnStart: true; onTriggered: psProc.running = true }
    function bytes(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s"; }
    function tiempo(s) { const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return h ? h + " h " + m + " min" : m + " min"; }
    readonly property var disco: SysStats.disks.find(d => d.mount === "/") ?? SysStats.disks[0] ?? null

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        opacity: (Theme.isGlass("quick") ? 0.25 : 0.35) * root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    GlassWall {
        id: quickGlass
        active: Theme.isGlass("quick") && root.visible
        screenName: root.screen?.name ?? ""
        screenW: stage.width
        screenH: stage.height
    }

    Stage {
        id: stage
        HoverHandler { id: seen }
        // зона наведения: панель и полоса до края экрана — курсор у самого края не считается «ушёл», иначе она закрылась бы
        // и тут же открылась. Панель внутри зоны, а не соседом: HoverHandler кнопки (клетки режимов, строки Picker) гасит
        // наведение соседа под собой, а предка — нет
        Item {
            anchors { right: parent.right; bottom: parent.bottom }
            width: panel.width + panel.anchors.rightMargin
            height: panel.height + 14
            HoverHandler { id: keep }
            Rectangle {
                id: panel
                anchors { right: parent.right; rightMargin: 14 - 24 * (1 - root.t); bottom: parent.bottom; bottomMargin: 14 }
                // mi-glyph · panel cyberpunk: ancho, en dos columnas, cuadrado, casi negro y con líneas de un pelo
                width: 740
                height: stage.height - root.arriba - 14 // a todo lo alto, bajo el dock si está arriba
                opacity: root.t
                radius: 0
                color: quickGlass.ready ? "transparent" : root.fondo
                border { width: 1; color: root.linea }
                Glass {
                    wall: quickGlass
                    part: "quick"
                    rad: 0
                    rx: stage.width - panel.width - panel.anchors.rightMargin
                    ry: stage.height - panel.height - 14
                    sw: stage.width
                    sh: stage.height
                }
                focus: true
                Keys.onEscapePressed: root.close()
                MouseArea { anchors.fill: parent } // клик по панели не закрывает
                // rejilla de puntos muy suave
                Image {
                    anchors { fill: parent; margins: 1 }
                    fillMode: Image.Tile
                    source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18"><circle cx="9" cy="9" r="0.9" fill="#' + Theme.hex(Theme.fg) + '" fill-opacity="0.07"/></svg>')
                }

                // cabecera: hora, fecha y estado; a la derecha ajustes y apagado
                Column {
                    id: cabeza
                    x: 26
                    y: 24
                    width: parent.width - 52
                    spacing: 16
                    Item {
                        width: parent.width
                        height: 48
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 18
                            Num { anchors.verticalCenter: parent.verticalCenter; text: Theme.hh(clock.date) + ":" + Qt.formatTime(clock.date, "mm"); font.pixelSize: 44 }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5
                                Lb { text: Qt.locale("es_ES").toString(clock.date, "dddd d 'de' MMMM"); px: 11; color: Theme.fg }
                                Lb { text: "sys://" + (Quickshell.env("USER") || "glyph") + " · encendido " + root.tiempo(SysStats.uptime) + (root.disco ? " · disco " + Math.round(root.disco.used * 100) + "%" : ""); px: 9 }
                            }
                        }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 8
                            Boton { icon: "\u{F0493}"; onClicked: { root.close(); root.settingsRequested(); } } // настройки
                            Boton { icon: "\u{F0425}"; onClicked: { root.close(); root.powerRequested(); } }
                        }
                    }
                    Rectangle { width: parent.width; height: 1; color: root.linea }
                }
                // línea entre las dos columnas
                Rectangle { x: col.x + col.width + 17; y: col.y; width: 1; height: Math.max(0, panel.height - col.y - 24); color: root.linea }

                // ── columna izquierda: red, controles, niveles y energía
                Column {
                    id: col
                    x: 26
                    y: cabeza.y + cabeza.height + 20
                    width: (panel.width - 52 - 34) / 2
                    spacing: 12

                    Sec { num: "01"; text: "red" }
                    Column {
                        id: nets
                        width: parent.width
                        Row {
                            id: pills
                            width: parent.width
                            spacing: 10
                            Pill {
                                on: Networking.wifiEnabled
                                icon: on ? "\u{F05A9}" : "\u{F05AA}"
                                name: "Wi-Fi"
                                sub: !on ? "apagado" : (Networking.connectivity === NetworkConnectivity.Portal ? "iniciar sesión · " : "") + (root.net?.name ?? "sin red")
                                picked: root.pick === "wifi"
                                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                                onMenu: root.pick = picked ? "" : "wifi"
                            }
                            Pill {
                                on: root.bt?.enabled ?? false
                                icon: on ? "\u{F00AF}" : "\u{F00B2}"
                                name: "Bluetooth"
                                sub: !on ? "apagado" : root.btDev?.name ?? "encendido"
                                picked: root.pick === "bt"
                                onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled
                                onMenu: root.pick = picked ? "" : "bt"
                            }
                        }
                        // lista de redes / aparatos (clic derecho o la flechita): se abre hacia abajo
                        Item {
                            width: parent.width
                            height: picker.open ? picker.height + 12 : 0
                            Behavior on height { enabled: Rules.moving; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                            visible: height > 0
                            clip: true
                            Picker {
                                id: picker
                                y: 12
                                width: parent.width
                                kind: root.pick
                                onTouched: root.pin()
                                onPortalRequested: root.portalRequested()
                                max: panel.height - 24 - col.y - 12 - pills.height
                                    - col.children.filter(c => c.visible && c !== nets && c !== calIzq).reduce((s, c) => s + c.height + col.spacing, 0)
                            }
                        }
                    }

                    // наушники Nothing / CMF (Sys.ear): имя и заряд, под ними шумодав
                    Column {
                        visible: !!Sys.ear
                        width: parent.width
                        spacing: 8
                        Item {
                            width: parent.width
                            height: 18
                            Lb { text: Sys.buds?.name ?? "" }
                            Lb { anchors.right: parent.right; text: Sys.earBat.map(k => k + " " + Sys.ear[k]).join(" · "); color: Theme.fg }
                        }
                        Rectangle {
                            id: anc
                            visible: Sys.ear?.mode !== undefined && Sys.ancModes.length > 0
                            width: parent.width
                            height: 42
                            color: root.celda
                            border { width: 1; color: root.linea }
                            readonly property real cell: (width - 8) / Math.max(1, Sys.ancModes.length)
                            readonly property int at: Sys.ancModes.findIndex(m => m[0] === Sys.ear?.mode)
                            Rectangle {
                                visible: anc.at >= 0
                                x: 4 + anc.cell * anc.at
                                y: 4
                                width: anc.cell
                                height: parent.height - 8
                                color: Theme.fade(Theme.accent, 0.18)
                                Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                            }
                            Repeater {
                                model: Sys.ancModes
                                Item {
                                    id: am
                                    required property var modelData
                                    required property int index
                                    x: 4 + anc.cell * index
                                    width: anc.cell
                                    height: anc.height
                                    Lb { anchors.centerIn: parent; text: am.modelData[1]; px: 9; color: anc.at === am.index ? Theme.fg : Theme.grey }
                                    TapHandler { onTapped: { root.pin(); Sys.setAnc(am.modelData[0]); } }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                }
                            }
                        }
                    }

                    Sec { num: "02"; text: "controles" }
                    Grid {
                        width: parent.width
                        columns: 4
                        columnSpacing: 8
                        rowSpacing: 8
                        Tile { icon: "\u{F009B}"; name: "silencio"; on: Theme.state.dnd; onClicked: Theme.state.dnd = !Theme.state.dnd }
                        Tile { icon: "\u{F0594}"; name: "noche"; on: Sys.night; onClicked: Sys.toggleNight() }
                        Tile { icon: "\u{F001D}"; name: "avión"; on: Sys.air; onClicked: Sys.toggleAir() }
                        Tile { icon: "\u{F0176}"; name: "café"; on: Sys.caffeine; onClicked: Sys.caffeine = !Sys.caffeine }
                        Tile { icon: on ? "\u{F036C}" : "\u{F036D}"; name: "micro"; on: Sys.micOn; onClicked: Sys.toggleMic() }
                        Tile { icon: "\u{F044A}"; name: "grabar"; on: Sys.rec; picked: root.pick === "rec"; onClicked: { root.close(); Sys.toggleRec(); } onMenu: root.pick = picked ? "" : "rec" }
                        Tile { icon: "\u{F0483}"; name: "vpn"; on: Sys.vpn; onClicked: Sys.toggleVpn() }
                        Tile { icon: "\u{F050E}"; name: "oscuro"; on: !Theme.light; onClicked: Theme.setLight(!Theme.light) }
                    }
                    Rec { width: parent.width; visible: root.pick === "rec"; onTouched: root.pin(); onStart: { root.close(); Sys.toggleRec(); } }

                    Sec { num: "03"; text: "niveles" }
                    Slider { icon: "\u{F00E0}"; visible: Sys.hasBri; value: Sys.bri; onMoved: v => Sys.setBri(v) }
                    Slider { icon: Sys.muted ? "\u{F075F}" : "\u{F057E}"; value: Sys.muted ? 0 : Sys.vol; onMoved: v => Sys.setVol(v) }

                    // режим питания: четыре клетки, подсветка переезжает к выбранной; справа — игровой режим (Rules.store.game)
                    Sec { num: "04"; text: "energía"; extra: Rules.store.game ? "modo juego" : "" }
                    Row {
                        width: parent.width
                        spacing: 8
                        Rectangle {
                            id: modes
                            width: parent.width - game.width - 8
                            height: 46
                            color: root.celda
                            border { width: 1; color: root.linea }
                            readonly property real cell: (width - 8) / Rules.modeCount
                            Rectangle {
                                x: 4 + modes.cell * Rules.mode
                                y: 4
                                width: modes.cell
                                height: parent.height - 8
                                color: Theme.fade(Theme.accent, 0.18)
                                Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                            }
                            Repeater {
                                model: Rules.modeCount
                                Item {
                                    id: mc
                                    required property int index
                                    readonly property bool on: Rules.mode === index
                                    x: 4 + modes.cell * index
                                    width: modes.cell
                                    height: modes.height
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 7
                                        Row {
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2
                                            Repeater {
                                                model: 4
                                                Rectangle {
                                                    required property int index
                                                    anchors.bottom: parent.bottom
                                                    width: 3
                                                    height: 5 + index * 3
                                                    color: index <= mc.index ? (mc.on ? Theme.accent : Theme.grey) : Theme.fade(Theme.fg, 0.12)
                                                }
                                            }
                                        }
                                        Lb { anchors.verticalCenter: parent.verticalCenter; text: Rules.modes[mc.index].short; px: 9; color: mc.on ? Theme.fg : Theme.grey }
                                    }
                                    TapHandler { onTapped: { root.pin(); Rules.setMode(mc.index); } }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                }
                            }
                        }
                        Rectangle {
                            id: game
                            width: 46
                            height: 46
                            color: Rules.store.game ? Theme.fade(Theme.accent, 0.18) : root.celda
                            border { width: 1; color: root.linea }
                            Behavior on color { ColorAnimation { duration: Theme.t } }
                            Icon { anchors.centerIn: parent; text: "\u{F0297}"; font.pixelSize: 20; color: Rules.store.game ? Theme.accent : Theme.grey }
                            TapHandler { onTapped: { root.pin(); Rules.store.game = !Rules.store.game; } }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                    // el calendario del mes llena lo que queda de la columna; hoy, en un cuadro del color del fondo
                    Sec { num: "05"; text: "calendario"; extra: Qt.locale("es_ES").monthName(clock.date.getMonth()) + " " + clock.date.getFullYear() }
                    Item {
                        id: calIzq
                        width: parent.width
                        height: Math.max(0, panel.height - 24 - col.y - y)
                        visible: height > 150
                        Column {
                            id: mes
                            readonly property date hoy: clock.date
                            readonly property int dias: new Date(hoy.getFullYear(), hoy.getMonth() + 1, 0).getDate()
                            readonly property int corre: (new Date(hoy.getFullYear(), hoy.getMonth(), 1).getDay() + 6) % 7 // lunes primero
                            readonly property int semanas: Math.ceil((corre + dias) / 7)
                            readonly property real celda: Math.floor(parent.width / 7)
                            readonly property real alto: Math.max(28, Math.min(72, (calIzq.height - 34) / semanas))
                            y: 2
                            spacing: 8
                            Row {
                                Repeater {
                                    model: ["L", "M", "M", "J", "V", "S", "D"]
                                    Lb { required property string modelData; required property int index; width: mes.celda; horizontalAlignment: Text.AlignHCenter; text: modelData; px: 9; color: index >= 5 ? Theme.mute : Theme.grey }
                                }
                            }
                            Grid {
                                columns: 7
                                Repeater {
                                    model: mes.semanas * 7
                                    Item {
                                        id: dia
                                        required property int index
                                        readonly property int n: index - mes.corre + 1
                                        readonly property bool vale: n >= 1 && n <= mes.dias
                                        readonly property bool esHoy: n === mes.hoy.getDate()
                                        width: mes.celda
                                        height: mes.alto
                                        Rectangle { anchors.centerIn: parent; visible: dia.vale && dia.esHoy; width: Math.min(mes.celda, mes.alto) - 10; height: width; color: Theme.accent }
                                        Rectangle { anchors.centerIn: parent; visible: !dia.vale; width: 2; height: 2; color: Theme.s3 }
                                        Text {
                                            anchors.centerIn: parent
                                            visible: dia.vale
                                            text: dia.n
                                            font { family: Theme.mono; pixelSize: 13 }
                                            color: dia.esHoy ? Theme.ink : dia.index % 7 >= 5 ? Theme.grey : Theme.fg
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── columna derecha: sistema, música y avisos
                Column {
                    id: der
                    x: col.x + col.width + 34
                    y: col.y
                    width: col.width
                    spacing: 12

                    Sec { num: "06"; text: "sistema"; extra: "↓ " + root.bytes(SysStats.rx) + "  ↑ " + root.bytes(SysStats.tx) }
                    Grid {
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        Medidor { label: "cpu"; f: SysStats.cpu; valor: Math.round(SysStats.cpu * 100) + "%" }
                        Medidor { label: "ram"; f: SysStats.mem; valor: Math.round(SysStats.mem * 100) + "%" }
                        Medidor { label: "temp"; f: Math.min(1, SysStats.cpuTemp / 100); valor: Math.round(SysStats.cpuTemp) + "°" }
                        Medidor { label: "gpu"; f: SysStats.gpu; valor: Math.round(SysStats.gpu * 100) + "%" }
                    }

                    Sec { num: "07"; text: "procesos"; extra: "ram" }
                    Column {
                        width: parent.width
                        Repeater {
                            model: root.procesos
                            Item {
                                id: pr
                                required property var modelData
                                required property int index
                                width: parent.width
                                height: 26
                                Lb { id: prN; anchors.verticalCenter: parent.verticalCenter; text: "0" + (pr.index + 1); px: 9; color: Theme.accent }
                                Text { id: prT; anchors { left: prN.right; leftMargin: 10; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, parent.width * 0.55); elide: Text.ElideRight; text: pr.modelData.n; font { family: Theme.mono; pixelSize: 12 } color: Theme.fg }
                                Item {
                                    anchors { left: prT.right; leftMargin: 10; right: prV.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    height: 1
                                    clip: true
                                    Row { spacing: 4; Repeater { model: 80; Rectangle { width: 1.5; height: 1; color: Theme.fade(Theme.fg, 0.16) } } }
                                }
                                Lb { id: prV; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.gb(pr.modelData.ram); px: 10; color: Theme.fg }
                            }
                        }
                    }

                    Sec { visible: !!Media.player; num: "08"; text: "música" }
                    Rectangle {
                        visible: !!Media.player
                        width: parent.width
                        height: 76
                        color: root.celda
                        border { width: 1; color: root.linea }
                        Art { id: mart; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; step: 4; url: Media.player?.trackArtUrl ?? "" }
                        Column {
                            anchors { left: mart.right; leftMargin: 14; right: mctl.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 3
                            Text { textFormat: Text.PlainText; width: parent.width; maximumLineCount: 1; elide: Text.ElideRight; text: Media.title || "Nada sonando"; font { family: Theme.ui; pixelSize: 14; weight: Font.DemiBold } color: Theme.fg }
                            Text { textFormat: Text.PlainText; width: parent.width; maximumLineCount: 1; elide: Text.ElideRight; text: Media.artist; font { family: Theme.ui; pixelSize: 12 } color: Theme.grey }
                        }
                        Controls { id: mctl; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } size: 18; play: 40 }
                    }

                    Item {
                        width: parent.width
                        height: 16
                        Sec { width: parent.width - (clearAll.visible ? clearAll.width + 12 : 0); num: "09"; text: "avisos · " + Notes.list.length }
                        Lb {
                            id: clearAll
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            visible: Notes.list.length > 0
                            text: "borrar todo"
                            px: 9
                            color: Theme.fg
                            TapHandler { onTapped: { root.pin(); Notes.clear(); } }
                        }
                    }

                    // карточки уведомлений, свежие сверху; не влезли — листаются
                    ListView {
                        id: notes
                        width: parent.width
                        height: Math.max(0, Math.min(shown, panel.height - 24 - der.y - y))
                        visible: shown > 0
                        property real shown: contentHeight
                        Behavior on shown { enabled: Rules.moving; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                        clip: true
                        spacing: 8
                        model: Notes.list.slice().reverse()
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            required property var modelData
                            readonly property var n: modelData
                            width: notes.width
                            height: body.height + 28
                            color: root.celda
                            border { width: 1; color: n.urgency === NotificationUrgency.Critical ? Theme.red : root.linea }

                            Rectangle {
                                x: 14
                                y: 14
                                width: 34
                                height: 34
                                color: Theme.fade(Theme.fg, 0.06)
                                Icon { anchors.centerIn: parent; text: "\u{F009A}"; visible: !nicon.visible }
                                Image {
                                    id: nicon
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
                                    visible: status === Image.Ready
                                    source: n.appIcon ? Quickshell.iconPath(n.appIcon, true) : ""
                                    sourceSize: Qt.size(20, 20)
                                    layer.enabled: true
                                    layer.effect: Dm { step: 2 }
                                }
                            }
                            Column {
                                id: body
                                x: 60
                                y: 14
                                width: parent.width - x - 14
                                Lb { width: parent.width; elide: Text.ElideRight; text: (n.appName || "app") + " · " + Notes.ago(n, clock.date.getTime()); px: 9 }
                                Text { textFormat: Text.PlainText; width: parent.width; elide: Text.ElideRight; text: n.summary; font { family: Theme.ui; pixelSize: 14; weight: Font.DemiBold } color: Theme.fg }
                                Text {
                                    width: parent.width
                                    visible: !!n.body
                                    topPadding: 2
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: n.body
                                    font { family: Theme.ui; pixelSize: 13 }
                                    color: Theme.grey
                                }
                            }
                            // клик — действие по умолчанию (если есть) и убрать
                            TapHandler {
                                onTapped: {
                                    root.pin();
                                    const it = n;
                                    it.actions.find(a => a.identifier === "default")?.invoke();
                                    if (it.tracked) it.dismiss();
                                }
                            }
                        }
                    }
                    // sin avisos: un aviso tranquilo en el espacio que queda
                    Item {
                        visible: Notes.list.length === 0
                        width: parent.width
                        height: Math.max(0, panel.height - 24 - der.y - y)
                        Column {
                            anchors.centerIn: parent
                            spacing: 12
                            Ring { anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 44; f: 0; n: 16; dot: 2.6 }
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: "sin avisos · todo tranquilo"; px: 9 }
                        }
                    }
                }
            }
        }
    }
    // полоса Hot: панель ложится поверх неё, курсор на ней держит панель, как и сама панель
    Item {
        anchors { right: parent.right; bottom: parent.bottom }
        width: 2
        height: Math.round(parent.height * 0.8)
        HoverHandler { id: edge }
    }

    // mi-glyph · título de sección: número del color del fondo, nombre y una línea de puntos finos
    component Sec: Item {
        id: sec
        property string num: ""
        property string text
        property string extra: ""
        width: parent ? parent.width : 0
        height: 16
        Lb { id: secN; anchors.verticalCenter: parent.verticalCenter; text: sec.num; px: 10; color: Theme.accent }
        Lb { id: secT; anchors { left: secN.right; leftMargin: sec.num ? 8 : 0; verticalCenter: parent.verticalCenter } text: sec.text; px: 10; color: Theme.fg }
        Item {
            anchors { left: secT.right; leftMargin: 10; right: secX.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            height: 1
            clip: true
            Row { spacing: 4; Repeater { model: 90; Rectangle { width: 1.5; height: 1; color: Theme.fade(Theme.fg, 0.22) } } }
        }
        Lb { id: secX; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: sec.extra; px: 9 }
    }
    // botón cuadrado de la cabecera
    component Boton: Rectangle {
        id: bo
        property string icon
        signal clicked
        width: 40
        height: 40
        color: boh.hovered ? Theme.fade(Theme.fg, 0.08) : "transparent"
        border { width: 1; color: root.linea }
        Icon { anchors.centerIn: parent; text: bo.icon; font.pixelSize: 18 }
        HoverHandler { id: boh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { root.pin(); bo.clicked(); } }
    }
    // tarjeta de red: encendida = un poco más clara y el ícono del color del fondo. Clic derecho — la lista de redes
    component Pill: Rectangle {
        id: pill
        property bool on
        property bool picked
        signal menu
        property string icon
        property string name
        property string sub
        signal clicked
        width: (col.width - 10) / 2
        height: 62
        color: on ? Theme.fade(Theme.fg, 0.07) : root.celda
        border { width: 1; color: on ? Theme.fade(Theme.fg, 0.16) : root.linea }
        Behavior on color { ColorAnimation { duration: Theme.t } }
        Icon { id: pi; x: 14; anchors.verticalCenter: parent.verticalCenter; text: pill.icon; font.pixelSize: 20; color: pill.on ? Theme.accent : Theme.grey }
        Column {
            anchors { left: pi.right; leftMargin: 12; right: chev.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { text: pill.name; font { family: Theme.ui; pixelSize: 14; weight: Font.DemiBold } color: pill.on ? Theme.fg : Theme.grey }
            Text {
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: pill.sub
                font { family: Theme.mono; pixelSize: 9; letterSpacing: 0.9; capitalization: Font.AllUppercase }
                color: Theme.grey
            }
        }
        Icon {
            id: chev
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: "\u{F0140}"
            font.pixelSize: 16
            color: Theme.fg
            opacity: pill.picked ? 1 : 0.35
            rotation: pill.picked ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { root.pin(); pill.clicked(); } }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: { root.pin(); pill.menu(); } }
    }
    // celda cuadrada: encendida = tinte del color del fondo y el ícono a color. Clic derecho — menu (en grabar, sus ajustes)
    component Tile: Rectangle {
        id: tile
        property bool on
        property bool picked
        signal menu
        property string icon
        property string name
        signal clicked
        width: (col.width - 24) / 4
        height: 62
        color: on ? Theme.fade(Theme.accent, 0.16) : th.hovered ? Theme.fade(Theme.fg, 0.05) : root.celda
        border { width: 1; color: tile.picked ? Theme.fade(Theme.fg, 0.4) : on ? Theme.fade(Theme.fg, 0.12) : root.linea }
        Behavior on color { ColorAnimation { duration: Theme.t } }
        Icon { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 11 } text: tile.icon; font.pixelSize: 20; color: tile.on ? Theme.accent : Theme.grey }
        Lb { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } text: tile.name; px: 8; color: tile.on || tile.picked ? Theme.fg : Theme.grey }
        HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { root.pin(); tile.clicked(); } }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: { root.pin(); tile.menu(); } }
    }
    // nivel: ícono, barra de segmentos (llenos = claros) y el número. Arrastra, haz clic o usa la rueda
    component Slider: Item {
        id: sl
        property real value
        property string icon
        signal moved(real v)
        readonly property real shown: area.pressed ? area.v : value
        width: col.width
        height: 32
        Icon { id: sli; anchors.verticalCenter: parent.verticalCenter; text: sl.icon; font.pixelSize: 18; color: Theme.grey }
        Item {
            id: pista
            anchors { left: sli.right; leftMargin: 12; right: slv.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 18
            readonly property int n: Math.max(1, Math.floor((width + 3) / 7))
            Row {
                spacing: 3
                Repeater {
                    model: pista.n
                    Rectangle { required property int index; width: 4; height: pista.height; color: index < Math.round(sl.shown * pista.n) ? Theme.fg : Theme.fade(Theme.fg, 0.08) }
                }
            }
        }
        Lb { id: slv; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 34; horizontalAlignment: Text.AlignRight; text: Math.round(sl.shown * 100); px: 12; color: Theme.fg }
        MouseArea {
            id: area
            property real v
            property real wacc: 0
            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function set(x) { v = Math.max(0, Math.min(1, (x - pista.x) / pista.width)); sl.moved(v); }
            onPressed: e => set(e.x)
            onPositionChanged: e => set(e.x)
            onReleased: root.pin()
            onWheel: e => {
                wacc += (e.inverted ? -1 : 1) * (e.angleDelta.y || -e.angleDelta.x) / 120 * 0.05 * (e.phase === Qt.NoScrollPhase ? 1 : 0.25);
                if (Math.abs(wacc) < 0.02)
                    return;
                sl.moved(Math.max(0, Math.min(1, sl.shown + wacc)));
                wacc = 0;
            }
        }
    }
    // medidor del sistema: nombre, valor grande y barra de segmentos del color del fondo (rojo arriba del 85 %)
    component Medidor: Rectangle {
        id: md
        property string label
        property real f
        property string valor
        width: (der.width - 8) / 2
        height: 74
        color: root.celda
        border { width: 1; color: root.linea }
        Lb { x: 12; y: 12; text: md.label; px: 9 }
        Text { anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 6 } text: md.valor; font { family: Theme.mono; pixelSize: 22 } color: md.f > 0.85 ? Theme.red : Theme.fg }
        Row {
            id: seg
            x: 12
            anchors { bottom: parent.bottom; bottomMargin: 12 }
            readonly property int n: Math.max(1, Math.floor((md.width - 24 + 2) / 6))
            spacing: 2
            Repeater {
                model: seg.n
                Rectangle { required property int index; width: 4; height: 10; color: index < Math.round(Math.max(0, Math.min(1, md.f)) * seg.n) ? (md.f > 0.85 ? Theme.red : Theme.accent) : Theme.fade(Theme.fg, 0.08) }
            }
        }
    }
}
