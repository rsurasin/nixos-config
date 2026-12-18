-- Rex keybindings: tmux-style, ported from home/tmux.conf
--
-- Tracked in nixos-config (home/config/rex/init.lua) for source control only.
-- Nix does not deploy it: Rex for Windows reads %AppData%\rex\init.lua, so
-- copy this file there and run `rex config reload` after editing. On macOS
-- and Linux it would go in ~/.config/rex/init.lua.
--
-- Ctrl+A is the prefix, as in tmux: press it, let go, then press the key.
-- tmux windows are Rex tabs and tmux panes are Rex panes. rex.bind adds to
-- Rex's default shortcuts; rex.unbind removes a key's defaults.
--
-- Not ported: tmux's vim-aware Ctrl+H/J/K/L pane switching. Rex for Windows
-- only sees wsl.exe as a pane's process, so it can't tell when nvim is
-- running. Those keys stay with the terminal (nvim's Navigator.nvim moves
-- between nvim splits); use Prefix H/J/K/L for Rex panes.

local prefix = "ctrl+a"

-- Every prefix binding, in order, for the Prefix ? cheat sheet below
local cheats = {}

local function bind(key, desc, action, args)
  rex.bind(prefix .. ">" .. key, action, args)
  table.insert(cheats, { key = key, desc = desc, action = action, args = args })
end

-- Prefix Ctrl+A sends Ctrl+A to the terminal (tmux: bind C-a send-prefix)
bind("ctrl+a", "Send Ctrl+A to the terminal", "pane.send_key", { key = "ctrl+a" })

-- Vim-like splits (tmux: bind v split-window -h, bind x split-window -v)
bind("v", "Split pane right", "pane.split", { direction = "right" })
bind("x", "Split pane down", "pane.split", { direction = "down" })

-- Move between panes with vi keys or arrows (tmux: select-pane -L/-D/-U/-R)
for _, d in ipairs({
  { "h", "left" }, { "j", "down" }, { "k", "up" }, { "l", "right" },
  { "left", "left" }, { "down", "down" }, { "up", "up" }, { "right", "right" },
}) do
  bind(d[1], "Focus pane " .. d[2], "pane.focus", { direction = d[2] })
end
bind("o", "Focus next pane", "pane.focus_next")

-- Resize panes (tmux: bind -r C-h/C-j/C-k/C-l resize-pane). Rex has no
-- repeat flag, so each press needs the prefix; Prefix R enters a resize mode
-- where H/J/K/L (or Ctrl+H/J/K/L) repeat until Esc or Enter.
rex.mode("resize", { exclusive = true }) -- keys it doesn't bind do nothing
bind("r", "Resize mode (H/J/K/L, Esc or Enter to leave)",
  "client.mode.enter", { name = "resize" })
for _, d in ipairs({
  { "h", "left" }, { "j", "down" }, { "k", "up" }, { "l", "right" },
}) do
  local key, direction = d[1], d[2]
  bind("ctrl+" .. key, "Resize pane " .. direction,
    "pane.resize", { direction = direction })
  rex.bind("resize/" .. key, "pane.resize", { direction = direction })
  rex.bind("resize/ctrl+" .. key, "pane.resize", { direction = direction })
end
rex.bind("resize/enter", "client.mode.exit")

-- Zoom a pane (tmux default: z)
bind("z", "Zoom pane", "pane.zoom")

-- Tabs (tmux defaults: c, n, p, 1-9, comma, w; plus the S-Left/S-Right binds)
bind("c", "New tab", "client.tab.new")
bind("n", "Next tab", "client.tab.next")
bind("p", "Previous tab", "client.tab.previous")
rex.bind("shift+right", "client.tab.next")
rex.bind("shift+left", "client.tab.previous")
bind(",", "Rename tab", "client.tab.rename")
bind("w", "Switch tab", "client.tab.switch")
-- Rex numbers tabs from 1 (tmux's default base-index is 0)
for i = 1, 9 do
  bind(tostring(i), "Go to tab " .. i, "client.tab.goto", { index = i })
end

-- Close a tab (tmux: bind q confirm kill-window). Rex asks first while
-- warn_before_closing_tabs is on (the default).
bind("q", "Close tab", "client.tab.close")
-- tmux's Prefix Q killed the whole server. The closest Rex equivalent that
-- keeps other sessions is closing this session; Ctrl+Alt+T undoes it.
bind("shift+q", "Close session (Ctrl+Alt+T undoes)", "session.close")

-- Sessions (tmux defaults: s, $)
bind("s", "Switch session", "session.switch")
bind("shift+4", "Rename session", "session.rename")

-- Copy mode (tmux default: [). Rex's copy mode already uses tmux's vi keys
-- (v, V, y, /, n), like mode-keys vi.
bind("[", "Copy mode (vi keys)", "pane.copy_mode.enter")

-- Leave plain Ctrl+letter keys to the terminal, as tmux does. On Windows
-- Rex's defaults take them: Ctrl+D (EOF, nvim half-page), Ctrl+K (nvim
-- Navigator up), Ctrl+P/N (history), Ctrl+F, Ctrl+G and Ctrl+C/V (SIGINT, nvim
-- visual block). Copy and paste stay on Ctrl+Shift+C/V; the actions without a
-- key here are in the command palette. Rex 1.0.2 moved its Ctrl+[/] defaults
-- to Ctrl+Shift+[/], so Escape and nvim tag jump reach the terminal as is.
for _, key in ipairs({
  "ctrl+d", "ctrl+k", "ctrl+p", "ctrl+n", "ctrl+f", "ctrl+g",
  "ctrl+c", "ctrl+v",
}) do
  rex.unbind(key)
end
bind("f", "Go to pane", "pane.go_to")
bind("/", "Find in terminal", "client.find.open")
bind("g", "Go to favorite folder", "client.favorite.goto")

-- Prefix ? lists every prefix binding above in the command palette, where
-- typing filters it and Enter runs the chosen one (tmux: bind ? list-keys).
-- It replaces Rex's key sequence hint pop-up, which is too small for them all.
local key_names = { ["shift+4"] = "$", ["shift+/"] = "?" }

local function key_label(key)
  if key_names[key] then return key_names[key] end
  return (key:gsub("[^+]+", function(part)
    return part:sub(1, 1):upper() .. part:sub(2)
  end))
end

rex.action{
  name     = "prefix_cheatsheet",
  title    = "Ctrl+A Shortcuts…",
  keywords = "cheat sheet keys prefix tmux help",
  run      = function(ctx, args)
    local items = {}
    for _, c in ipairs(cheats) do
      table.insert(items, {
        id = c.key, title = c.desc, detail = "Ctrl+A " .. key_label(c.key),
      })
    end
    local choice = rex.ui.pick{
      title       = "Ctrl+A shortcuts",
      placeholder = "Filter shortcuts; Enter runs one",
      items       = items,
    }
    if choice == nil then return end
    for _, c in ipairs(cheats) do
      if c.key == choice then
        rex.client.queue(c.action, c.args)
        return
      end
    end
  end,
}
rex.bind(prefix .. ">shift+/", "prefix_cheatsheet")

-- Restart WSL tabs as WSL. After a reboot Rex restores each tab but, with no
-- resume record, starts its own default shell (PowerShell) in it, not the
-- wsl.exe it ran; New Tab's default_shell = wsl (config.ini) doesn't apply.
-- Typing `wsl -d NixOS` in that PowerShell gives a WSL session whose input is
-- mangled on the way in (typed ssh passphrases fail, Ctrl+C echoes ¶). This
-- detect rule records wsl.exe while it runs, so a restart reruns it instead.
rex.set("resume.trust.wsl", {
  command = { "wsl.exe", "--cd", "~", "-e", "sh", "-c", rex.match.any },
  detect  = true,
})
rex.set("resume.trust.wsl_nixos", {
  command = { "wsl.exe", "-d", "NixOS" },
  detect  = true,
})
