local wezterm = require("wezterm")
local act = wezterm.action

local config = wezterm.config_builder()
local is_windows = wezterm.target_triple:find("windows") ~= nil

-- ---------------------------------------------------------------------------
-- Shared Cross-Platform Appearance (from your dotfiles .wezterm.lua)
-- ---------------------------------------------------------------------------
-- WezTerm bundles both JetBrains Mono and Symbols Nerd Font Mono built-in,
-- so this works identically on Windows and Linux with zero external font installs.
config.font = wezterm.font_with_fallback({
  "JetBrains Mono",
  "Symbols Nerd Font Mono",
})
config.font_size = 11
config.color_scheme = "Catppuccin Mocha"
config.window_background_opacity = 0.92
-- Optional on Windows 11: uncomment for frosted acrylic blur behind the opacity
-- if is_windows then config.win32_system_backdrop = "Acrylic" end

-- Clean borderless resize (matches your i3 setup).
-- On Windows, swap to "INTEGRATED_BUTTONS|RESIZE" if you want a draggable bar.
config.window_decorations = "RESIZE"
config.audible_bell = "Disabled"

-- ---------------------------------------------------------------------------
-- OS-Specific Behavior
--   Linux:   Keep minimal & pass Ctrl+a / Alt+hjkl through to tmux
--   Windows: Native tmux-style multiplexer (ported from your tmux.conf)
-- ---------------------------------------------------------------------------
if not is_windows then
  config.enable_tab_bar = false
else
  -- Shell: Windows PowerShell by default (switch to pwsh.exe if you install PS 7,
  -- or wsl.exe if you want to land directly in WSL).
  config.default_prog = { "powershell.exe", "-NoLogo" }

  config.launch_menu = {
    { label = "PowerShell", args = { "powershell.exe", "-NoLogo" } },
    { label = "Git Bash", args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-l" } },
    { label = "WSL", args = { "wsl.exe" } },
    { label = "Command Prompt", args = { "cmd.exe" } },
  }

  -- Retro tmux-like tab bar at the bottom, hidden when only 1 tab is open
  config.enable_tab_bar = true
  config.hide_tab_bar_if_only_one_tab = true
  config.use_fancy_tab_bar = false
  config.tab_bar_at_bottom = true

  -- Prefix: Ctrl+a (matches your tmux.conf)
  config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 1000 }

  config.keys = {
    -- Send literal Ctrl+a (Ctrl+a twice)
    { key = "a", mods = "LEADER|CTRL", action = act.SendKey({ key = "a", mods = "CTRL" }) },

    -- Split panes using | and - (matches your tmux.conf; handles both US & ISO layouts)
    { key = "|", mods = "LEADER", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
    { key = "|", mods = "LEADER|SHIFT", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
    { key = "-", mods = "LEADER", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },

    -- Pane navigation without prefix: Alt+hjkl and Alt+Arrows (matches tmux.conf)
    { key = "h", mods = "ALT", action = act.ActivatePaneDirection("Left") },
    { key = "j", mods = "ALT", action = act.ActivatePaneDirection("Down") },
    { key = "k", mods = "ALT", action = act.ActivatePaneDirection("Up") },
    { key = "l", mods = "ALT", action = act.ActivatePaneDirection("Right") },
    { key = "LeftArrow", mods = "ALT", action = act.ActivatePaneDirection("Left") },
    { key = "DownArrow", mods = "ALT", action = act.ActivatePaneDirection("Down") },
    { key = "UpArrow", mods = "ALT", action = act.ActivatePaneDirection("Up") },
    { key = "RightArrow", mods = "ALT", action = act.ActivatePaneDirection("Right") },

    -- Tabs / Windows (tmux-style: c = new, x = close pane, n/p = next/prev, 1-9 = index)
    { key = "c", mods = "LEADER", action = act.SpawnTab("CurrentPaneDomain") },
    { key = "x", mods = "LEADER", action = act.CloseCurrentPane({ confirm = true }) },
    { key = "z", mods = "LEADER", action = act.TogglePaneZoomState },
    { key = "n", mods = "LEADER", action = act.ActivateTabRelative(1) },
    { key = "p", mods = "LEADER", action = act.ActivateTabRelative(-1) },

    -- Vi copy mode & reload config (matches tmux.conf)
    { key = "[", mods = "LEADER", action = act.ActivateCopyMode },
    { key = "r", mods = "LEADER", action = act.ReloadConfiguration },

    -- Shell switcher: fuzzy picker (<leader>s / <leader>f) & direct new-tab shortcuts
    { key = "s", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|LAUNCH_MENU_ITEMS" }) },
    { key = "f", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|LAUNCH_MENU_ITEMS|WORKSPACES" }) },
    { key = "P", mods = "LEADER|SHIFT", action = act.SpawnCommandInNewTab({ label = "PowerShell", args = { "powershell.exe", "-NoLogo" } }) },
    { key = "G", mods = "LEADER|SHIFT", action = act.SpawnCommandInNewTab({ label = "Git Bash", args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-l" } }) },
    { key = "W", mods = "LEADER|SHIFT", action = act.SpawnCommandInNewTab({ label = "WSL", args = { "wsl.exe" } }) },
  }

  -- 1-based tab switching (<leader>1 .. <leader>9, matching tmux base-index 1)
  for i = 1, 9 do
    table.insert(config.keys, {
      key = tostring(i),
      mods = "LEADER",
      action = act.ActivateTab(i - 1),
    })
  end
end

return config
