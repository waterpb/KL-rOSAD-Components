-- NAV INDEX (tags are truth; line ranges auto-synced by apply_patch.py). Markers use "--" (Lua), not "//".
-- [BOOT] scale, services, single-instance guard, bind/px/new/tween | S, bind(), px(), new(), tween() | deps: none | L28-83
-- [THEME] colors, fonts, panel/inner/outline tokens | WHITE, ACCENT, PANEL, INNER, OUTLINE, F_* | deps: BOOT | L85-140
-- [SETTINGS] settings file load/save | settings, save(), box, fullText | deps: BOOT | L144-179
-- [GUIROOT] ScreenGui root, screenSize, zTop, overFrame | gui, screenSize(), front(), mousePos(), overFrame() | deps: SETTINGS | L181-212
-- [PANELS] panel frame, pop/fade, drag | newPanel(), setTL(), popOpen(), fadeClose(), makeDrag() | deps: GUIROOT | L214-325
-- [WIDGETS] box2, label, icon, inner, window buttons, scrollbar | box2(), label(), inner(), xButton(), minButton(), scrollbar() | deps: PANELS | L327-493
-- [HIGHLIGHT] Lua syntax highlighter | highlight(src, state) | deps: none | L495-564
-- [LOGSTATE] log queue, unread dot | emit(), updateDot(), stamp() | deps: WIDGETS | L566-597
-- [KEEP] keep executor after teleport, auto re-join, server hop | queueSelf(), findServer() | deps: LOGSTATE, SETTINGS | L599-664
-- [EXEC_PANEL] executor panel, title morph, header, window buttons | ex, titleMorph(), minBtn, closeBtn | deps: PANELS, WIDGETS | L666-722
-- [WINMODEL] script model: array of lines, edits, undo / redo, long comment / string state | newDoc(), doc:replace(), doc:step(), doc:slice(), doc:state() | deps: none | L724-838
-- [EDITOR] windowed + culled code editor, whole-script selection (Ctrl+A, drag, shift+click, Ctrl+Home/End) | box, doc, sf, setWindow(), renderSlice(), takeEdit(), syncNative() | deps: EXEC_PANEL, HIGHLIGHT, WINMODEL | L840-1296
-- [EXEC_BTNS] bottom row buttons settings / logs / run | gearBtn, logsBtn, runBtn, dot | deps: EXEC_PANEL | L1298-1331
-- [TABS] script tabs, Chrome style: shrinking equal tabs, drag to reorder, x / middle-click close, double-click rename, + after the last tab, scrolls when crowded | sync(), layout(), addTab(), closeTab(), ex.loadText | deps: EDITOR, EXEC_BTNS | L1333-1784
-- [LOGS] logs panel, log list, LogService hook | logsP, pushLine() | deps: WIDGETS, LOGSTATE | L1786-1878
-- [SETTINGS_UI] settings panel with its toggles | setP | deps: WIDGETS, SETTINGS | L1880-1935
-- [PLACE] open / place panels | place(), toggleLogs(), toggleSettings() | deps: LOGS, SETTINGS_UI | L1937-1962
-- [RUN] run the script | run() | deps: EDITOR | L1964-1982
-- [WINDOW] minimize / restore / close, header drag | minimize(), restore(), closeExecutor(), api | deps: all | L1984-2110
-- [ENTRY] startup | popOpen(ex) | deps: all | L2112-2116

--// >kelsec v1.4 : LocalScript executor (1.1: script tabs, follows rOSAD's accent; 1.2: Chrome-style tabs; 1.3: rOSAD window style, Light theme, window stacking; 1.4: new editor core)
--// All sizes are the deck's 1080p pixels (1 slide inch = 144 px).
--// Save this file as "kelsec.lua" in your executor's workspace folder if you want
--// "Keep executor between sessions" to work (it re-loads that file after a teleport).

-- [BOOT]
-- UI scale: 1 = the deck's size on a 1080p screen. It follows the screen height (laptop, 1440p, 4K and phone get the same relative size), never below 0.8.
-- Text has its own floor (tpx below), so a small screen shrinks the windows but not the letters. Read once at start.
local S = 1
do
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize
	if vp and vp.Y > 100 then S = math.min(math.clamp(vp.Y / 1080, 0.8, 2), math.max((vp.X - 16) / 648, 0.5)) end -- and never wider than the screen
end



local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G

-- only one executor at a time: re-running closes the old one cleanly
if genv.__kelsec then pcall(genv.__kelsec.close, true) end

---------------------------------------------------------------- basics
local conns, alive = {}, true
local function bind(sig, fn)
	local c = sig:Connect(fn)
	conns[#conns + 1] = c
	return c
end

local function px(n) return math.floor(n * S + 0.5) end
local function tpx(n) return math.max(px(n), 14) end -- text size: never under 14 real pixels, whatever the scale
local function V2(x, y) return Vector2.new(x, y) end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

-- ONE easing for every animation: very fast at the start, long slow settle (logarithmic).
-- Exponential is the hardest. Softer options: Quint, Quart, Cubic, Quad, Sine (softest).
local EASE, EASE_DIR = Enum.EasingStyle.Exponential, Enum.EasingDirection.Out
local function tween(o, dur, props, style, dir, delay)
	local t = TweenService:Create(o, TweenInfo.new(dur, style or EASE, dir or EASE_DIR, 0, false, delay or 0), props)
	t:Play()
	return t
end
-- [/BOOT]

-- [THEME]
-- rOSAD dark glass design: near-black surfaces, thin edges, red/pink accent (follows rOSAD's accent through the look bus)
local WHITE = Color3.new(1, 1, 1)
local INK = WHITE -- text on the window itself; dark in the Light theme
local ACCENT = Color3.fromRGB(255, 35, 86)
local CYAN = Color3.fromRGB(0x4F, 0xE3, 0xF0) -- logs: what the executor itself says
local GREEN = Color3.fromRGB(0x15, 0xD9, 0x7C) -- logs: game output
local LOG_TXT = Color3.fromRGB(0xD6, 0xD6, 0xDB)
local LOG_WARN = Color3.fromRGB(0xFF, 0xC9, 0x6B)
local LOG_ERR = Color3.fromRGB(0xFF, 0x6B, 0x6B)

local F_CODE, F_MONO, F_UI = Enum.Font.Code, Enum.Font.RobotoMono, Enum.Font.SourceSans

-- two palettes: New UI (rOSAD dark glass) and Legacy UI (the original Kelsec look). uiMode arrives from rOSAD's look bus.
local THEME_NEW = {
	ACCENT = Color3.fromRGB(255, 35, 86), PANEL = Color3.fromRGB(16, 16, 20), PANEL_T = 0.08, INNER = Color3.fromRGB(21, 21, 26), INNER_T = 0.25,
	OUTLINE = Color3.fromRGB(81, 75, 89), EDGE = Color3.fromRGB(81, 75, 89), BTN_FILL = Color3.fromRGB(37, 36, 43), CTRL_ON = Color3.fromRGB(76, 62, 80),
	CTRL_OFF = Color3.fromRGB(28, 27, 34), BTN_ON = 0.15, BTN_OFF = 0.3, SCROLL = Color3.fromRGB(120, 118, 134), SEL = Color3.fromRGB(0x5A, 0x26, 0x3A),
	R_CTRL = 10, R_PANE = 14, GLASS = true,
}
local THEME_OLD = {
	ACCENT = Color3.fromRGB(255, 255, 0), PANEL = Color3.fromRGB(18, 18, 22), PANEL_T = 0.08, INNER = Color3.fromRGB(26, 26, 30), INNER_T = 0.1,
	OUTLINE = Color3.fromRGB(80, 80, 92), EDGE = Color3.fromRGB(64, 64, 74), BTN_FILL = Color3.fromRGB(30, 30, 36), CTRL_ON = Color3.fromRGB(255, 255, 0),
	CTRL_OFF = Color3.fromRGB(24, 24, 28), BTN_ON = 0.75, BTN_OFF = 0.15, SCROLL = Color3.fromRGB(150, 150, 160), SEL = Color3.fromRGB(60, 60, 90),
	R_CTRL = 4, R_PANE = 6, GLASS = false,
}
-- Light keeps the code and the logs on a dark surface, so the syntax and log colours stay readable
local THEME_LIGHT = table.clone(THEME_NEW)
for k, v in pairs({ PANEL = Color3.fromRGB(247, 247, 249), INNER = Color3.fromRGB(236, 235, 239), OUTLINE = Color3.fromRGB(151, 148, 160), EDGE = Color3.fromRGB(151, 148, 160),
	BTN_FILL = Color3.fromRGB(222, 221, 228), CTRL_OFF = Color3.fromRGB(252, 252, 254), INK = Color3.fromRGB(13, 13, 13), CODE = Color3.fromRGB(24, 24, 30) }) do THEME_LIGHT[k] = v end
local function modeOf(uiMode, theme) return uiMode == "legacy" and "legacy" or theme == "Light" and "light" or "new" end
local THEMES = { new = THEME_NEW, legacy = THEME_OLD, light = THEME_LIGHT }
local kuMode = "new"
do
	local ok, K = pcall(function() return genv.KLOSAD end)
	if ok and K and K.cfg then kuMode = modeOf(K.cfg.uiMode, K.cfg.theme) end
end
local PAL = THEMES[kuMode]
INK = PAL.INK or WHITE
local PANEL, PANEL_T = PAL.PANEL, PAL.PANEL_T
local INNER, INNER_T = PAL.INNER, PAL.INNER_T
local OUTLINE = PAL.OUTLINE
local EDGE = PAL.EDGE
local BTN_FILL, CTRL_ON, CTRL_OFF = PAL.BTN_FILL, PAL.CTRL_ON, PAL.CTRL_OFF
local BTN_ON, BTN_OFF = PAL.BTN_ON, PAL.BTN_OFF
local SCROLL = PAL.SCROLL
local SEL = PAL.SEL
local R_CTRL, R_PANE = PAL.R_CTRL, PAL.R_PANE
if kuMode == "legacy" then ACCENT = PAL.ACCENT end
local repaint = {}
local function repaintAdd(fn) repaint[#repaint + 1] = fn; return fn end
local function ink() -- text on the accent: dark on a light accent, white on a dark one
	local l = 0.2126 * ACCENT.R + 0.7152 * ACCENT.G + 0.0722 * ACCENT.B
	return l > 0.45 and Color3.fromRGB(16, 16, 18) or WHITE
end
-- [/THEME]



-- [SETTINGS]
---------------------------------------------------------------- settings / files
local SETTINGS_FILE, SELF_FILE = "kelsec_settings.json", "kelsec.lua"
local SAMPLE = 'print("Hello, World!")'
local OLD_SAMPLE = 'local Players = game:GetService("Players")\nlocal TeleportService = game:GetService("TeleportService")\n\nlocal player = Players.LocalPlayer\nlocal placeId = game.PlaceId\nlocal jobId = game.JobId'
local settings = { keep = true, sendLogs = false, autoRejoin = false, serverHop = false }

if isfile and readfile then
	pcall(function()
		if isfile(SETTINGS_FILE) then
			for k, v in pairs(HttpService:JSONDecode(readfile(SETTINGS_FILE))) do settings[k] = v end
		end
	end)
end

if settings.code == OLD_SAMPLE then settings.code = nil end -- old starter -> new starter

-- tabs: settings.tabs = { { name, code }, ... }, settings.active = the open one. A file from before the tabs became the first tab.
if type(settings.tabs) ~= "table" or #settings.tabs == 0 then
	settings.tabs = { { name = "Script 1", code = type(settings.code) == "string" and settings.code or SAMPLE } }
end
for i, t in ipairs(settings.tabs) do
	if type(t) ~= "table" then t = {} settings.tabs[i] = t end
	t.name = type(t.name) == "string" and t.name ~= "" and t.name or ("Script " .. i)
	t.code = type(t.code) == "string" and t.code or ""
end
settings.code = nil
settings.active = math.clamp(math.floor(tonumber(settings.active) or 1), 1, #settings.tabs)

local box, doc, fullText -- editor TextBox; doc = the script model, an array of lines (assigned below)
local function save()
	if not writefile then return end
	if fullText then settings.tabs[settings.active].code = fullText() end
	pcall(writefile, SETTINGS_FILE, HttpService:JSONEncode(settings))
end
-- [/SETTINGS]

-- [GUIROOT]
---------------------------------------------------------------- gui root
local gui = new("ScreenGui", {
	Name = HttpService:GenerateGUID(false), ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 100000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)
gui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")

local function screenSize()
	local s = gui.AbsoluteSize
	if s.X < 10 then s = workspace.CurrentCamera.ViewportSize end
	return s
end

local zTop = 1
local function front(p)
	local W = genv.KLWM -- rOSAD's shared window stacking: without it a rOSAD window opened next to Kelsec stayed behind it
	if W then
		p.wm = p.wm or W.reg(gui, p.root)
		return W.raise(p.wm)
	end
	zTop += 1 p.root.ZIndex = zTop
end

local function mousePos() -- GetMouseLocation counts Roblox's top bar, AbsolutePosition does not: a drag selected five lines too low
	return UIS:GetMouseLocation() - GuiService:GetGuiInset()
end
local function overFrame(f)
	local m, p, s = mousePos(), f.AbsolutePosition, f.AbsoluteSize
	return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
end
-- [/GUIROOT]

-- [PANELS]
---------------------------------------------------------------- panels
-- Root (top-left anchored, integer px)
--   Glass   : flat fill, rounded
--   Border  : 1px stroke, rounded
--   Clip    : clips Content while the executor shrinks
--     Content (CanvasGroup) : everything inside the panel, fades as one
local function newPanel(name, w, h, radius)
	local p = { W = px(w), H = px(h), isOpen = false, token = 0, strokeT = 0, tl = V2(0, 0), groups = {} }
	p.root = new("Frame", { Name = name, Size = UDim2.fromOffset(p.W, p.H), BackgroundTransparency = 1, Visible = false }, gui)
	p.glass = new("Frame", { Name = "Glass", Size = UDim2.fromScale(1, 1), BackgroundColor3 = PANEL, BackgroundTransparency = 1, BorderSizePixel = 0 }, p.root)
	p.cGl = new("UICorner", { CornerRadius = UDim.new(0, px(radius)) }, p.glass)
	p.grad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.80, 0.80, 0.88)) }, p.glass) -- subtle glass depth
	p.grad.Enabled = PAL.GLASS
	local border = new("Frame", { Name = "Border", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 100 }, p.root)
	p.cBd = new("UICorner", { CornerRadius = UDim.new(0, px(radius)) }, border)
	p.stroke = new("UIStroke", { Color = OUTLINE, Thickness = 1, Transparency = 1 }, border)
	repaintAdd(function()
		p.glass.BackgroundColor3 = PANEL
		p.cGl.CornerRadius = UDim.new(0, px(R_PANE))
		p.cBd.CornerRadius = UDim.new(0, px(R_PANE))
		p.grad.Enabled = PAL.GLASS
		p.stroke.Color = OUTLINE
		if p.isOpen then p.glass.BackgroundTransparency = PANEL_T end
	end)
	p.clip = new("Frame", { Name = "Clip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 }, p.root)
	p.content = new("CanvasGroup", { Name = "Content", Size = UDim2.fromOffset(p.W, p.H), BackgroundTransparency = 1, GroupTransparency = 1 }, p.clip)
	p.groups[1] = p.content
	p.scale = new("UIScale", {}, p.root)
	return p
end

local function applyPos(p)
	local v = p.tl
	if p.popping then -- scale from the center while popping
		p.root.AnchorPoint = V2(0.5, 0.5)
		p.root.Position = UDim2.fromOffset(v.X + p.root.Size.X.Offset / 2, v.Y + p.root.Size.Y.Offset / 2)
	else
		p.root.AnchorPoint = V2(0, 0)
		p.root.Position = UDim2.fromOffset(v.X, v.Y)
	end
end

local function setTL(p, v)
	local sz = screenSize()
	local w = p.root.Size.X.Offset
	p.tl = V2(math.clamp(math.floor(v.X + 0.5), -(w - 80), sz.X - 80), math.clamp(math.floor(v.Y + 0.5), 0, sz.Y - 36))
	applyPos(p)
end

local function setShown(p, on, dur)
	for _, g in ipairs(p.groups) do tween(g, dur, { GroupTransparency = on and 0 or 1 }) end
	tween(p.stroke, dur, { Transparency = on and p.strokeT or 1 })
	return tween(p.glass, dur, { BackgroundTransparency = on and PANEL_T or 1 })
end

-- opening: pops from small + fades from transparent. closing: fades out.
local function popOpen(p)
	p.token += 1
	local tk = p.token
	p.isOpen = true
	p.popping = true
	p.root.Visible = true
	p.scale.Scale = 0.55
	applyPos(p)
	front(p)
	tween(p.scale, 0.3, { Scale = 1 })
	setShown(p, true, 0.2)
	task.delay(0.34, function()
		if alive and p.token == tk then p.popping = false applyPos(p) end
	end)
end

local function fadeClose(p, cb)
	p.token += 1
	local tk = p.token
	p.isOpen = false
	local t = setShown(p, false, 0.18)
	t.Completed:Connect(function()
		if p.token == tk then
			p.root.Visible = false
			if cb then cb() end
		end
	end)
end

local function makeDrag(handle, get, set, onClick, gate)
	local active, moved, m0, p0 = false, false, nil, nil
	bind(handle.InputBegan, function(i)
		local t = i.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		if gate and not gate() then return end
		active, moved = true, false
		m0, p0 = V2(i.Position.X, i.Position.Y), get()
	end)
	bind(UIS.InputChanged, function(i)
		if not active then return end
		local t = i.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
		local d = V2(i.Position.X, i.Position.Y) - m0
		if not moved and d.Magnitude > 4 then moved = true end
		if moved then set(p0 + d) end
	end)
	bind(UIS.InputEnded, function(i)
		local t = i.UserInputType
		if active and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			active = false
			if not moved and onClick then onClick() end
		end
	end)
end
-- [/PANELS]

-- [WIDGETS]
---------------------------------------------------------------- small widgets
local function box2(parent, x, y, w, h, props)
	props = props or {}
	props.Position = UDim2.fromOffset(px(x), px(y))
	props.Size = UDim2.fromOffset(px(w), px(h))
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end

local function label(parent, text, x, y, w, h, font, size, color, align)
	local l = new("TextLabel", {
		Text = text, Position = UDim2.fromOffset(px(x), px(y)), Size = UDim2.fromOffset(px(w), px(h)),
		BackgroundTransparency = 1, Font = font, TextSize = tpx(size), TextColor3 = color or INK,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 5,
	}, parent)
	if not color then repaintAdd(function() l.TextColor3 = INK end) end
	return l
end

local function fs(pt) return math.floor(pt * 4 / 3 * 1.08 + 0.5) end -- rOSAD point sizes -> design px

-- ">name" window title, the ">" in the accent like every rOSAD window (New UI)
local function titleLabel(parent, name)
	local l = label(parent, name, 14, 11, 160, 18, F_CODE, 16)
	l.RichText = true
	repaintAdd(function() l.Text = PAL.GLASS and ('<font color="#%s">&gt;</font>%s'):format(ACCENT:ToHex(), name) or name end)()
end

-- recessed rounded area used for the editor, log list and settings list
local function inner(parent, x, y, w, h, code) -- code = holds script or log text
	local f = box2(parent, x, y, w, h, { BackgroundColor3 = INNER, BackgroundTransparency = INNER_T, ClipsDescendants = true })
	local c = new("UICorner", { CornerRadius = UDim.new(0, px(12)) }, f)
	repaintAdd(function()
		f.BackgroundColor3 = code and PAL.CODE or INNER
		f.BackgroundTransparency = code and PAL.CODE and 0.04 or INNER_T
		c.CornerRadius = UDim.new(0, px(R_CTRL + 2))
	end)()
	return f
end

-- rOSAD dark glass button: shared corner token, 1px edge; hover lifts the fill and tints the edge toward the accent
local function btn(parent, str, x, y, w, h, fill, tr, cb, pt)
	local b = new("TextButton", {
		Text = str, Font = F_UI, TextSize = tpx(fs(pt or 10.5)), TextColor3 = INK, AutoButtonColor = false, BorderSizePixel = 0,
		BackgroundColor3 = fill or BTN_FILL, BackgroundTransparency = tr or BTN_OFF,
		Position = UDim2.fromOffset(px(x), px(y)), Size = UDim2.fromOffset(px(w), px(h)), ZIndex = 10,
	}, parent)
	b:SetAttribute("base", b.BackgroundTransparency)
	if not fill then b:SetAttribute("autoFill", true) end
	local bc = new("UICorner", { CornerRadius = UDim.new(0, px(R_CTRL)) }, b)
	local function edgeT() return PAL.GLASS and (b:GetAttribute("ctrlFill") and 1 or 0.75) or 0.25 end
	local stroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = edgeT(), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local function look()
		bc.CornerRadius = UDim.new(0, px(R_CTRL))
		stroke.Color, stroke.Transparency = EDGE, edgeT()
		b.TextColor3 = (b:GetAttribute("autoFill") or b:GetAttribute("ctrlFill")) and INK or WHITE
		if b:GetAttribute("autoFill") then b.BackgroundColor3 = BTN_FILL
		elseif b:GetAttribute("ctrlFill") then -- window buttons: plain glyphs in the New UI until you point at them
			b.BackgroundColor3 = PAL.GLASS and BTN_FILL or CTRL_OFF
			b.BackgroundTransparency = PAL.GLASS and 1 or BTN_OFF
			b:SetAttribute("base", PAL.GLASS and 1.1 or BTN_OFF)
		end
	end
	repaintAdd(look)
	b:GetAttributeChangedSignal("ctrlFill"):Connect(look)
	local function shade(d, t) tween(b, t, { BackgroundTransparency = math.clamp(b:GetAttribute("base") - d * (PAL.GLASS and b:GetAttribute("ctrlFill") and 3 or 1), 0, 1) }) end
	local function edge(on) tween(stroke, 0.12, { Color = on and EDGE:Lerp(ACCENT, 0.6) or EDGE, Transparency = on and (PAL.GLASS and 0.4 or 0) or edgeT() }) end
	b.MouseEnter:Connect(function() shade(0.15, 0.1); edge(true) end)
	b.MouseLeave:Connect(function() shade(0, 0.12); edge(false) end)
	b.MouseButton1Down:Connect(function() shade(0.3, 0.05) end)
	b.MouseButton1Click:Connect(function()
		shade(0.15, 0.1)
		if cb then cb(b) end
	end)
	return b
end

-- selected / normal look of a button (the On / Off pairs)
local function fill(b, on)
	b.BackgroundColor3 = on and CTRL_ON or CTRL_OFF
	b.BackgroundTransparency = on and BTN_ON or BTN_OFF
	b:SetAttribute("base", b.BackgroundTransparency)
end

-- window buttons: 28 x 26 boxes centred on cx, cy
local function chromeBtn(parent, str, cx, cy)
	local b = btn(parent, str, cx - 14, cy - 13, 28, 26, CTRL_OFF, BTN_OFF, nil, 13)
	b:SetAttribute("ctrlFill", true)
	return b
end
local function xButton(parent, cx, cy) return chromeBtn(parent, "×", cx, cy) end
local function minButton(parent, cx, cy) return chromeBtn(parent, "–", cx, cy) end

-- custom scrollbar: hidden when not needed, 80% opacity, 50% on hover
local function scrollbar(sf, vertical, host)
	local T, inset = px(10), px(2)
	local track = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(px(2), px(2)), Size = UDim2.new(1, -px(4), 1, -px(4)), ZIndex = 20 }, host)
	local thumb = new("TextButton", {
		Text = "", AutoButtonColor = false, BackgroundColor3 = SCROLL, BackgroundTransparency = 0.2,
		BorderSizePixel = 0, Visible = false, ZIndex = 21,
	}, track)
	repaintAdd(function() thumb.BackgroundColor3 = SCROLL end)
	new("UICorner", { CornerRadius = UDim.new(0, math.floor(T / 2)) }, thumb)
	local dragging, hovering, startMouse, startPos = false, false, 0, 0

	local function dims()
		local c = vertical and sf.AbsoluteCanvasSize.Y or sf.AbsoluteCanvasSize.X
		local v = vertical and sf.AbsoluteWindowSize.Y or sf.AbsoluteWindowSize.X
		local p = vertical and sf.CanvasPosition.Y or sf.CanvasPosition.X
		return c, v, p
	end
	local function refresh()
		local c, v, p = dims()
		if v <= 0 or c <= v + 1 then thumb.Visible = false return end
		thumb.Visible = true
		local frac = math.max(v / c, 0.08)
		local t = math.clamp(p / (c - v), 0, 1) * (1 - frac)
		if vertical then
			thumb.Size = UDim2.new(0, T, frac, 0)
			thumb.Position = UDim2.new(1, -T, t, 0)
		else
			thumb.Size = UDim2.new(frac, 0, 0, T)
			thumb.Position = UDim2.new(t, 0, 1, -T)
		end
	end
	local function shade() tween(thumb, 0.12, { BackgroundTransparency = (hovering or dragging) and 0.5 or 0.2 }) end

	bind(sf:GetPropertyChangedSignal("CanvasPosition"), refresh)
	bind(sf:GetPropertyChangedSignal("AbsoluteCanvasSize"), refresh)
	bind(sf:GetPropertyChangedSignal("AbsoluteWindowSize"), refresh)
	bind(thumb.MouseEnter, function() hovering = true shade() end)
	bind(thumb.MouseLeave, function() hovering = false shade() end)
	bind(thumb.InputBegan, function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = true
			startMouse = vertical and i.Position.Y or i.Position.X
			local _, _, p = dims()
			startPos = p
			shade()
		end
	end)
	bind(UIS.InputChanged, function(i)
		if not dragging then return end
		local t = i.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
		local c, v = dims()
		local frac = math.max(v / c, 0.08)
		local trackLen = vertical and track.AbsoluteSize.Y or track.AbsoluteSize.X
		local scrollable = trackLen * (1 - frac)
		if scrollable <= 0 then return end
		local d = (vertical and i.Position.Y or i.Position.X) - startMouse
		local np = math.clamp(startPos + d / scrollable * (c - v), 0, c - v)
		sf.CanvasPosition = vertical and V2(sf.CanvasPosition.X, np) or V2(np, sf.CanvasPosition.Y)
	end)
	bind(UIS.InputEnded, function(i)
		local t = i.UserInputType
		if dragging and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			dragging = false
			shade()
		end
	end)
	task.defer(refresh)
	return refresh
end
-- [/WIDGETS]

-- [HIGHLIGHT]
---------------------------------------------------------------- lua highlighter
local highlight
do -- the highlighter's tables stay out of the main chunk (Luau allows 200 locals per function)
local function set(t) local s = {} for _, v in ipairs(t) do s[v] = true end return s end
local KW = set({ "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue" })
local BI = set({ "game", "workspace", "script", "self", "shared", "_G", "_VERSION", "task", "table", "string", "math", "os", "debug", "coroutine", "utf8", "bit32", "Instance", "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim", "Enum", "TweenInfo", "Random", "Ray", "Region3", "BrickColor", "Rect", "NumberSequence", "ColorSequence" })
local H = { kw = "#5AA6E0", bi = "#4EC9B0", fn = "#DCDCAA", str = "#CE9178", num = "#B5CEA8", com = "#6A9955" }
local ESC = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

function highlight(src, st) -- st = the long comment / string that is already open at the start (Doc:state)
	local out, n, i = {}, #src, 1
	local function put(col, s)
		if s and s ~= "" then
			s = s:gsub("[&<>\"']", ESC)
			out[#out + 1] = col and ('<font color="' .. col .. '">' .. s .. "</font>") or s
		end
	end
	if st then
		local _, e = src:find(st:sub(2), 1, true)
		put(st:sub(1, 1) == "c" and H.com or H.str, src:sub(1, e or n))
		i = (e or n) + 1
	end
	while i <= n do
		local c = src:sub(i, i)
		if c == "-" and src:sub(i + 1, i + 1) == "-" then
			local eq = src:match("^%-%-%[(=*)%[", i)
			local e
			if eq then
				local _, ce = src:find("]" .. eq .. "]", i, true)
				e = ce or n
			else
				e = (src:find("\n", i, true) or n + 1) - 1
			end
			put(H.com, src:sub(i, e)) i = e + 1
		elseif c == '"' or c == "'" then
			local j = i + 1
			while j <= n do
				local d = src:sub(j, j)
				if d == "\\" then j += 2
				elseif d == c then break
				elseif d == "\n" then j -= 1 break
				else j += 1 end
			end
			local e = math.min(j, n)
			put(H.str, src:sub(i, e)) i = e + 1
		elseif c == "[" and src:match("^%[=*%[", i) then
			local eq = src:match("^%[(=*)%[", i)
			local _, ce = src:find("]" .. eq .. "]", i, true)
			local e = ce or n
			put(H.str, src:sub(i, e)) i = e + 1
		elseif c:match("%d") then
			local w = src:match("^0[xX]%x+", i) or src:match("^%d[%d%.eE]*", i)
			put(H.num, w) i += #w
		elseif c:match("[%a_]") then
			local w = src:match("^[%a_][%w_]*", i)
			local col
			if KW[w] then col = H.kw
			elseif src:match("^%s*%(", i + #w) then col = H.fn
			elseif BI[w] then col = H.bi end
			put(col, w) i += #w
		else
			local w = src:match("^[^%w_\"'%-%[]+", i) or c
			put(nil, w) i += #w
		end
	end
	return table.concat(out)
end
end -- do
-- [/HIGHLIGHT]

-- [LOGSTATE]
---------------------------------------------------------------- logs state (ui built later)
local logsP, setP, ex -- panels
local logSF, logCount, logOrder = nil, 0, 0
local queue, pendingStick = {}, 0
local unreadE, unreadO = 0, 0
local dot
local t0 = os.clock()
local rcon = rconsoleprint

local function stamp()
	local s = math.floor(os.clock() - t0)
	return string.format("%02d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
end

local function updateDot()
	if not dot then return end
	dot.Visible = (unreadE + unreadO) > 0
	dot.BackgroundColor3 = unreadE > 0 and CYAN or GREEN
end

-- byExec = produced by the executor itself (cyan dot); otherwise game output (green dot)
local function emit(msg, color, byExec, silent)
	local line = stamp() .. " " .. tostring(msg)
	queue[#queue + 1] = { line, color or (byExec and CYAN or LOG_TXT) }
	if settings.sendLogs and rcon then pcall(rcon, line .. "\n") end
	if not silent and not (logsP and logsP.isOpen) then
		if byExec then unreadE += 1 else unreadO += 1 end
		updateDot()
	end
end
-- [/LOGSTATE]

-- [KEEP]
---------------------------------------------------------------- keep executor / rejoin
local STUB = [[
local ok, s = pcall(function()
	if isfile and isfile("kelsec_settings.json") then
		return game:GetService("HttpService"):JSONDecode(readfile("kelsec_settings.json"))
	end
end)
if ok and s and s.keep == false then return end
if isfile and isfile("kelsec.lua") then loadstring(readfile("kelsec.lua"))() end
]]
local queued = false
local function queueSelf(verbose)
	if queued then return end
	local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
	if not q then
		if verbose then emit("queue_on_teleport is unavailable here", LOG_WARN, true) end
		return
	end
	if not (isfile and isfile(SELF_FILE)) then
		if verbose then emit('save this script as "' .. SELF_FILE .. '" in your workspace folder to keep it between sessions', LOG_WARN, true) end
		return
	end
	queued = true
	pcall(q, STUB)
end

local function findServer()
	local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"):format(game.PlaceId)
	local req = request or http_request or (syn and syn.request) or (http and http.request)
	local ok, body = pcall(function()
		if req then return req({ Url = url, Method = "GET" }).Body end
		return game:HttpGet(url)
	end)
	if not ok or not body then return end
	local ok2, data = pcall(HttpService.JSONDecode, HttpService, body)
	if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then return end
	local pool = {}
	for _, s in ipairs(data.data) do
		if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers then pool[#pool + 1] = s.id end
	end
	if #pool > 0 then return pool[math.random(#pool)] end
end

local reconnecting = false
bind(GuiService.ErrorMessageChanged, function()
	local msg = GuiService:GetErrorMessage()
	if msg == "" or reconnecting then return end
	emit("Disconnected: " .. msg, LOG_ERR, true)
	if not settings.autoRejoin then return end
	reconnecting = true
	task.delay(20, function() reconnecting = false end)
	save()
	task.spawn(function()
		task.wait(1)
		emit(settings.serverHop and "Server-hopping..." or "Re-joining...", nil, true)
		if settings.keep then queueSelf(false) end
		if settings.serverHop then
			local id = findServer()
			if id then pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, id, player) return end
			emit("No free server found, re-joining instead", LOG_WARN, true)
		end
		pcall(TeleportService.Teleport, TeleportService, game.PlaceId, player)
	end)
end)
-- [/KEEP]

-- [EXEC_PANEL]
---------------------------------------------------------------- EXECUTOR PANEL  (648 x 348)
-- grid: 12px outer margin, 40px header, 28px square window buttons, 36px square bottom buttons
ex = newPanel("Executor", 648, 348, R_PANE)
ex.state, ex.busy = "open", false
ex.tl = V2(px(311), px(244))
do -- on a small screen the start position keeps the whole window in view
	local sz = screenSize()
	ex.tl = V2(math.clamp(ex.tl.X, 0, math.max(sz.X - ex.W - px(12), 0)), math.clamp(ex.tl.Y, 0, math.max(sz.Y - ex.H - px(12), 0)))
end
applyPos(ex)
local EW, EH = ex.W, ex.H
local BW, BH = px(52), px(52) -- minimized bubble, same top-left corner as the panel
local content = ex.content

-- title ">kelsec" built from single chars so it can morph into ">kl"
local titleGroup = new("CanvasGroup", { Name = "TitleGroup", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 5 }, ex.root)
ex.groups[2] = titleGroup
local fsE = px(19) -- same size minimized and not
local function measure(t, size) return TextService:GetTextSize(t, size, F_CODE, V2(10000, 10000)) end
local mE = measure(">", fsE)
local cwE, lhE = math.ceil(mE.X), math.ceil(mE.Y)
local EXP_HOLDER = UDim2.fromOffset(px(14), px(20) - math.floor(lhE / 2))
local MIN_HOLDER = UDim2.fromOffset(math.floor((BW - 3 * cwE) / 2), math.floor((BH - lhE) / 2))
local holder = new("Frame", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Position = EXP_HOLDER }, titleGroup)
local chars = {}
for i, ch in ipairs({ ">", "k", "e", "l", "s", "e", "c" }) do
	chars[i] = new("TextLabel", {
		Text = ch, Font = F_CODE, TextSize = fsE, TextColor3 = i == 1 and ACCENT or INK, BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromOffset(cwE, lhE), Position = UDim2.fromOffset((i - 1) * cwE, 0),
	}, holder)
end
-- minimize: ">" and "k" stay, "e" / "sec" fade out, "l" slides left next to the "k"
local function titleMorph(toMin)
	if toMin then
		tween(holder, 0.22, { Position = MIN_HOLDER })
		tween(chars[4], 0.22, { Position = UDim2.fromOffset(2 * cwE, 0) })
		for _, i in ipairs({ 3, 5, 6, 7 }) do tween(chars[i], 0.12, { TextTransparency = 1 }) end
	else
		tween(holder, 0.3, { Position = EXP_HOLDER })
		tween(chars[4], 0.3, { Position = UDim2.fromOffset(3 * cwE, 0) })
		for _, i in ipairs({ 3, 5, 6, 7 }) do tween(chars[i], 0.18, { TextTransparency = 0 }, nil, nil, 0.14) end
	end
end

repaintAdd(function() for i = 2, #chars do chars[i].TextColor3 = INK end end)
local rule = box2(content, 12, 40, 624, 1, { BackgroundColor3 = EDGE, BackgroundTransparency = 0.6 })
repaintAdd(function() rule.BackgroundColor3 = EDGE end)
local verLbl = label(content, "v1.4", 14 + 7 * cwE / S + 6, 13, 60, 15, F_CODE, 11, Color3.fromRGB(128, 128, 128))
repaintAdd(function() verLbl.TextColor3 = PAL.INK and Color3.fromRGB(107, 103, 103) or PAL.GLASS and Color3.fromRGB(158, 156, 168) or Color3.fromRGB(128, 128, 128) end)()
local header = box2(content, 0, 0, 560, 40, { BackgroundTransparency = 1 })

-- window controls
local minBtn = minButton(content, 590, 20)
local closeBtn = xButton(content, 622, 20)
-- [/EXEC_PANEL]

-- [WINMODEL]
-- the script itself: an array of lines (no Roblox objects, so it runs on its own in a test). A place in the script is (line, byte column).
-- The editor's TextBox only ever holds a few of these lines, so neither the size of the script nor Roblox's 200,000 character limit on
-- TextBox.Text matters.
local Doc = {}
Doc.__index = Doc

local function split(s)
	local t, n = {}, 0
	for line in (s .. "\n"):gmatch("(.-)\n") do
		n += 1
		t[n] = line
	end
	return t
end
-- line ends and tabs the way the editor keeps them (4 spaces, so the monospace caret math stays exact)
local function norm(s) return (s:gsub("\r\n?", "\n"):gsub("\t", "    ")) end

-- the open long comment / string at the end of line s: "c" or "s" plus the bracket that closes it, false = none. st = the same for its start
local function lexLine(s, st)
	local i = 1
	if st then
		local _, e = s:find(st:sub(2), 1, true)
		if not e then return st end
		i = e + 1
	elseif not (s:find("[[", 1, true) or s:find("[=", 1, true)) then
		return false
	end
	while true do
		local p = s:find("[\"'%-%[]", i)
		if not p then return false end
		local c = s:sub(p, p)
		if c == '"' or c == "'" then
			i = p + 1
			while true do
				local q = s:find("[\\" .. c .. "]", i)
				if not q then return false end
				i = q + 1
				if s:sub(q, q) == c then break end
				i += 1 -- the escaped character
			end
		else
			local com = c == "-"
			if com and s:sub(p + 1, p + 1) ~= "-" then
				i = p + 1
			else
				local eq = s:match("^%[(=*)%[", com and p + 2 or p)
				if not eq and com then return false end
				i = p + 1
				if eq then
					local close = "]" .. eq .. "]"
					local _, e = s:find(close, i, true)
					if not e then return (com and "c" or "s") .. close end
					i = e + 1
				end
			end
		end
	end

end

local function newDoc(s) return setmetatable({ lines = split(norm(s)), st = { false }, valid = 1, undo = {}, redo = {} }, Doc) end
function Doc:text() return table.concat(self.lines, "\n") end
function Doc:state(i) -- the long comment / string that is open where line i starts. Worked out once per line, again from an edited line on
	for k = self.valid, i - 1 do self.st[k + 1] = lexLine(self.lines[k], self.st[k]) end
	self.valid = math.max(self.valid, i)
	return self.st[i]
end
function Doc:slice(l1, c1, l2, c2) -- the text from (l1, c1) up to, not including, (l2, c2)
	local L = self.lines
	if l1 == l2 then return L[l1]:sub(c1, c2 - 1) end
	local t = table.move(L, l1, l2, 1, table.create(l2 - l1 + 1))
	t[1], t[#t] = t[1]:sub(c1), L[l2]:sub(1, c2 - 1)
	return table.concat(t, "\n")
end
function Doc:splice(a, n, new) -- puts the lines of new in the place of the n lines from line a; returns those
	local L = self.lines
	local old, m, N = table.move(L, a, a + n - 1, 1, table.create(n)), #new, #L
	if m == n then
		table.move(new, 1, m, a, L)
	else
		local t = table.move(L, 1, a - 1, 1, table.create(N + m - n))
		table.move(new, 1, m, a, t)
		self.lines = table.move(L, a + n, N, a + m, t)
	end
	self.valid = math.min(self.valid, a)
	return old
end
-- replaces (l1, c1) .. (l2, c2) by text and returns where the new text ends. sel = the selection before it { al, ac, cl, cc }, for undo
function Doc:replace(l1, c1, l2, c2, text, sel, now)
	local L = self.lines
	local new, tail = split(text), L[l2]:sub(c2)
	new[1] = L[l1]:sub(1, c1 - 1) .. new[1]
	local el, ec = l1 + #new - 1, #new[#new] + 1
	new[#new] ..= tail
	local old = self:splice(l1, l2 - l1 + 1, new)
	local u = self.undo[#self.undo]
	self.redo = {}
	if u and u.a == l1 and #u.new == 1 and #new == 1 and #old == 1 and u.new[1] == old[1] and now - u.t < 1 then
		u.new, u.to, u.t = new, { el, ec, el, ec }, now -- typing in one go is one undo step
	else
		table.insert(self.undo, { a = l1, old = old, new = new, from = sel, to = { el, ec, el, ec }, t = now })
		if #self.undo > 300 then table.remove(self.undo, 1) end
	end
	return el, ec
end
function Doc:step(back) -- undo (back) / redo: returns the selection to show, nil = nothing to do
	local u = table.remove(back and self.undo or self.redo)
	if not u then return nil end
	self:splice(u.a, back and #u.new or #u.old, back and u.old or u.new)
	u.t = 0 -- typing after this starts its own step
	table.insert(back and self.redo or self.undo, u)
	return back and u.from or u.to
end
-- [/WINMODEL]

-- [EDITOR]
do local function buildEditor() -- its own function = its own 200-local budget, so the editor's locals don't count against the main chunk
local ebox = inner(content, 12, 76, 624, 228, true) -- under the 34px tab strip
local fsC = tpx(15) -- editor text (was 13)
local EW, VH = px(624), px(228) -- editor size
local GUT, VW -- line number column / text area width: setGutter()
local TX, TY = px(10), px(6) -- text origin inside the canvas
local gclip = new("Frame", { BackgroundTransparency = 1, ClipsDescendants = true }, ebox)
local gutter = new("TextLabel", {
	Position = UDim2.fromOffset(0, TY), Size = UDim2.new(1, -px(6), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, Font = F_MONO, TextSize = fsC, TextColor3 = Color3.fromRGB(0x78, 0x78, 0x80),
	TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Text = "1",
}, gclip)
local gline = new("Frame", { Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, ebox)

-- HOW IT WORKS. The script lives in `doc` (an array of lines) and everything you see is drawn from it: colours, numbers, selection, caret,
-- only for the lines in view. The TextBox is invisible and only takes the input. It holds a window of ~180 lines around the view or the
-- caret; whatever the user does to that text is found by comparing it with what we put there, and goes into doc. The selection is kept as
-- places in doc (aL, aC = anchor, cL, cC = caret), so it can span any number of windows.
local sf = new("ScrollingFrame", {
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
	ScrollingDirection = Enum.ScrollingDirection.XY, ElasticBehavior = Enum.ElasticBehavior.Never,
}, ebox)


-- exact font metrics (measured over long strings so rounding can't drift on long lines / many lines)
local ADV = TextService:GetTextSize(("A"):rep(200), fsC, F_MONO, V2(100000, 100000)).X / 200
local PITCH = TextService:GetTextSize(("A\n"):rep(100) .. "A", fsC, F_MONO, V2(100000, 100000)).Y / 101
local lineH = math.floor(PITCH + 0.5)

local function rnd(n) return math.floor(n + 0.5) end


-- lines kept above / below the view, window size that forces a re-cut (a paste), margin before the view reaches the window edge,
-- lines drawn around the view
local WIN_BUF, WIN_MAX, WIN_MARGIN, SLICE_BUF = 80, 400, 30, 8
local ROWS = math.ceil(VH / PITCH) + 1 -- lines in view
-- a longer line (an obfuscated script on one line) is shown shortened: drawing it whole freezes Roblox, and over 200,000 characters it can't be in a TextBox at all
local LINE_MAX, TEXT_MAX = 8000, 190000
local function disp(s) return #s <= LINE_MAX and s or ("%s  --[[ ... %d characters in this line, shortened here ]]"):format(s:sub(1, utf8.offset(s, 0, 201) - 1), #s) end

doc = newDoc(settings.tabs[settings.active].code)
fullText = function() return doc:text() end
box = new("TextBox", {
	AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, ClearTextOnFocus = false, MultiLine = true, TextWrapped = false,
	Font = F_MONO, TextSize = fsC, TextColor3 = WHITE, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, Text = "",
}, sf)
local hl = new("TextLabel", {
	Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, RichText = true,
	Font = F_MONO, TextSize = fsC, TextColor3 = Color3.fromRGB(0xD4, 0xD4, 0xD4), TextWrapped = false,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
}, sf)
local caret = new("Frame", { Name = "Caret", Size = UDim2.fromOffset(2, lineH), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, sf)

local barHost = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, ebox)
scrollbar(sf, true, barHost)
scrollbar(sf, false, barHost)

---------------- state
local aL, aC, cL, cC = 1, 1, 1, 1 -- selection anchor / caret
local winA, winN = 1, 0 -- first line / number of lines in the TextBox
local shown = "" -- the text we last saw in the TextBox
local mirC, mirS = -1, -1 -- TextBox cursor / selection as we last wrote or read them (tells us when the user changed them)

local pressed, dragging, pressAt, dragT = false, false, V2(0, 0), 0
local hold, dirty, follow = 0, false, 0 -- hold: frames we keep re-writing the selection after a command; dirty: redraw; follow: frames we may still need to scroll to the caret
local c0, c1 = 0, -1 -- lines currently drawn
local maxCols, digits = 0, 0
local lastMove, caretOn, queued = os.clock(), false, false
local takeEdit

local function ordered() -- the selection, first place first
	if aL < cL or (aL == cL and aC <= cC) then return aL, aC, cL, cC end
	return cL, cC, aL, aC
end
-- place in the script -> byte in the TextBox (its start / end when the place is outside the window), and back
local function toBox(l, c)
	if l < winA then return 1 end
	if l >= winA + winN then return #shown + 1 end
	local p = 1
	for k = winA, l - 1 do p += #disp(doc.lines[k]) + 1 end
	return p + math.min(c, #disp(doc.lines[l]) + 1) - 1
end
local function fromBox(p)
	for k = winA, winA + winN - 1 do
		local n = #disp(doc.lines[k])
		if p <= n + 1 then return k, math.max(p, 1) end
		p -= n + 1
	end
	local l = winA + winN - 1
	return l, #disp(doc.lines[l]) + 1
end
local function mirror() -- writes the selection into the TextBox (the part that falls inside the window)
	local lc, ls = toBox(cL, cC), toBox(aL, aC)
	box.CursorPosition = lc
	box.SelectionStart = lc == ls and -1 or ls
	mirC, mirS = box.CursorPosition, box.SelectionStart
end

---------------- drawing (only the lines in view)
local function visRange() -- first / last line in view
	local top = math.floor((sf.CanvasPosition.Y - TY) / PITCH) + 1
	return math.clamp(top, 1, #doc.lines), math.clamp(top + ROWS, 1, #doc.lines)
end
local function placeGutter() gutter.Position = UDim2.fromOffset(0, TY + rnd((c0 - 1) * PITCH) - sf.CanvasPosition.Y) end

local function renderSlice(force)
	local vt, vb = visRange()
	if not force and vt >= c0 and vb <= c1 and (c0 == 1 or vt - c0 >= 3) and (c1 == #doc.lines or c1 - vb >= 3) then return end
	c0, c1 = math.max(vt - SLICE_BUF, 1), math.min(vb + SLICE_BUF, #doc.lines)
	local t, nums = table.create(c1 - c0 + 1), table.create(c1 - c0 + 1)
	for k = c0, c1 do t[k - c0 + 1], nums[k - c0 + 1] = disp(doc.lines[k]), k end
	hl.Text = highlight(table.concat(t, "\n"), doc:state(c0))
	hl.Position = UDim2.fromOffset(TX, TY + rnd((c0 - 1) * PITCH))
	gutter.Text = table.concat(nums, "\n")
	placeGutter()
end
-- number column as wide as the longest line number, canvas as big as the whole script
-- shortcut: the canvas can't be taller than about 1M lines (engine float limit), when to upgrade: scale scrolling for bigger scripts
local function layout()
	local d = math.max(4, #tostring(#doc.lines))
	if d ~= digits then
		digits = d
		GUT = math.ceil(d * ADV) + px(10)
		VW = EW - GUT - 1
		gclip.Size, gline.Position = UDim2.new(0, GUT, 1, 0), UDim2.fromOffset(GUT, 0)
		sf.Position, sf.Size = UDim2.fromOffset(GUT + 1, 0), UDim2.new(1, -(GUT + 1), 1, 0)
		box.Size = UDim2.fromOffset(VW - TX, VH - TY)
	end
	box.Position = UDim2.fromOffset(TX, TY + rnd((winA - 1) * PITCH))
	sf.CanvasSize = UDim2.fromOffset(math.max(VW, TX + rnd(maxCols * ADV) + px(24)), 2 * TY + rnd(#doc.lines * PITCH))
end
-- shortcut: between two big changes the canvas width only grows, when to upgrade: keep a per-line length index
local function widest(a, b) for k = a, b do maxCols = math.max(maxCols, math.min(#doc.lines[k], LINE_MAX)) end end

-- puts n lines from line a into the TextBox (clamped) and redraws
local function setWindow(a, n)
	local N = #doc.lines
	a = math.clamp(a, 1, N)
	local b, t, bytes = math.min(a + n - 1, N), {}, 0
	for k = a, b do
		t[#t + 1] = disp(doc.lines[k])
		bytes += #t[#t] + 1
	end
	if bytes > TEXT_MAX and n > ROWS then -- a wall of very long lines: only what is in view, or around the caret
		local vt = visRange()
		return setWindow(cL >= a and cL <= b and not (cL >= vt and cL <= vt + ROWS) and cL or vt, ROWS)
	end
	winA, winN = a, b - a + 1
	local s = table.concat(t, "\n")
	if box.Text ~= s then box.Text = s end
	shown = box.Text
	mirror()
	if box:IsFocused() and not dragging then -- the TextBox only loses focus when neither the caret nor the selection touches the window
		local l1, _, l2 = ordered()
		if l2 < winA or l1 > b then box:ReleaseFocus() end
	end
	layout()
	renderSlice(true)
end
local function around(l) setWindow(l - WIN_BUF, ROWS + 2 * WIN_BUF) end

-- scrolling: keep the view well inside the window, otherwise re-cut it around the view
local function onScroll()
	takeEdit()
	dirty = true -- the selection is only drawn for the lines in view
	local top = math.floor((sf.CanvasPosition.Y - TY) / PITCH) + 1
	if (winA > 1 and top - WIN_MARGIN < winA) or (winA + winN <= #doc.lines and top + ROWS + WIN_MARGIN >= winA + winN) then
		around(top)
	else
		renderSlice(false)
		placeGutter()
	end
end
bind(sf:GetPropertyChangedSignal("CanvasPosition"), onScroll)


local selPool = {}
local function textW(l, c) local s = disp(doc.lines[l]):sub(1, c - 1) return rnd((utf8.len(s) or #s) * ADV) end
local function updateSelection() -- drawn by us, behind the text
	local used = 0
	local l1, s1, l2, s2 = ordered()
	if (box:IsFocused() or dragging) and (l1 ~= l2 or s1 ~= s2) then
		local top, bot = visRange()
		for l = math.max(l1, top), math.min(l2, bot) do
			local x1 = l == l1 and textW(l, s1) or 0
			local x2 = l == l2 and textW(l, s2) or textW(l, 1e6) + px(6) -- the line end is selected too
			if x2 > x1 then
				used += 1
				local f = selPool[used]
				if not f then
					f = new("Frame", { BackgroundColor3 = SEL, BorderSizePixel = 0, ZIndex = 1 }, sf)
					selPool[used] = f
				end
				f.Position = UDim2.fromOffset(TX + x1, TY + rnd((l - 1) * PITCH))
				f.Size = UDim2.fromOffset(x2 - x1, lineH)
				f.Visible = true
			end
		end
	end
	for k = used + 1, #selPool do selPool[k].Visible = false end
end

-- caret: drawn by us (the real one is hidden with the text)
local function updateCaret()
	updateSelection()
	caretOn = box:IsFocused()
	if not caretOn then return end
	caret.Position = UDim2.fromOffset(TX + textW(cL, cC), TY + rnd((cL - 1) * PITCH))
	lastMove = os.clock()
end
local function showCaret() -- scrolls to the caret. Roblox clamps a scroll to the canvas of the last frame, so after a paste it takes a frame or two
	local cx, cy, pos = TX + textW(cL, cC), TY + rnd((cL - 1) * PITCH), sf.CanvasPosition
	local x, y = pos.X, pos.Y
	if cy < y then y = cy elseif cy + lineH > y + VH then y = cy + lineH - VH end
	if cx < x then x = math.max(0, cx - px(20)) elseif cx + px(20) > x + VW then x = cx + px(20) - VW end
	follow = (x == pos.X and y == pos.Y) and 0 or follow - 1
	if follow > 0 then sf.CanvasPosition = V2(x, y) end
end

---------------- the TextBox -> doc
local function syncNative() -- clicking, arrow keys
	if dragging or hold > 0 or not box:IsFocused() then return end
	local cp, ss = box.CursorPosition, box.SelectionStart
	if cp < 1 or (cp == mirC and ss == mirS) then return end
	cL, cC = fromBox(cp)
	if ss == -1 then aL, aC = cL, cC elseif ss ~= mirS then aL, aC = fromBox(ss) end -- an untouched anchor stays where it was (it may be outside the window)
	mirC, mirS = cp, ss
	dirty, follow = true, 8
end
local function ctrlDown()
	local K = Enum.KeyCode
	return UIS:IsKeyDown(K.LeftControl) or UIS:IsKeyDown(K.RightControl) or UIS:IsKeyDown(K.LeftMeta) or UIS:IsKeyDown(K.RightMeta)
end
local function same(a, b) -- how many bytes two strings share at the start
	local lo, hi = 0, math.min(#a, #b)
	while lo < hi do
		local m = (lo + hi + 1) // 2
		if a:sub(1, m) == b:sub(1, m) then lo = m else hi = m - 1 end
	end
	return lo
end
local function sameEnd(a, b, max)
	local lo, hi = 0, max
	while lo < hi do
		local m = (lo + hi + 1) // 2
		if a:sub(-m) == b:sub(-m) then lo = m else hi = m - 1 end
	end
	return lo
end
local function real(l, c) -- a column of a shortened line -> the column in the real one, nil = somewhere inside it
	local s = doc.lines[l]
	if #s <= LINE_MAX or c == 1 then return c end
	return c > #disp(s) and #s + 1 or nil
end
local function edited(l, was) -- after doc changed: the caret is set; re-cut the window when it no longer matches
	local grew = #doc.lines - was
	if grew > WIN_MAX or grew < -WIN_MAX then
		maxCols = 0
		widest(1, #doc.lines)
	else
		widest(math.min(l, cL), cL)
	end
	winN = math.clamp(winN + grew, 1, #doc.lines - math.min(winA, #doc.lines) + 1)
	if l < winA or cL < winA or cL >= winA + winN or winN > WIN_MAX then around(cL) else setWindow(winA, winN) end
	hold, dirty, follow = 0, true, 8
end
-- the user changed the TextBox text (typed, pasted, cut, deleted)
takeEdit = function()
	queued = false
	local t = box.Text
	if t == shown or not alive then return end
	local K = Enum.KeyCode
	if ctrlDown() and (UIS:IsKeyDown(K.Z) or UIS:IsKeyDown(K.Y)) then return setWindow(winA, winN) end -- the TextBox's own undo only knows the window: ours does it
	local old = shown
	local l1, s1, l2, s2 = ordered()
	local from, rest = toBox(l1, s1), #old - toBox(l2, s2) + 1 -- what the selection leaves before / after it in the window
	local typed, native
	if #t >= from - 1 + rest and t:sub(1, from - 1) == old:sub(1, from - 1) and (rest == 0 or t:sub(-rest) == old:sub(-rest)) then
		typed = t:sub(from, #t - rest) -- the selection (which may reach outside the window) was replaced by this
	else -- backspace, delete and the like
		local p = same(old, t)
		local e = sameEnd(old, t, math.min(#old, #t) - p)
		l1, s1 = fromBox(p + 1)
		l2, s2 = fromBox(#old - e + 1)
		typed, native = t:sub(p + 1, #t - e), box.CursorPosition
	end
	local r1, r2 = real(l1, s1), real(l2, s2)
	if not r1 or not r2 then
		emit("That line is too long to edit here: select the whole line to replace it", LOG_WARN, true, true)
		return setWindow(winA, winN)
	end
	local was = #doc.lines
	cL, cC = doc:replace(l1, r1, l2, r2, norm(typed), { aL, aC, cL, cC }, os.clock())
	aL, aC = cL, cC
	if native and native > 0 and not typed:find("[\t\r]") then -- of two equal characters, the cursor knows which one went
		shown, winN = t, winN + #doc.lines - was
		cL, cC = fromBox(native)
		aL, aC = cL, cC
		winN -= #doc.lines - was
	end
	if #doc.lines[cL] > LINE_MAX then cC = #disp(doc.lines[cL]) + 1 aC = cC end
	edited(l1, was)
end
bind(box:GetPropertyChangedSignal("Text"), function()
	if not queued then queued = true task.defer(takeEdit) end
end)
bind(box.FocusLost, function()
	takeEdit()
	caretOn, caret.Visible, pressed, dragging = false, false, false, false
	updateSelection()
	save()
end)

-- the tab strip swaps the whole script through this
ex.loadText = function(text)
	doc = newDoc(text)
	aL, aC, cL, cC, c0, c1, follow, maxCols = 1, 1, 1, 1, 0, -1, 0, 0
	widest(1, #doc.lines)
	sf.CanvasPosition = V2(0, 0)
	setWindow(1, ROWS + 2 * WIN_BUF)
	dirty = true
end

---------------- mouse: drag-select with edge scrolling, shift + click
local function mouseAt(m) -- the place in the script under the mouse
	local ap, as, pos = sf.AbsolutePosition, sf.AbsoluteSize, sf.CanvasPosition
	local y = math.clamp(m.Y - ap.Y, 0, as.Y - 1) + pos.Y - TY
	local x = math.clamp(m.X - ap.X, 0, as.X - 1) + pos.X - TX
	local l = math.clamp(math.floor(y / PITCH) + 1, 1, #doc.lines)
	local s = disp(doc.lines[l])
	local col = math.max(math.floor(x / ADV + 0.5), 0) + 1
	return l, utf8.len(s) and utf8.offset(s, col) or math.min(col, #s + 1)
end

local function dragStep(dt)
	local m, ap, as = mousePos(), sf.AbsolutePosition, sf.AbsoluteSize
	local ox = m.X < ap.X and m.X - ap.X or (m.X > ap.X + as.X and m.X - ap.X - as.X or 0)
	local oy = m.Y < ap.Y and m.Y - ap.Y or (m.Y > ap.Y + as.Y and m.Y - ap.Y - as.Y or 0)
	if ox ~= 0 or oy ~= 0 then -- mouse outside the editor: scroll, faster the farther out and the longer it stays
		dragT += dt
		local k = (1 + math.min(dragT * 3, 30)) * dt
		local mx, pos = sf.AbsoluteCanvasSize - sf.AbsoluteWindowSize, sf.CanvasPosition
		sf.CanvasPosition = V2(
			math.clamp(pos.X + math.clamp(ox * 8, -1500, 1500) * k, 0, math.max(mx.X, 0)),
			math.clamp(pos.Y + math.clamp(oy * 12, -2400, 2400) * k, 0, math.max(mx.Y, 0)))
		onScroll()
	else
		dragT = 0
	end
	cL, cC = mouseAt(m)
	dirty = true
	mirror()
end

local function undoRedo(back) -- a moment later, after the TextBox's own undo
	task.delay(0.05, function()
		if not alive then return end
		takeEdit()
		local was = #doc.lines
		local s = doc:step(back)
		if not s then return end
		aL, aC, cL, cC = s[1], s[2], s[3], s[4]
		edited(math.min(aL, cL), was)
	end)
end

bind(UIS.InputBegan, function(i)
	local t = i.UserInputType
	if t == Enum.UserInputType.MouseButton1 then
		if not overFrame(sf) then return end
		local m, ap, as = mousePos(), sf.AbsolutePosition, sf.AbsoluteSize
		if m.X >= ap.X + as.X - px(14) or m.Y >= ap.Y + as.Y - px(14) then return end -- on a scrollbar
		pressed, pressAt = true, m
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift) then
			-- shift + click: extend the selection from its anchor, however far away (even if scrolling released the focus). No syncNative() here: the TextBox has already moved its caret to the click
			dragging, dragT = true, 0
			cL, cC = mouseAt(m) -- here, not only in dragStep(): a quick click is over before the next frame
			if not box:IsFocused() then box:CaptureFocus() end
		end
	elseif t == Enum.UserInputType.Keyboard and box:IsFocused() and ctrlDown() then
		local K, k = Enum.KeyCode, i.KeyCode
		local shift = UIS:IsKeyDown(K.LeftShift) or UIS:IsKeyDown(K.RightShift)
		if k == K.Z or k == K.Y then return undoRedo(k == K.Z and not shift) end
		syncNative()
		if k == K.A then -- the whole script, not just the window
			local N = #doc.lines
			aL, aC, cL, cC, hold, dirty = 1, 1, N, #disp(doc.lines[N]) + 1, 3, true
			mirror()
		elseif k == K.C or k == K.X then -- copy / cut what is selected when the TextBox doesn't hold all of it
			local l1, s1, l2, s2 = ordered()
			local whole = l1 >= winA and l2 < winA + winN
			for l = l1, whole and l2 or l1 - 1 do whole = whole and #doc.lines[l] <= LINE_MAX end
			local r1, r2 = real(l1, s1), real(l2, s2)
			if whole or not r1 or not r2 then return end
			local clip = setclipboard or toclipboard
			if not clip then return emit("setclipboard is unavailable: copy only gets the part inside the window", LOG_WARN, true, true) end
			local s = doc:slice(l1, r1, l2, r2)
			task.delay(0.05, function() pcall(clip, s) end) -- after the TextBox put its own (window only) copy there
		elseif k == K.Home or k == K.End then -- start / end of the whole script
			local N = #doc.lines
			cL, cC = k == K.Home and 1 or N, k == K.Home and 1 or #disp(doc.lines[N]) + 1
			if not shift then aL, aC = cL, cC end
			around(cL)
			hold, dirty, follow = 2, true, 8
		end
	end
end)
bind(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		pressed = false
		if dragging then
			dragging, hold, dirty = false, 2, true
			mirror()
		end
	end
end)

-- every frame: pick up what the TextBox did, run a drag, redraw caret + selection when they moved, blink the caret
bind(RunService.Heartbeat, function(dt)
	if ex.state ~= "open" then caretOn, caret.Visible = false, false return end
	takeEdit()
	if pressed and not dragging and box:IsFocused() and (mousePos() - pressAt).Magnitude > 4 then
		syncNative() -- the click has put the anchor where it was pressed
		dragging, dragT = true, 0
	end
	if dragging then
		dragStep(dt)
	elseif hold > 0 then
		hold -= 1
		mirror()
		dirty = true
	else
		syncNative()
	end
	if dirty then
		dirty = false
		updateCaret()
	end
	if follow > 0 then showCaret() end
	caret.Visible = caretOn and (os.clock() - lastMove) % 1.06 < 0.53
end)

-- shift + wheel scrolls sideways
bind(UIS.InputChanged, function(i)
	if i.UserInputType == Enum.UserInputType.MouseWheel and UIS:IsKeyDown(Enum.KeyCode.LeftShift) and overFrame(sf) then
		sf.CanvasPosition = V2(math.max(0, sf.CanvasPosition.X - i.Position.Z * 60), sf.CanvasPosition.Y)
	end
end)

widest(1, #doc.lines)
setWindow(1, ROWS + 2 * WIN_BUF)
end
buildEditor()
end -- do
-- [/EDITOR]

-- [EXEC_BTNS]
-- bottom action bar: New UI = grouped bar card (left actions, primary Run anchored right); Legacy = original flat row
local bottomBar = box2(content, 8, 307, 632, 35, { BackgroundColor3 = CTRL_OFF, BackgroundTransparency = BTN_OFF, ZIndex = 1 })
local bottomCorner = new("UICorner", { CornerRadius = UDim.new(0, R_CTRL) }, bottomBar)
local bottomStroke = new("UIStroke", { Color = EDGE, Thickness = 1, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bottomBar)
local gearBtn = btn(content, "Settings", 12, 314, 72, 26)
local logsBtn = btn(content, "Logs", 90, 314, 56, 26)
dot = new("Frame", { Position = UDim2.fromOffset(px(49), px(-3)), Size = UDim2.fromOffset(px(10), px(10)), BackgroundColor3 = GREEN, BorderSizePixel = 0, Visible = false, ZIndex = 12 }, logsBtn)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
local runBtn = btn(content, "Run", 564, 314, 72, 26, ACCENT, 0.08) -- the one primary action: solid accent
runBtn.Font = Enum.Font.SourceSansSemibold
local function btnRepaint()
	local new = PAL.GLASS
	bottomBar.Visible = new
	bottomBar.BackgroundColor3 = CTRL_OFF
	bottomBar.BackgroundTransparency = BTN_OFF
	bottomCorner.CornerRadius = UDim.new(0, R_CTRL)
	bottomStroke.Color = EDGE
	if new then -- New: comfortably spaced group on a bar card
		gearBtn.Position, gearBtn.Size = UDim2.fromOffset(px(16), px(312)), UDim2.fromOffset(px(86), px(26))
		logsBtn.Position, logsBtn.Size = UDim2.fromOffset(px(110), px(312)), UDim2.fromOffset(px(64), px(26))
		runBtn.Position, runBtn.Size = UDim2.fromOffset(px(532), px(312)), UDim2.fromOffset(px(98), px(26))
		dot.Position = UDim2.fromOffset(px(54), px(-3))
	else
		gearBtn.Position, gearBtn.Size = UDim2.fromOffset(px(12), px(314)), UDim2.fromOffset(px(72), px(26))
		logsBtn.Position, logsBtn.Size = UDim2.fromOffset(px(90), px(314)), UDim2.fromOffset(px(56), px(26))
		runBtn.Position, runBtn.Size = UDim2.fromOffset(px(564), px(314)), UDim2.fromOffset(px(72), px(26))
		dot.Position = UDim2.fromOffset(px(49), px(-3))
	end
	runBtn.BackgroundColor3, runBtn.TextColor3 = ACCENT, ink()
end
repaintAdd(btnRepaint)()
repaintAdd(function() chars[1].TextColor3 = ACCENT end)
-- [/EXEC_BTNS]

-- [TABS]
---------------------------------------------------------------- script tabs
-- Chrome-style tabs on rOSAD's button look (3px corners, 1px edge, the open tab filled with the accent).
--   tabs share the width equally and shrink as you add more, down to a minimum; after that the bar scrolls (wheel, or the ‹ › at its ends)
--   the x sits on the right of every tab: always on the open tab, on hover for the others; middle-click closes too
--   a tab with code asks once before closing (the x turns into a red circle, click again within 2 s)
--   drag a tab to reorder it (it opens as you grab it), double-click to rename it in place (Enter keeps, Esc cancels)
--   + sits right after the last tab, right-click a tab for the menu
-- Every colour is read from the theme values above, so the tabs follow ACCENT (and rOSAD's accent through it).
do local function buildTabs() -- its own function = its own 200-local budget: executors that compile without optimisation hit the limit here
	local BAR_Y, VW = 42, 592 -- bar top and the width of its scrolling part (design px)
	local MINW, MAXW, GAPD = 76, 170, 2 -- narrowest / widest tab and the gap between tabs
	local TSIZE = tpx(fs(10.5)) -- same text size as every rOSAD button
	local ON_T = 0.18 -- fill transparency of the open tab
	local list = settings.tabs
	local views = {} -- [tab] = its gui objects
	local armed, clickT, clickAt, menu, catch, press
	local tabW, total = px(MAXW), 0


	local function fadeColor() return PANEL:Lerp(INNER, 0.5) end -- what the bar looks like, so the faded ends blend in

	local bar = inner(content, 12, BAR_Y, 624, 28)
	local strip = new("ScrollingFrame", {
		Position = UDim2.fromOffset(px(3), 0), Size = UDim2.fromOffset(px(VW), px(28)), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None, ZIndex = 6,
	}, bar)

	-- faded ends with a chevron, shown only when there is more to scroll that way
	local function fade(left)
		local f = new("Frame", {
			Position = UDim2.fromOffset(left and px(3) or px(3 + VW - 34), 0), Size = UDim2.fromOffset(px(34), px(28)),
			BackgroundColor3 = fadeColor(), BorderSizePixel = 0, ZIndex = 12, Visible = false,
		}, bar)
		new("UIGradient", { Rotation = left and 0 or 180, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, f)
		local b = new("TextButton", {
			Text = left and "‹" or "›", Font = F_UI, TextSize = tpx(20), TextColor3 = INK, TextTransparency = 0.35, BackgroundTransparency = 1, AutoButtonColor = false,
			Size = UDim2.fromOffset(px(18), px(28)), Position = left and UDim2.new() or UDim2.new(1, -px(18), 0, 0), ZIndex = 13,
		}, f)
		b.MouseEnter:Connect(function() b.TextTransparency = 0 end)
		b.MouseLeave:Connect(function() b.TextTransparency = 0.35 end)
		return f, b
	end
	local fadeL, chevL = fade(true)
	local fadeR, chevR = fade(false)
	local function maxScroll() return math.max(strip.CanvasSize.X.Offset - px(VW), 0) end
	local function edges()
		fadeL.Visible = strip.CanvasPosition.X > 1
		fadeR.Visible = strip.CanvasPosition.X < maxScroll() - 1
	end
	local function nudge(d) tween(strip, 0.25, { CanvasPosition = V2(math.clamp(strip.CanvasPosition.X + d, 0, maxScroll()), 0) }) end
	bind(strip:GetPropertyChangedSignal("CanvasPosition"), edges)
	bind(chevL.MouseButton1Click, function() nudge(-px(180)) end)
	bind(chevR.MouseButton1Click, function() nudge(px(180)) end)

	-- the + : drawn (not a font glyph), so it is always dead centre
	local addB = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.fromOffset(px(24), px(22)), ZIndex = 8 }, bar)
	new("UICorner", { CornerRadius = UDim.new(0, R_CTRL) }, addB)
	local addStroke = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, addB)
	local thick = math.max(2, px(1.5))
	local addH = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px(10), thick), BorderSizePixel = 0, ZIndex = 9 }, addB)
	local addV = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(thick, px(10)), BorderSizePixel = 0, ZIndex = 9 }, addB)
	local addCorner = addB:FindFirstChildOfClass("UICorner")
	local function paintAdd()
		addB.BackgroundColor3, addB.BackgroundTransparency, addStroke.Color = CTRL_OFF, BTN_OFF, EDGE
		addH.BackgroundColor3, addV.BackgroundColor3, chevL.TextColor3, chevR.TextColor3 = INK, INK, INK, INK
		if addCorner then addCorner.CornerRadius = UDim.new(0, R_CTRL) end
		addStroke.Transparency = 0.25
	end
	bind(addB.MouseEnter, function() tween(addB, 0.1, { BackgroundTransparency = math.max(BTN_OFF - 0.15, 0) }) end)
	bind(addB.MouseLeave, function() tween(addB, 0.12, { BackgroundTransparency = BTN_OFF }) end)

	local function stash() list[settings.active].code = fullText() end -- the open tab's text goes back into its slot
	local function closeMenu()
		if menu then menu:Destroy() menu = nil end
		if catch then catch:Destroy() catch = nil end
	end
	local function nextName()
		local used = {}
		for _, t in ipairs(list) do used[t.name] = true end
		local n = #list + 1
		while used["Script " .. n] do n += 1 end
		return "Script " .. n
	end
	local function hasWork(t)
		local code = t == list[settings.active] and fullText() or t.code
		return code:match("%S") ~= nil and code ~= SAMPLE
	end

	---------------- one tab = one set of gui objects that lives as long as the tab (nothing is rebuilt on a click)
	local paint, startRename, askClose, openMenu, switchTo
	local function lines(v, col, tr)
		v.l1.BackgroundColor3, v.l2.BackgroundColor3 = col, col
		v.l1.BackgroundTransparency, v.l2.BackgroundTransparency = tr, tr
	end
	local function makeView(t)
		local v = { hov = 0, base = BTN_OFF }
		v.f = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 8 }, strip)
		v.corner = new("UICorner", { CornerRadius = UDim.new(0, R_CTRL) }, v.f)
		v.stroke = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, v.f)

		v.label = new("TextLabel", {
			Text = t.name, Font = F_UI, TextSize = TSIZE, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(px(10), 0), Size = UDim2.new(1, -px(36), 1, 0), ZIndex = 9,
		}, v.f)
		-- the x: a round hit area with two drawn strokes
		v.x = new("TextButton", {
			Text = "", AutoButtonColor = false, BorderSizePixel = 0, AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -px(4), 0.5, 0),
			Size = UDim2.fromOffset(px(16), px(16)), ZIndex = 10,
		}, v.f)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, v.x)
		for i, rot in ipairs({ 45, -45 }) do
			v["l" .. i] = new("Frame", {
				AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px(8), thick), Rotation = rot, BorderSizePixel = 0, ZIndex = 11,
			}, v.x)
		end
		-- the rename box: an input set into the tab
		v.box = new("TextBox", {
			Visible = false, Font = F_UI, TextSize = TSIZE, TextColor3 = WHITE, ClearTextOnFocus = false, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(px(2), px(2)), Size = UDim2.new(1, -px(4), 1, -px(4)), ZIndex = 12,
		}, v.f)
		new("UIPadding", { PaddingLeft = UDim.new(0, px(8)), PaddingRight = UDim.new(0, px(6)) }, v.box)
		new("UICorner", { CornerRadius = UDim.new(0, 2) }, v.box)
		v.boxStroke = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, v.box)

		local function hover(d)
			v.hov += d
			paint(t, true)
		end
		for _, g in ipairs({ v.f, v.x }) do
			g.MouseEnter:Connect(function() hover(1) end)
			g.MouseLeave:Connect(function() hover(-1) end)
		end
		v.x.MouseEnter:Connect(function() v.overX = true paint(t) end)
		v.x.MouseLeave:Connect(function() v.overX = false paint(t) end)
		v.x.MouseButton1Click:Connect(function() askClose(t) end)
		v.f.MouseButton2Click:Connect(function() openMenu(t) end)
		v.f.InputBegan:Connect(function(i)
			local ty = i.UserInputType
			if v.overX or v.renaming then return end
			if ty == Enum.UserInputType.MouseButton3 then
				askClose(t)
			elseif ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
				press = { t = t, x0 = i.Position.X }
			end
		end)
		v.box.FocusLost:Connect(function(_, input)
			local v2 = views[t]
			if not v2 or not v2.renaming then return end
			v2.renaming = false
			if not (input and input.KeyCode == Enum.KeyCode.Escape) then
				local s = v2.box.Text:gsub("%c", ""):sub(1, 24)
				if s:match("%S") then t.name = s end
			end
			v2.label.Text = t.name
			v2.box.Visible, v2.label.Visible, v2.x.Visible = false, true, true
			save()
		end)
		return v
	end
	local function destroyView(t)
		local v = views[t]
		if v then
			views[t] = nil
			v.f:Destroy()
		end
	end

	function paint(t, soft)
		local v = views[t]
		if not v then return end
		local new = PAL.GLASS
		local on = t == list[settings.active]
		local isArmed = armed == t
		local fg = on and not new and ink() or INK
		v.base = on and (new and 0.8 or ON_T) or BTN_OFF
		local fill = math.max(v.base - (v.hov > 0 and 0.15 or 0), 0) -- rOSAD hover: the fill gets lighter
		v.f.BackgroundColor3 = on and ACCENT or CTRL_OFF
		if soft then tween(v.f, 0.1, { BackgroundTransparency = fill }) else v.f.BackgroundTransparency = fill end
		v.corner.CornerRadius = UDim.new(0, px(new and R_CTRL or 3))
		v.stroke.Color, v.stroke.Transparency = EDGE, on and 0.2 or 0

		v.label.TextColor3 = fg
		v.box.BackgroundColor3, v.box.TextColor3, v.boxStroke.Color = INNER, INK, ACCENT
		v.x.BackgroundColor3 = isArmed and LOG_ERR or fg
		v.x.BackgroundTransparency = isArmed and 0.1 or (v.overX and 0.85 or 1)
		lines(v, isArmed and WHITE or fg, (on or isArmed or v.hov > 0) and 0 or 1)
	end
	local function paintAll()
		for _, t in ipairs(list) do paint(t) end
		paintAdd()
		fadeL.BackgroundColor3, fadeR.BackgroundColor3 = fadeColor(), fadeColor()
	end

	-- positions: equal widths, shrinking to MINW; dragT / slot = the tab being dragged and the slot it hovers (others make room)
	local function layout(animate, dragT, slot)
		local new = PAL.GLASS
		local n, gap, avail = #list, px(new and 4 or GAPD), px(VW)
		tabW = math.clamp(math.floor((avail - gap * (n - 1)) / n), px(MINW), px(MAXW))
		total = n * tabW + gap * (n - 1)
		strip.CanvasSize = UDim2.fromOffset(total, 0)
		local rest = {}
		for _, t in ipairs(list) do
			if t ~= dragT then rest[#rest + 1] = t end
		end
		local r = 0
		for i = 1, n do
			if not (dragT and i == slot) then
				r += 1
				local v = views[rest[r]]
				local pos, size = UDim2.fromOffset((i - 1) * (tabW + gap), px(new and 2 or 3)), UDim2.fromOffset(tabW, px(new and 24 or 22))
				if v.tw then v.tw:Cancel() end
				if animate and v.placed then
					v.tw = tween(v.f, 0.15, { Position = pos, Size = size })
				else
					v.f.Position, v.f.Size = pos, size
				end
				v.placed = true
			end
		end
		local plus = UDim2.fromOffset(px(3) + math.min(total, avail) + px(4), px(new and 3 or 3)) -- right after the last tab, pinned at the end when it scrolls
		if animate then tween(addB, 0.15, { Position = plus }) else addB.Position = plus end
	end
	local function reveal() -- scroll the open tab into view
		local aL = (settings.active - 1) * (tabW + px(GAPD))
		local aR, cx, view = aL + tabW, strip.CanvasPosition.X, px(VW)
		if aL < cx + px(34) then cx = aL - px(38) elseif aR > cx + view - px(34) then cx = aR - view + px(38) end
		tween(strip, 0.2, { CanvasPosition = V2(math.clamp(cx, 0, maxScroll()), 0) })
	end
	local function sync(animate)
		for _, t in ipairs(list) do
			if not views[t] then views[t] = makeView(t) end
		end
		for t in pairs(views) do
			if not table.find(list, t) then destroyView(t) end
		end
		layout(animate)
		paintAll()
		task.defer(function() edges() end)
	end

	---------------- actions
	local function show(i, code) -- open tab i (code = its text when that is not in the slot yet)
		settings.active = i
		ex.loadText(code or list[i].code)
		sync(true)
		task.defer(reveal)
		save()
	end
	switchTo = function(i)
		if i and i ~= settings.active then
			stash()
			show(i)
		end
	end
	local function addTab(name, code, at)
		stash()
		local i = at or #list + 1
		table.insert(list, i, { name = name or nextName(), code = code or "" })
		show(i)
	end
	-- gone = set of tabs to remove; fallback = the index to open when the open tab is among them (Chrome: the neighbour that slides in)
	local function removeTabs(gone, fallback)
		stash()
		local act = list[settings.active]
		for i = #list, 1, -1 do
			if gone[list[i]] then
				destroyView(list[i])
				table.remove(list, i)
			end
		end
		local ai = table.find(list, act)
		if ai then
			settings.active = ai
		else
			settings.active = math.clamp(fallback, 1, #list)
			ex.loadText(list[settings.active].code)
		end
		sync(true)
		task.defer(reveal)
		save()
	end
	local function closeTab(t)
		local i = table.find(list, t)
		if not i then return end
		if #list == 1 then -- the last tab is cleared, never removed
			t.code = ""
			ex.loadText("")
			paintAll()
			return save()
		end
		removeTabs({ [t] = true }, i)
	end
	local function closeOthers(keep)
		local gone = {}
		for _, t in ipairs(list) do
			if t ~= keep then gone[t] = true end
		end
		removeTabs(gone, 1)
	end
	local function closeRight(from)
		local gone, i = {}, table.find(list, from)
		for k = i + 1, #list do gone[list[k]] = true end
		removeTabs(gone, i)
	end
	-- x / middle-click: a tab with code in it asks once (the x turns into a red circle), a second click within 2 s closes it
	askClose = function(t)
		if hasWork(t) and armed ~= t then
			local old = armed
			armed = t
			paint(t)
			if old then paint(old) end
			task.delay(2, function()
				if armed == t then
					armed = nil
					paint(t)
				end
			end)
			return
		end
		armed = nil
		closeTab(t)
	end
	startRename = function(t)
		local v = views[t]
		if not v or v.renaming then return end
		v.renaming = true
		v.box.Text = t.name
		v.box.Visible, v.label.Visible, v.x.Visible = true, false, false
		task.defer(function()
			if v.renaming and v.box.Parent then
				v.box:CaptureFocus()
				v.box.SelectionStart, v.box.CursorPosition = 1, #v.box.Text + 1 -- whole name selected
			end
		end)
	end
	openMenu = function(t)
		closeMenu()
		local i = table.find(list, t)
		local items = {
			{ "Rename", function() startRename(t) end },
			{ "Duplicate", function() addTab(t.name .. " copy", t == list[settings.active] and fullText() or t.code, i + 1) end },
			{ "Close", function() closeTab(t) end },
			{ "Close others", #list > 1 and function() closeOthers(t) end },
			{ "Close to the right", i < #list and function() closeRight(t) end },
		}
		local mx = math.clamp((mousePos().X - content.AbsolutePosition.X) / S, 12, 648 - 152)
		catch = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30 }, content)
		catch.MouseButton1Click:Connect(closeMenu)
		catch.MouseButton2Click:Connect(closeMenu)
		menu = box2(content, mx, BAR_Y + 32, 140, #items * 26 + 8, { BackgroundColor3 = PANEL, BackgroundTransparency = 0.05, ZIndex = 31 })
		new("UICorner", { CornerRadius = UDim.new(0, px(6)) }, menu)
		new("UIStroke", { Color = OUTLINE, Thickness = 1 }, menu)
		for k, it in ipairs(items) do
			local act = it[2]
			local b = btn(menu, it[1], 4, 4 + (k - 1) * 26, 132, 22, nil, nil, act and function()
				closeMenu()
				act()
			end)
			b.TextXAlignment = Enum.TextXAlignment.Left
			new("UIPadding", { PaddingLeft = UDim.new(0, px(10)) }, b)
			if not act then b.TextTransparency = 0.6 end
		end
	end

	---------------- press / drag / click on a tab (one set of global listeners: a drag keeps going when the mouse leaves the tab)
	local function beginDrag(p)
		local i = table.find(list, p.t)
		if i ~= settings.active then
			stash()
			show(i) -- like Chrome, grabbing a tab opens it
		end
		local v = views[p.t]
		if v.tw then v.tw:Cancel() end
		p.dragging, p.slot, p.base = true, i, (i - 1) * (tabW + px(GAPD))
		v.f.ZIndex = 20
	end
	local function dragMove(p, dx)
		local v = views[p.t]
		if not v then return end
		local nx = math.clamp(p.base + dx, 0, math.max(total - tabW, 0))
		v.f.Position = UDim2.fromOffset(nx, px(3))
		local slot = math.clamp(math.floor((nx + tabW / 2) / (tabW + px(GAPD))) + 1, 1, #list)
		if slot ~= p.slot then
			p.slot = slot
			layout(true, p.t, slot)
		end
	end
	local function endDrag(p)
		local v = views[p.t]
		if v then v.f.ZIndex = 8 end
		local i = table.find(list, p.t)
		if i and p.slot ~= i then
			table.remove(list, i)
			table.insert(list, p.slot, p.t)
		end
		settings.active = table.find(list, p.t) or settings.active
		layout(true)
		paintAll()
		save()
	end
	bind(UIS.InputChanged, function(i)
		local ty = i.UserInputType
		if press and (ty == Enum.UserInputType.MouseMovement or ty == Enum.UserInputType.Touch) then
			local dx = i.Position.X - press.x0
			if not press.dragging and math.abs(dx) > 6 and #list > 1 then beginDrag(press) end
			if press.dragging then dragMove(press, dx) end
		elseif ty == Enum.UserInputType.MouseWheel and ex.state == "open" and overFrame(bar) then
			strip.CanvasPosition = V2(math.clamp(strip.CanvasPosition.X - i.Position.Z * 60, 0, maxScroll()), 0)
		end
	end)
	bind(UIS.InputEnded, function(i)
		local ty = i.UserInputType
		if not press or (ty ~= Enum.UserInputType.MouseButton1 and ty ~= Enum.UserInputType.Touch) then return end
		local p = press
		press = nil
		if p.dragging then
			endDrag(p)
		elseif views[p.t] then
			if clickT == p.t and os.clock() - clickAt < 0.4 then -- double-click: the first click already opened the tab
				clickT = nil
				startRename(p.t)
			else
				clickT, clickAt = p.t, os.clock()
				switchTo(table.find(list, p.t))
			end
		end
	end)
	bind(addB.MouseButton1Click, function() addTab() end)

	sync(false)
	task.defer(reveal)

	-- listen to the theme: if any colour token changes anywhere in Kelsec (rOSAD's accent arrives through ACCENT), the tabs repaint next frame
	local function palette() return { ACCENT, CTRL_ON, CTRL_OFF, EDGE, INNER, PANEL, OUTLINE, BTN_ON, BTN_OFF, INK } end
	local seen, seenGlass = palette(), PAL.GLASS
	bind(RunService.Heartbeat, function()
		if seenGlass ~= PAL.GLASS then
			seenGlass, seen = PAL.GLASS, palette()
			return sync(true) -- mode switched: re-layout tabs and repaint every colour
		end
		for i, v in ipairs(palette()) do
			if seen[i] ~= v then
				seen = palette()
				return paintAll()
			end
		end
	end)
end buildTabs() end
-- [/TABS]

-- [LOGS]
---------------------------------------------------------------- LOGS PANEL  (471 x 557)
logsP = newPanel("Logs", 471, 557, R_PANE)
do
	local c = logsP.content
	local lh = box2(c, 0, 0, 305, 40, { BackgroundTransparency = 1 }) -- drag handle, ends before the copy button
	local lbar = box2(c, 10, 13, 3, 14, { BackgroundColor3 = ACCENT, BackgroundTransparency = 0 })
	local lrule = box2(c, 12, 40, 447, 1, { BackgroundColor3 = EDGE, BackgroundTransparency = 0.6 })
	lbar.Visible = not PAL.GLASS
	repaintAdd(function() lbar.BackgroundColor3, lbar.Visible = ACCENT, not PAL.GLASS; lrule.BackgroundColor3 = EDGE end)
	titleLabel(c, "logs")
	local clear = btn(c, "clear", 371, 9, 52, 22)
	local copyAll = btn(c, "copy", 309, 9, 56, 22)
	bind(copyAll.MouseButton1Click, function() -- every log line as plain text (single lines can also be selected and copied with Ctrl+C)
		local rows = {}
		for _, ch in ipairs(logSF:GetChildren()) do if ch:IsA("TextBox") then rows[#rows + 1] = ch end end
		table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		for i, r in ipairs(rows) do rows[i] = r.Text end
		local clip = setclipboard or toclipboard
		if clip and #rows > 0 then
			pcall(clip, table.concat(rows, "\n"))
			emit("Copied " .. #rows .. " log lines", nil, true, true)
		else
			emit(#rows == 0 and "Nothing to copy" or "setclipboard is unavailable: select a line and press Ctrl+C", LOG_WARN, true, true)
		end
	end)
	local lclose = xButton(c, 445, 20)

	local area = inner(c, 12, 40, 447, 505, true)
	logSF = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	}, area)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, logSF)
	new("UIPadding", { PaddingLeft = UDim.new(0, px(10)), PaddingRight = UDim.new(0, px(18)), PaddingTop = UDim.new(0, px(6)), PaddingBottom = UDim.new(0, px(6)) }, logSF)
	scrollbar(logSF, true, new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, area))

	local function wipe()
		for _, ch in ipairs(logSF:GetChildren()) do if ch:IsA("TextBox") then ch:Destroy() end end
		logCount = 0
	end
	bind(clear.MouseButton1Click, wipe)
	bind(lclose.MouseButton1Click, function() fadeClose(logsP) end)
	makeDrag(lh, function() return logsP.tl end, function(v) setTL(logsP, v) end)
end

local function pushLine(line, color)
	logOrder += 1
	local row = new("TextBox", {
		LayoutOrder = logOrder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Font = F_MONO, TextSize = tpx(14), TextColor3 = color, Text = line,
		TextEditable = false, ClearTextOnFocus = false, MultiLine = true, -- read-only TextBox: drag to select, Ctrl+C to copy
	}, logSF)
	pcall(function() row.ShowNativeInput = false end) -- no on-screen keyboard on touch
	logCount += 1
	if logCount > 400 then
		for _, ch in ipairs(logSF:GetChildren()) do
			if ch:IsA("TextBox") then ch:Destroy() logCount -= 1 break end
		end
	end
end

bind(RunService.Heartbeat, function()
	-- log queue
	if #queue > 0 then
		if #queue > 300 then queue = table.move(queue, #queue - 299, #queue, 1, {}) end
		local atBottom = logSF.CanvasPosition.Y >= logSF.AbsoluteCanvasSize.Y - logSF.AbsoluteWindowSize.Y - 6
		for _ = 1, math.min(30, #queue) do
			local e = table.remove(queue, 1)
			pushLine(e[1], e[2])
		end
		if atBottom then pendingStick = 2 end
	end
	if pendingStick > 0 then
		pendingStick -= 1
		logSF.CanvasPosition = V2(0, 1e7)
	end
	
end)

local MSG_COLOR = {
	[Enum.MessageType.MessageOutput] = LOG_TXT,
	[Enum.MessageType.MessageInfo] = Color3.fromRGB(0x7F, 0xC8, 0xFF),
	[Enum.MessageType.MessageWarning] = LOG_WARN,
	[Enum.MessageType.MessageError] = LOG_ERR,
}
bind(LogService.MessageOut, function(msg, kind)
	emit(msg, MSG_COLOR[kind] or LOG_TXT, false)
end)

emit("Welcome, " .. player.Name .. ". Logs will be displayed here.", LOG_TXT, true, true)
-- [/LOGS]

-- [SETTINGS_UI]
---------------------------------------------------------------- SETTINGS PANEL  (297 x 188)
setP = newPanel("Settings", 353, 188, R_PANE)
do
	local c = setP.content
	local sh = box2(c, 0, 0, 311, 40, { BackgroundTransparency = 1 })
	local sbar = box2(c, 10, 13, 3, 14, { BackgroundColor3 = ACCENT, BackgroundTransparency = 0 })
	local srule = box2(c, 12, 40, 329, 1, { BackgroundColor3 = EDGE, BackgroundTransparency = 0.6 })
	sbar.Visible = not PAL.GLASS
	repaintAdd(function() sbar.BackgroundColor3, sbar.Visible = ACCENT, not PAL.GLASS; srule.BackgroundColor3 = EDGE end)
	titleLabel(c, "settings")
	local sclose = xButton(c, 327, 20)
	local panelInner = inner(c, 12, 40, 329, 136)

	local rows = {
		{ "keep", "Keep executor between sessions" },
		{ "sendLogs", "Send logs to executor" },
		{ "autoRejoin", "Auto re-join after disconnect" },
		{ "serverHop", "Server-hop instead of re-join" },
	}
	for idx, rw in ipairs(rows) do
		local key, y = rw[1], 6 + (idx - 1) * 32
		label(panelInner, rw[2], 14, y, 215, 28, F_UI, fs(12))
		local onB, offB = btn(panelInner, "On", 229, y + 3, 40, 22), btn(panelInner, "Off", 275, y + 3, 40, 22)
		-- New UI: one switch instead of the On / Off pair, the same one rOSAD's settings use
		local sw = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = UDim2.fromOffset(px(275), px(y + 4)), Size = UDim2.fromOffset(px(40), px(20)), ZIndex = 10 }, panelInner)
		local knob = new("Frame", { AnchorPoint = V2(0, 0.5), Size = UDim2.fromOffset(px(16), px(16)), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 11 }, sw)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, sw)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
		local function show()
			local on, new = settings[key], PAL.GLASS
			fill(onB, on)
			fill(offB, not on)
			sw.Visible, onB.Visible, offB.Visible = new, not new, not new
			sw.BackgroundColor3 = on and ACCENT or EDGE
			tween(knob, 0.12, { Position = on and UDim2.new(1, -px(18), 0.5, 0) or UDim2.new(0, px(2), 0.5, 0) })
		end
		local function choose(v)
			settings[key] = v
			show()
			if key == "keep" and v then queueSelf(true) end
			if key == "sendLogs" and v and not rcon then
				emit("rconsoleprint is unavailable: logs can't be sent to the executor console", LOG_WARN, true)
			end
			save()
		end
		show()
		repaintAdd(show)
		bind(sw.MouseButton1Click, function() choose(not settings[key]) end)
		bind(onB.MouseButton1Click, function() choose(true) end)
		bind(offB.MouseButton1Click, function() choose(false) end)
	end
	bind(sclose.MouseButton1Click, function() fadeClose(setP) end)
	makeDrag(sh, function() return setP.tl end, function(v) setTL(setP, v) end)
end
-- [/SETTINGS_UI]

-- [PLACE]
---------------------------------------------------------------- opening / placing panels
local function place(p, dx, dy)
	if p.placed then return end
	p.placed = true
	local sz, v = screenSize(), ex.tl + V2(px(dx), px(dy))
	setTL(p, V2(math.clamp(v.X, 0, math.max(sz.X - p.W, 0)), math.clamp(v.Y, 0, math.max(sz.Y - p.H, 0)))) -- keep the panel on screen
end

local function toggleLogs()
	if logsP.isOpen then fadeClose(logsP) return end
	place(logsP, 759, 11)
	unreadE, unreadO = 0, 0
	updateDot()
	popOpen(logsP)
end

local function toggleSettings()
	if setP.isOpen then fadeClose(setP) return end
	place(setP, 148, 392)
	popOpen(setP)
end

bind(gearBtn.MouseButton1Click, toggleSettings)
bind(logsBtn.MouseButton1Click, toggleLogs)
-- [/PLACE]

-- [RUN]
---------------------------------------------------------------- run
local function run()
	save()
	if not loadstring then emit("loadstring is unavailable in this environment", LOG_ERR, true) return end
	local fn, err = loadstring(fullText(), "=kelsec")
	if not fn then emit("Syntax error: " .. tostring(err), LOG_ERR, true) return end
	local start = os.clock()
	task.spawn(function()
		local ok, e = xpcall(fn, function(m) return debug.traceback(tostring(m), 2) end)
		if ok then
			emit(("Executed (%.1f ms)"):format((os.clock() - start) * 1000), nil, true)
		else
			emit(e, LOG_ERR, true)
		end
	end)
end
bind(runBtn.MouseButton1Click, run)
-- [/RUN]

-- [WINDOW]
---------------------------------------------------------------- minimize / restore / close
-- the panel shrinks into / grows out of its own top-left corner, so that corner never moves
local function minimize()
	if ex.busy or ex.state ~= "open" then return end
	ex.busy, ex.state = true, "min"
	for _, p in ipairs({ logsP, setP }) do
		p.reopen = p.isOpen
		if p.isOpen then fadeClose(p) end
	end
	titleMorph(true)
	tween(content, 0.14, { GroupTransparency = 1 })
	tween(ex.root, 0.34, { Size = UDim2.fromOffset(BW, BH) }, nil, nil, 0.05)
	task.delay(0.42, function()
		if not alive then return end
		content.Visible = false
		ex.busy = false
	end)
end

local function restore()
	if ex.busy or ex.state ~= "min" then return end
	ex.busy, ex.state = true, "open"
	front(ex)
	content.Visible = true
	titleMorph(false)
	tween(content, 0.2, { GroupTransparency = 0 }, nil, nil, 0.16)
	tween(ex.root, 0.38, { Size = UDim2.fromOffset(EW, EH) })
	task.delay(0.4, function()
		if not alive then return end
		ex.busy = false
		for _, p in ipairs({ logsP, setP }) do
			if p.reopen then p.reopen = false popOpen(p) end
		end
	end)
end

local api = {}
local function destroy()
	if not alive then return end
	save()
	alive = false
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	table.clear(queue)
	gui:Destroy()
	if genv.__kelsec == api then genv.__kelsec = nil end
end

local function closeExecutor()
	if ex.busy then return end
	ex.busy = true
	for _, p in ipairs({ logsP, setP }) do if p.isOpen then fadeClose(p) end end
	local t = setShown(ex, false, 0.2)
	t.Completed:Connect(destroy)
	task.delay(1, destroy) -- safety net
end

api.close = function(instant)
	if instant then destroy() else closeExecutor() end
end
genv.__kelsec = api

-- follow rOSAD when it runs: it sends its look on the "look" port (and replays the last one at once), so the accent is the same one.
-- Re-checked every frame, so starting or reloading rOSAD after Kelsec still connects. Everything that uses ACCENT repaints from it (tabs poll it).
do
	local lookK, lookOff
	local function bindLook()
		local K = genv.KLOSAD
		if K == lookK then return end
		lookK = K
		if lookOff then pcall(lookOff) lookOff = nil end
		local bus = K and K.ctx and K.ctx.bus
		if K and K.S and K.S.halo then -- rOSAD draws the glow and the lit edge, and keeps them in step; a reloaded rOSAD draws its own
			for _, p in ipairs({ ex, logsP, setP }) do
				if p.halo then p.halo.root:Destroy() end
				p.halo = K.S.halo(p.root, px(R_PANE))
			end
		end
		if bus then
			lookOff = bus.on("look", function(s)
				if not alive or type(s) ~= "table" then return end
				local mode, was = modeOf(s.uiMode, s.theme), kuMode
				local changed, repainted = false, false
				THEME_NEW.PANEL_T = K.S and K.S.winTr and K.S.winTr() or 1 - (tonumber(s.opacity) or 0.92) -- UI Opacity, like every other rOSAD window
				THEME_LIGHT.PANEL_T = THEME_NEW.PANEL_T
				if mode == kuMode and PAL.GLASS and PANEL_T ~= THEME_NEW.PANEL_T then PANEL_T, repainted = THEME_NEW.PANEL_T, true end
				if mode ~= kuMode then
					changed = true
					kuMode = mode
					PAL = THEMES[mode]
					INK = PAL.INK or WHITE
					PANEL, PANEL_T, INNER, INNER_T = PAL.PANEL, PAL.PANEL_T, PAL.INNER, PAL.INNER_T
					OUTLINE, EDGE, BTN_FILL = PAL.OUTLINE, PAL.EDGE, PAL.BTN_FILL
					CTRL_ON, CTRL_OFF, BTN_ON, BTN_OFF = PAL.CTRL_ON, PAL.CTRL_OFF, PAL.BTN_ON, PAL.BTN_OFF
					SCROLL, SEL, R_CTRL, R_PANE = PAL.SCROLL, PAL.SEL, PAL.R_CTRL, PAL.R_PANE
				end
				-- Legacy keeps its original yellow accent; New follows rOSAD's accent (or the New palette default)
				local newAccent = PAL.GLASS and (typeof(s.accent) == "Color3" and s.accent or PAL.ACCENT) or PAL.ACCENT
				if newAccent ~= ACCENT or changed then
					ACCENT = newAccent
					repainted = true
				end
				if repainted then
					chars[1].TextColor3 = ACCENT
					runBtn.BackgroundColor3 = ACCENT
					for _, fn in ipairs(repaint) do pcall(fn) end
				end
				if changed and (mode == "legacy") ~= (was == "legacy") then
					emit((mode == "legacy" and "Legacy UI" or "New UI") .. " selected: run rOSAD again to apply it everywhere", LOG_WARN, true)
				end
			end, true)
		end
	end
	bindLook()
	bind(RunService.Heartbeat, bindLook)
	conns[#conns + 1] = { Disconnect = function() if lookOff then pcall(lookOff) end end }
end

bind(minBtn.MouseButton1Click, minimize)
bind(closeBtn.MouseButton1Click, closeExecutor)

-- one shared top-left (ex.tl): drag the header while open, drag/click the bubble while minimized
makeDrag(header, function() return ex.tl end, function(v) if not ex.busy then setTL(ex, v) end end)
makeDrag(ex.root, function() return ex.tl end, function(v) if not ex.busy then setTL(ex, v) end end, restore,
	function() return ex.state == "min" and not ex.busy end)
-- [/WINDOW]

-- [ENTRY]
---------------------------------------------------------------- start
if settings.keep then queueSelf(false) end
popOpen(ex)
-- [/ENTRY]