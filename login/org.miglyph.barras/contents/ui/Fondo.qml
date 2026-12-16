import QtQuick
import Qt.labs.folderlistmodel

// mi-glyph · fondo del login. Lee /usr/local/share/mi-glyph-login: fondo.jpg y un archivo vacío "acento-RRGGBB" con el
// color (Glyph los pone ahí solo cuando cambias de fondo). Si no están, usa la imagen que trae el paquete
Item {
    id: fondo
    readonly property string dir: "file:///usr/local/share/mi-glyph-login"
    FolderListModel { id: carpeta; folder: fondo.dir; nameFilters: ["acento-*"]; showDirs: false; showHidden: false }
    readonly property string nombreAcento: carpeta.count > 0 ? String(carpeta.get(0, "fileName")) : ""
    readonly property color acento: /^acento-[0-9A-Fa-f]{6}$/.test(nombreAcento) ? "#" + nombreAcento.slice(7) : "#00AAF3"

    Rectangle { anchors.fill: parent; color: "black" }
    Image {
        id: propia
        anchors.fill: parent
        source: fondo.dir + "/fondo.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
    Image {
        anchors.fill: parent
        visible: propia.status !== Image.Ready
        source: visible ? "../images/fondo.jpg" : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    // un poco de sombra abajo para que las barras resalten
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.35
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) }
        }
    }
    Barras {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.17
        color: fondo.acento
    }
}
