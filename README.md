# mi-glyph

Mi escritorio de **Hyprland**, basado en [Glyph](https://github.com/Nebelung-cloud/glyph-rice): oscuro, minimal, con puntos animados y colores que salen del fondo de pantalla.

Se instala como una **sesión aparte**. Tu escritorio de siempre no se toca: en la pantalla de login eliges «Hyprland (Glyph)» o tu sesión normal.

![Escritorio limpio: el dock arriba y las barras de música abajo](capturas/escritorio.png)

![Ventanas-widget: reloj de puntos, barras de música, lluvia tipo Matrix y lámpara de lava](capturas/widgets.png)

## Qué trae

- **Dock** arriba o a la izquierda (`Super + Alt + D`), o escondido como widget. Muestra:
  - solo los escritorios que estás usando;
  - apps fijas: Zen, terminal, VS Code y Dolphin;
  - CPU, RAM y temperatura en anillos;
  - un gatito que corre, la batería y la hora.
- **Barras de música** abajo. Siempre se mueven y, cuando suena algo, bailan con la música.
- **Colores automáticos:** todo toma el color de tu fondo de pantalla. También acepta **fondos de video** (`Super + Shift + W`).
- **Panel de control** cyberpunk (`Super + A`): red, controles, brillo y volumen, energía, calendario, rendimiento, procesos, música y avisos.
- **Ventanas-widget** (`Super + Ctrl + W`): reloj de puntos, barras de música, lluvia tipo Matrix, lámpara de lava, btop y fastfetch.
- **Escritorio limpio** (`Super + Backspace`): deja solo el fondo, el dock y la música.
- **Hoja de atajos** (`Super + F1`), con buscador.
- **Saludo animado** que se escribe solo con frases que van cambiando.
- **Ventanas:** cuadradas y con un poco de transparencia. La terminal es de vidrio.

## Requisitos

- **Arch Linux** o derivada: EndeavourOS, CachyOS…
- **Hyprland 0.56 o más nuevo**, porque la configuración está en Lua.
- **yay** o **paru**, para 3 paquetes del AUR.

## Instalar

```bash
git clone https://github.com/helloweb100-png/mi-glyph ~/mi-glyph
~/mi-glyph/instalar.sh
```

El instalador te pregunta antes de cada paso que use `sudo` y **nunca pisa archivos tuyos**. Hace esto:

1. Instala los paquetes que falten de Arch y del AUR (te muestra la lista antes).
2. Descarga Glyph en `~/.local/share/glyph`, en la versión exacta sobre la que están hechos estos cambios.
3. Pone las fuentes, unos ajustes de inicio y un fondo de puntos en `~/Imágenes/Fondos` (o `~/Pictures/Fondos`).
4. Agrega la sesión «Hyprland (Glyph)» a la pantalla de login.

Después cierra sesión y en el login elige **Hyprland (Glyph)**.

> La sesión usa su propia carpeta de configuración (`~/.config-glyph`): tu tema, tus atajos y tu escritorio normal no cambian.
> Tus apps (navegador, VS Code…) son las mismas en las dos sesiones.

## Atajos básicos

| Atajo | Qué hace |
|---|---|
| `Super` (tocar y soltar) | Lanzador de apps |
| `Super + F1` | Todos los atajos |
| `Super + Q` | Terminal |
| `Super + A` | Panel de control |
| `Super + Shift + W` / `Super + Alt + W` | Elegir fondo / siguiente fondo |
| `Super + Alt + D` | Mover el dock: izquierda, arriba o widget |
| `Super + Alt + B` | Apagar o encender las barras de música |
| `Super + Backspace` | Escritorio limpio |
| `Super + Ctrl + W` | Ventanas-widget |
| `Super + I` | Ajustes de Glyph |
| `Super + Esc` | Apagar, reiniciar o cerrar sesión |

La lista completa está en [`atajos/ATAJOS.md`](atajos/ATAJOS.md).

## Personalizar

- **Tus atajos y ajustes de Hyprland:** `hypr/user.lua`. El teclado viene en español latinoamericano (`kb_layout = "latam"`); cámbialo a `"es"`, `"us"`, etc.
- **Apps del dock:** la lista `apps` al principio de `glyph-qs/bar/Bar.qml`.
- **Fondos:** copia imágenes o videos a tu carpeta `Fondos` y aparecen en `Super + Shift + W`.
- **Lo visual** (vidrio, colores, posición del dock, widgets): `Super + I`.

## Opcional

- **Login con tu fondo y las barras animadas** (solo si tu login es Plasma Login): `~/mi-glyph/login/instalar`
- **Más ventanas-widget** (tubos y la lámpara de lava original): `yay -S pipes.sh lavat`

## Quitar

```bash
~/mi-glyph/deshacer.sh
sudo rm /usr/share/wayland-sessions/hyprland-glyph.desktop
```

`deshacer.sh` no borra tus ajustes de Glyph: los mueve a `~/respaldos-rice`.

## Créditos y licencia

- Basado en **[Glyph](https://github.com/Nebelung-cloud/glyph-rice)** de Nebelung-cloud, con licencia **GPL-3.0**.
- `glyph-qs/` es una copia modificada de `config/quickshell/glyph` de Glyph (versión `1a9b537`). Todos los cambios están en `parches/glyph-qs.diff` y marcados con `mi-glyph` en el código.
- Este repositorio se distribuye con la misma licencia, GPL-3.0 (ver `LICENSE`).
