local wezterm = require("wezterm")
local act = wezterm.action

local config = wezterm.config_builder()
local is_windows = wezterm.target_triple:find("windows") ~= nil

-- Enable WezTerm's built-in tmux-style multiplexer + workspace bar.
-- Defaults to Windows only so Linux keeps passing Ctrl+a / Alt+hjkl to tmux.
-- Set to `true` if you want to use WezTerm's multiplexer on Linux too.
local use_wezterm_mux = is_windows

-- ---------------------------------------------------------------------------
-- Catppuccin Mocha Palette
-- ---------------------------------------------------------------------------
local C = {
  crust    = "#11111b",
  mantle   = "#181825",
  base     = "#1e1e2e",
  surface0 = "#313244",
  surface1 = "#45475a",
  overlay1 = "#7f849c",
  subtext0 = "#a6adc8",
  text     = "#cdd6f4",
  lavender = "#b4befe",
  blue     = "#89b4fa",
  sapphire = "#74c7ec",
  teal     = "#94e2d5",
  green    = "#a6e3a1",
  peach    = "#fab387",
  mauve    = "#cba6f7",
  red      = "#f38ba8",
}

local LEFT_CAP  = utf8.char(0xe0b6) -- rounded left pill cap
local RIGHT_CAP = utf8.char(0xe0b4) -- rounded right pill cap

-- ---------------------------------------------------------------------------
-- Cross-Platform Appearance
-- ---------------------------------------------------------------------------
config.font = wezterm.font_with_fallback({
  "JetBrains Mono",
  "Symbols Nerd Font Mono",
})
config.font_size = 11
config.color_scheme = "Catppuccin Mocha"
config.audible_bell = "Disabled"

if is_windows then
  config.window_background_opacity = 0.92
  -- Optional on Windows 11: uncomment for frosted acrylic blur behind the opacity
  -- config.win32_system_backdrop = "Acrylic"
  config.window_decorations = "RESIZE"
  config.window_padding = { left = 8, right = 8, top = 6, bottom = 4 }
else
  config.enable_wayland = true
  config.window_background_opacity = 0.9
  config.window_decorations = "NONE"
  config.window_padding = { left = 0, right = 0, top = 0, bottom = 0 }
end

-- ---------------------------------------------------------------------------
-- Tmux-Sessionizer Equivalent (Native Fuzzy Project Workspace Switcher)
-- Scans your project roots and opens/switches to a named WezTerm workspace
-- ---------------------------------------------------------------------------
local function run_sessionizer(window, pane)
  local home = wezterm.home_dir
  local sep = is_windows and "\\" or "/"
  local search_roots = {
    home .. sep .. "IdeaProjects",
    home .. sep .. "projects",
    home .. sep .. "work",
    home .. sep .. "Work",
    home .. sep .. "work" .. sep .. "builds",
    home .. sep .. "personal",
    home .. sep .. "personal" .. sep .. "yt",
    home .. sep .. "Documents",
  }

  local choices = {}
  local seen = {}

  local function add_dir(path)
    if seen[path] then
      return
    end
    seen[path] = true
    local name = path:match("([^/\\]+)$") or path
    local label = name .. "   (" .. path:gsub("^" .. home:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"), "~") .. ")"
    table.insert(choices, { id = path, label = label })
  end

  -- Include dotfiles repo directly if present
  local dotfiles = home .. sep .. "dotfiles"
  if pcall(wezterm.read_dir, dotfiles) then
    add_dir(dotfiles)
  end

  for _, root in ipairs(search_roots) do
    local ok, entries = pcall(wezterm.read_dir, root)
    if ok and entries then
      for _, entry in ipairs(entries) do
        local base = entry:match("([^/\\]+)$") or ""
        if base:sub(1, 1) ~= "." then
          local is_dir = pcall(wezterm.read_dir, entry)
          if is_dir then
            add_dir(entry)
          end
        end
      end
    end
  end

  table.sort(choices, function(a, b)
    return a.label:lower() < b.label:lower()
  end)

  if #choices == 0 then
    add_dir(home)
  end

  window:perform_action(
    act.InputSelector({
      title = "Sessionizer — Pick Project Workspace",
      choices = choices,
      fuzzy = true,
      fuzzy_description = "Workspace > ",
      action = wezterm.action_callback(function(inner_win, inner_pane, id, _)
        if not id then
          return
        end
        local ws_name = (id:match("([^/\\]+)$") or "default"):gsub("%.", "_")
        inner_win:perform_action(
          act.SwitchToWorkspace({
            name = ws_name,
            spawn = { cwd = id },
          }),
          inner_pane
        )
      end),
    }),
    pane
  )
end

-- ---------------------------------------------------------------------------
-- Shell Helpers & Tab Icon Mapping
-- ---------------------------------------------------------------------------
local function process_icon(name)
  local p = (name or ""):lower()
  if p:find("pwsh") or p:find("powershell") then
    return "󰨊"
  elseif p:find("bash") or p:find("zsh") or p:find("sh") then
    return ""
  elseif p:find("wsl") or p:find("ubuntu") or p:find("arch") then
    return ""
  elseif p:find("nvim") or p:find("vim") then
    return ""
  elseif p:find("java") or p:find("mvn") or p:find("gradle") then
    return ""
  elseif p:find("dotnet") then
    return "󰪮"
  elseif p:find("cargo") or p:find("rustc") then
    return ""
  elseif p:find("git") or p:find("lazygit") then
    return ""
  elseif p:find("ssh") then
    return "󰣀"
  elseif p:find("cmd") then
    return ""
  end
  return ""
end

local function clean_process_name(pane_info)
  local proc = pane_info.foreground_process_name or ""
  local name = proc:match("([^/\\]+)$") or ""
  name = name:gsub("%.exe$", "")
  return name
end

local function cwd_basename(pane)
  local ok, cwd = pcall(function()
    return pane:get_current_working_dir()
  end)
  if not ok or not cwd then
    return ""
  end
  local path = type(cwd) == "string" and cwd or (cwd.file_path or "")
  path = path:gsub("[/\\]+$", "")
  return path:match("([^/\\]+)$") or path
end

-- ---------------------------------------------------------------------------
-- Multiplexer & Pretty Catppuccin Workspace Bar
-- ---------------------------------------------------------------------------
if not use_wezterm_mux then
  config.enable_tab_bar = false
else
  if is_windows then
    config.default_prog = { "powershell.exe", "-NoLogo" }
    config.launch_menu = {
      { label = "PowerShell", args = { "powershell.exe", "-NoLogo" } },
      { label = "Git Bash", args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-i", "-l" } },
      { label = "WSL", args = { "cmd.exe", "/c", "wsl.exe || (echo. & echo WSL is not installed yet. Run: wsl --install & pause)" } },
      { label = "Command Prompt", args = { "cmd.exe" } },
    }
  end

  -- Always-visible Catppuccin Mocha bottom workspace bar (tmux style)
  config.enable_tab_bar = true
  config.hide_tab_bar_if_only_one_tab = false
  config.use_fancy_tab_bar = false
  config.tab_bar_at_bottom = true
  config.tab_max_width = 32
  config.show_new_tab_button_in_tab_bar = false
  config.status_update_interval = 500

  config.colors = {
    tab_bar = {
      background = C.crust,
      active_tab = { bg_color = C.blue, fg_color = C.crust, intensity = "Bold" },
      inactive_tab = { bg_color = C.surface0, fg_color = C.subtext0 },
      inactive_tab_hover = { bg_color = C.surface1, fg_color = C.text },
      new_tab = { bg_color = C.crust, fg_color = C.overlay1 },
      new_tab_hover = { bg_color = C.surface0, fg_color = C.text },
    },
  }

  -- Left & Right Status Pills (Workspace + Mode indicator | CWD + Clock)
  wezterm.on("update-status", function(window, pane)
    local workspace = window:active_workspace()
    local mode_bg = C.mauve
    local mode_icon = ""
    local mode_text = workspace

    if window:leader_is_active() then
      mode_bg = C.peach
      mode_icon = "󰘳"
      mode_text = "LEADER"
    elseif window:active_key_table() == "copy_mode" then
      mode_bg = C.green
      mode_icon = "󰆏"
      mode_text = "COPY"
    elseif window:active_key_table() == "resize_pane" then
      mode_bg = C.sapphire
      mode_icon = "󰩨"
      mode_text = "RESIZE"
    end

    window:set_left_status(wezterm.format({
      { Background = { Color = C.crust } },
      { Foreground = { Color = mode_bg } },
      { Text = " " .. LEFT_CAP },
      { Background = { Color = mode_bg } },
      { Foreground = { Color = C.crust } },
      { Attribute = { Intensity = "Bold" } },
      { Text = mode_icon .. " " .. mode_text },
      { Attribute = { Intensity = "Normal" } },
      { Background = { Color = C.crust } },
      { Foreground = { Color = mode_bg } },
      { Text = RIGHT_CAP .. " " },
    }))

    local right = {}
    local dir = cwd_basename(pane)
    if dir ~= "" then
      table.insert(right, { Background = { Color = C.crust } })
      table.insert(right, { Foreground = { Color = C.teal } })
      table.insert(right, { Text = LEFT_CAP })
      table.insert(right, { Background = { Color = C.teal } })
      table.insert(right, { Foreground = { Color = C.crust } })
      table.insert(right, { Text = "󰉋 " })
      table.insert(right, { Background = { Color = C.surface0 } })
      table.insert(right, { Foreground = { Color = C.text } })
      table.insert(right, { Text = " " .. dir })
      table.insert(right, { Background = { Color = C.crust } })
      table.insert(right, { Foreground = { Color = C.surface0 } })
      table.insert(right, { Text = RIGHT_CAP .. " " })
    end

    local time = wezterm.strftime("%H:%M")
    table.insert(right, { Background = { Color = C.crust } })
    table.insert(right, { Foreground = { Color = C.lavender } })
    table.insert(right, { Text = LEFT_CAP })
    table.insert(right, { Background = { Color = C.lavender } })
    table.insert(right, { Foreground = { Color = C.crust } })
    table.insert(right, { Text = "󰥔 " })
    table.insert(right, { Background = { Color = C.surface0 } })
    table.insert(right, { Foreground = { Color = C.text } })
    table.insert(right, { Text = " " .. time })
    table.insert(right, { Background = { Color = C.crust } })
    table.insert(right, { Foreground = { Color = C.surface0 } })
    table.insert(right, { Text = RIGHT_CAP .. " " })

    window:set_right_status(wezterm.format(right))
  end)

  -- Rounded Pill Tabs with 1-based Index (matching tmux base-index 1) & Icons
  wezterm.on("format-tab-title", function(tab, _, _, _, hover, max_width)
    local index = tab.tab_index + 1
    local pane = tab.active_pane
    local proc = clean_process_name(pane)
    local icon = process_icon(proc)

    local title = tab.tab_title
    if not title or #title == 0 then
      title = proc ~= "" and proc or pane.title
    end

    local zoomed = ""
    for _, p in ipairs(tab.panes) do
      if p.is_zoomed then
        zoomed = " 󰁌"
        break
      end
    end

    local badge_bg = tab.is_active and C.blue or (hover and C.overlay1 or C.surface1)
    local badge_fg = tab.is_active and C.crust or C.text
    local body_bg  = tab.is_active and C.surface1 or (hover and C.surface1 or C.surface0)
    local body_fg  = tab.is_active and C.text or C.subtext0

    local trimmed = wezterm.truncate_right(title, math.max(8, max_width - 9))

    return {
      { Background = { Color = C.crust } },
      { Foreground = { Color = badge_bg } },
      { Text = LEFT_CAP },
      { Background = { Color = badge_bg } },
      { Foreground = { Color = badge_fg } },
      { Attribute = { Intensity = tab.is_active and "Bold" or "Normal" } },
      { Text = tostring(index) .. " " },
      { Background = { Color = body_bg } },
      { Foreground = { Color = body_fg } },
      { Text = " " .. icon .. " " .. trimmed .. zoomed },
      { Attribute = { Intensity = "Normal" } },
      { Background = { Color = C.crust } },
      { Foreground = { Color = body_bg } },
      { Text = RIGHT_CAP .. " " },
    }
  end)

  -- Mouse drag auto-copies to clipboard (matches tmux MouseDragEnd1Pane)
  config.mouse_bindings = {
    {
      event = { Up = { streak = 1, button = "Left" } },
      mods = "NONE",
      action = act.CompleteSelection("ClipboardAndPrimarySelection"),
    },
  }

  -- Prefix: Ctrl+a (matches tmux.conf)
  config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 1000 }

  config.keys = {
    -- Send literal Ctrl+a (Ctrl+a twice)
    { key = "a", mods = "LEADER|CTRL", action = act.SendKey({ key = "a", mods = "CTRL" }) },

    -- Split panes using | and - (handles both US & ISO keyboards)
    { key = "|", mods = "LEADER", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
    { key = "|", mods = "LEADER|SHIFT", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
    { key = "-", mods = "LEADER", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },

    -- Pane navigation without prefix: Alt+hjkl and Alt+Arrows
    { key = "h", mods = "ALT", action = act.ActivatePaneDirection("Left") },
    { key = "j", mods = "ALT", action = act.ActivatePaneDirection("Down") },
    { key = "k", mods = "ALT", action = act.ActivatePaneDirection("Up") },
    { key = "l", mods = "ALT", action = act.ActivatePaneDirection("Right") },
    { key = "LeftArrow", mods = "ALT", action = act.ActivatePaneDirection("Left") },
    { key = "DownArrow", mods = "ALT", action = act.ActivatePaneDirection("Down") },
    { key = "UpArrow", mods = "ALT", action = act.ActivatePaneDirection("Up") },
    { key = "RightArrow", mods = "ALT", action = act.ActivatePaneDirection("Right") },

    -- Pane resize mode (<leader> R then h/j/k/l, Esc to exit)
    {
      key = "R",
      mods = "LEADER|SHIFT",
      action = act.ActivateKeyTable({ name = "resize_pane", one_shot = false }),
    },

    -- Tabs / Windows (full tmux parity)
    { key = "c", mods = "LEADER", action = act.SpawnTab("CurrentPaneDomain") },
    { key = "x", mods = "LEADER", action = act.CloseCurrentPane({ confirm = true }) },
    { key = "&", mods = "LEADER|SHIFT", action = act.CloseCurrentTab({ confirm = true }) },
    { key = "z", mods = "LEADER", action = act.TogglePaneZoomState },
    { key = "n", mods = "LEADER", action = act.ActivateTabRelative(1) },
    { key = "p", mods = "LEADER", action = act.ActivateTabRelative(-1) },
    {
      key = ",",
      mods = "LEADER",
      action = act.PromptInputLine({
        description = "Rename current tab:",
        action = wezterm.action_callback(function(window, _, line)
          if line then
            window:active_tab():set_title(line)
          end
        end),
      }),
    },

    -- Workspaces / Sessions (tmux-sessionizer & tmux session parity)
    { key = "f", mods = "LEADER", action = wezterm.action_callback(run_sessionizer) },
    { key = "w", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
    { key = "(", mods = "LEADER|SHIFT", action = act.SwitchWorkspaceRelative(-1) },
    { key = ")", mods = "LEADER|SHIFT", action = act.SwitchWorkspaceRelative(1) },
    {
      key = "$",
      mods = "LEADER|SHIFT",
      action = act.PromptInputLine({
        description = "Rename current workspace:",
        action = wezterm.action_callback(function(window, _, line)
          if line and #line > 0 then
            wezterm.mux.rename_workspace(window:active_workspace(), line)
          end
        end),
      }),
    },

    -- SSH domains (<leader> F, replaces tmux ssh-manager)
    { key = "F", mods = "LEADER|SHIFT", action = act.ShowLauncherArgs({ flags = "FUZZY|DOMAINS" }) },

    -- Quick run splits (<leader> S = dotnet run, <leader> C = cargo run)
    {
      key = "S",
      mods = "LEADER|SHIFT",
      action = act.SplitPane({
        direction = "Down",
        size = { Percent = 30 },
        command = { args = is_windows and { "powershell.exe", "-NoExit", "-Command", "dotnet run" } or { "dotnet", "run" } },
      }),
    },
    {
      key = "C",
      mods = "LEADER|SHIFT",
      action = act.SplitPane({
        direction = "Down",
        size = { Percent = 30 },
        command = { args = is_windows and { "powershell.exe", "-NoExit", "-Command", "cargo run" } or { "cargo", "run" } },
      }),
    },

    -- Vi copy mode & reload config
    { key = "[", mods = "LEADER", action = act.ActivateCopyMode },
    { key = "r", mods = "LEADER", action = act.ReloadConfiguration },

    -- Shell switcher: fuzzy picker (<leader>s / Ctrl+Shift+L) & no-Shift direct tabs
    {
      key = "s",
      mods = "LEADER",
      action = wezterm.action_callback(function(window, pane)
        local shells = {
          { id = "pwsh", label = "󰨊  PowerShell" },
          { id = "gitbash", label = "  Git Bash" },
          { id = "wsl", label = "  WSL" },
          { id = "cmd", label = "  Command Prompt" },
        }
        local cmds = {
          pwsh = { args = { "powershell.exe", "-NoLogo" } },
          gitbash = { args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-i", "-l" } },
          wsl = { args = { "cmd.exe", "/c", "wsl.exe || (echo. & echo WSL is not installed yet. Run: wsl --install & pause)" } },
          cmd = { args = { "cmd.exe" } },
        }
        window:perform_action(
          act.InputSelector({
            title = "Switch Shell (Opens New Tab)",
            choices = shells,
            fuzzy = true,
            fuzzy_description = "Shell > ",
            action = wezterm.action_callback(function(inner_win, inner_pane, id, _)
              if id and cmds[id] then
                inner_win:perform_action(act.SpawnCommandInNewTab(cmds[id]), inner_pane)
              end
            end),
          }),
          pane
        )
      end),
    },
    { key = "g", mods = "LEADER", action = act.SpawnCommandInNewTab({ args = { "C:\\Program Files\\Git\\bin\\bash.exe", "-i", "-l" } }) },
    { key = "u", mods = "LEADER", action = act.SpawnCommandInNewTab({ args = { "cmd.exe", "/c", "wsl.exe || (echo. & echo WSL is not installed yet. Run: wsl --install & pause)" } }) },
    { key = "t", mods = "LEADER", action = act.SpawnCommandInNewTab({ args = { "powershell.exe", "-NoLogo" } }) },
    { key = "l", mods = "CTRL|SHIFT", action = act.ShowLauncherArgs({ flags = "FUZZY|LAUNCH_MENU_ITEMS" }) },
  }

  -- 1-based tab switching (<leader>1 .. <leader>9, matching tmux base-index 1)
  for i = 1, 9 do
    table.insert(config.keys, {
      key = tostring(i),
      mods = "LEADER",
      action = act.ActivateTab(i - 1),
    })
  end

  -- Key tables: resize_pane & Vi copy_mode (y copies to clipboard and exits)
  config.key_tables = {
    resize_pane = {
      { key = "h", action = act.AdjustPaneSize({ "Left", 3 }) },
      { key = "j", action = act.AdjustPaneSize({ "Down", 3 }) },
      { key = "k", action = act.AdjustPaneSize({ "Up", 3 }) },
      { key = "l", action = act.AdjustPaneSize({ "Right", 3 }) },
      { key = "LeftArrow", action = act.AdjustPaneSize({ "Left", 3 }) },
      { key = "DownArrow", action = act.AdjustPaneSize({ "Down", 3 }) },
      { key = "UpArrow", action = act.AdjustPaneSize({ "Up", 3 }) },
      { key = "RightArrow", action = act.AdjustPaneSize({ "Right", 3 }) },
      { key = "Escape", action = "PopKeyTable" },
      { key = "Enter", action = "PopKeyTable" },
    },
  }

  if wezterm.gui then
    local copy_mode = wezterm.gui.default_key_tables().copy_mode
    table.insert(copy_mode, {
      key = "y",
      mods = "NONE",
      action = act.Multiple({
        act.CopyTo("ClipboardAndPrimarySelection"),
        act.CopyMode("Close"),
      }),
    })
    config.key_tables.copy_mode = copy_mode
  end
end

return config
