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

local function bind(key, action, args)
  rex.bind(prefix .. ">" .. key, action, args)
end

-- Prefix Ctrl+A sends Ctrl+A to the terminal (tmux: bind C-a send-prefix)
bind("ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- Vim-like splits (tmux: bind v split-window -h, bind x split-window -v)
bind("v", "pane.split", { direction = "right" })
bind("x", "pane.split", { direction = "down" })

-- Move between panes with vi keys or arrows (tmux: select-pane -L/-D/-U/-R)
for key, direction in pairs({
  h = "left", j = "down", k = "up", l = "right",
  left = "left", down = "down", up = "up", right = "right",
}) do
  bind(key, "pane.focus", { direction = direction })
end
bind("o", "pane.focus_next")

-- Resize panes (tmux: bind -r C-h/C-j/C-k/C-l resize-pane). Rex has no
-- repeat flag, so each press needs the prefix; Prefix R enters a resize mode
-- where H/J/K/L (or Ctrl+H/J/K/L) repeat until Esc or Enter.
rex.mode("resize", { exclusive = true }) -- keys it doesn't bind do nothing
bind("r", "client.mode.enter", { name = "resize" })
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  bind("ctrl+" .. key, "pane.resize", { direction = direction })
  rex.bind("resize/" .. key, "pane.resize", { direction = direction })
  rex.bind("resize/ctrl+" .. key, "pane.resize", { direction = direction })
end
rex.bind("resize/enter", "client.mode.exit")

-- Zoom a pane (tmux default: z)
bind("z", "pane.zoom")

-- Tabs (tmux defaults: c, n, p, 1-9, comma, w; plus the S-Left/S-Right binds)
bind("c", "client.tab.new")
bind("n", "client.tab.next")
bind("p", "client.tab.previous")
rex.bind("shift+right", "client.tab.next")
rex.bind("shift+left", "client.tab.previous")
bind(",", "client.tab.rename")
bind("w", "client.tab.switch")
-- Rex numbers tabs from 1 (tmux's default base-index is 0)
for i = 1, 9 do
  bind(tostring(i), "client.tab.goto", { index = i })
end

-- Close a tab (tmux: bind q confirm kill-window). Rex asks first while
-- warn_before_closing_tabs is on (the default).
bind("q", "client.tab.close")
-- tmux's Prefix Q killed the whole server. The closest Rex equivalent that
-- keeps other sessions is closing this session; Ctrl+Alt+T undoes it.
bind("shift+q", "session.close")

-- Sessions (tmux defaults: s, $)
bind("s", "session.switch")
bind("shift+4", "session.rename")

-- Copy mode (tmux default: [). Rex's copy mode already uses tmux's vi keys
-- (v, V, y, /, n), like mode-keys vi.
bind("[", "pane.copy_mode.enter")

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
bind("f", "pane.go_to")
bind("/", "client.find.open")
bind("g", "client.favorite.goto")
