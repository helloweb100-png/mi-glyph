-- user.lua: TUS atajos y ajustes. Glyph lo carga al final, después de toda su config.
-- Vive en ~/mi-glyph/hypr/user.lua (tu repo git). Solo lo usa la sesión «Hyprland (Glyph)»;
-- tu Hyprland normal (con Noctalia) no lo carga. Al guardar, Hyprland recarga solo.
-- Comentarios: lo que va después de "--" no se ejecuta.
local vars = require("variables")
local fn   = require("hyprland.functions")
local home = os.getenv("HOME")

vars.fileExplorer = "dolphin"

-- ── Teclado en español (latinoamericano, igual que tu otra sesión) ──────────────
hl.config({ input = { kb_layout = "latam", kb_variant = "", kb_options = "" } })

-- ── Animaciones más cortas: abrir y cerrar se siente más rápido ─────────────────
-- speed = décimas de segundo. Glyph traía 4 a 6 (0.4–0.6 s); aquí 2 a 3. Mismas curvas.
-- Para volver a las de Glyph: borra este bloque.
hl.animation({ leaf = "layersIn",   enabled = true, speed = 2.5, bezier = "emphasizedDecel", style = "slide" })
hl.animation({ leaf = "layersOut",  enabled = true, speed = 2,   bezier = "emphasizedAccel", style = "slide" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 2.5, bezier = "standard" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 2.5, bezier = "emphasizedDecel" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "emphasizedAccel" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3,   bezier = "standard", style = "slidevert" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "specialWorkSwitch", style = "slidefadevert 15%" })
hl.animation({ leaf = "fade",    enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "border",  enabled = true, speed = 3, bezier = "standard" })

-- ── Turbo de arranque: el CPU va a tope SOLO mientras abre una app ──────────────
-- Es tu herramienta ~/.local/bin/turbo-arranque (la misma de tu otra sesión). Se suelta
-- 2 s después de que aparece la ventana, o a los 6 s como mucho.
-- Apagarlo: touch ~/.config/turbo-arranque.off
local TURBO     = home .. "/.local/bin/turbo-arranque"
local TURBO_PID = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/turbo-arranque/pid"
local turbo_f   = io.open(TURBO, "r")        -- en una compu sin turbo-arranque, el turbo simplemente no hace nada
local TURBO_OK  = turbo_f ~= nil
if turbo_f then turbo_f:close() end
local function turbo() if TURBO_OK then hl.exec_cmd(TURBO .. " --iniciar") end end

-- apps de atajo (Super+Q, Super+W, Super+E…): Glyph las abre con fn.launch_app
if not fn.turbo_puesto then
    local lanzar_glyph = fn.launch_app
    fn.launch_app = function(role, fallback)
        turbo()
        return lanzar_glyph(role, fallback)
    end
    fn.turbo_puesto = true
end
-- lanzador de apps (tocar Super solo): el turbo arranca junto con él
hl.bind("SUPER + SUPER_L", turbo, { release = true, non_consuming = true })

local turbo_timer
hl.on("window.open", function()
    if turbo_timer then pcall(function() turbo_timer:set_enabled(false) end) end
    turbo_timer = hl.timer(function()
        turbo_timer = nil
        local f = io.open(TURBO_PID, "r")
        if f then f:close(); hl.exec_cmd(TURBO .. " --soltar") end
    end, { timeout = 2000, type = "oneshot" })
end)

-- ── Menos RAM para Glyph ───────────────────────────────────────────────────────
-- quickshell (el programa que dibuja Glyph) reparte su memoria con "jemalloc". Con estos
-- ajustes devuelve al sistema la que ya no usa: medido el 15 dic, ~500 MB → ~320 MB.
-- Se aplica solo a Glyph, al entrar a la sesión. Si lo reinicias con Ctrl+Super+Alt+R,
-- gasta lo normal hasta la próxima vez que entres. Deshacer: borra este bloque.
local RAM_GLYPH = "background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:1"
if not vars.rice:find("MALLOC_CONF", 1, true) then
    vars.rice = "MALLOC_CONF=" .. RAM_GLYPH .. " " .. vars.rice
end

-- ── Super + F1: hoja con todos los atajos (~/mi-glyph/atajos/ATAJOS.md) ─────────
-- La primera línea evita que, al soltar Super, se abra también el lanzador.
hl.bind("SUPER + F1", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + F1", hl.dsp.global("shell:atajos"), { description = "Ver todos los atajos" }) -- hoja de Glyph (antes: ventana de kitty, ~/mi-glyph/atajos/atajos)
hl.window_rule({
    name   = "hoja-de-atajos-glyph",
    match  = { class = "^atajos-glyph$" },
    float  = true,
    center = true,
    size   = "(monitor_w*0.92) (monitor_h*0.90)",
})

-- ── Barra de música (en tu copia de Glyph: ~/mi-glyph/glyph-qs/musica) ─────────
-- Barras que suben y bajan con lo que suena, del color del fondo. Super + Alt + B las apaga o enciende.
-- (Antes era Super + B: se apagaban sin querer al tener Super apretado y escribir una "b" en el lanzador.)
hl.bind("SUPER + ALT + B", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + ALT + B", hl.dsp.global("shell:musica"), { description = "Apagar o encender las barras de música" })

-- ── Super + Alt + W: siguiente fondo de pantalla (~/mi-glyph/fondos/siguiente) ──
hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd(home .. "/mi-glyph/fondos/siguiente"), { description = "Siguiente fondo" })

-- ── Transparencia de ventanas (igual que en tu otra sesión) ───────────────────
-- Las ventanas dejan ver el fondo desenfocado. La terminal usa su propia transparencia
-- (Super+I → glass → term). Más o menos vidrio: cambia ACTIVA / INACTIVA (1.0 = sólida).
-- Una ventana sólida al momento: Super + Alt + T (otra vez = vidrio).
local ACTIVA, INACTIVA = 0.90, 0.84
hl.config({ decoration = { active_opacity = ACTIVA, inactive_opacity = INACTIVA, fullscreen_opacity = 1.0 } })
local SOLIDA = "1.0 override 1.0 override"
hl.window_rule({ name = "mi-solida-contenido", match = { class = "^(mpv|vlc|org\\.videolan\\.VLC|celluloid|io\\.github\\.celluloid_player\\.Celluloid|imv|feh|org\\.kde\\.gwenview|org\\.gnome\\.Loupe|eog|org\\.kde\\.okular|steam_app_.*|gamescope)$" }, opacity = SOLIDA })
hl.window_rule({ name = "mi-solida-brave", match = { class = "^brave-.*$" }, opacity = SOLIDA })
hl.window_rule({ name = "mi-solida-pip", match = { title = "^(Picture-in-Picture|Imagen en imagen|Imagen dentro de imagen)$" }, opacity = SOLIDA })
hl.bind("SUPER + ALT + T", hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }), { description = "Ventana sólida / de vidrio" })

-- ── Ideas para después (quita el "--" para activarlas) ─────────────────────────
-- hl.bind("SUPER + G", hl.dsp.global("shell:game"))
-- vars.apps.editor = "code"
-- hl.env("DEMONSHOT_LATLON", "LAT,LON")

-- ── Escritorio vacío y posición del dock (mi-glyph) ──
-- Super + Backspace (o Super + Alt + V): escritorio limpio, solo el fondo, el dock y las barras de música; otra vez lo regresa
hl.bind("SUPER + ALT + V", hl.dsp.global("shell:vacio"), { description = "Escritorio limpio (solo fondo, dock y música)" })
hl.bind("SUPER + BackSpace", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + BackSpace", hl.dsp.global("shell:vacio"), { description = "Escritorio limpio (solo fondo, dock y música)" })
-- Super + Alt + D: el dock pasa de la izquierda a arriba, luego a widget del inicio (sin dock) y vuelve
hl.bind("SUPER + ALT + D", hl.dsp.global("shell:dock"), { description = "Dock: izquierda, arriba o widget" })

-- ── Consola transparente con un desenfoque mínimo (mi-glyph) ──────────────────
-- Hyprland usa un solo desenfoque para todas las ventanas: lo dejé casi en nada (Glyph traía size 8 y 2 pasadas).
-- Más desenfoque: sube size (y passes). Nada de desenfoque en la consola: regla no_blur para la clase kitty.
hl.config({ decoration = { blur = { size = 2, passes = 1 } } })

-- ── Super + Ctrl + W: ventanas-widget (reloj de puntos, cava, lluvia, btop, fastfetch…) ──
-- Terminales animadas acomodadas como widgets (~/mi-glyph/ventanas). Otra vez Super + Ctrl + W las cierra todas;
-- cada una se cierra sola con Super + C. Flotan, y kitty pone su propia transparencia.
hl.window_rule({ name = "mi-ventanas-widget", match = { class = "^miglyph-w-.*$" }, float = true, opacity = "1 override", rounding = 18 }) -- las demás ventanas van cuadradas (Super + I → rounding 0); estas, redondeadas como widgets
hl.bind("SUPER + CTRL + W", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + CTRL + W", hl.dsp.exec_cmd(home .. "/mi-glyph/ventanas/ventanas-widget"), { description = "Ventanas-widget: abrir o cerrar" })
