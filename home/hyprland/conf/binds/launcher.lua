-- launcher.lua

-- Enter launcher submap
m.bind("!space", hl.dsp.submap("launcher"))

hl.define_submap("launcher", function()
	local function launch(cmd)
		return function()
			hl.dispatch(hl.dsp.exec_cmd(cmd))
			hl.dispatch(hl.dsp.submap("reset"))
		end
	end

	-- m.bind("v", launch("codium"))
	m.bind("b", launch("helium"))
	-- m.bind("p", launch("kitty pwashare start"))
	m.bind("p", launch("kitty bt-send"))
	m.bind("g", launch("godot-newest"))
	m.bind("s", launch("winspy"))
	m.bind("a", launch("audioMover ~/audio ~/audio/output ~/syncthing/media/audio"))
	m.bind("e", launch("thunar"))
	m.bind("c", launch("codium"))
	m.bind("v", launch("void-editor"))
	m.bind(
		"r",
		launch(
			"sh -c 'pkill -9 wl-mirror;wl-mirror --title top test_top&disown;wl-mirror --title bottom test_bottom&disown'"
		)
	)
	m.bind("t", launch("kitty"))
	-- m.bind("x", launch("xdm"))
	m.bind(
		"k",
		launch(
			'sh -c \'sys restart input-manager; nohup sys restart autocorrect >/dev/null 2>&1 & nohup sys restart autoclicker >/dev/null 2>&1 & nohup sys restart macro-recorder >/dev/null 2>&1 & nohup sys restart dynamicRebinds >/dev/null 2>&1 & notify-send "KEY RELOADER" "keys reloaded"\''
		)
	)

	-- Exit on anything not matched
	m.bind("catchall", hl.dsp.submap("reset"))
end)

-- Global launcher (works outside of submap too)
m.bind("^+spc", hl.dsp.exec_cmd("rofi-launcher"))
