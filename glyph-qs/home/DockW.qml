import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components

// mi-glyph · el dock como WIDGET del inicio (Super + Alt + D: izquierda → arriba → widget). En este modo no hay barra:
// en el escritorio vacío aparece esta cápsula de vidrio con tus apps, los escritorios en uso y la batería; con ventanas
// abiertas no se ve nada, como los demás widgets. Los escritorios se siguen abriendo con Super + número
Rectangle {
    id: dw
    property var pared: null // GlassWall del inicio
    property real desplX: 0  // stage.x / Theme.s (sin barra el inicio se corre a la izquierda)
    property real sw: 1920
    property real sh: 1080

    readonly property var apps: [
        { ids: ["zen"], cls: ["zen"], nombre: "Zen", icon: "zen-browser", nueva: "/opt/zen-browser-bin/zen-bin --new-window" },
        { ids: ["kitty"], cls: ["kitty"], nombre: "Terminal", icon: "kitty", nueva: "kitty" },
        { ids: ["com.microsoft.VSCode", "code"], cls: ["code", "com.microsoft.vscode", "code-url-handler"], nombre: "VS Code", icon: "vscode", nueva: "code --new-window" },
        { ids: ["org.kde.dolphin"], cls: ["org.kde.dolphin", "dolphin"], nombre: "Archivos", icon: "system-file-manager", nueva: "dolphin --new-window" }
    ]
    readonly property int activo: Hyprland.focusedWorkspace?.id ?? 0
    readonly property var escritorios: {
        const ids = Hyprland.workspaces.values.filter(w => w.id > 0 && (w.toplevels.values.length > 0 || w.id === dw.activo)).map(w => w.id);
        if (dw.activo > 0 && !ids.includes(dw.activo)) ids.push(dw.activo);
        return ids.sort((a, b) => a - b);
    }
    readonly property var bat: UPower.displayDevice
    readonly property real pct: bat?.percentage ?? 0
    readonly property bool cargando: bat?.state === UPowerDeviceState.Charging
    property string pista: ""
    property real pistaX: 0

    function abrir(app, nueva) {
        if (app.win && !nueva) { app.win.activate(); return; }
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/turbo-arranque", "--iniciar"]);
        if (!nueva && app.entry) app.entry.execute();
        else Quickshell.execDetached(["sh", "-c", app.modelData.nueva]);
    }
    function ir(n) { Hyprland.dispatch('hl.dsp.focus({ workspace = "' + n + '" })'); }

    width: fila.implicitWidth + 60
    height: 78
    radius: height / 2
    color: dw.pared && dw.pared.ready ? "transparent" : Theme.surf("widgets", false)
    border { width: dw.pared && dw.pared.ready ? 0 : 1; color: Theme.rim("widgets") }
    Glass { wall: dw.pared; part: "widgets"; rad: dw.radius; rx: dw.x + dw.desplX; ry: dw.y; sw: dw.sw; sh: dw.sh }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 24
        // tus apps, a color; puntito de color = abierta
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Repeater {
                model: dw.apps
                Item {
                    id: app
                    required property var modelData
                    readonly property var entry: modelData.ids.map(i => DesktopEntries.byId(i)).find(e => e) ?? null
                    readonly property var win: ToplevelManager.toplevels.values.find(t => modelData.cls.includes(String(t.appId ?? "").toLowerCase())) ?? null
                    width: 40
                    height: 40
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 34
                        scale: hov.hovered ? 1.14 : 1
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        source: Quickshell.iconPath(app.entry?.icon ?? app.modelData.icon, "application-x-executable")
                    }
                    Rectangle {
                        visible: !!app.win
                        width: 4
                        height: 4
                        radius: 2
                        color: Theme.accent
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 2 }
                    }
                    HoverHandler {
                        id: hov
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            if (hovered) { dw.pista = app.modelData.nombre; dw.pistaX = app.mapToItem(dw, app.width / 2, 0).x; }
                            else if (dw.pista === app.modelData.nombre) dw.pista = "";
                        }
                    }
                    TapHandler { acceptedButtons: Qt.LeftButton; onTapped: dw.abrir(app, false) }
                    TapHandler { acceptedButtons: Qt.RightButton; onTapped: dw.abrir(app, true) }
                }
            }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 28; color: Theme.fade(Theme.fg, 0.12) }
        // escritorios en uso: el actual se estira
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Repeater {
                model: dw.escritorios
                Rectangle {
                    required property var modelData
                    readonly property bool on: dw.activo === modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: on ? 28 : 8
                    height: 8
                    radius: 4
                    color: on ? Theme.fg : Theme.grey
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: dw.ir(parent.modelData) }
                }
            }
        }
        Rectangle { visible: bateria.visible; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 28; color: Theme.fade(Theme.fg, 0.12) }
        // batería: del color del fondo mientras carga, roja si baja del 15 %
        Row {
            id: bateria
            visible: dw.bat?.isLaptopBattery ?? false
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 14
                Rectangle {
                    width: 25
                    height: 14
                    radius: 4
                    color: "transparent"
                    border { width: 1.3; color: dw.cargando ? Theme.accent : Theme.fade(Theme.fg, 0.55) }
                    Rectangle {
                        x: 2.5
                        y: 2.5
                        height: parent.height - 5
                        width: Math.max(2, (parent.width - 5) * dw.pct)
                        radius: 2
                        color: dw.cargando ? Theme.accent : dw.pct < 0.15 ? Theme.red : Theme.fg
                    }
                }
                Rectangle { x: 26; y: 4.5; width: 2; height: 5; radius: 1; color: dw.cargando ? Theme.accent : Theme.fade(Theme.fg, 0.55) }
            }
            Lb { anchors.verticalCenter: parent.verticalCenter; text: Math.round(dw.pct * 100); px: 14; color: Theme.fg }
        }
    }
    // nombre de la app debajo, al pasar el mouse
    Lb {
        y: dw.height + 12
        x: dw.pistaX - width / 2
        text: dw.pista
        px: 12
        color: Theme.fg
        opacity: dw.pista ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
}
