import QtQuick
import org.kde.plasma.plasmoid

// mi-glyph · fondo del login (Plasma Login): tu fondo de Glyph con las barras de música animadas.
// Todo lo visual está en Fondo.qml y Barras.qml (se pueden probar solos con qml6).
WallpaperItem {
    id: root
    Fondo { anchors.fill: parent }
}
