#!/usr/bin/env bash
# instalar.sh · instala mi-glyph: Hyprland + Glyph con estos cambios, como una SESIÓN APARTE.
# Tu escritorio de siempre no se toca: en la pantalla de login eliges «Hyprland (Glyph)» o tu sesión normal.
#   git clone https://github.com/helloweb100-png/mi-glyph ~/mi-glyph && ~/mi-glyph/instalar.sh
# Opciones: --sin-paquetes  no instala paquetes      --sin-sesion  no agrega la sesión al login (eso pide sudo)
set -euo pipefail

GLYPH_URL="${GLYPH_URL:-https://github.com/Nebelung-cloud/glyph-rice}"
GLYPH_COMMIT=1a9b537e3137457fe4d6eb528b5f223d6c719c54   # la versión de Glyph sobre la que están hechos los cambios
AQUI="$(cd "$(dirname "$0")" && pwd -P)"
GL="$HOME/.local/share/glyph"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/rice"
PAQ=1 SES=1
for a in "$@"; do
    case "$a" in
        --sin-paquetes) PAQ=0 ;;
        --sin-sesion) SES=0 ;;
        -h|--help) sed -n 2,5p "$0"; exit 0 ;;
        *) echo "Opción desconocida: $a"; exit 1 ;;
    esac
done
di() { printf '\e[38;2;240;67;75m●\e[0m %s\n' "$*"; }
pregunta() { local r; read -r -p "$1 [s/N] " r </dev/tty 2>/dev/null || return 1; [[ "$r" =~ ^[sSyY] ]]; }

[ "$EUID" -ne 0 ] || { echo "Córrelo con tu usuario, no como root: sudo se pide solo cuando hace falta."; exit 1; }
command -v pacman >/dev/null || { echo "Este instalador es para Arch Linux y derivadas (EndeavourOS, CachyOS…)."; exit 1; }

# 0. La config espera vivir en ~/mi-glyph
if [ "$AQUI" != "$(readlink -f "$HOME/mi-glyph" 2>/dev/null || true)" ]; then
    if [ -e "$HOME/mi-glyph" ] || [ -L "$HOME/mi-glyph" ]; then
        echo "Ya existe ~/mi-glyph y no es esta carpeta. Muévela o clona este repo en ~/mi-glyph."; exit 1
    fi
    ln -s "$AQUI" "$HOME/mi-glyph"
    di "~/mi-glyph → $AQUI"
fi

# 1. Paquetes (pacman + AUR). Se muestran antes y se piden con confirmación.
PACMAN=(
    git curl jq python python-gobject ffmpeg imagemagick libvips libqalculate
    hyprland hypridle hyprsunset hyprpicker xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    quickshell polkit-gnome gnome-keyring geoclue upower xdg-user-dirs
    pipewire pipewire-pulse wireplumber networkmanager bluez bluez-utils power-profiles-daemon
    brightnessctl playerctl wl-clipboard cliphist grim slurp swappy gpu-screen-recorder libnotify trash-cli
    kitty fish starship fastfetch btop cava eza zoxide direnv
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-cjk noto-fonts-emoji papirus-icon-theme adw-gtk-theme
)
AUR=( qtengine darkly-bin bibata-cursor-theme-bin )
if [ $PAQ = 1 ]; then
    mapfile -t faltan < <(pacman -T "${PACMAN[@]}" || true)
    faltan_aur=()
    for p in "${AUR[@]}"; do
        base=${p%-bin}
        pacman -Qq "$p" >/dev/null 2>&1 || pacman -Qq "$base" >/dev/null 2>&1 || faltan_aur+=("$p")
    done
    if [ ${#faltan[@]} -gt 0 ]; then
        di "Faltan estos paquetes de Arch: ${faltan[*]}"
        if pregunta "¿Instalarlos ahora con «sudo pacman -Syu --needed» (también actualiza el sistema)?"; then
            sudo pacman -Syu --needed "${faltan[@]}"
        else
            echo "  Cuando quieras: sudo pacman -Syu --needed ${faltan[*]}"
        fi
    fi
    if [ ${#faltan_aur[@]} -gt 0 ]; then
        AYUDANTE=$(command -v yay || command -v paru || true)
        di "Faltan estos paquetes del AUR: ${faltan_aur[*]}"
        if [ -n "$AYUDANTE" ] && pregunta "¿Instalarlos ahora con $(basename "$AYUDANTE")?"; then
            "$AYUDANTE" -S --needed "${faltan_aur[@]}" || di "Algún paquete del AUR falló: lo demás sigue funcionando."
        else
            echo "  Necesitas yay o paru. Luego: yay -S --needed ${faltan_aur[*]}"
        fi
    fi
fi

# 2. Revisar Hyprland (0.56 o más nuevo: la config está en Lua) y Quickshell
command -v Hyprland >/dev/null || { echo "Falta Hyprland. Instálalo y vuelve a correr esto."; exit 1; }
command -v qs >/dev/null || { echo "Falta quickshell. Instálalo y vuelve a correr esto."; exit 1; }
VER=$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
if [ "$(printf '%s\n' 0.56.0 "$VER" | sort -V | head -1)" != 0.56.0 ]; then
    echo "Tu Hyprland es $VER y hace falta 0.56 o más nuevo."; exit 1
fi
di "Hyprland $VER ✓"

# 3. Glyph (el rice original), en la versión exacta sobre la que están hechos los cambios
if [ -d "$GL/.git" ]; then
    if [ "$(git -C "$GL" rev-parse HEAD)" != "$GLYPH_COMMIT" ]; then
        git -C "$GL" cat-file -e "$GLYPH_COMMIT^{commit}" 2>/dev/null || git -C "$GL" fetch -q origin
        if ! git -C "$GL" diff --quiet || ! git -C "$GL" diff --cached --quiet; then
            echo "Tu copia de Glyph en $GL tiene cambios propios: no la toco. Pon la versión $GLYPH_COMMIT a mano."; exit 1
        fi
        if pregunta "Ya tienes Glyph en $GL. ¿Cambiarlo a la versión que usa mi-glyph?"; then
            git -C "$GL" -c advice.detachedHead=false checkout -q "$GLYPH_COMMIT"
        else
            echo "Sin esa versión puede que algo no encaje. Saliendo."; exit 1
        fi
    fi
elif [ -e "$GL" ]; then
    echo "$GL existe y no es un repo de git: no lo toco."; exit 1
else
    di "Descargando Glyph…"
    git clone -q "$GLYPH_URL" "$GL"
    git -C "$GL" -c advice.detachedHead=false checkout -q "$GLYPH_COMMIT"
fi
di "Glyph ${GLYPH_COMMIT:0:7} ✓"

# 4. Fuentes, ajustes y fondo (solo si no los tienes ya: nunca pisa nada tuyo)
mkdir -p "$HOME/.local/share/fonts"
[ -e "$HOME/.local/share/fonts/glyph" ] || ln -s "$GL/config/fonts" "$HOME/.local/share/fonts/glyph"
fc-cache -f >/dev/null 2>&1 || true
FOTOS=$(xdg-user-dir PICTURES 2>/dev/null || true)
[ -n "$FOTOS" ] && [ "$FOTOS" != "$HOME" ] || FOTOS="$HOME/Pictures"
FONDOS="$FOTOS/Fondos"
mkdir -p "$FONDOS" "$STATE"
[ -e "$FONDOS/glyph-puntos.png" ] || cp "$AQUI/fondos/glyph-puntos.png" "$FONDOS/"
[ -e "$STATE/shell" ] || echo glyph > "$STATE/shell"
if [ -e "$STATE/glyph.json" ]; then
    di "Ya tenías ajustes de Glyph ($STATE/glyph.json): los dejo como están."
else
    python3 - "$AQUI/ajustes/glyph.json" "$STATE/glyph.json" "$FONDOS" <<'EOF'
import json, os, sys
d = json.load(open(sys.argv[1]))
d["wallDir"] = sys.argv[3]
d["wall"] = os.path.join(sys.argv[3], "glyph-puntos.png")
json.dump(d, open(sys.argv[2], "w"), indent=4, ensure_ascii=False)
EOF
fi
# tema oscuro, cursor e íconos SOLO para esta sesión (tu sesión normal no cambia)
KF="$HOME/.config-glyph/glib-2.0/settings/keyfile"
if [ ! -e "$KF" ]; then
    mkdir -p "$(dirname "$KF")"
    printf '%s\n' "[org/gnome/desktop/interface]" "color-scheme='prefer-dark'" "gtk-theme='adw-gtk3-dark'" \
        "cursor-theme='Bibata-Modern-Classic'" "cursor-size=24" "icon-theme='Rice'" > "$KF"
fi
"$AQUI/sesion/enlazar" >/dev/null
di "Configuración enlazada ✓ (fondos en $FONDOS)"

# 5. La sesión en la pantalla de login (pide sudo)
DESK=/usr/share/wayland-sessions/hyprland-glyph.desktop
if [ $SES = 1 ]; then
    tmp=$(mktemp)
    sed "s|@HOME@|$HOME|" "$AQUI/sesion/hyprland-glyph.desktop" > "$tmp"
    if cmp -s "$tmp" "$DESK"; then
        di "La sesión «Hyprland (Glyph)» ya está en el login ✓"
    elif pregunta "¿Agregar la sesión «Hyprland (Glyph)» a la pantalla de login (pide sudo)?"; then
        sudo install -m 644 "$tmp" "$DESK"
        di "Sesión agregada ✓"
    else
        echo "  Cuando quieras: sed 's|@HOME@|$HOME|' ~/mi-glyph/sesion/hyprland-glyph.desktop | sudo tee $DESK"
    fi
    rm -f "$tmp"
fi

echo
di "Listo. Cierra sesión y en el login elige «Hyprland (Glyph)»."
echo "  Super + F1 muestra todos los atajos. Para quitarlo todo: ~/mi-glyph/deshacer.sh"
