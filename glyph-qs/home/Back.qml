import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components

// подложка дома, отдельным окном на слое background: сетка точек, полутоновый шар, обои. Сам дом (часы, бенто) — слоем
// выше, прозрачный: он перерисовывается часто (двоеточие, кольца, крутящаяся обложка), а обои — полноэкранный шейдер,
// и в одном окне считались бы на каждый его кадр. Здесь кадр — только на волну, смену вида и дыхание шара.
// Картинка закрыла всё — сетку и шар не рисуем, шар не дышит: окно стоит
PanelWindow {
    id: root

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "glyph-back"

    readonly property bool home: (Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.length ?? 0) === 0 // пуст свой экран
    // mi-glyph · fondo de video: se reproduce encima del cuadro fijo, en pausa si lo tapan ventanas (las flotantes no tapan)
    readonly property string fondo: Theme.scr(root.screen?.name, "wall")
    readonly property bool video: /\.(mp4|webm|mkv|mov)$/i.test(fondo)
    readonly property bool tapado: Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.some(t => !(t.lastIpcObject?.floating ?? false)) ?? false
    property real phase: 0
    Timer { running: root.home && orb.visible; interval: 100; repeat: true; onTriggered: root.phase += 0.1 }

    Stage {
        id: stage
        Image {
            visible: Theme.state.grid && !wall.opaque
            anchors.fill: parent
            fillMode: Image.Tile
            source: "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="16" cy="16" r="1.5" fill="#${Theme.hex(Theme.s2)}"/></svg>`)
        }
        Orb { id: orb; visible: Theme.state.orb && !wall.opaque; x: stage.width - 720; y: stage.height - 580; phase: root.phase }
        Wall { id: wall; anchors.fill: parent; path: Theme.wallSrc(Theme.scr(root.screen?.name, "wall")); animate: !Sys.wallOpen; visible: !(vid.item && vid.item.opacity >= 1) } // mi-glyph: debajo del video, oculto cuando ya se ve
        // mi-glyph · fondo de video (VideoFondo.qml; solo se carga si el fondo es un video)
        Loader { id: vid; anchors.fill: parent; source: root.video ? "VideoFondo.qml" : "" }
        Binding { target: vid.item; property: "archivo"; value: root.fondo; when: !!vid.item }
        Binding { target: vid.item; property: "corre"; value: !root.tapado && !Sys.wallOpen; when: !!vid.item }
    }
}
