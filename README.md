# arch-mono

Escritorio Hyprland monocromo para un Arch Linux limpio. Conserva lo que me gustaba de
Omarchy (la barra de arriba con sus menús) pero sin Omarchy: el logo es el de Arch, el
escritorio usa solo paquetes oficiales de Arch y mis apps se instalan desde listas que
puedo editar.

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
- **Pantallas** (Super + P o *Displays* en el menú de Arch): extender con el monitor encima de
  la laptop, duplicar, solo el monitor o solo la laptop. La elección se recuerda.
- **Grabación de pantalla** integrada (Alt + Impr Pant): mientras graba, la barra muestra ● y
  el tiempo; un clic ahí la detiene.
- **Mis apps** instaladas por el script: Warp (terminal, en monocromo), Zen Browser, Chromium, Nautilus,
  Steam, Discord, Obsidian, Bitwarden, ONLYOFFICE, Claude, Konvert, Vim y WhatsApp como web app.
- **Drivers de gráficos** según el equipo: Intel, AMD o NVIDIA (también laptops híbridas).
- **Wallpaper animado**: *La creación de Adán* en puntos, con las manos casi tocándose como en el
  fresco. Al iniciar sesión cada mano llega desde su lado de la pantalla y se arma punto a punto;
  después un pulso suave recorre los brazos de izquierda a derecha, pasando por los dedos.
- Hyprland con config en Lua (0.55+) y GTK en oscuro.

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

1. activa el repositorio *multilib* (lo necesita Steam);
2. detecta la tarjeta gráfica e instala sus drivers: Intel, AMD, NVIDIA (RTX 20 / GTX 16 en
   adelante con `nvidia-open-dkms`; GTX 900/10 con el driver 580xx del AUR) o los de máquina
   virtual. En laptops con NVIDIA + Intel/AMD añade `prime-run` para abrir apps en la NVIDIA;
3. instala el escritorio (`packages.txt`, todo de los repos oficiales);
4. instala las apps de `apps.txt` (repos oficiales) y de `apps-aur.txt` (AUR, con `yay`, que
   instala solo la primera vez). Si una app falla, sigue con las demás y te dice cuál faltó;
5. activa NetworkManager, Bluetooth y power-profiles-daemon (si `iwd`, `systemd-networkd`
   o `dhcpcd` también están activos, te pregunta si desactivarlos), y hace que el llavero se
   desbloquee al iniciar sesión, para que las apps recuerden tus cuentas;
6. guarda una copia de la config que reemplaza en `~/.config/arch-mono-backup-<fecha>`;
7. copia `hypr`, `quickshell/mono`, `foot`, GTK y Warp (con su tema monocromo) a `~/.config`;
8. deja Zen como navegador y Nautilus como gestor de archivos por defecto, y crea las web apps
   de `webapps.txt`;
9. configura el teclado en Hyprland: por defecto **US International con teclas muertas** (`us` + `intl`: `'` + `e` = é, `~` + `n` = ñ); puedes elegir otro al instalar o con `KB_LAYOUT=latam KB_VARIANT= bash install.sh`;
10. opcionalmente arranca Hyprland solo al entrar en la TTY1.

Después, cierra sesión y entra en la TTY1, o ejecuta `start-hyprland` (si se instaló el driver
de NVIDIA, reinicia primero). Las apps de AUR se compilan o descargan en tu equipo, así que la
primera instalación tarda unos minutos más.

## Apps

Las apps salen de tres listas de texto, una por línea. Para quitar una, borra su línea; para
añadir otra, escribe su nombre de paquete y vuelve a ejecutar `bash install.sh`:

- **`apps.txt`**: repos oficiales de Arch (busca nombres en [archlinux.org/packages](https://archlinux.org/packages)).
- **`apps-aur.txt`**: AUR (busca en [aur.archlinux.org](https://aur.archlinux.org)). Son paquetes
  de la comunidad: revisa que sean de confianza antes de añadirlos.
- **`webapps.txt`**: sitios que se abren en su propia ventana, con su entrada en el lanzador.
  Formato: `Nombre | dirección | icono PNG (opcional)`. Se abren con Chromium en modo app.

La terminal es **Warp** (Super + Enter). La primera vez te ofrece crear una cuenta; puedes
omitirlo. Para comandos que se abren en una terminal (por ejemplo *Update system* del menú
de Arch o apps de terminal desde el lanzador) se usa **foot**, porque Warp no acepta un comando
al abrirse. Si quitas Warp de `apps-aur.txt`, el instalador deja foot como terminal principal.

*Update system* en el menú de Arch usa `yay -Syu`, así que actualiza también las apps del AUR.

## Atajos

| Atajo | Acción |
|---|---|
| Super + Espacio | Lanzador de apps |
| Super + Esc / Super + Alt + Espacio | Menú de Arch (apps, terminal, actualizar, captura, suspender, salir, reiniciar, apagar) |
| Super + Enter | Terminal (Warp) |
| Super + P | Pantallas: extender, duplicar, solo monitor, solo laptop |
| Super + W | Cerrar ventana |
| Super + F / T / J | Pantalla completa / flotante / cambiar división |
| Super + flechas · + Shift | Mover foco · intercambiar ventanas |
| Super + 1…0 · + Shift | Ir al workspace · mover la ventana allí |
| Super + Tab · Shift + Tab | Workspace siguiente / anterior |
| Super + S · + Shift | Scratchpad |
| Impr Pant · Shift + Impr Pant | Captura de región / pantalla (se guarda en ~/Pictures/Screenshots y se copia) |
| Alt + Impr Pant · + Shift | Grabar región / pantalla con el sonido del equipo; otra vez para detener (se guarda en ~/Videos/Screencasts) |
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
- **Warp**: tema en `~/.local/share/warp-terminal/themes/mono.yaml` y ajustes en
  `~/.config/warp-terminal/settings.toml` (fuente, tamaño, Wayland).
- **Pantallas**: al conectar un monitor se extiende, centrado encima de la laptop. Para ponerlo
  debajo o a un lado, cambia `external_position` al inicio de `hyprland.lua`
  (`auto-center-down`, `auto-left` o `auto-right`). Con una sola pantalla conectada, esa pantalla
  nunca se apaga, aunque hayas elegido *External only*.
- **Hyprland** (atajos, gaps, monitores, teclado): `~/.config/hypr/hyprland.lua`.
  Hyprland recarga el archivo solo al guardar.
- **Barra**: los widgets están en `~/.config/quickshell/mono/Bar/`. Quickshell recarga al guardar.

## Notas

- Los menús de red usan NetworkManager (`nmcli`); si usas otro gestor de red, el menú no tendrá datos.
- La bandeja del sistema se despliega al pasar el ratón por la flecha `‹`.
- No incluye pantalla de bloqueo (Hyprland trae `hyprlock` si la quieres añadir).
- En una máquina virtual de QEMU con Omarchy como anfitrión, el firewall `ufw` de Omarchy deja
  a la VM sin red. Se arregla en el anfitrión con `sudo ufw allow in on virbr0`,
  `sudo ufw route allow in on virbr0` y `sudo ufw route allow out on virbr0`.
- La detección de NVIDIA sigue la lógica de Omarchy (por el ID del dispositivo PCI).
- Partes del diseño se basan en Omarchy (licencia MIT, © David Heinemeier Hansson). La animación
  del wallpaper está inspirada en la de su tema *vantablack*, pero es una recreación propia en QML
  (no usa sus videos).
