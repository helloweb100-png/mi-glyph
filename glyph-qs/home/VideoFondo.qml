import QtQuick
import QtMultimedia
import qs

// mi-glyph · fondo de VIDEO (lo carga home/Back.qml solo si el fondo es .mp4 .webm .mkv .mov). En bucle y sin sonido.
// Se reproduce solo cuando se ve: con ventanas encima o con el selector abierto queda en pausa y no gasta.
// Usa la copia liviana al tamaño de la pantalla (~/mi-glyph/fondos/copia-video); si aún no existe, el video original
Item {
    id: v
    property string archivo
    property bool corre: true
    property bool original: false
    property bool listo: false // ya hay imagen del video: se muestra encima del cuadro fijo
    readonly property string ligero: Theme.wallCache + "/" + archivo.slice(archivo.lastIndexOf("/") + 1) + ".ligero.mp4"
    opacity: listo ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    onArchivoChanged: { listo = false; original = false; }

    MediaPlayer {
        id: mp
        source: v.archivo ? Theme.url(v.original ? v.archivo : v.ligero) : ""
        loops: MediaPlayer.Infinite
        videoOutput: salida
        onSourceChanged: if (v.corre && source != "") play()
        onErrorOccurred: if (!v.original) v.original = true // sin copia liviana: el original
        onPlayingChanged: if (mp.playing) aparecer.restart()
    }
    Timer { id: aparecer; interval: 150; onTriggered: v.listo = true }
    VideoOutput { id: salida; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
    // el mismo brillo que los fondos de foto (wallBright): hacia el color de fondo del tema
    Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 1 - Theme.state.wallBright / 100 }
    onCorreChanged: corre ? mp.play() : mp.pause()
}
