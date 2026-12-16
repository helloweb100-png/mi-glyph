//@ pragma IconTheme Rice
// тема значков своя, а не из qtengine: не загрузился он — Qt ищет только в hicolor, и у kcalc и т.п. пустые круги (#11)
import QtQuick
import Quickshell
import Quickshell.Io // mi-glyph: IpcHandler
import Quickshell.Hyprland
import qs.services // mi-glyph: Media y Espectro para la barra de música
import "bar"
import "buds"
import "cal"
import "charms"
import "clip"
import "deck"
import "glyph"
import "home"
import "launcher"
import "musica" // mi-glyph: barra de música
import "atajos" // mi-glyph: hoja de atajos (Super + F1)
import "note"
import "power"
import "prefs"
import "quick"
import "settings"
import "shot"
import "vpn"
import "wall"

// glyph: rice в духе nothing os. Дом на обоях, бар, лаунчер, быстрые настройки,
// Glyph-полосы по краям вместо OSD, остров уведомлений, меню питания, настройки, deck (дашборд снизу), буфер обмена, чары (эмодзи и символы), скриншоты, vpn, обои. Блокировка — отдельный процесс (lock.qml).
// Переключается с demonshot через `rice switch` / приложение Rice — бинды hypr общие (shell:*), каждый шелл берёт свои
ShellRoot {
    id: shell

    // mi-glyph: barra de música encendida (Super + B); cava corre solo si está encendida y algo suena
    property bool musica: true
    Binding { target: Espectro; property: "active"; value: shell.musica && Media.playing }

    Launcher { id: launcher }
    Atajos { id: atajos } // mi-glyph
    Quick {
        id: quick
        onPowerRequested: power.open()
        onSettingsRequested: prefs.open()
        onPortalRequested: vpn.requestSignIn()
    }
    Power { id: power }
    Prefs { id: prefs; onWallRequested: walls.open() }
    Glyph {}
    Buds {}
    Cal { id: cal }
    Clip { id: clip }
    Note { id: note }
    Charms { id: charms }
    Deck { id: deck }
    Shot { id: shot }
    Vpn { id: vpn; wifiNetwork: quick.net }
    Walls { id: walls }

    Variants {
        model: Quickshell.screens
        Scope {
            id: s
            required property var modelData
            Back { screen: s.modelData }
            // бар и дом можно снять с экрана (настройки → display), обои остаются. Здесь, а не в окне: visible от своего
            // screen — петля (окно пересоздаётся, screen меняется)
            Home { screen: s.modelData; visible: Theme.scr(s.modelData.name, "home") && (!Theme.state.vacio || Theme.state.dockWidget) } // mi-glyph: limpio = sin inicio (si el dock es widget, queda solo él)
            Hot { screen: s.modelData; onTriggered: quick.peek() }
            Musica { screen: s.modelData; on: shell.musica } // mi-glyph: también en el escritorio limpio
            Bar {
                screen: s.modelData
                visible: Theme.scr(s.modelData.name, "bar")
                onMarkClicked: launcher.toggle()
                onTrayClicked: quick.toggle()
                onPowerClicked: power.visible ? power.close() : power.open()
                onClockClicked: cal.toggle()
            }
        }
    }

    // hypr как у demonshot: его Rules (settings/Rules.qml, тот же ~/.config/demonshot/rules.json) ставит монитор, ввод,
    // движение, ночник и hypridle; сверху Theme.apply — свои цвета рамок, скругление и kitty. Его же зовём при смене темы
    Component.onCompleted: {
        termGlass = Theme.isGlass("term");
        hypr();
        if (Theme.state.paint) Theme.apps(); // rice start ставит ссылки на term/ — цвет надо вернуть
        Rules.night();
        Rules.idle();
    }
    // то, что живёт в конфиге hypr. Он перечитывает его сам: сохранили любой файл hypr (ссылки живые — и git pull, и смена
    // ветки), hyprctl reload — и возвращает умолчания variables.lua: рамки demonshot, монитор, ввод, анимации. Накладываем
    // своё заново. hyprctl eval configreloaded не шлёт — петли нет. Ночник и hypridle — свои процессы, reload их не трогает
    function hypr() {
        Rules.monitor();
        Rules.input();
        Rules.motion();
        Theme.apply();
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "configreloaded") shell.hypr(); }
    }
    // подключили экран — его масштаб и герцы из prefs → display (Rules.store.outs)
    Connections {
        target: Quickshell
        function onScreensChanged() { Rules.monitor(true); }
    }
    Connections {
        target: Theme
        function onGreysChanged() { paint.restart(); }
    }
    // сменились тема или цвет (style, новые обои) — окна, kitty, gtk и qt. Через 300 мс: тона новых обоев приходят не сразу,
    // а gtk не стоит дёргать дважды
    Timer { id: paint; interval: 300; onTriggered: { Theme.apply(); Theme.apps(); } }
    // тона обоев (Theme.pick) — здесь, не в Theme: его грузит и лок, ему хватает готовых из glyph.json. Пусто — копия обоев не
    // загрузилась (серые дают 16 цветов): старые тона остаются. Новые обои — с первого тона
    // mi-glyph · paleta del fondo a prueba de fallos. Antes había un solo cuantizador para siempre y a veces se quedaba con
    // los colores del fondo anterior (sobre todo al elegir con Super + Shift + W). Ahora se crea uno nuevo para cada fondo, y
    // 2 s después de cada cambio (del fondo o de la paleta guardada) se revisa que la paleta sea la de este fondo; si no, se
    // corrige. Si la copia del fondo aún no se pudo leer, se reintenta hasta 3 veces
    property int cuantVez: 0
    readonly property string cuantFuente: Theme.url(Theme.wallSrc(Theme.wall))
    function ponerTonos(cols) {
        if (!cols || !cols.length) return false;
        const t = Theme.pick(cols);
        if (t.join() === Theme.state.tones.join()) return true;
        Theme.state.tones = t;
        Theme.state.paintAt = 0;
        return true;
    }
    function cuant() { return cuantos.instances.length ? cuantos.instances[0] : null; }
    Variants {
        id: cuantos
        model: shell.cuantFuente ? [shell.cuantFuente + " " + shell.cuantVez] : []
        ColorQuantizer {
            required property var modelData
            source: String(modelData).slice(0, String(modelData).lastIndexOf(" "))
            depth: 4
            rescaleSize: 64
            onColorsChanged: shell.ponerTonos(colors)
        }
    }
    Timer {
        id: revisarTonos
        property int intentos: 0
        interval: 2000
        onTriggered: {
            const q = shell.cuant();
            if (q && q.colors.length) { intentos = 0; shell.ponerTonos(q.colors); }
            else if (intentos < 3) { intentos++; shell.cuantVez++; restart(); }
        }
    }
    onCuantFuenteChanged: { revisarTonos.intentos = 0; revisarTonos.restart(); }
    Connections {
        target: Theme.state
        function onTonesChanged() { revisarTonos.restart(); }
    }
    // mi-glyph · login: al cambiar el fondo o la paleta, copia el fondo y el color de acento para la pantalla de login
    // (~/mi-glyph/login/sincronizar). Espera 4 s para que la paleta nueva ya esté lista; también una vez al arrancar
    Timer {
        id: alLogin
        interval: 4000
        running: true
        onTriggered: if (Theme.wall) Quickshell.execDetached([Quickshell.env("HOME") + "/mi-glyph/login/sincronizar", Theme.wall, Theme.hex(Theme.accent)])
    }
    Connections {
        target: Theme
        function onWallChanged() { alLogin.restart(); }
        function onAccentChanged() { alLogin.restart(); }
    }
    // mi-glyph · para revisar la paleta desde la terminal: qs ipc call miglyph estado
    IpcHandler {
        target: "miglyph"
        function estado(): string { const q = shell.cuant(); return JSON.stringify({ wall: Theme.wall, src: q ? String(q.source) : "", colores: q ? q.colors.length : 0, elegidos: q ? Theme.pick(q.colors) : [], tonos: Theme.state.tones, cuantizadores: cuantos.instances.length }); }
    }
    property bool termGlass: false
    Connections {
        target: Theme.state
        function onRoundingChanged() { Theme.apply(); }
        function onGlassChanged() {
            const on = Theme.isGlass("term");
            if (on === shell.termGlass) return;
            shell.termGlass = on;
            Theme.apply();
        }
        function onGlassAlphaChanged() { if (Theme.isGlass("term")) Theme.apply(); }
        function onNotifyCapsLockChanged() { if (Theme.state.notifyCapsLock) Sys.refreshKeyboard(); }
        function onNotifyNumLockChanged() { if (Theme.state.notifyNumLock) Sys.refreshKeyboard(); }
    }
    // режим ultra включает/снимает blur и тени поверх настроек — окна перекрасить (герцы и движение ставит сам Rules.setMode).
    // Игровой — то же и ещё анимации
    Connections {
        target: Rules.store
        function onUltraChanged() { Theme.apply(); }
        function onGameChanged() { Rules.motion(); Theme.apply(); }
    }

    // тап Super — лаунчер на отпускании; любой Super+<key> по пути шлёт interrupt, и лаунчер не открывается
    property bool interrupted: false
    Shortcut {
        name: "launcher"
        description: "launcher (tap Super)"
        onReleased: {
            if (!shell.interrupted) launcher.toggle();
            shell.interrupted = false;
        }
    }
    Shortcut { name: "launcherArm"; description: "Super pressed — reset interrupt"; onPressed: shell.interrupted = false }
    Shortcut { name: "launcherInterrupt"; description: "Super+<key> — don't open the launcher"; onPressed: shell.interrupted = true }
    // Super+Space (алтарь у demonshot) — deck, дашборд снизу: лаунчер и так на тапе Super
    Shortcut { name: "altar"; description: "deck: bottom dashboard"; onPressed: deck.toggle() }
    Shortcut { name: "quick"; description: "quick settings"; onPressed: quick.toggle() }
    Shortcut { name: "ward"; description: "quick settings"; onPressed: quick.toggle() } // Super+N у demonshot — те же тумблеры
    Shortcut { name: "settings"; description: "settings"; onPressed: prefs.toggle() }
    Shortcut { name: "keyboardLocks"; description: "refresh Caps Lock and Num Lock"; onReleased: if (Theme.state.notifyCapsLock || Theme.state.notifyNumLock) Sys.refreshKeyboard() }
    Shortcut { name: "power"; description: "power menu"; onPressed: power.visible ? power.close() : power.open() }
    Shortcut { name: "shot"; description: "screenshot"; onPressed: shot.open() }
    Shortcut { name: "pact"; description: "vpn: clash verge"; onPressed: vpn.toggle() }
    Shortcut { name: "clip"; description: "clipboard"; onPressed: clip.toggle() }
    Shortcut { name: "note"; description: "quick note"; onPressed: note.toggle() }
    Shortcut { name: "charms"; description: "emoji, kaomoji, symbols"; onPressed: charms.toggle() }
    Shortcut { name: "wall"; description: "wallpapers"; onPressed: walls.toggle() }
    Shortcut { name: "musica"; description: "mi-glyph: barra de música"; onPressed: { shell.musica = !shell.musica; Quickshell.execDetached(["notify-send", "-a", "Glyph", "-t", "3000", "Barras de música", shell.musica ? "Encendidas" : "Apagadas · Super + Alt + B las vuelve a encender"]); } } // mi-glyph: avisa, para que no se apaguen sin darte cuenta
    Shortcut { name: "atajos"; description: "mi-glyph: hoja de atajos"; onPressed: atajos.toggle() }
    Shortcut { name: "lanzador"; description: "mi-glyph: abre o cierra el lanzador (para otra tecla)"; onPressed: launcher.toggle() }
    Shortcut { name: "vacio"; description: "mi-glyph: escritorio limpio (solo el fondo, el dock y las barras de música)"; onPressed: Theme.state.vacio = !Theme.state.vacio }
    Shortcut { name: "dock"; description: "mi-glyph: dock izquierda → arriba → widget → izquierda"; onPressed: {
        const s = Theme.state;
        if (s.dockWidget) { s.dockWidget = false; s.barAt = "left"; }
        else if (s.barAt === "top") s.dockWidget = true;
        else s.barAt = "top";
    } }
    Shortcut { name: "game"; description: "game mode"; onPressed: Rules.store.game = !Rules.store.game }

    component Shortcut: GlobalShortcut { appid: "shell" }
}
