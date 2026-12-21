local wezterm = require("wezterm")
local sessions = wezterm.plugin.require("https://github.com/sravioli/harbor.wz")
local ssh = wezterm.plugin.require("https://github.com/DavidRR-F/smart_ssh.wezterm")

sessions.setup({
	sources = {
		zoxide = {
			path = "/usr/bin/zoxide",
		},
	},
	keybinds = nil,
})

local config = wezterm.config_builder()
sessions.apply_to_config(config)
ssh.apply_to_config(config)

config.enable_wayland = true
config.max_fps = 144
config.animation_fps = 144

config.font = wezterm.font("NotoMono Nerd Font")
config.color_scheme = "WezTerm Matugen"

config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = false

config.window_decorations = "NONE"
config.window_background_opacity = 0.9

config.window_frame = {
	font = wezterm.font({ family = "NonoMono Nerd Font", weight = "Bold" }),
	font_size = 12,
	active_titlebar_bg = "rgba(0, 0, 0, 0.9)",
}

wezterm.on("update-right-status", function(window, _)
	window:set_right_status(window:active_workspace())
end)

local function get_current_working_dir(tab)
	local current_dir = tab.active_pane and tab.active_pane.current_working_dir or { file_path = "" }
	local HOME_DIR = string.format("file://%s", os.getenv("HOME"))

	return current_dir == HOME_DIR and "." or string.gsub(current_dir.file_path, "(.*[/\\])(.*)", "%2")
end

wezterm.on("format-tab-title", function(tab, _, _, _, _, _)
	local has_unseen_output = false
	if not tab.is_active then
		for _, pane in ipairs(tab.panes) do
			if pane.has_unseen_output then
				has_unseen_output = true
				break
			end
		end
	end

	local cwd = wezterm.format({
		{ Attribute = { Intensity = "Bold" } },
		{ Text = get_current_working_dir(tab) },
	})

	local title = string.format(" [%s] %s ", tab.tab_index + 1, cwd)

	if has_unseen_output then
		return {
			{ Foreground = { Color = "#f9e2af" } },
			{ Text = title },
		}
	end

	return {
		{ Text = title },
	}
end)

--- Keybinds
config.disable_default_key_bindings = true
local keys = {
	{ key = "c", mods = "CTRL|SHIFT", action = wezterm.action.CopyTo("Clipboard") },
	{ key = "v", mods = "CTRL|SHIFT", action = wezterm.action.PasteFrom("Clipboard") },
	{ key = "f", mods = "CTRL|SHIFT", action = sessions.action.pick() },
	{ key = "s", mods = "CTRL|SHIFT", action = ssh.tab() },
	{ key = "n", mods = "CTRL|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(1) },
	{ key = "p", mods = "CTRL|SHIFT", action = wezterm.action.SwitchWorkspaceRelative(-1) },
	{ key = "t", mods = "CTRL|SHIFT", action = wezterm.action.SpawnTab("CurrentPaneDomain") },
	{ key = "w", mods = "CTRL|SHIFT", action = wezterm.action.CloseCurrentTab({ confirm = true }) },
	{ key = "Tab", mods = "CTRL|SHIFT", action = wezterm.action.ActivateTabRelative(-1) },
	{ key = "Tab", mods = "CTRL", action = wezterm.action.ActivateTabRelative(1) },
	{ key = '"', mods = "CTRL|SHIFT|ALT", action = wezterm.action.SplitVertical({ domain = "CurrentPaneDomain" }) },
	{ key = "%", mods = "CTRL|SHIFT|ALT", action = wezterm.action.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
	{ key = "w", mods = "CTRL|SHIFT|ALT", action = wezterm.action.CloseCurrentPane({ confirm = true }) },
	{ key = "~", mods = "CTRL|SHIFT|ALT", action = wezterm.action.ShowDebugOverlay },
}

for i = 1, 10 do
    local n = i % 10
	table.insert(keys, { key = tostring(n), mods = "CTRL", action = wezterm.action.ActivateTab(i - 1) })
	table.insert(keys, { key = tostring(n), mods = "CTRL|ALT", action = wezterm.action.MoveTab(i - 1) })
end

local direction_keys = { h = "Left", j = "Down", k = "Up", l = "Right" }
for key, direction in pairs(direction_keys) do
	table.insert(keys, { key = key, mods = "CTRL|SHIFT", action = wezterm.action.ActivatePaneDirection(direction) })
end

local function repaint_all_panes(window)
	for _, tab in ipairs(window:mux_window():tabs()) do
		for _, pane_info in ipairs(tab:panes_with_info()) do
			pane_info.pane:send_text("\x0c")
		end
	end
end

local resize_directions = { h = "Left", j = "Down", k = "Up", l = "Right" }
for key, direction in pairs(resize_directions) do
	table.insert(keys, {
		key = key,
		mods = "CTRL|SHIFT|ALT",
		action = wezterm.action.Multiple({
			wezterm.action.AdjustPaneSize({ direction, 5 }),
			wezterm.action_callback(repaint_all_panes),
		}),
	})
end

table.insert(keys, { key = "z", mods = "CTRL|SHIFT|ALT", action = wezterm.action.TogglePaneZoomState })

config.keys = keys

return config
