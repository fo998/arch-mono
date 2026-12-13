-- arch-mono · Hyprland config (Lua, Hyprland 0.55+)
-- Monochrome, gaps and borders like Omarchy's vantablack theme.
-- Docs: https://wiki.hypr.land/configuring/
-- Hyprland reloads this file automatically when you save it.

local terminal = "warp-terminal"             -- install.sh falls back to "foot" if Warp is missing
local shell    = "qs -c mono"                 -- the bar, launcher, notifications and OSD
local scripts  = os.getenv("HOME") .. "/.config/quickshell/mono/scripts"
local mod      = "SUPER"

-- Keyboard: US International with dead keys (' + e = é, " + u = ü, ~ + n = ñ).
-- install.sh asks for these; for a plain US keyboard set kb_variant = "".
local kb_layout  = "us"
local kb_variant = "intl"

-- NVIDIA graphics, set by install.sh: "display" (NVIDIA drives the screen),
-- "hybrid" (laptop with NVIDIA plus Intel/AMD graphics), "" (no NVIDIA).
-- "-legacy" is added for cards older than the RTX 20 / GTX 16 series.
local nvidia = ""


------------------
---- MONITORS ----
------------------

-- How the laptop screen and an external monitor work together. Pick it from
-- the Arch menu (Displays) or with Super + P; the choice is kept in
-- ~/.local/state/arch-mono/display and comes back when the monitor does.
--   extend    both screens, the external monitor above the laptop
--   mirror    the external monitor shows the laptop screen
--   external  only the external monitor (laptop screen off)
--   laptop    only the laptop screen (external monitor off)
-- With a single screen connected it always stays on, whatever the choice.

-- Where the external monitor goes in "extend": "auto-center-up" (above the
-- laptop), "auto-center-down" (below), "auto-left" or "auto-right".
local external_position = "auto-center-up"

-- Any screen without a rule below: its preferred mode, placed automatically.
-- List screens with: hyprctl monitors all
-- Example for a fixed scale: hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.25 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

local state_dir     = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/arch-mono"
local display_file  = state_dir .. "/display"
local display_modes = { extend = true, mirror = true, external = true, laptop = true }

-- Per-screen choices from the bar's display panel (resolution, scale,
-- position, rotation), one line per screen ever set:
-- identity <tab> mode <tab> scale <tab> position <tab> transform
local function screen_settings()
  local saved = {}
  local file = io.open(state_dir .. "/monitors", "r")
  if not file then return saved end
  for line in file:lines() do
    local id, mode, scale, position, transform = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$")
    if id then
      scale, transform = tonumber(scale), tonumber(transform)
      saved[id] = {
        mode      = mode:match("^%d+x%d+@[%d.]+$") and mode or nil,
        scale     = scale and scale > 0 and scale <= 10 and scale or nil,
        position  = position:match("^%-?%d+x%-?%d+$") and position or nil,
        transform = transform and transform % 1 == 0 and transform >= 0 and transform <= 7 and transform or nil,
      }
    end
  end
  file:close()
  return saved
end

local function display_mode()
  local file = io.open(display_file, "r")
  if not file then return "extend" end
  local mode = file:read("l")
  file:close()
  return display_modes[mode] and mode or "extend"
end

local function is_laptop_screen(name)
  return name:match("^eDP%-") or name:match("^LVDS%-") or name:match("^DSI%-")
end

-- Apply the chosen layout to the screens connected now. `gone` is a screen
-- that is being unplugged, so it doesn't count.
local function arrange_displays(gone)
  local ok, screens = pcall(hl.get_monitors, { all = true })   -- disabled ones too
  if not ok or type(screens) ~= "table" then screens = hl.get_monitors() end

  local main, others = nil, {}
  for _, m in ipairs(screens) do
    if m.name ~= gone then
      if not main and is_laptop_screen(m.name) then main = m else table.insert(others, m) end
    end
  end
  if not main then main = table.remove(others, 1) end   -- no laptop screen: the first one leads
  if not main then return end

  local mode = display_mode()
  if #others == 0 then mode = "extend" end   -- never turn off the only screen

  local saved = screen_settings()
  local function rule(m, position, disabled, mirror)
    -- Saved by the monitor itself (make, model and serial), so a dock that
    -- renames connectors doesn't lose them; else by the connector.
    local id = tostring(m.description or ""):gsub("[\t\n]", " "):match("^%s*(.-)%s*$")
    local s = (id ~= "" and saved[id]) or saved[m.name] or {}
    hl.monitor({
      output    = m.name,
      mode      = s.mode or "preferred",
      position  = s.position or position,
      scale     = s.scale or "auto",
      transform = s.transform or 0,
      disabled  = disabled,
      mirror    = mirror,
    })
  end

  rule(main, "0x0", mode == "external", "")
  for _, m in ipairs(others) do
    rule(m, external_position, mode == "laptop", mode == "mirror" and main.name or "")
  end
end

arrange_displays()
hl.on("monitor.added", function() arrange_displays() end)
hl.on("monitor.removed", function(m) arrange_displays(m and m.name) end)


-------------------
---- AUTOSTART ----
-------------------

-- With automatic login on TTY1 (install.sh offers it), the lock screen is what
-- asks for your password when the computer starts.
local autologin = io.open("/etc/systemd/system/getty@tty1.service.d/arch-mono-autologin.conf", "r")
if autologin then autologin:close() end

hl.on("hyprland.start", function()
  if autologin then hl.exec_cmd("hyprlock") end
  hl.exec_cmd("dbus-update-activation-environment --systemd --all")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd(shell)
  hl.exec_cmd("hypridle")                    -- locks after 10 minutes and before sleep
  hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
  hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")

if nvidia ~= "" then
  -- GTK4 apps (Nautilus) can open blank with GTK's Vulkan renderer on NVIDIA.
  hl.env("GSK_RENDERER", "gl")
  -- Hardware video decoding in browsers.
  hl.env("NVD_BACKEND", nvidia:find("legacy") and "egl" or "direct")
  -- Only when NVIDIA drives the screen; on hybrid laptops these break video in Chromium.
  if nvidia:find("^display") then
    if not nvidia:find("legacy") then hl.env("LIBVA_DRIVER_NAME", "nvidia") end
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
  end
end


-----------------------
---- LOOK AND FEEL ----
-----------------------

local active_border   = "rgb(8d8d8d)"
local inactive_border = "rgba(595959aa)"

hl.config({
  general = {
    gaps_in  = 5,
    gaps_out = 10,
    border_size = 2,
    col = {
      active_border   = active_border,
      inactive_border = inactive_border,
    },
    resize_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
  },

  decoration = {
    rounding = 0,
    shadow = { enabled = false },
    blur   = { enabled = false },
  },

  group = {
    col = {
      border_active   = active_border,
      border_inactive = inactive_border,
    },
  },

  animations = {
    enabled = true,
  },

  dwindle = {
    preserve_split = true,
  },

  master = {
    new_status = "master",
  },

  misc = {
    force_default_wallpaper  = 0,
    disable_hyprland_logo    = true,
    disable_splash_rendering = true,
    background_color = "rgb(000000)",
    focus_on_activate = true,
  },

  cursor = {
    hide_on_key_press = true,
  },

  -- Games (Steam / Proton) and other X11 apps see each screen's real resolution.
  -- Without this, a 1440p screen scaled 2x looks like 1280x720 to them.
  xwayland = {
    force_zero_scaling = true,
  },
})

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 },   { 0.32, 1 } } })
hl.curve("linear",       { type = "bezier", points = { { 0, 0 },      { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 },  { 0.75, 1 } } })
hl.curve("quick",        { type = "bezier", points = { { 0.15, 0 },   { 0.1, 1 } } })

hl.animation({ leaf = "global",        enabled = true, speed = 8,    bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 4.31, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 3.03, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 3.28, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.19, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.38, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.17, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 2.42, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.05, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.2,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.2,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.43, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.11, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = false })


---------------
---- INPUT ----
---------------

hl.config({
  input = {
    kb_layout  = kb_layout,
    kb_variant = kb_variant,
    follow_mouse = 1,
    sensitivity = 0,
    touchpad = {
      natural_scroll = false,
      clickfinger_behavior = true,
    },
  },
})

-- Three-finger swipe switches workspaces.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


---------------------
---- KEYBINDINGS ----
---------------------

-- Shell: launcher, Arch menu, restart the bar.
hl.bind(mod .. " + SPACE",       hl.dsp.exec_cmd(shell .. " ipc call launcher toggle"))
hl.bind(mod .. " + ESCAPE",      hl.dsp.exec_cmd(shell .. " ipc call menu toggle"))
hl.bind(mod .. " + ALT + SPACE", hl.dsp.exec_cmd(shell .. " ipc call menu toggle"))
hl.bind(mod .. " + SHIFT + B",   hl.dsp.exec_cmd(shell .. " kill; " .. shell .. " -d"))
hl.bind(mod .. " + P",           hl.dsp.exec_cmd(shell .. " ipc call displays toggle"))
hl.bind(mod .. " + L",           hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

-- Apps.
hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd(terminal))

-- Windows.
hl.bind(mod .. " + W", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))

hl.bind(mod .. " + LEFT",  hl.dsp.focus({ direction = "l" }))
hl.bind(mod .. " + RIGHT", hl.dsp.focus({ direction = "r" }))
hl.bind(mod .. " + UP",    hl.dsp.focus({ direction = "u" }))
hl.bind(mod .. " + DOWN",  hl.dsp.focus({ direction = "d" }))

hl.bind(mod .. " + SHIFT + LEFT",  hl.dsp.window.swap({ direction = "l" }))
hl.bind(mod .. " + SHIFT + RIGHT", hl.dsp.window.swap({ direction = "r" }))
hl.bind(mod .. " + SHIFT + UP",    hl.dsp.window.swap({ direction = "u" }))
hl.bind(mod .. " + SHIFT + DOWN",  hl.dsp.window.swap({ direction = "d" }))

-- Workspaces 1-10 on the number row (key codes, so any keyboard layout works).
for i = 1, 10 do
  local key = "code:" .. tostring(i + 9)
  hl.bind(mod .. " + " .. key,             hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + TAB",         hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + SHIFT + TAB", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse_down",  hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",    hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad.
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Move / resize with the mouse.
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots (saved to ~/Pictures/Screenshots and copied).
hl.bind("PRINT",         hl.dsp.exec_cmd(scripts .. "/screenshot region"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd(scripts .. "/screenshot screen"))

-- Screen recording on/off (saved to ~/Videos/Screencasts, with the computer's sound).
hl.bind("ALT + PRINT",         hl.dsp.exec_cmd(scripts .. "/screenrecord region"))
hl.bind("ALT + SHIFT + PRINT", hl.dsp.exec_cmd(scripts .. "/screenrecord screen"))

-- Volume, brightness and media keys. The shell shows the on-screen indicator.
local osd_brightness = " && " .. shell .. " ipc call osd brightness"
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+" .. osd_brightness), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-" .. osd_brightness), { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
  name  = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  name  = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})

-- File pickers and other portal dialogs float in the middle.
hl.window_rule({
  name  = "float-portal-dialogs",
  match = { class = "xdg-desktop-portal-gtk" },
  float = true,
  center = true,
})


-- Your own additions go below, or in another file loaded with require("name").
