#!/usr/bin/env bash
# deshacer.sh: quita la sesión Glyph de tu usuario. NO toca tu configuración normal.
# Lo que tenga datos (ajustes de Glyph, ~/.config-glyph) se mueve a ~/respaldos-rice, no se borra.
set -u
B="$HOME/respaldos-rice/glyph-sesion-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B"
for l in "$HOME/.config/hypr/user.lua" "$HOME/.config/fastfetch" "$HOME/.config/cava" "$HOME/.config/qtengine.colors" \
         "$HOME/.config/quickshell/glyph" "$HOME/.config/quickshell/rice" "$HOME/.local/share/fonts/glyph"; do
    [ -L "$l" ] && rm -f "$l"
done
rmdir "$HOME/.config/quickshell" 2>/dev/null
for d in "$HOME/.config/demonshot" "$HOME/.local/state/rice" "$HOME/.config-glyph"; do
    [ -e "$d" ] && mv "$d" "$B/"
done
rm -rf "$HOME/.local/share/glyph" "$HOME/.local/share/icons/Rice"
fc-cache -f >/dev/null 2>&1
echo "Hecho. Copia de los ajustes en $B"
echo "Falta quitar la sesión de la pantalla de login (con sudo):"
echo "  sudo rm /usr/share/wayland-sessions/hyprland-glyph.desktop"
echo "Opcional, los paquetes: sudo pacman -Rns quickshell hypridle hyprsunset hyprpicker cliphist swappy cava fastfetch gpu-screen-recorder qtengine darkly bibata-cursor-theme-bin"
if ls "$HOME"/.config/wireplumber/wireplumber.conf.d/5[12]-audifonos-*.conf >/dev/null 2>&1; then
    echo "Opcional, lo de audio y Docker (afecta a tu sesión normal; mira LEEME.md):"
    echo "  rm ~/.config/wireplumber/wireplumber.conf.d/51-audifonos-alta-calidad.conf ~/.config/pipewire/*/50-remuestreo-calidad.conf"
    echo "  sudo systemctl enable docker.service"
fi

[ -d /usr/share/plasma/wallpapers/org.miglyph.barras ] && echo "Login: ~/mi-glyph/login/deshacer  (borra /etc/plasmalogin.conf y el fondo org.miglyph.barras)"
exit 0
