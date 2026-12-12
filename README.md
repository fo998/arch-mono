# arch-mono

Escritorio Hyprland monocromo para un Arch Linux limpio. Conserva lo que me gustaba de
Omarchy (la barra de arriba con sus menús) pero sin Omarchy: el logo es el de Arch y
todo depende solo de paquetes oficiales de Arch.

- **Barra** (Quickshell): logo de Arch · workspaces 1–5 · reloj con calendario · bandeja ·
  Bluetooth · red · audio · batería.
- **Menús** al hacer clic, con el mismo diseño que los de Omarchy:
  - **Red**: ethernet/Wi-Fi, ping, pérdida, velocidad, IP, puerta de enlace, redes conocidas
    y otras, conectar con contraseña y olvidar una red.
  - **Batería**: porcentaje, capacidad, ciclos, tiempo restante y perfil de energía.
  - **Bluetooth**: encender/apagar, dispositivos emparejados, buscar y emparejar nuevos.
  - **Audio**: volumen de salida/entrada, elegir dispositivo, volumen por app.
- **Lanzador de apps** (Super + Espacio) y **menú de Arch** (clic en el logo o Super + Esc).
- **Notificaciones** y **OSD** de volumen, micrófono y brillo.
- **Wallpaper animado**: *La creación de Adán* en puntos, con las manos casi tocándose como en el
  fresco. Al iniciar sesión cada mano llega desde su lado de la pantalla y se arma punto a punto;
  después un pulso suave recorre los brazos de izquierda a derecha, pasando por los dedos.
- Hyprland con config en Lua (0.55+), terminal foot y GTK en oscuro.

## Hecho con IA

Este repositorio lo creé junto con **Claude** (modelo Claude Opus 5.5, de Anthropic), conversando
con la IA en [claude.ai](https://claude.ai). A partir de mis capturas y pedidos, Claude diseñó y
escribió la barra y sus menús en Quickshell, la configuración de Hyprland, el instalador y el
wallpaper; yo lo pruebo en una máquina virtual y le pido los ajustes hasta dejarlo a mi gusto.
Los commits hechos por Claude lo indican con la línea `Co-Authored-By: Claude`.

## Instalación

En un Arch recién instalado (por ejemplo con `archinstall`, perfil *minimal*), con tu usuario
normal y conexión a internet:

```sh
git clone https://github.com/fo998/arch-mono
cd arch-mono
bash install.sh
```

El instalador:

1. instala los paquetes de `packages.txt` (todos de los repos oficiales, sin AUR);
2. activa NetworkManager, Bluetooth y power-profiles-daemon (si `iwd`, `systemd-networkd`
   o `dhcpcd` también están activos, te pregunta si desactivarlos);
3. guarda una copia de la config que reemplaza en `~/.config/arch-mono-backup-<fecha>`;
4. copia `hypr`, `quickshell/mono`, `foot` y GTK a `~/.config`;
5. configura el teclado en Hyprland: por defecto **US International con teclas muertas** (`us` + `intl`: `'` + `e` = é, `~` + `n` = ñ); puedes elegir otro al instalar o con `KB_LAYOUT=latam KB_VARIANT= bash install.sh`;
6. opcionalmente arranca Hyprland solo al entrar en la TTY1.

Después, cierra sesión y entra en la TTY1, o ejecuta `start-hyprland`.

## Atajos

| Atajo | Acción |
|---|---|
| Super + Espacio | Lanzador de apps |
| Super + Esc / Super + Alt + Espacio | Menú de Arch (apps, terminal, actualizar, captura, suspender, salir, reiniciar, apagar) |
| Super + Enter | Terminal (foot) |
| Super + W | Cerrar ventana |
| Super + F / T / J | Pantalla completa / flotante / cambiar división |
| Super + flechas · + Shift | Mover foco · intercambiar ventanas |
| Super + 1…0 · + Shift | Ir al workspace · mover la ventana allí |
| Super + Tab · Shift + Tab | Workspace siguiente / anterior |
| Super + S · + Shift | Scratchpad |
| Impr Pant · Shift + Impr Pant | Captura de región / pantalla (se guarda en ~/Pictures/Screenshots y se copia) |
| Super + Shift + B | Reiniciar la barra |

En la barra: **clic derecho** en el logo abre la terminal, en el audio silencia, en el Bluetooth
lo enciende o apaga, y en la batería muestra el porcentaje. La rueda del ratón sobre el audio
cambia el volumen y sobre los workspaces cambia de workspace.

## Personalizar

- **Colores, fuentes y tamaños**: `~/.config/quickshell/mono/Commons/Theme.qml`.
- **Wallpaper**: lo dibuja Quickshell en vivo a partir del dibujo en texto
  `wallpaper/creation-of-adam.txt` (`O` = punto grande, `.` = punto pequeño), así que se ve
  nítido en cualquier resolución. En `Theme.qml` puedes cambiar:
  - `wallpaperGap`: columnas vacías entre los dedos (por defecto 3). También al instalar:
    `WALLPAPER_GAP=6 bash install.sh`.
  - `wallpaperIntro`: la entrada de las manos al iniciar sesión (solo una vez por sesión;
    reiniciar la barra no la repite).
  - `wallpaperLoop`: el pulso que recorre las manos. Ponlo en `false` si prefieres un fondo
    quieto (gasta un poco menos de batería).
- **Hyprland** (atajos, gaps, monitores, teclado): `~/.config/hypr/hyprland.lua`.
  Hyprland recarga el archivo solo al guardar.
- **Barra**: los widgets están en `~/.config/quickshell/mono/Bar/`. Quickshell recarga al guardar.

## Notas

- Los menús de red usan NetworkManager (`nmcli`); si usas otro gestor de red, el menú no tendrá datos.
- La bandeja del sistema se despliega al pasar el ratón por la flecha `‹`.
- No incluye pantalla de bloqueo (Hyprland trae `hyprlock` si la quieres añadir).
- Partes del diseño se basan en Omarchy (licencia MIT, © David Heinemeier Hansson). La animación
  del wallpaper está inspirada en la de su tema *vantablack*, pero es una recreación propia en QML
  (no usa sus videos).
