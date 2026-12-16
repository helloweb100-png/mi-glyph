import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets // mi-glyph: íconos del dock
import qs
import qs.components
import qs.services
import qs.settings

// бар: пилюля у левого края или сверху — Theme.state.barAt. Первым знак (кольцо из 16 точек) — лаунчер, центр краснеет,
// пока запись или микрофон. Воркспейсы точками, заголовок окна, часы Doto по центру, трей последним — клик открывает быстрые настройки.
// Сбоку всё столбиком, сверху — строкой. Что в трее и в каком порядке, есть ли заголовок — Theme.state (настройки, раздел BAR)
PanelWindow {
    id: root

    signal markClicked
    signal trayClicked
    signal powerClicked
    signal clockClicked

    readonly property bool vert: Theme.state.barAt !== "top" // всё, кроме top (и неизвестное), — слева
    // mi-glyph: en la pantalla grande (más de 800 px de alto) números y hora un poco más grandes
    readonly property real zoom: (root.screen?.height ?? 720) > 800 ? 1.2 : 1
    anchors { left: true; right: !vert; top: true; bottom: vert }
    implicitWidth: Math.ceil((vert ? 66 : 78) * Theme.s)  // сбоку · mi-glyph: 78 → 66 (dock más angosto)
    implicitHeight: Math.ceil(62 * Theme.s) // сверху · mi-glyph: 78 → 62 (dock de arriba más delgado: 12 + 50)
    color: "transparent"
    WlrLayershell.namespace: "glyph-bar"

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 0
    // шесть точек, больше — если занят или открыт дальний
    readonly property int count: Math.min(10, Math.max(6, active, ...Hyprland.workspaces.values.filter(w => w.toplevels.values.length).map(w => w.id)))
    readonly property var top: ToplevelManager.activeToplevel
    readonly property var bat: UPower.displayDevice
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null

    // mi-glyph: solo los escritorios en uso (con ventanas) y el actual; se abren con Super + número
    readonly property var shown: {
        const ids = Hyprland.workspaces.values.filter(w => w.id > 0 && (w.toplevels.values.length > 0 || w.id === root.active)).map(w => w.id);
        if (root.active > 0 && !ids.includes(root.active)) ids.push(root.active);
        return ids.sort((a, b) => a - b);
    }
    // mi-glyph: apps fijas del dock, en este orden. Clic: si ya está abierta la trae, si no la abre (con turbo).
    // Clic derecho: ventana nueva siempre
    readonly property var apps: [
        { ids: ["zen"], cls: ["zen"], nombre: "Zen", icon: "zen-browser", nueva: "/opt/zen-browser-bin/zen-bin --new-window" },
        { ids: ["kitty"], cls: ["kitty"], nombre: "Terminal", icon: "kitty", nueva: "kitty" },
        { ids: ["com.microsoft.VSCode", "code"], cls: ["code", "com.microsoft.vscode", "code-url-handler"], nombre: "VS Code", icon: "vscode", nueva: "code --new-window" },
        { ids: ["org.kde.dolphin"], cls: ["org.kde.dolphin", "dolphin"], nombre: "Archivos", icon: "system-file-manager", nueva: "dolphin --new-window" }
    ]
    function abrir(app, nueva) {
        if (app.win && !nueva) { app.win.activate(); return; }
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/turbo-arranque", "--iniciar"]);
        if (!nueva && app.entry) app.entry.execute();
        else Quickshell.execDetached(["sh", "-c", app.modelData.nueva]);
    }

    // mi-glyph: nombre de la app al pasar el mouse (cartelito al lado del dock)
    property var tipApp: null
    property real tipY: 0
    property real tipX: 0 // mi-glyph: arriba, el cartelito sale debajo del ícono
    property string tipText: ""
    function pista(app, on) {
        if (on) { root.tipY = app.mapToItem(pill, 0, app.height / 2).y; root.tipX = app.mapToItem(pill, app.width / 2, 0).x; root.tipText = app.modelData.nombre; root.tipApp = app; }
        else if (root.tipApp === app) root.tipApp = null;
    }

    // hyprland 0.56 с lua: dispatch принимает lua-выражение
    function go(ws) { Hyprland.dispatch(`hl.dsp.focus({ workspace = "${ws}" })`); }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property real screenW: (root.screen?.width ?? 1920) / Theme.s
    readonly property real screenH: (root.screen?.height ?? 1080) / Theme.s
    GlassWall {
        id: barGlass
        active: Theme.isGlass("bar") && root.visible
        screenName: root.screen?.name ?? ""
        screenW: root.screenW
        screenH: root.screenH
    }

    Stage {
        Rectangle {
            id: pill
            // mi-glyph · dock premium: de lado 64 → 50 de ancho, cápsula completa, borde de un pelo y brillo suave arriba
            x: 12 // от краёв экрана · mi-glyph: arriba también 12 (antes 14)
            y: 12
            width: root.vert ? 50 : parent.width - 24
            height: root.vert ? parent.height - 24 : 50 // mi-glyph: arriba 64 → 50, igual de delgado que de lado
            radius: Theme.corner(25)
            color: barGlass.ready ? "transparent" : Theme.surf("bar", false)
            border { width: barGlass.ready ? 0 : 1; color: barGlass.ready ? Theme.rim("bar") : Theme.fade(Theme.fg, 0.08) } // mi-glyph: borde de un pelo también arriba
            Rectangle {
                visible: !barGlass.ready // mi-glyph: brillo suave también arriba
                anchors { fill: parent; margins: 1 }
                radius: parent.radius - 1
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.fade(Theme.fg, 0.045) }
                    GradientStop { position: 0.22; color: Theme.fade(Theme.fg, 0) }
                }
            }
            Glass { wall: barGlass; part: "bar"; rad: pill.radius; rx: pill.x; ry: pill.y; sw: root.screenW; sh: root.screenH }

            Notch { onNotch: d => root.go(d > 0 ? "-1" : "+1") }

            // знак: кольцо из точек, центр — красный, пока что-то пишет
            Item {
                id: mark
                x: root.vert ? (parent.width - width) / 2 : 14
                y: root.vert ? 16 : (parent.height - height) / 2
                width: root.vert ? 26 : 28
                height: width
                Ring { anchors.fill: parent; n: 14; dot: root.vert ? 2.4 : 2.6 }
                Rectangle {
                    anchors.centerIn: parent
                    width: 7
                    height: width
                    radius: width / 2
                    color: !Sys.live ? Theme.fg : Qt.colorEqual(Theme.accent, Theme.fg) ? Theme.red : Theme.accent // monochrome: акцент = fg
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.markClicked() }
            }

            // воркспейсы: текущий вытягивается в белую пилюлю, занятые серые, пустые — линия
            Pile {
                id: ws
                x: root.vert ? (parent.width - width) / 2 : mark.x + mark.width + 20
                y: root.vert ? mark.y + mark.height + 18 : (parent.height - height) / 2
                spacing: root.vert ? 7 : 8

                Repeater {
                    model: root.shown // mi-glyph: antes root.count (siempre 6 o más)

                    Rectangle {
                        required property var modelData
                        readonly property int n: modelData
                        readonly property bool occ: (Hyprland.workspaces.values.find(w => w.id === n)?.toplevels.values.length ?? 0) > 0
                        readonly property bool on: root.active === n
                        property real len: on ? (root.vert ? 22 : 28) : (root.vert ? 6 : 8)
                        width: root.vert ? 6 : len
                        height: root.vert ? len : 8
                        radius: root.vert ? 3 : 4
                        color: on ? Theme.fg : occ ? Theme.grey : Theme.s3
                        Behavior on len { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                        Behavior on color { ColorAnimation { duration: Theme.t } }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.go(parent.n) }
                    }
                }
            }

            // mi-glyph: rendimiento arriba, bajo los escritorios, como sección propia
            Rectangle { id: div0; visible: root.vert && perfTop.active; width: 16; height: 1; x: (parent.width - width) / 2; y: ws.y + ws.height + 18; color: Theme.fade(Theme.fg, 0.10) }
            Loader {
                id: perfTop
                active: root.vert && Theme.state.bar.includes("perf")
                visible: active
                x: (parent.width - width) / 2
                y: div0.y + 19
                sourceComponent: perfC
            }
            // mi-glyph: separadores de un pelo entre grupos (escritorios · apps · hora)
            Rectangle { id: div1; width: root.vert ? 16 : 1; height: root.vert ? 1 : 18; x: root.vert ? (parent.width - width) / 2 : dock.x - 16; y: root.vert ? dock.y - 17 : (parent.height - height) / 2; color: Theme.fade(Theme.fg, 0.10) }
            Rectangle { id: div2; width: root.vert ? 16 : 1; height: root.vert ? 1 : 18; x: root.vert ? (parent.width - width) / 2 : dock.x + dock.width + 16; y: root.vert ? dock.y + dock.height + 16 : (parent.height - height) / 2; color: Theme.fade(Theme.fg, 0.10) }
            // mi-glyph: dock con tus 3 apps (Zen, terminal, VS Code). Rayita a la izquierda = abierta (de color = la activa)
            Pile {
                id: dock
                x: root.vert ? (parent.width - width) / 2 : ws.x + ws.width + 32 // mi-glyph: arriba, con línea fina antes y después
                y: (parent.height - height) / 2 // mi-glyph: de lado, en la mitad exacta del dock, como sección propia
                spacing: root.vert ? 10 : 14
                Repeater {
                    model: root.apps
                    Item {
                        id: app
                        required property var modelData
                        readonly property var entry: modelData.ids.map(i => DesktopEntries.byId(i)).find(e => e) ?? null
                        readonly property var win: ToplevelManager.toplevels.values.find(t => modelData.cls.includes(String(t.appId ?? "").toLowerCase())) ?? null
                        readonly property bool foco: !!root.top && modelData.cls.includes(String(root.top.appId ?? "").toLowerCase())
                        readonly property bool vivo: foco || hov.hovered
                        width: root.vert ? 34 : 32
                        height: width
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.corner(11)
                            color: Theme.fade(Theme.fg, hov.hovered ? 0.09 : app.foco ? 0.05 : 0)
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
                        // íconos en gris tranquilo; a color al pasar el mouse o si es la ventana activa
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 22
                            scale: hov.hovered ? 1.12 : 1
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            source: Quickshell.iconPath(app.entry?.icon ?? app.modelData.icon, "application-x-executable")
                            opacity: app.vivo ? 1 : 0.72
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                saturation: app.vivo ? 0 : -1
                                Behavior on saturation { NumberAnimation { duration: 220 } }
                            }
                        }
                        Rectangle {
                            visible: !!app.win
                            // mi-glyph: de lado, rayita a la izquierda; arriba, rayita debajo del ícono
                            width: root.vert ? 2.5 : (app.foco ? 14 : 6)
                            height: root.vert ? (app.foco ? 14 : 6) : 2.5
                            radius: 1.25
                            color: app.foco ? Theme.accent : Theme.grey
                            x: root.vert ? -6 : (parent.width - width) / 2
                            y: root.vert ? (parent.height - height) / 2 : parent.height + 2
                            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        }
                        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor; onHoveredChanged: root.pista(app, hovered) }
                        TapHandler { acceptedButtons: Qt.LeftButton; onTapped: root.abrir(app, false) }
                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.abrir(app, true) }
                    }
                }
            }

            // заголовок окна: от воркспейсов до часов, сбоку — повёрнутый
            // mi-glyph: de lado va entre el reloj y la bandeja (el reloj subió bajo el dock)
            Item {
                id: title
                x: root.vert ? (parent.width - width) / 2 : dock.x + dock.width + 24
                y: root.vert ? clk.y + clk.height + 24 : (parent.height - height) / 2
                width: root.vert ? 20 : Math.max(0, clk.x - 24 - x)
                height: root.vert ? Math.max(0, tray.y - 24 - y) : 20
                clip: true
                visible: Theme.state.barTitle
                Lb {
                    x: (parent.width - width) / 2
                    y: (parent.height - height) / 2
                    width: root.vert ? parent.height : parent.width
                    rotation: root.vert ? 90 : 0
                    elide: Text.ElideRight
                    visible: (Hyprland.focusedWorkspace?.toplevels.values.length ?? 0) > 0
                    text: root.top ? `${root.top.appId.split(".").pop()} · ${root.top.title}` : ""
                    px: 11
                }
            }

            // часы: сбоку столбиком 14 над 32 и день, сверху строкой. Клик — календарь и фокус-таймер (cal/Cal)
            Pile {
                id: clk
                readonly property string period: clock.date.getHours() < 12 ? "AM" : "PM"
                visible: !root.vert || !Theme.state.bar.includes("clock") // mi-glyph: de lado la hora va abajo (parte "clock")
                // mi-glyph: de lado, bajo el dock (antes centrado); arriba sigue centrado
                anchors.centerIn: root.vert ? undefined : parent
                x: root.vert ? (parent.width - width) / 2 : 0
                y: root.vert ? div2.y + 17 : 0
                TapHandler { onTapped: root.clockClicked() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                Item {
                    visible: false // mi-glyph: sin la pastilla AM/PM (más limpio); antes: root.vert && !Theme.state.clock24
                    width: 34
                    height: 24
                    Rectangle {
                        width: parent.width
                        height: 16
                        radius: Theme.corner(height / 2)
                        color: Theme.tile("bar")
                        Lb { anchors.centerIn: parent; text: clk.period; color: Theme.fg; px: 10 }
                    }
                }
                Num {
                    text: root.vert ? Theme.hh(clock.date).padStart(2, "0") : Theme.hh(clock.date)
                    font.pixelSize: root.vert ? 24 : Math.round(24 * root.zoom) // mi-glyph: arriba 30 → 24 (cabe en el dock delgado)
                }
                Num { visible: !root.vert; text: ":"; font.pixelSize: Math.round(24 * root.zoom) }
                Num { text: Qt.formatTime(clock.date, "mm"); font.pixelSize: root.vert ? 24 : Math.round(24 * root.zoom) }
                Lb {
                    visible: !root.vert && !Theme.state.clock24
                    leftPadding: 8
                    text: clk.period
                    color: Theme.fg
                    px: 10
                }
                Lb {
                    topPadding: root.vert ? 6 : 0
                    leftPadding: root.vert ? 0 : 12
                    text: Qt.locale("en_US").toString(clock.date, "ddd d")
                    px: root.vert ? 9 : 10
                }
            }

            // mi-glyph · arriba, el gatito corre a la izquierda de la hora (al otro lado está el día), más grande
            Loader {
                active: !root.vert && Theme.state.bar.includes("cat")
                visible: active
                anchors { right: clk.left; rightMargin: 18; verticalCenter: clk.verticalCenter }
                sourceComponent: Item {
                    implicitWidth: 54
                    implicitHeight: 32
                    AnimatedImage {
                        anchors.centerIn: parent
                        width: 50
                        height: 29
                        source: "runcat.gif"
                        mipmap: true
                        speed: 1 + 4 * SysStats.cpu
                        layer.enabled: Theme.light
                        layer.effect: MultiEffect { brightness: -1 }
                    }
                    TapHandler { onTapped: root.trayClicked() }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
            // трей — Theme.state.bar по порядку (настройки, раздел BAR). Раскладка, сеть, bluetooth, звук (колесо — громкость),
            // уведомления, батарея, бегущий кот: клик открывает быстрые настройки. Режим питания и питание — свои клики
            Pile {
                id: tray
                x: root.vert ? (parent.width - width) / 2 : parent.width - width - 16
                y: root.vert ? parent.height - height - 18 : (parent.height - height) / 2
                // mi-glyph: de lado, la separación se reparte sola: todo lo que quepa entre el reloj y abajo (10 a 30)
                readonly property var lleno: {
                    let h = 0, n = 0;
                    for (let i = 0; i < trayRep.count; i++) {
                        const it = trayRep.itemAt(i);
                        if (it && it.visible) { h += it.height; n++; }
                    }
                    return [h, n];
                }
                spacing: root.vert ? Math.max(12, Math.min(30, (pill.height - 18 - (div2.y + 17) - lleno[0]) / Math.max(1, lleno[1] - 1))) : 20

                Repeater {
                    id: trayRep
                    model: Theme.state.bar
                    Loader {
                        id: part
                        required property string modelData
                        readonly property bool quick: modelData !== "mode" && modelData !== "power" && modelData !== "clock"
                        sourceComponent: root.parts[modelData] ?? null
                        visible: !!sourceComponent && (modelData !== "battery" || root.bat.isLaptopBattery) && (modelData !== "clock" || root.vert) && (modelData !== "perf" || !root.vert) && (modelData !== "cat" || root.vert) // mi-glyph: arriba el gato va junto a la hora
                        TapHandler { enabled: part.quick; onTapped: root.trayClicked() }
                        HoverHandler { enabled: part.quick; cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }
    readonly property var parts: ({ layout: layoutC, perf: perfC, wifi: wifiC, bluetooth: btC, sound: soundC, notes: notesC, battery: batC, mode: modeC, power: powerC, cat: catC, clock: clockC })
    Component { id: layoutC; Lb { text: Sys.layout; px: 10 } }
    // mi-glyph: la hora abajo, entre la batería y el apagado. Clic: calendario
    Component {
        id: clockC
        Column {
            TapHandler { onTapped: root.clockClicked() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: Theme.hh(clock.date).padStart(2, "0"); font.pixelSize: Math.round(26 * root.zoom) }
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm"); font.pixelSize: Math.round(26 * root.zoom) }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 5; text: Qt.locale("en_US").toString(clock.date, "ddd d"); px: Math.round(9 * root.zoom) }
        }
    }
    // mi-glyph: rendimiento, como el monitor de tu sesión Noctalia: cpu, ram y temperatura del cpu. Compacto (número y
    // nombre) para que quepa sobre el wifi también en la pantalla de la laptop. Número del color de acento (sigue al fondo),
    // rojo arriba del 85 %. Se lee cada 2 s
    Component {
        id: perfC
        Pile {
            spacing: root.vert ? 10 : 16
            Medidor { label: "cpu"; fila: !root.vert; zoom: root.zoom; f: SysStats.cpu; value: Math.round(SysStats.cpu * 100) + "%" }
            Medidor { label: "ram"; fila: !root.vert; zoom: root.zoom; f: SysStats.mem; value: Math.round(SysStats.mem * 100) + "%" }
            Medidor { label: "temp"; fila: !root.vert; zoom: root.zoom; f: SysStats.cpuTemp / 100; value: Math.round(SysStats.cpuTemp) + "°" }
        }
    }
    Binding { target: SysStats; property: "bar"; value: Theme.state.bar.includes("perf") }
    component Medidor: Grid {
        id: med
        property string label
        property real f
        property string value
        property real zoom: 1
        property bool fila: false // mi-glyph · arriba: el nombre a la izquierda del aro, en una sola fila (cabe en el dock delgado)
        columns: fila ? 2 : 1
        rowSpacing: 3
        columnSpacing: 7
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Lb { visible: med.fila; text: med.label; px: 8 }
        // mi-glyph: el porcentaje dentro de un círculo de puntos (se llena según el valor)
        Item {
            id: aro
            width: Math.round((med.fila ? 36 : 38) * (1 + (med.zoom - 1) * 0.6)) // mi-glyph: 38 en la laptop, 43 en la pantalla grande
            height: width
            // mi-glyph · arco fino y continuo que se llena suave (antes anillo de puntos)
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.fade(Theme.fg, 0.10); strokeWidth: 2.4; fillColor: "transparent"
                    PathAngleArc { centerX: aro.width / 2; centerY: aro.width / 2; radiusX: aro.width / 2 - 1.4; radiusY: aro.width / 2 - 1.4; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: med.f > 0.85 ? Theme.red : Theme.accent; strokeWidth: 2.4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: aro.width / 2; centerY: aro.width / 2; radiusX: aro.width / 2 - 1.4; radiusY: aro.width / 2 - 1.4; startAngle: -90
                        sweepAngle: 360 * Math.max(0.02, Math.min(1, med.f))
                        Behavior on sweepAngle { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }
                }
            }
            Lb { anchors.centerIn: parent; text: med.value; px: Math.round(13 * med.zoom); color: Theme.fg } // mi-glyph: números 9 → 13 (16 en la grande)
        }
        Lb { visible: !med.fila; text: med.label; px: 8 }
    }
    Component {
        id: catC
        Item { // mi-glyph: gato más grande (44×26 → 54×32) con aire arriba y abajo
        implicitWidth: 40 // mi-glyph: cabe dentro del dock (antes se salía)
        implicitHeight: 28
        AnimatedImage {
            anchors.centerIn: parent
            width: 36
            height: 21
            source: "runcat.gif"
            mipmap: true
            speed: 1 + 4 * SysStats.cpu
            layer.enabled: Theme.light
            layer.effect: MultiEffect { brightness: -1 }
        }
        }
    }
    Binding { target: SysStats; property: "cat"; value: Theme.state.bar.includes("cat") }
    // сеть: две дуги и точка, концы круглые, как у батареи; выключен — косая черта
    Component {
        id: wifiC
        Shape {
            id: wf
            width: 20
            height: 18
            preferredRendererType: Shape.CurveRenderer
            readonly property color ink: root.wifi?.connected ? Theme.fg : Theme.grey
            ShapePath {
                strokeColor: wf.ink; strokeWidth: 2.2; capStyle: ShapePath.RoundCap; fillColor: "transparent"
                PathAngleArc { centerX: 10; centerY: 15; radiusX: 5.5; radiusY: 5.5; startAngle: 220; sweepAngle: 100 }
                PathAngleArc { centerX: 10; centerY: 15; radiusX: 10.5; radiusY: 10.5; startAngle: 220; sweepAngle: 100 }
            }
            ShapePath {
                strokeColor: Networking.wifiEnabled ? "transparent" : wf.ink; strokeWidth: 2.2; capStyle: ShapePath.RoundCap
                startX: 3; startY: 2
                PathLine { x: 17; y: 17 }
            }
            ShapePath {
                strokeWidth: -1; fillColor: wf.ink
                PathAngleArc { centerX: 10; centerY: 15; radiusX: 1.9; radiusY: 1.9; startAngle: 0; sweepAngle: 360 }
            }
        }
    }
    Component {
        id: btC
        Icon {
            text: Bluetooth.defaultAdapter?.enabled ? "\u{F00AF}" : "\u{F00B2}"
            color: Bluetooth.devices.values.some(d => d.connected) ? Theme.fg : Theme.grey
        }
    }
    Component {
        id: soundC
        Icon {
            text: Sys.muted ? "\u{F075F}" : "\u{F057E}"
            Notch { onNotch: d => Sys.setVol(Sys.vol + d * 0.05) }
        }
    }
    Component {
        id: notesC
        Icon {
            text: Theme.state.dnd ? "\u{F009B}" : "\u{F009A}"
            color: Notes.list.length ? Theme.fg : Theme.grey
        }
    }
    // слева батарея стоит, заряд растёт снизу; сверху — лежит, растёт слева. На зарядке — молния первой, заливка дышит, пока заряжается
    Component {
        id: batC
        Pile {
            id: batc
            HoverHandler { onHoveredChanged: { root.batHot = hovered; root.peek(batc); } Component.onDestruction: root.batHot = false }
            spacing: 5
            readonly property bool ac: !UPower.onBattery
            readonly property bool charging: root.bat.state === UPowerDeviceState.Charging
            // дыхание шагом 20 кадров/с, как шар в home/Back: анимация гнала бы бар на каждом vsync (120 Гц) все часы
            // зарядки. Косинус с периодом 2,2 с — те же два InOutSine по 1,1 с
            property real phase: 0
            readonly property real pulse: charging ? 0.675 + 0.325 * Math.cos(phase * Math.PI / 1.1) : 1
            Timer { running: batc.charging; interval: 50; repeat: true; onTriggered: batc.phase = (batc.phase + 0.05) % 2.2; onRunningChanged: batc.phase = 0 }
            Icon { visible: false /* mi-glyph: sin rayo; enchufada = batería de color */; text: "\u{F140B}"; font.pixelSize: 13 } // mi-glyph: batería (14 → 13)
            Rectangle {
                // mi-glyph · batería chica y fina: 14×24, borde suave
                width: root.vert ? 14 : 38
                height: root.vert ? 24 : 22
                radius: root.vert ? 5 : 7
                color: "transparent"
                border { width: 1.5; color: batc.ac ? Theme.fade(Theme.accent, 0.75) : Theme.fade(Theme.fg, 0.35) }
                Rectangle {
                    x: 3
                    y: parent.height - 3 - height
                    width: root.vert ? parent.width - 6 : (parent.width - 6) * root.bat.percentage
                    height: root.vert ? (parent.height - 6) * root.bat.percentage : parent.height - 6
                    radius: root.vert ? 2.5 : 4
                    color: root.batLow ? Theme.red : batc.ac ? Theme.accent : Theme.fg // mi-glyph: cargando = color de acento y respira
                    opacity: batc.pulse
                }
            }
            // ширина — под «100»: сверху трей прижат вправо, 99 → 100 сдвигал бы всё левее
            Lb { width: full.implicitWidth; horizontalAlignment: Text.AlignHCenter; text: Math.round(root.bat.percentage * 100); px: Math.round(11 * root.zoom); color: Theme.fg }
            Lb { id: full; visible: false; text: "100"; px: Math.round(11 * root.zoom) }
        }
    }
    // режим питания засечками (Rules.modes): ultra — одна, performance — все; клик — следующий,
    // наведение (и на батарею) — карточка с выбором
    Component {
        id: modeC
        Item {
            id: ticks
            width: 40
            height: 22
            Row {
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: Rules.modeCount
                    Rectangle {
                        required property int index
                        anchors.bottom: parent.bottom
                        width: 3
                        height: 5 + index * 3
                        radius: 1.5
                        color: index <= Rules.mode ? Theme.fg : Theme.s3
                    }
                }
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: { root.tickHot = hovered; root.peek(ticks); } Component.onDestruction: root.tickHot = false }
            TapHandler { onTapped: Rules.setMode((Rules.mode + 1) % Rules.modeCount) }
        }
    }
    Component {
        id: powerC
        Icon {
            text: "\u{F0425}"
            color: pwr.hovered ? Theme.fg : Theme.grey
            HoverHandler { id: pwr; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.powerClicked() }
        }
    }

    // mi-glyph: cartelito con el nombre de la app
    PopupWindow {
        id: tip
        property real t: root.tipApp ? 1 : 0 // mi-glyph: también con el dock arriba
        Behavior on t { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        visible: t > 0
        anchor.item: pill
        anchor.rect: root.vert ? Qt.rect(pill.width + 12, root.tipY, 1, 1) : Qt.rect(root.tipX, pill.height + 10, 1, 1)
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: root.vert ? Edges.Right : Edges.Bottom
        implicitWidth: Math.ceil((tipLb.implicitWidth + 34) * Theme.s)
        implicitHeight: Math.ceil(34 * Theme.s)
        color: "transparent"
        Stage {
            Rectangle {
                width: tipLb.implicitWidth + 34
                height: 34
                radius: Theme.corner(17)
                color: Theme.s1
                border { width: 1; color: Theme.fade(Theme.fg, 0.10) }
                opacity: tip.t
                transform: Translate { x: root.vert ? -8 * (1 - tip.t) : 0; y: root.vert ? 0 : -6 * (1 - tip.t) }
                Lb { id: tipLb; anchors.centerIn: parent; text: root.tipText; px: 11; color: Theme.fg }
            }
        }
    }

    // ---- батарея и режим питания: навёл на батарею или засечки — карточка сбоку от бара (со стороны экрана), как поповер caelestia.
    // Заряд Doto, статус, шкала; ниже режимы кругами с засечками — клик выбирает, под курсором — что он делает.
    // Ушёл и с бара, и с карточки — гаснет ----
    property bool batHot: false
    property bool tickHot: false
    readonly property bool powHot: batHot || tickHot || popHov.hovered
    readonly property bool batLow: UPower.onBattery && root.bat.percentage < 0.15
    // карточка встаёт по тому, на что навели (батарея или засечки): сбоку — низом к его низу, сверху — правым краем к его правому;
    // пока видна — не прыгает
    property point popAt
    function peek(it) { if (!pop.visible) popAt = it.mapToItem(pill, it.width, it.height); }
    property bool powOpen: false
    property int powPeek: -1
    onPowHotChanged: powHot ? powOpenT.restart() : powCloseT.restart()
    Timer { id: powOpenT; interval: 180; onTriggered: if (root.powHot) root.powOpen = true }
    Timer { id: powCloseT; interval: 300; onTriggered: if (!root.powHot) root.powOpen = false }
    function hm(sec) { const m = Math.round(sec / 60); return m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} m` : `${m} m`; }
    readonly property string batState: root.bat.state === UPowerDeviceState.Charging
        ? "charging" + (root.bat.timeToFull ? ` · full in ${hm(root.bat.timeToFull)}` : "")
        : !UPower.onBattery ? "on ac · full"
        : "on battery" + (root.bat.timeToEmpty ? ` · ${hm(root.bat.timeToEmpty)} left` : "")

    PopupWindow {
        id: pop
        property real t: root.powOpen ? 1 : 0
        Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        // от внутреннего края пилюли бара с зазором 14; сбоку растёт вверх от popAt, сверху — вниз и влево
        anchor.item: pill
        anchor.rect: root.vert ? Qt.rect(pill.width + 14, root.popAt.y, 1, 1) : Qt.rect(root.popAt.x, pill.height + 14, 1, 1)
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: root.vert ? Edges.Top | Edges.Right : Edges.Bottom | Edges.Left
        implicitWidth: Math.ceil(440 * Theme.s)
        implicitHeight: Math.ceil(card.height * Theme.s)
        color: "transparent"

        GlassWall {
            id: popGlass
            active: Theme.isGlass("bar") && pop.visible
            screenName: root.screen?.name ?? ""
            screenW: root.screenW
            screenH: root.screenH
        }

        Stage {
            Rectangle {
                id: card
                width: 440
                height: body.height + 52
                radius: Theme.corner(36)
                color: popGlass.ready ? "transparent" : Theme.surf("bar", false)
                border { width: popGlass.ready ? 0 : 1; color: Theme.rim("bar") }
                Glass {
                    wall: popGlass
                    part: "bar"
                    rad: card.radius
                    rx: root.vert ? 76 : Math.max(14, root.popAt.x + 14 - card.width)
                    ry: root.vert ? Math.max(14, root.popAt.y + 14 - card.height) : 92
                    sw: root.screenW
                    sh: root.screenH
                }
                opacity: pop.t
                transform: Translate { x: root.vert ? -16 * (1 - pop.t) : 0; y: root.vert ? 0 : -16 * (1 - pop.t) }
                HoverHandler { id: popHov }

                Column {
                    id: body
                    x: 26
                    y: 26
                    width: parent.width - 52
                    spacing: 18

                    Row {
                        spacing: 14
                        Num { text: Math.round(root.bat.percentage * 100); font.pixelSize: 72 }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6
                            Lb { text: "% battery"; color: Theme.fg }
                            Lb { text: root.batState }
                        }
                    }
                    Seg { width: parent.width; height: 6; n: 24; f: root.bat.percentage; on: root.batLow ? Theme.red : Theme.fg }

                    Lb { topPadding: 6; text: "power mode" }
                    Row {
                        spacing: (body.width - Rules.modeCount * 80) / Math.max(1, Rules.modeCount - 1)
                        Repeater {
                            model: Rules.modeCount
                            Column {
                                id: mo
                                required property int index
                                readonly property bool on: Rules.mode === index
                                spacing: 10
                                Rectangle {
                                    width: 80
                                    height: 80
                                    radius: 40
                                    color: mo.on ? Theme.fg : moHov.hovered ? Theme.s3 : Theme.tile("bar")
                                    Behavior on color { ColorAnimation { duration: Theme.t } }
                                    // засечки: сколько горит — такая сила
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Repeater {
                                            model: 4
                                            Rectangle {
                                                required property int index
                                                anchors.bottom: parent.bottom
                                                width: 5
                                                height: 8 + index * 6
                                                radius: 2.5
                                                color: index <= mo.index ? (mo.on ? Theme.ink : Theme.fg) : (mo.on ? Theme.mute : Theme.s3)
                                            }
                                        }
                                    }
                                    HoverHandler {
                                        id: moHov
                                        cursorShape: Qt.PointingHandCursor
                                        onHoveredChanged: if (hovered) root.powPeek = mo.index; else if (root.powPeek === mo.index) root.powPeek = -1
                                    }
                                    TapHandler { onTapped: Rules.setMode(mo.index) }
                                }
                                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: mo.index === 3 ? "max" : Rules.modes[mo.index].name; color: mo.on ? Theme.fg : Theme.grey }
                            }
                        }
                    }
                    Lb {
                        readonly property int i: root.powPeek >= 0 ? root.powPeek : Rules.mode
                        width: parent.width
                        elide: Text.ElideRight
                        text: `${Rules.modes[i].what} · ${i === 0 ? Rules.rates[0] : Rules.refreshHz} hz`
                    }
                }
            }
        }
    }
}
