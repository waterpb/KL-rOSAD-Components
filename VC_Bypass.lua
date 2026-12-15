--!nocheck
-- NAV INDEX (tags are truth; line ranges auto-synced by apply_patch.py)
-- [BOOT] re-run guard, services, executor shims, keep (bypass state that survives a re-run), connection bookkeeping, V2 mic button on top of Roblox's own | env, keep, conn(), softService, realMic(), followMic() | deps: none | L30-168
-- [PORTS] rOSAD link: listen()/send(), env.KLOSAD.ctx.bus | listen, send, K_ctx | deps: BOOT | L170-182
-- [LOOK] style tokens, rOSAD palette, accent, opacity, animation speed, repaint | ST, new(), THEMES, col(), paint(), opx(), tw(), applyLook() | deps: PORTS | L184-305
-- [KIT] rOSAD widgets: fr, txt, button, toast | fr(), txt(), mkBtn(), toast() | deps: LOOK | L307-389
-- [GUI_ROOT] gui container + old UI cleanup | guiRoot, attach() | deps: BOOT | L391-451
-- [WM] shared window stacking: getgenv().KLWM, a click raises this window above other KL windows | W.reg(), W.raise() | deps: none | L458-500
-- [PANEL] window, title bar, drag, content, placement | panel, execBtn, micBtn, chips, place() | deps: KIT, GUI_ROOT | L453-616
-- [STATE] mode/executed/muted + status text, push() | mode, executed, muted, setExec(), push() | deps: PANEL | L618-673
-- [MIC_HUD] V1 mic hud | ensureMicHud(), syncHud() | deps: STATE | L675-715
-- [BYPASS_ONE] V1 bypass | waitMicUnmuted(), runBypassV1() | deps: STATE | L717-785
-- [BYPASS_TWO] V2 bypass | runBypassV2() | deps: STATE | L787-924
-- [WIRING] buttons, ports commands, show/hide, kill, ENTRY | doCmd(), setOpen(), Kill(), onMute() | deps: all | L926-1088
--=====================================================================
--  VC Bypasser (KL rOSAD component)
--  Same bypass core as before (Bypass V1 / Bypass V2 + mic mute handling).
--  What is new: the panel looks like rOSAD and follows its Look and feel,
--  and it talks to rOSAD through ports (ctx.bus):
--     receives  "look"      theme / accent / opacity / glow / scale / animation changes
--               "unload"    rOSAD is closing
--               "vcb:cmd"   open close toggle mute unmute togglemute v1 v2 run state kill
--     sends     "vcb:state" { open, version, mode, executed, muted, busy }
--  Without rOSAD it still works on its own (RightShift toggles the panel,
--  the "VC Bypass" line at the bottom reopens it). Closing only minimizes the panel; re-running the
--  script just reopens it and never rebuilds or disturbs a running bypass.
--  Opening the panel starts Bypass V2 by itself and unmutes Roblox's mic for it (autoStart).
--=====================================================================

-- [BOOT]
local VERSION = "1.3.7"
local env = (getgenv and getgenv()) or _G
-- the V2 mic button and V1 mic hud outlive this copy, so the state they depend on lives here: a re-run adopts it instead of redoing the bypass
local keep = env.KLOSAD_VCB_KEEP
if not keep then keep = {}; env.KLOSAD_VCB_KEEP = keep end
local MUTED_ICON = "rbxasset://textures/ui/VoiceChat/MicLight/Muted.png"
local LEVEL_ICON = "rbxasset://textures/ui/VoiceChat/MicLight/Unmuted%d.png" -- 0, 20 .. 100: how far the green goes up
local MIC_SIZE = 36 -- Roblox's own top bar icon size; the drawn mic is 24 px of it

-- The V2 mic button lies exactly on Roblox's own mic and follows it, because the top bar moves (menu open or closed, screen size, other icons).
-- No fixed offset: the top bar is above the gui inset, so its AbsolutePosition.Y is negative. A "Y >= 0" check used to throw that away and the button stayed on a guessed spot
local function onScreen(o)
	if o.AbsoluteSize.X <= 0 then return false end
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("LayerCollector") or o.Enabled)
end
local function realMic() -- Roblox's mic button in the top bar
	for _, n in ipairs(game:GetService("CoreGui"):GetDescendants()) do
		if n.Name == "toggle_mic_mute" and n:IsA("GuiObject") and onScreen(n) then return n end
	end
end
-- the level of the green, 0 to 1. After V2 Roblox still thinks you are muted, so its mic never moves: we have to hear you talk ourselves
local function micLevel()
	local m = keep.meter
	if not (m.dev and m.dev.Parent and m.an and m.an.Parent) and os.clock() >= (m.at or 0) then
		m.at = os.clock() + 1 -- no voice input yet: look again in a second, not every frame
		if m.an then m.an:Destroy() end
		m.dev, m.an = nil, nil
		pcall(function()
			local dev = game:GetService("Players").LocalPlayer:FindFirstChildWhichIsA("AudioDeviceInput", true)
			if not dev then return end
			local an, wire = Instance.new("AudioAnalyzer"), Instance.new("Wire")
			an.Name, an.Parent = "_klMicMeter", game:GetService("SoundService")
			wire.SourceInstance, wire.TargetInstance, wire.Parent = dev, an, an
			m.dev, m.an = dev, an
		end)
	end
	if m.an and m.an.PeakLevel >= 0.002 then m.heard = os.clock() end
	if not m.talking and os.clock() - (m.heard or -1) > 0.3 then return 0 end -- 0.3 s: the short gaps between words are still talking
	-- Roblox's own mic does not show loudness: it takes a random level every 3 frames while you talk (VoiceIndicatorFunc)
	m.frame = (m.frame or 0) + 1
	if m.frame >= 3 then m.frame, m.level = 0, math.random() end
	return m.level or 0
end
local function followMic() -- safe to call again: a re-run takes over a button that is already there
	local roots, hit = {}, nil
	pcall(function() if gethui then roots[#roots + 1] = gethui() end end)
	pcall(function() roots[#roots + 1] = game:GetService("CoreGui") end)
	pcall(function() roots[#roots + 1] = game:GetService("Players").LocalPlayer.PlayerGui end)
	for _, r in ipairs(roots) do
		local g = r:FindFirstChild("CustomVoiceController")
		hit = g and g:FindFirstChild("MicHitArea")
		if hit then break end
	end
	local icon = hit and hit:FindFirstChild("MicIcon")
	if not icon then return end
	if keep.follow then keep.follow:Disconnect() end
	if keep.talk then keep.talk:Disconnect() end
	keep.meter = keep.meter or {}
	pcall(function()
		keep.talk = game:GetService("VoiceChatInternal").PlayerMicActivitySignalChange:Connect(function(r) keep.meter.talking = r.isActive == true end)
	end)
	local btn, pic, scanAt = nil, nil, 0
	local c
	c = game:GetService("RunService").RenderStepped:Connect(function()
		if not hit.Parent then
			c:Disconnect()
			if keep.meter.an then keep.meter.an:Destroy() end
			return
		end
		if icon.Image ~= MUTED_ICON then icon.Image = LEVEL_ICON:format(20 * math.floor(0.5 + 5 * micLevel())) end
		if not (btn and onScreen(btn)) then
			if os.clock() < scanAt then return end -- no mic in the top bar right now: stay where we are
			scanAt = os.clock() + 1
			btn, pic = realMic(), nil
			if not btn then return end
		end
		if not (pic and pic:IsDescendantOf(btn)) then -- new button, or Roblox drew its icon again
			local holder = btn:FindFirstChild("IntegrationIcon", true)
			pic = holder and (holder:FindFirstChild("1") or holder)
			if pic and not (pic:IsA("ImageButton") or pic:IsA("ImageLabel")) then pic = nil end -- Roblox's voice mic is an ImageButton
			for _, d in ipairs(btn:GetDescendants()) do
				if d:IsA("ImageLabel") or d:IsA("ImageButton") then d.ImageTransparency = 1
				elseif d:IsA("TextLabel") or d:IsA("TextButton") then d.TextTransparency = 1 end
			end
		end
		local zero = hit.AbsolutePosition - Vector2.new(hit.Position.X.Offset, hit.Position.Y.Offset)
		local at = btn.AbsolutePosition
		hit.Position = UDim2.fromOffset(at.X - zero.X, at.Y - zero.Y)
		hit.Size = UDim2.fromOffset(btn.AbsoluteSize.X, btn.AbsoluteSize.Y)
		local mid = pic and pic.AbsolutePosition + pic.AbsoluteSize / 2 - at or btn.AbsoluteSize / 2
		icon.Position, icon.Size = UDim2.fromOffset(mid.X - MIC_SIZE / 2, mid.Y - MIC_SIZE / 2), UDim2.fromOffset(MIC_SIZE, MIC_SIZE)
		if not pic then return end
		pic.ImageTransparency = 1 -- Roblox draws it again when the voice state changes

		icon.ImageColor3, icon.ScaleType = pic.ImageColor3, pic.ScaleType
	end)
	keep.follow = c
end
-- re-running while a copy is alive only brings its panel back. Nothing is rebuilt, so the bypass that is already running (mode, mic controller, mute state) is left alone
local prev = env.KLOSAD_VCB
if prev and prev.isAlive and prev.isAlive() then
	pcall(prev.open)
	pcall(followMic) -- re-run while the bypass is active: only put the live mic button in its place, rebuild nothing
	return
end
if prev and prev.Kill then pcall(prev.Kill) end -- a dead copy (its gui is gone): clean up and start fresh
pcall(followMic) -- the V2 mic button outlives its copy: if one is still there, put it in its place
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
if not Players.LocalPlayer then Players:GetPropertyChangedSignal("LocalPlayer"):Wait() end
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- optional executor globals: safe fallbacks when absent
local clonerefFn = (type(cloneref) == "function") and cloneref or function(i) return i end
local getconnectionsFn = (type(getconnections) == "function") and getconnections or nil
local gethuiFn = (type(gethui) == "function") and gethui or nil
local function softService(name)
	local ok, s = pcall(function() return game:GetService(name) end)
	if ok then return s end
	return nil
end
local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

local alive = true
local conns, guis = {}, {} -- everything Kill() has to let go of
local function conn(signal, fn)
	local c = signal:Connect(fn)
	conns[#conns + 1] = c
	return c
end
-- [/BOOT]

-- [PORTS]
-- rOSAD hands itself over as env.KLOSAD ({ ctx, cfg, ui, S }); ctx.bus is its port system. Without rOSAD (or with an older one) every port is a no-op
local KL = env.KLOSAD
local K_ctx = KL and KL.ctx
local bus = K_ctx and K_ctx.bus
local unlisten = {}
local function listen(name, fn, replay)
	if bus then unlisten[#unlisten + 1] = bus.on(name, fn, replay) end
end
local function send(name, ...)
	if bus then pcall(bus.fire, name, ...) end
end
-- [/PORTS]

-- [LOOK]
local rgb = Color3.fromRGB
-- new and ST come first: cornerOf and applyLook below use them, and a local declared further down is nil here (that crash left the window an empty black box)
-- rCtrl: buttons / chips, rPane: windows and big tiles (same two corner sizes rOSAD uses)
local ST = { rCtrl = 10, rPane = 14, ctrlEdge = 0.8, cardEdge = 0.66, hoverTint = 0.55, press = 0.97,
	glow = { idle = 1, hover = 0.8, press = 0.62, onIdle = 0.5, onHover = 0.34, onPress = 0.26 } }
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
-- the Dark / Light palettes of rOSAD (only the keys this panel uses): New UI (dark glass) and Legacy UI (classic)
local THEMES = {
	Dark = { panel = rgb(16, 16, 20), panelEdge = rgb(81, 75, 89), edge = rgb(81, 75, 89), ctrlOff = rgb(28, 27, 34), btnFill = rgb(37, 36, 43),
		glass = rgb(0, 0, 0), text = rgb(242, 240, 245), sub = rgb(181, 176, 188), hint = rgb(133, 128, 140), danger = rgb(255, 99, 88) },
	Light = { panel = rgb(247, 247, 249), panelEdge = rgb(247, 247, 249), edge = rgb(151, 148, 160), ctrlOff = rgb(252, 252, 254), btnFill = rgb(222, 221, 228),
		glass = rgb(255, 255, 255), text = rgb(13, 13, 13), sub = rgb(84, 81, 81), hint = rgb(107, 103, 103), danger = rgb(206, 38, 30) },
}
local THEMES_OLD = {
	Dark = { panel = rgb(8, 8, 10), panelEdge = rgb(52, 50, 58), edge = rgb(72, 70, 80), ctrlOff = rgb(30, 30, 35), btnFill = rgb(40, 40, 46),
		glass = rgb(0, 0, 0), text = rgb(255, 255, 255), sub = rgb(158, 156, 168), hint = rgb(122, 122, 134), danger = rgb(255, 99, 88) },
	Light = { panel = rgb(242, 242, 242), panelEdge = rgb(242, 242, 242), edge = rgb(158, 155, 155), ctrlOff = rgb(250, 250, 250), btnFill = rgb(214, 213, 213),
		glass = rgb(255, 255, 255), text = rgb(13, 13, 13), sub = rgb(84, 81, 81), hint = rgb(107, 103, 103), danger = rgb(206, 38, 30) },
}
local newUI = true
local Look = { theme = "Dark", accent = rgb(255, 35, 86), accentText = rgb(255, 255, 255), opacity = 0.8, glow = 75, scale = 1, anim = 1 }
local opK = 1

local function lum(c)
	local function f(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(c.R) + 0.7152 * f(c.G) + 0.0722 * f(c.B)
end
local function contrast(a, b)
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end
local function legible(c, bg) -- nudge toward white (dark bg) / black (light bg) until it reaches 4.5:1
	local target = lum(bg) > 0.5 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
	for i = 0, 10 do
		local t = c:Lerp(target, i / 10)
		if contrast(t, bg) >= 4.5 then return t end
	end
	return target
end
local function hex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function col(key)
	if key == "accent" then return Look.accent end
	if key == "accentText" then return Look.accentText end
	if key == "onAccent" then return lum(Look.accent) > 0.4 and rgb(16, 16, 18) or rgb(255, 255, 255) end
	-- rOSAD's own palette while it runs, so the two can never drift apart; the table above is the standalone copy
	local c = newUI and KL and KL.S and KL.S.col and KL.S.col(key)
	return c or (newUI and THEMES or THEMES_OLD)[Look.theme][key]
end
local function opx(tr) return math.clamp(1 - (1 - tr) * opK, 0, 1) end -- UI Opacity is relative to rOSAD's 80 % design

local themed = {} -- inst -> { prop = colour key }: repainted on every "look"
local function paint(inst, prop, key)
	local t = themed[inst]
	if not t then t = {}; themed[inst] = t end
	t[prop] = key
	inst[prop] = col(key)
end
local relook = {} -- extra repaint callbacks (buttons, title, glow bar...)

local function dur(t)
	if Look.anim == 0 then return 0 end
	return t / math.max(tonumber(Look.anim) or 1, 0.25)
end
local function tw(o, goals, t)
	local d = dur(t or 0.15)
	if d <= 0 then
		for k, v in pairs(goals) do pcall(function() o[k] = v end) end
		return nil
	end
	local a = TweenService:Create(o, TweenInfo.new(d, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
	a:Play()
	return a
end

local corners = {} -- corner objects whose radius follows the New/Legacy token
local function cornerOf(o, kind, r)
	local c = new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	corners[c] = { kind = kind, r = r }
	return c
end
local scaleObj -- set by PANEL
local function applyLook(l)
	if type(l) == "table" then
		if THEMES[l.theme] then Look.theme = l.theme end
		if l.uiMode ~= nil then newUI = l.uiMode ~= "legacy" end
		if typeof(l.accent) == "Color3" then Look.accent = l.accent end
		-- rOSAD may send percents (80, 100) or fractions (0.8, 1): anything above the plausible max is a percent
		for k, hi in pairs({ opacity = 1, glow = math.huge, scale = 3, anim = 10 }) do
			local v = tonumber(l[k])
			if v then Look[k] = v > hi and v / 100 or v end
		end
	end
	Look.accentText = (typeof(l) == "table" and typeof(l.accentText) == "Color3") and l.accentText or legible(Look.accent, (newUI and THEMES or THEMES_OLD)[Look.theme].panel)
	opK = math.clamp(Look.opacity, 0.2, 1) / 0.8
	ST.rCtrl, ST.rPane = newUI and 10 or 5, newUI and 14 or 8
	for c, info in pairs(corners) do
		if c.Parent then
			local r = info.kind == "pane" and ST.rPane or info.kind == "ctrl" and ST.rCtrl or info.r
			pcall(function() c.CornerRadius = UDim.new(0, r) end)
		end
	end
	for inst, t in pairs(themed) do
		if not inst.Parent then
			themed[inst] = nil
		else
			for prop, key in pairs(t) do pcall(function() inst[prop] = col(key) end) end
			local r = inst:GetAttribute("raw")
			if r then inst.BackgroundTransparency = opx(r) end
		end
	end
	for _, f in pairs(relook) do pcall(f) end
end
-- [/LOOK]

-- [KIT]
local function fs(pt) return math.floor(pt * 4 / 3 * 1.08 + 0.5) end
local FONT, FONT_B = Enum.Font.SourceSans, Enum.Font.SourceSansSemibold

-- frame at design-pixel position; fillKey nil = no fill
local function fr(parent, x, y, w, h, fillKey, tr, r, strokeKey, st, str)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		BackgroundTransparency = fillKey and tr or 1 }, parent)
	if fillKey then
		paint(f, "BackgroundColor3", fillKey)
		if fillKey ~= "accent" then f:SetAttribute("raw", tr); f.BackgroundTransparency = opx(tr) end
	end
	if r then
		if r == ST.rPane then cornerOf(f, "pane", r) elseif r == ST.rCtrl then cornerOf(f, "ctrl", r) else new("UICorner", { CornerRadius = UDim.new(0, r) }, f) end
	end
	if strokeKey then
		paint(new("UIStroke", { Thickness = st or 1, Transparency = str or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f), "Color", strokeKey)
	end
	return f
end
local function txt(parent, str, pt, key, x, y, w, h, props)
	local o = new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Text = str, TextSize = fs(pt), Font = FONT,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, parent)
	for k, v in pairs(props or {}) do o[k] = v end
	paint(o, "TextColor3", key)
	return o
end

-- button variants, same names as rOSAD: secondary / primary (solid accent) / ctrlOff + ctrlOn (toggle chip) / danger / ghost
local VARIANT = {
	secondary = { fill = "btnFill", text = "text", tr = 0.25, edge = true },
	primary = { fill = "accent", text = "onAccent", tr = 0, bold = true },
	ctrlOff = { fill = "ctrlOff", text = "sub", tr = 0.35, edge = true },
	ctrlOn = { fill = "accent", text = "accentText", tr = 0.78, edge = true, on = true },
	danger = { fill = "btnFill", text = "danger", tr = 0.25, edge = true },
	ghost = { fill = "text", text = "text", tr = 1 },
}
local function mkBtn(parent, x, y, w, h, text, variant, cb, radius)
	radius = radius or ST.rCtrl
	local self = { variant = variant, enabled = true }
	local hot, down = false, false
	local b = new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "", BackgroundTransparency = 1 }, parent)
	if radius >= h / 2 then new("UICorner", { CornerRadius = UDim.new(1, 0) }, b) else cornerOf(b, "ctrl", radius) end
	local stroke = new("UIStroke", { Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local sc = new("UIScale", {}, b)
	-- accent glow rising from the bottom edge (created before the label so the text stays on top)
	local glow = new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false }, b)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, glow)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 0) }) }, glow)
	local lbl = new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Text = text,
		TextSize = fs(9), Font = FONT, Interactable = false }, b)
	self.b, self.lbl = b, lbl
	local function look()
		local v = VARIANT[self.variant] or VARIANT.secondary
		local fillTr = v.fill == "accent" and v.tr or opx(v.tr)
		if fillTr >= 1 then fillTr = hot and 0.9 or 1 else fillTr = math.clamp(fillTr - (down and 0.3 or hot and 0.15 or 0), 0, 1) end
		local edge = col("edge"):Lerp(Look.accent, hot and ST.hoverTint or 0)
		lbl.Font = v.bold and FONT_B or FONT
		lbl.TextColor3 = col(v.text)
		lbl.TextTransparency = self.enabled and 0 or 0.55
		tw(b, { BackgroundColor3 = col(v.fill), BackgroundTransparency = fillTr }, 0.12)
		tw(stroke, { Color = edge, Transparency = v.edge and ST.ctrlEdge or 1 }, 0.12)
		glow.BackgroundColor3 = Look.accent
		local g = ST.glow
		local gt = (v.fill == "accent") and 1 or (v.on and (down and g.onPress or hot and g.onHover or g.onIdle) or (down and g.press or hot and g.hover or g.idle))
		tw(glow, { BackgroundTransparency = gt }, 0.12)
		tw(sc, { Scale = down and ST.press or 1 }, 0.08)
	end
	relook[b] = look
	look()
	b.MouseEnter:Connect(function() hot = true; look() end)
	b.MouseLeave:Connect(function() hot, down = false, false; look() end)
	b.MouseButton1Down:Connect(function() if self.enabled then down = true; look() end end)
	b.MouseButton1Up:Connect(function() down = false; look() end)
	b.MouseButton1Click:Connect(function() if self.enabled and cb then cb() end end)
	function self.set(v) self.variant = v; look() end
	function self.text(s) lbl.Text = s end
	function self.enable(on) self.enabled = on and true or false; look() end
	return self
end
-- [/KIT]

-- [GUI_ROOT]
local function resolveGuiRoot()
	if gethuiFn then
		local ok, r = pcall(gethuiFn)
		if ok and typeof(r) == "Instance" then return r end
	end
	local coreGui = softService("CoreGui")
	if coreGui then
		local probe = Instance.new("Folder")
		local parented = pcall(function() probe.Parent = coreGui end)
		probe:Destroy()
		if parented then return coreGui end
	end
	return PlayerGui
end
local guiRoot = resolveGuiRoot()
local function attach(inst, preferred, persist)
	local ok = pcall(function() inst.Parent = preferred or guiRoot end)
	if not ok then pcall(function() inst.Parent = PlayerGui end) end
	if not persist then guis[#guis + 1] = inst end -- persist = survives Kill()
	return inst
end
-- never CustomVoiceController below: that is the mic button of a running V2 bypass
-- leftovers of the old standalone script (a re-run of this one cleans up its own copy through Kill)
for _, container in ipairs({ guiRoot, PlayerGui }) do
	pcall(function()
		for _, name in ipairs({ "VCBypass", "VCBypass_Toasts", "VCB_Toasts", "VCB_MicToggleGUI" }) do
			local stale = container:FindFirstChild(name)
			if stale then stale:Destroy() end
		end
	end)
end

-- toasts: rOSAD's own toast when rOSAD is there (same look, same Toasts setting), a small copy of it otherwise
local toastGui, toastStack, toastN = nil, nil, 0
local function ensureToastGui()
	if toastGui then return end
	toastGui = new("ScreenGui", { Name = "VCBypass_Toasts", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 240, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	attach(toastGui)
	toastStack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(300, 0), BackgroundTransparency = 1 }, toastGui)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom }, toastStack)
end
local function toast(msg, secs)
	msg, secs = tostring(msg or ""), tonumber(secs) or 3
	if K_ctx and K_ctx.notify then return pcall(K_ctx.notify, msg, secs) end
	ensureToastGui()
	toastN = toastN + 1
	local card = fr(toastStack, 0, 0, 300, 34, "panel", 0.1, ST.rCtrl, "edge", 1, ST.cardEdge)
	card.LayoutOrder = toastN
	card.BackgroundTransparency = 1
	local label = txt(card, msg, 9.5, "text", 12, 0, 276, 34, { TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = 1 })
	tw(card, { BackgroundTransparency = opx(0.1) }, 0.25)
	tw(label, { TextTransparency = 0 }, 0.25)
	task.delay(secs, function()
		if not card.Parent then return end
		tw(card, { BackgroundTransparency = 1 }, 0.25)
		tw(label, { TextTransparency = 1 }, 0.25)
		task.delay(0.3, function() card:Destroy() end)
	end)
end
-- [/GUI_ROOT]

-- [PANEL]
local W, H = 320, 232 -- New UI; layoutPanel() switches to 300 x 190 for Legacy UI
local ICONS = { mic = "rbxasset://textures/ui/VoiceChat/MicLight/Unmuted0.png", micoff = "rbxasset://textures/ui/VoiceChat/MicLight/Muted.png" }
local NOTES = { "Not supported on Xeno or Solara", "Second VCB" }

-- [WM]
-- ===== window stacking: ONE shared table (getgenv().KLWM) that every KL script joins. Clicking a window raises it above the others, across scripts too.
-- Nothing needs rOSAD: the first script that runs creates the table, the rest find it, and each script still works alone with its own default layering.
-- W.reg(gui, win, body, lo) -> handle. gui = the script's ScreenGui, win = the window's top object inside it (ordered against the other windows of the same gui, nil if the
-- gui has one), body = what listens for the click (default win). W.raise(handle) brings it to the front. shortcut: DisplayOrder only ever moves up one past the highest other gui, when to upgrade: a script that needs a fixed layer
do
	local g = (getgenv and getgenv()) or _G
	if not (g.KLWM and g.KLWM.v == 1) then
		local W = { v = 1, hs = {}, n = 0 }
		g.KLWM = W
		function W.raise(h)
			if not h or h.dead or not h.gui.Parent then return end
			local top, mine = 0, {}
			for i = #W.hs, 1, -1 do
				local o = W.hs[i]
				if o.dead or not o.gui.Parent then table.remove(W.hs, i)
				elseif o ~= h then
					if o.gui ~= h.gui then top = math.max(top, o.gui.DisplayOrder)
					elseif o.win then mine[#mine + 1] = o end
				end
			end
			pcall(function() if h.gui.DisplayOrder <= top then h.gui.DisplayOrder = top + 1 end end)
			if not h.win or #mine == 0 then return end
			W.n = W.n + 1; h.at = W.n
			mine[#mine + 1] = h
			table.sort(mine, function(a, b) return a.at < b.at end)
			for i, o in ipairs(mine) do pcall(function() o.win.ZIndex = o.lo + i * 2 end) end
		end
		function W.reg(gui, win, body, lo)
			W.n = W.n + 1
			local h = { gui = gui, win = win, lo = lo or 1, at = W.n }
			W.hs[#W.hs + 1] = h
			local o = body or win
			if o then
				h.c = o.InputBegan:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then W.raise(h) end
				end)
			end
			return h
		end
	end
end
-- [/WM]
local WM = ((getgenv and getgenv()) or _G).KLWM

local panelGui = new("ScreenGui", { Name = "VCBypass", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 180, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
attach(panelGui)

local panel = new("Frame", { Name = "VCBypassPanel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(W, H),
	BorderSizePixel = 0, Active = true, ZIndex = 150 }, panelGui)
paint(panel, "BackgroundColor3", "panel")
cornerOf(panel, "pane", ST.rPane)
paint(new("UIStroke", { Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel), "Color", "panelEdge")
if KL and KL.S and KL.S.halo then KL.S.halo(panel, ST.rPane) end -- rOSAD draws the glow and the lit edge, and keeps them in step
scaleObj = new("UIScale", {}, panel)
local wmH = WM.reg(panelGui, nil, panel)
relook.panel = function()
	panel.BackgroundTransparency = KL and KL.S and KL.S.winTr and KL.S.winTr() or 1 - Look.opacity -- the same window fill as every rOSAD window
end

-- title bar: ">" in the accent, like ">KL rOSAD"
local titleBar = new("Frame", { Name = "TitleBar", Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 151 }, panel)
local hrule = fr(titleBar, 14, 43, W - 28, 1, "edge", 0.7)
local title = txt(titleBar, "", 12, "text", 16, 0, 200, 44, { RichText = true, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 152 })
title.Font = FONT_B
relook.title = function() title.Text = '<font color="' .. hex(Look.accent) .. '">&gt;</font>VC Bypasser' end
local closeBtn = mkBtn(titleBar, W - 38, 10, 24, 24, "", "ghost", nil, 12)
for _, rot in ipairs({ 45, -45 }) do -- a crisp X without font glyphs
	local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 2), BorderSizePixel = 0, Rotation = rot, Interactable = false }, closeBtn.b)
	paint(bar, "BackgroundColor3", "text")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
end

-- drag by the title bar
do
	local dragging, dragStart, startPos, moveC, upC
	conn(titleBar.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging, dragStart, startPos = true, input.Position, panel.Position
		panel:SetAttribute("moved", true)
		if moveC then moveC:Disconnect() end
		if upC then upC:Disconnect() end
		moveC = UIS.InputChanged:Connect(function(ch)
			if not dragging then return end
			if ch.UserInputType ~= Enum.UserInputType.MouseMovement and ch.UserInputType ~= Enum.UserInputType.Touch then return end
			local d = ch.Position - dragStart
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end)
		upC = UIS.InputEnded:Connect(function(e)
			if e.UserInputType ~= Enum.UserInputType.MouseButton1 and e.UserInputType ~= Enum.UserInputType.Touch then return end
			dragging = false
			if moveC then moveC:Disconnect(); moveC = nil end
			if upC then upC:Disconnect(); upC = nil end
		end)
	end)
end

-- New UI, top to bottom: status card, version switch, what the picked version needs, Execute + mic. Legacy UI keeps its own order on the darkening veil
local inner = fr(panel, 0, 44, W, H - 44, "glass", 0.75, ST.rPane, "edge", 1, ST.cardEdge)
inner.ZIndex = 151
local statusCard = fr(inner, 12, 10, W - 24, 54, "glass", 0.6, ST.rCtrl, "edge", 1, 0.8)
local statusDot = fr(inner, 26, 25, 8, 8, "accent", 0, 4)
local status = txt(inner, "Idle", 11, "sub", 42, 18, W - 130, 20, { Font = FONT_B, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
local help = txt(inner, "", 8.5, "sub", 42, 39, W - 68, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
local micState = txt(inner, "Mic on", 8.5, "hint", W - 96, 18, 70, 20, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
local chipCard = fr(inner, 12, 74, W - 24, 36, "glass", 0.6, ST.rCtrl, "edge", 1, 0.8)
local chip1 = mkBtn(inner, 0, 0, 10, 28, "Bypass V1", "ctrlOn", function() end)
local chip2 = mkBtn(inner, 0, 0, 10, 28, "Bypass V2", "ctrlOff", function() end)
local note = txt(inner, NOTES[1], 8.5, "hint", 14, 116, W - 28, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
local execBtn = mkBtn(inner, 0, 0, 10, 34, "Execute Bypass", "primary", function() end)
local micBtn = mkBtn(inner, 0, 0, 34, 34, "", "secondary", function() end)
local micIcon = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24),
	BackgroundTransparency = 1, Image = ICONS.mic, ScaleType = Enum.ScaleType.Fit, Interactable = false }, micBtn.b)
paint(micIcon, "ImageColor3", "text")


local function at(o, x, y, w, h) o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h) end
local function layoutPanel() -- both layouts use the same objects, so switching the mode live keeps every state
	W, H = newUI and 320 or 300, newUI and 232 or 190
	panel.Size = UDim2.fromOffset(W, H)
	local head = newUI and 44 or 36
	titleBar.Size = UDim2.new(1, 0, 0, head)
	at(title, 16, 0, 200, head)
	closeBtn.b.Position = UDim2.fromOffset(W - (newUI and 38 or 34), newUI and 10 or 6)
	hrule.Visible, statusCard.Visible, chipCard.Visible, help.Visible, micState.Visible = newUI, newUI, newUI, newUI, newUI
	inner.BackgroundTransparency = newUI and 1 or opx(0.75)
	inner:FindFirstChildOfClass("UIStroke").Enabled = not newUI
	if newUI then
		at(inner, 0, 44, W, H - 44)
		at(statusDot, 26, 24, 8, 8); at(status, 42, 18, W - 130, 20)
		local cw = (W - 24 - 8 - 4) / 2
		at(chip1.b, 16, 78, cw, 28); at(chip2.b, 20 + cw, 78, cw, 28)
		at(note, 14, 115, W - 28, 16)
		at(execBtn.b, 12, 140, W - 24 - 42, 34); at(micBtn.b, W - 46, 140, 34, 34)
	else
		at(inner, 10, 40, W - 20, H - 50)
		local iw = W - 20
		local cw = (iw - 32) / 2
		at(chip1.b, 12, 12, cw, 28); at(chip2.b, 20 + cw, 12, cw, 28)
		at(execBtn.b, 12, 50, iw - 66, 34); at(micBtn.b, iw - 46, 50, 34, 34)
		at(note, 14, 94, iw - 28, 16)
		at(statusDot, 14, 116, 6, 6); at(status, 26, 111, iw - 40, 16)
	end
end


local function place()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local fit = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 90) / H), 0.45, 1)
	scaleObj.Scale = fit * math.clamp(Look.scale, 0.5, 2)
	if not panel:GetAttribute("moved") then
		local topInset = 36
		pcall(function() topInset = math.max(GuiService:GetGuiInset().Y, 36) end)
		panel.Position = UDim2.new(0.5, 0, 0, topInset + (isMobile and 8 or 12))
	end
end
relook.layout = function() layoutPanel(); place() end
-- [/PANEL]

-- [STATE]
local mode, executed, muted = keep.mode, keep.executed or false, keep.muted or false -- adopts a bypass an earlier copy left running
local version, busy = mode == "v1" and 1 or 2, false
local v2SetMuted = keep.v2SetMuted -- set by V2

local function push()
	keep.mode, keep.executed, keep.muted = mode, executed, muted
	send("vcb:state", { open = panel.Visible, version = version, mode = mode, executed = executed, muted = muted, busy = busy })
end
local function setStatus(text, accent, more) -- more = the second line of the New UI status card: what to do now
	status.Text, help.Text = text, more
	paint(status, "TextColor3", accent and "accentText" or "sub")
	paint(statusDot, "BackgroundColor3", accent and "accent" or "edge")
end
-- the execute button: idle / bypassing / bypassed
local function setExec(state)
	if state == "busy" then
		busy = true
		execBtn.text("BYPASSING...")
		execBtn.set("ctrlOff"); execBtn.enable(false)
		setStatus("Working: follow the prompts", true, "Keep the mic unmuted and talk")
	elseif state == "done" then
		busy = false
		execBtn.text("BYPASSED")
		execBtn.set("ctrlOn"); execBtn.enable(true)
		setStatus("Bypass " .. string.upper(mode or "?") .. " active", true, "Rejoin to use the other version")
	else
		busy = false
		execBtn.text("Execute Bypass")
		execBtn.set("primary"); execBtn.enable(true)
		setStatus("Idle", false, "Unmute, talk for 5 seconds, then execute")
	end
	push()
end
local function applyMicVisual(isMuted)
	micIcon.Image = isMuted and ICONS.micoff or ICONS.mic
	paint(micIcon, "ImageColor3", isMuted and "danger" or "text")
	micBtn.set(isMuted and "danger" or "secondary")
	micState.Text = isMuted and "Mic muted" or "Mic on"
	paint(micState, "TextColor3", isMuted and "danger" or "hint")
end
local function selectVersion(index)
	version = index
	chip1.set(index == 1 and "ctrlOn" or "ctrlOff")
	chip2.set(index == 2 and "ctrlOn" or "ctrlOff")
	note.Text = NOTES[index]
	push()
end
local function alreadyOn(requested)
	if mode == requested then
		toast(executed and "Already bypassed" or "Already running", 3)
	else
		toast("Bypass " .. string.upper(mode or "?") .. " is already on. Rejoin to use the other one", 4)
	end
end
-- [/STATE]

-- [MIC_HUD]
local function ensureMicHud()
	if guiRoot:FindFirstChild("VCBypass_Mic") or PlayerGui:FindFirstChild("VCBypass_Mic") then return end
	local order = 49
	pcall(function()
		local top = softService("CoreGui"):FindFirstChild("TopBarApp")
		if top and top:IsA("ScreenGui") then order = top.DisplayOrder end
	end)
	local g = new("ScreenGui", { Name = "VCBypass_Mic", ResetOnSpawn = false, DisplayOrder = order + 1 })
	attach(g, nil, true)
	local frame = fr(g, 165, -45, 40, 40, "panel", 0.25, 20, "edge", 1, 0.5)
	frame.Name = "StatusFrame"
	frame.Active = true
	local hudIcon = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20),
		Image = ICONS.mic, ScaleType = Enum.ScaleType.Fit }, frame)
	paint(hudIcon, "ImageColor3", "text")
	local hit = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 2 }, frame)
	hit.MouseButton1Click:Connect(function()
		local v = not keep.muted -- keep, not this copy's locals: the hud can outlive the copy that built it
		keep.muted = v
		hudIcon.Image = v and ICONS.micoff or ICONS.mic
		paint(hudIcon, "ImageColor3", v and "danger" or "text")
		pcall(function() clonerefFn(softService("VoiceChatInternal")):PublishPause(v) end)
		if keep.onMute then keep.onMute(v) end
	end)
end
local function syncHud()
	local g = guiRoot:FindFirstChild("VCBypass_Mic") or PlayerGui:FindFirstChild("VCBypass_Mic")
	local frame = g and g:FindFirstChild("StatusFrame")
	local icon = frame and frame:FindFirstChildOfClass("ImageLabel")
	if icon then
		icon.Image = muted and ICONS.micoff or ICONS.mic
		paint(icon, "ImageColor3", muted and "danger" or "text")
	end
end
local function publishMute()
	local vi = clonerefFn(softService("VoiceChatInternal"))
	if not vi then return false end
	return (pcall(function() vi:PublishPause(muted) end))
end
-- [/MIC_HUD]

-- [BYPASS_ONE]
local pressAt = 0
local function pressRealMic() -- clicks Roblox's own mic, because the bypass needs it unmuted once. Only call it while that mic shows muted
	if os.clock() < pressAt then return end
	pressAt = os.clock() + 3
	local b = realMic()
	if not b then return end
	pcall(function()
		local at = b.AbsolutePosition + b.AbsoluteSize / 2 + GuiService:GetGuiInset()
		local vim = game:GetService("VirtualInputManager")
		vim:SendMouseButtonEvent(at.X, at.Y, 0, true, game, 0)
		task.wait(0.05)
		vim:SendMouseButtonEvent(at.X, at.Y, 0, false, game, 0)
	end)
end
local function waitMicUnmuted(timeout)
	timeout = timeout or 45
	local coreGui = softService("CoreGui")
	if not coreGui then return false end
	local micButton
	local ok = pcall(function()
		local top = coreGui:WaitForChild("TopBarApp", 5)
		top = top and top:WaitForChild("TopBarApp", 5)
		local left = top and top:WaitForChild("UnibarLeftFrame", 5)
		local menu = left and left:WaitForChild("UnibarMenu", 5)
		local l2 = menu and menu:WaitForChild("2", 5)
		local l3 = l2 and l2:WaitForChild("3", 5)
		micButton = l3 and l3:FindFirstChild("toggle_mic_mute", true)
	end)
	if not ok or not micButton then return false end
	local function iconImage()
		local f = micButton:FindFirstChild("IntegrationIconFrame", true)
		local holder = f and f:FindFirstChild("IntegrationIcon", true)
		local label = holder and holder:FindFirstChild("1")
		return label and label.Image or nil
	end
	local elapsed = 0
	repeat
		task.wait(1)
		elapsed = elapsed + 1
		local image = iconImage()
		if image == MUTED_ICON then pressRealMic() elseif image and image:find("Unmuted", 1, true) then return true end
	until elapsed >= timeout
	return false
end

local function runBypassV1()
	local voiceService = clonerefFn(softService("VoiceChatService"))
	local voiceInternal = clonerefFn(softService("VoiceChatInternal"))
	if not (voiceService and voiceInternal) then
		toast("Voice chat services are unavailable in this game", 5)
		return false
	end
	toast("Unmuting your mic for the bypass. If it stays muted, unmute it yourself")
	pcall(waitMicUnmuted, 45)
	pcall(function() voiceService:leaveVoice() end)
	task.wait(3)
	if getconnectionsFn then
		pcall(function()
			local cs = getconnectionsFn(voiceInternal.StateChanged)
			for i = 7, #cs do pcall(function() cs[i]:Disable() end) end
		end)
	end
	task.wait(3)
	pcall(function() voiceService:joinVoice() end)
	pcall(function() voiceInternal:PublishPause(muted) end)
	return true
end
-- [/BYPASS_ONE]

-- [BYPASS_TWO]
local function runBypassV2()
	if mode then return alreadyOn("v2") end
	mode = "v2"
	selectVersion(2)
	setExec("busy")
	task.spawn(function()
		local ok, err = pcall(function()

			local voiceService = clonerefFn(softService("VoiceChatService"))
			local voiceInternal = clonerefFn(softService("VoiceChatInternal"))
			local coreGui = clonerefFn(softService("CoreGui")) or guiRoot
			local existingGui = LocalPlayer:WaitForChild("PlayerGui")
			if not (voiceService and voiceInternal) then error("VoiceChat services are not accessible from this script") end

			local TALKING_ICON = "rbxasset://textures/ui/VoiceChat/MicLight/Unmuted0.png"
			local micToggle, iconFrame, iconHolder, redDot
			local function findMicNodes()
				for _, node in ipairs(coreGui:GetDescendants()) do
					if node.Name == "toggle_mic_mute" then
						micToggle = node
					elseif node.Name == "RedVoiceDot" and node:IsA("GuiObject") then
						redDot = node
					end
				end
				if micToggle then
					iconFrame = micToggle:FindFirstChild("IntegrationIconFrame", true)
					if iconFrame then iconHolder = iconFrame:FindFirstChild("IntegrationIcon", true) end
				end
			end
			findMicNodes()
			if not micToggle then
				task.spawn(function() pcall(function() voiceService:joinVoice() end) end)
				task.wait(1.5)
				findMicNodes()
			end
			toast("Unmuting your mic for the bypass. If it stays muted, unmute it yourself", 5)

			local function iconImage()
				if iconHolder and iconHolder:FindFirstChild("1") then return iconHolder["1"].Image end
				return nil
			end
			local unmuted, waited = false, 0
			while not unmuted do
				local image = iconImage()
				if image == MUTED_ICON then pressRealMic()
				elseif image and image:find("Unmuted", 1, true) then -- not just "no longer muted": while voice connects there is another icon
					unmuted = true
				end
				if not unmuted then
					if waited >= 60 then error("timed out waiting for your mic to unmute") end
					if not image then findMicNodes() end -- Roblox built the mic again
					task.wait(0.5)
					waited = waited + 0.5
				end
			end
			task.wait(1)

			task.spawn(function() pcall(function() voiceService:leaveVoice() end) end)
			task.wait(2)
			if getconnectionsFn then
				task.spawn(function()
					pcall(function()
						local cs = getconnectionsFn(voiceInternal.StateChanged)
						for i, c in ipairs(cs) do
							if i >= 7 and c then pcall(function() c:Disable() end) end
						end
					end)
				end)
			end
			task.wait(2)
			task.spawn(function() pcall(function() voiceService:joinVoice() end) end)
			task.wait(1)
			findMicNodes()



			local root
			if gethuiFn then
				local okHui, r = pcall(gethuiFn)
				if okHui then root = r end
			end
			root = root or coreGui or existingGui
			local old = root:FindFirstChild("CustomVoiceController")
			if old then old:Destroy() end

			-- the controller outlives the panel on purpose: it is your mic button now, closing / killing the panel must not take it away
			local controller = new("ScreenGui", { Name = "CustomVoiceController", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
			pcall(function() controller.Parent = root end)
			if not controller.Parent then controller.Parent = existingGui end

			-- 106, 17, 35: only until followMic() finds the real mic
			local hitArea = new("TextButton", { Name = "MicHitArea", Size = UDim2.fromOffset(35, 35), Position = UDim2.fromOffset(106, 17),
				BackgroundTransparency = 1, Text = "", Active = true, ZIndex = 10000 }, controller)
			local customIcon = new("ImageLabel", { Name = "MicIcon", Size = UDim2.fromOffset(MIC_SIZE, MIC_SIZE), BackgroundTransparency = 1, Image = MUTED_ICON, ScaleType = Enum.ScaleType.Fit, ZIndex = 10001 }, hitArea)

			local paused = false
			pcall(function() paused = voiceInternal:IsPublishPaused() end)
			local function applyPaused(value)
				customIcon.Image = value and MUTED_ICON or TALKING_ICON
				if redDot and redDot.Parent then redDot.Visible = not value end
				task.spawn(function() pcall(function() voiceInternal:PublishPause(value) end) end)
			end
			hitArea.MouseButton1Click:Connect(function()
				paused = not paused
				applyPaused(paused)
					keep.muted = paused
					if keep.onMute then keep.onMute(paused) end
			end)
			v2SetMuted = function(value)
				paused = value
				applyPaused(value)
			end
			keep.v2SetMuted = v2SetMuted
			applyPaused(true)
			paused = true

			followMic()
			if redDot and redDot:IsA("GuiObject") then redDot.Visible = not paused end
			voiceInternal.StateChanged:Connect(function()
				pcall(function() paused = voiceInternal:IsPublishPaused() end)
				if redDot and redDot.Parent then redDot.Visible = not paused end
			end)
		end)

		if ok then
			executed, muted = true, true
			applyMicVisual(true)
			setExec("done")
			toast("Bypass active. Use the mic button to mute and unmute.", 5)
		else
			mode = nil
			setExec("idle")
			toast("Bypass failed: " .. tostring(err), 5)
		end
	end)
end
-- [/BYPASS_TWO]

-- [WIRING]
local function runBypass()
	if version == 2 then return runBypassV2() end
	if mode then return alreadyOn("v1") end
	mode = "v1"
	setExec("busy")
	task.spawn(function()
		local ok, result = pcall(runBypassV1)
		if ok and result == true then
			executed = true
			setExec("done")
			toast("Bypass executed")
			pcall(ensureMicHud)
			pcall(syncHud)
		else
			mode = nil
			setExec("idle")
			if ok then toast("Bypass failed: voice chat unavailable", 5) else toast("Bypass failed: " .. tostring(result), 5) end
		end
	end)
end
local function setMuted(value)
	if not executed then return toast("Execute bypass first") end
	if value == nil then value = not muted end
	muted = value
	applyMicVisual(muted)
	if mode == "v2" then
		if v2SetMuted then pcall(v2SetMuted, muted) end
	else
		pcall(syncHud)
		pcall(publishMute)
	end
	push()
end
local function onMute(v) -- the mic button / hud built by the bypass reports here while this copy is alive
	muted = v
	applyMicVisual(v)
	pcall(syncHud)
	push()
end
keep.onMute = onMute
local function pickVersion(index)
	if version == index then return end
	if mode then return toast("A bypass is already on. Rejoin to switch versions", 3) end
	selectVersion(index)
end
chip1.b.MouseButton1Click:Connect(function() pickVersion(1) end)
chip2.b.MouseButton1Click:Connect(function() pickVersion(2) end)
-- the buttons were built before the functions above existed: give them their click handlers now
execBtn.b.MouseButton1Click:Connect(function() if execBtn.enabled then runBypass() end end)
micBtn.b.MouseButton1Click:Connect(function() setMuted(nil) end)

local setOpen
local pill -- standalone only: the minimized panel is a clickable line in this script's own toast stack. With rOSAD it is a line in rOSAD's notification feed instead (it reads "vcb:state")
local function showPill(on)
	if bus then return end
	if on and not pill then
		ensureToastGui()
		pill = mkBtn(toastStack, 0, 0, 120, 28, "VC Bypass", "secondary", function() setOpen(true) end)
		pill.b.LayoutOrder = 0
	end
	if pill then pill.b.Visible = on end
end
local starting = false
local function autoStart() -- opening the panel starts the bypass, unless one is on. The first wait leaves time for ";vcb v1" or a click on Bypass V1
	if mode or starting then return end
	local host = env.KLOSAD -- read now, not at load: rOSAD's Preferences > "Start VC Bypass when it opens". Without rOSAD it is on
	if host and host.cfg and host.cfg.vcbAuto == false then return toast("Unmute your mic, talk into it for 5 seconds, then press Execute Bypass", 5) end
	starting = true
	task.spawn(function()
		task.wait(1.5)
		for _ = 1, 60 do -- no mic in the top bar after a minute: no voice chat here, the Execute button is still there
			if not alive or mode then break end
			if realMic() then runBypass() break end
			task.wait(1)
		end
		starting = false
	end)
end
function setOpen(open)
	panel.Visible = open
	showPill(not open)
	if open then
		autoStart()
		WM.raise(wmH) -- started from rOSAD the window used to open behind the main panel (DisplayOrder 180 against 10000)
		task.defer(place)
	end
	push()
end
closeBtn.b.MouseButton1Click:Connect(function() setOpen(false) end)

local function Kill()
	if not alive then return end
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, u in ipairs(unlisten) do pcall(u) end

	for _, g in ipairs(guis) do pcall(function() g:Destroy() end) end
	if keep.onMute == onMute then keep.onMute = nil end
	if env.KLOSAD_VCB and env.KLOSAD_VCB.Kill == Kill then env.KLOSAD_VCB = nil end
	send("vcb:state", { closed = true })
end

local function doCmd(cmd)
	cmd = tostring(cmd or ""):lower()
	if cmd == "open" then setOpen(true)
	elseif cmd == "close" then setOpen(false)
	elseif cmd == "toggle" then setOpen(not panel.Visible)
	elseif cmd == "mute" then setMuted(true)
	elseif cmd == "unmute" then setMuted(false)
	elseif cmd == "togglemute" then setMuted(nil)
	elseif cmd == "v1" then pickVersion(1)
	elseif cmd == "v2" then pickVersion(2)
	elseif cmd == "run" then runBypass()
	elseif cmd == "state" then push()
	elseif cmd == "kill" then Kill() end
end

-- receiving ports
listen("look", applyLook, true) -- replay = the current look right away
listen("vcb:cmd", doCmd)
listen("unload", Kill)
-- older rOSAD without ports: read its settings now and then instead
if KL and not bus and KL.cfg then
	task.spawn(function()
		local sig
		while alive do
			local c, s = KL.cfg, KL.S
			local now = tostring(c.theme) .. tostring(c.accent) .. tostring(c.opacity) .. tostring(c.glow) .. tostring(c.scale) .. tostring(c.anim) .. tostring(c.uiMode)
			if now ~= sig then
				sig = now
				applyLook({ theme = c.theme, accent = s and s.accent, opacity = c.opacity, glow = c.glow, scale = c.scale, anim = c.anim, uiMode = c.uiMode })
			end
			task.wait(1)
		end
	end)
end

conn(UIS.InputBegan, function(input, processed)
	if processed or bus then return end -- with rOSAD the keybinds are its own
	if input.KeyCode == Enum.KeyCode.RightShift then setOpen(not panel.Visible) end
end)
pcall(function()
	local cam = workspace.CurrentCamera
	if cam then conn(cam:GetPropertyChangedSignal("ViewportSize"), function() if panel.Visible then place() end end) end
end)

env.KLOSAD_VCB = { Kill = Kill, version = VERSION, open = function() setOpen(true) end, cmd = doCmd, isAlive = function() return alive and panelGui.Parent ~= nil end }
applyLook(nil) -- paints everything once (the "look" replay above overrides it when rOSAD is there)
relook.title()
setExec(executed and "done" or "idle")
selectVersion(version)
applyMicVisual(muted)
setOpen(true)
if K_ctx and K_ctx.quiet and K_ctx.quiet.vcb then -- started by rOSAD's Autostart: the panel goes away once the bypass is on. If that fails it stays, so you can see why
	K_ctx.quiet.vcb = nil
	task.spawn(function()
		while alive and not executed do task.wait(0.5) end
		if alive and panel.Visible then setOpen(false) end
	end)
end

-- [/WIRING]