-- NAV INDEX (tags are truth; line ranges auto-synced by apply_patch.py)
-- [BOOT] version, env, wait for game, single-run guard, unload old runs | VERSION, DIR, env | deps: none | L32-60
-- [WM] shared window stacking: getgenv().KLWM, click raises a window above the others (also across scripts) | W.reg(), W.raise() | deps: none | L62-104
-- [LOGCORE] persistent logger in env.KLOSAD_LOG, survives unload / relaunch, backfills chat + console | LG.add(), LG.sub(), LG.tabs | deps: BOOT | L106-284
-- [DATA] builtin slots, GitHub links, welcome/home/tip text | BUILTIN, GITHUB, WELCOME, TIPS | deps: BOOT | L286-415
-- [STATE] service cache, settings load/save, Module Cfg defaults | S, cfg, save(), MODDEF | deps: BOOT | L417-557
-- [THEME] colors, repaint registry, motion (tw = every tween, S.pop = open / close, S.slide = page change), text helpers | THEMES, col(), paint(), tw(), dur(), S.pop(), S.slide(), split(), score() | deps: STATE | L559-787
-- [CMD_CORE] ctx, player find, chat hook, mute/listen, keybind helpers, Run(), TOGGLES, register | ctx, ctx.Run, ctx.register, TOGGLES | deps: STATE, THEME | L789-1566
-- [CMD_BUILTIN] small built-in command files | CMD[] | deps: CMD_CORE | L1568-2483
-- [CMD_EXTRA] movement, defense, blink, names, servers (ctx.SRV), voice, hide, hideui, baseplate, tools (also the ;avatars and ;grass launchers), autoexec, autostart, notifier, cleanup, playernames, update, void/autovoid | def(), SRV, TOOLS, openTool, setAutoExec | deps: CMD_CORE | L2485-8012
-- [UI_SHARED] gui root, widget builders, window style (S.halo shadow + glow + lit edge, S.chrome window border, S.winTr() the one UI Opacity curve, S.surf card / well / strip), toast, welcome, HUD, search, mouse sync | fr(), txt(), btn(), input(), seg(), S.switch, S.notch, ST, ui.toast, ui.matches, ctx.AV | deps: THEME, CMD_CORE | L8014-9285
-- [UI_BAR] command bar, suggestions, history | ui.openBar, ui.closeBar, ui.search, ui.sugRender | deps: UI_SHARED | L9287-9869
-- [AUTOFILL] click sink, suggestion lists under text boxes | S.sink(), ui.autofill(), ui.cmdFill(), ui.listFill(), ui.nameFill() | deps: UI_SHARED | L9871-10022
-- [UI_PANEL] panel frame, layout table L, sidebar tabs, page motion, loading | L, S.page() page header, pages, onShow, ui.selectTab, ui.setPanel, ui.busy, ui.lazy | deps: UI_SHARED | L10025-10455
-- [PG_HOME] Home page: profile, bio/tip, server hero, stats, actions | bannerShow(), stats loop, avatar total | deps: UI_PANEL | L10457-10776
-- [PG_PLAYERS] Players page (cards, sort, voice) and Servers page | render(), card(), slider(), ctx.SRV | deps: UI_PANEL | L10778-11347
-- [PROFILE] player profile window | ui.openProfile, ui.closeProfile, build() | deps: UI_PANEL, PG_PLAYERS | L11348-11750
-- [LOGS] resizable logs window (coloured, filter, copy / clear / save, autofill), a view on LOGCORE that only draws the lines on screen | ui.logs, rich(), rebuild(), draw(), L.open() | deps: UI_SHARED, LOGCORE, AUTOFILL | L11752-12734

-- [PG_SCRIPTS] Load scripts page | item(), ghInfo() | deps: UI_PANEL, DATA | L12737-12836
-- [PG_CMDS] Commands page | render() | deps: UI_PANEL | L12838-12899
-- [PG_FLOW] flow layout helpers for simple pages | flow(), fhdr(), fgroup(), frow(), S.fhdr(), S.frow() (floating windows) | deps: UI_PANEL | L12901-12955
-- [PG_LOOK] Look and feel Preferences tab (ui.prefTab) | card rows, HSL picker | deps: PG_FLOW | L12957-13072
-- [PG_AUTOSTART] Autostart page | add(), QUICK, render() | deps: PG_FLOW | L13075-13260
-- [UTIL] floating utility windows: Time Tools (clock with world clocks / timer / stopwatch) and Calculator, built once then shown / hidden; ;timer / ;sw / ;clock / ;calc, the clock settings sheet (24h, seconds, date, weekday, UTC, world offset / date), the timer and stopwatch lines of Active effects and the segmented dynamic island (text island in Legacy UI) | ui.util.openTime, ui.util.openCalc, ui.utilRescale, ui.utilOn, ui.utilLine, parseDur, ZONES, zoneText, islandTick, mkWin, evalExpr | deps: UI_PANEL | L13262-14720
-- [EMOTES] catalog emotes, owned or not: ;emote / ;unemote and the Emotes window (search, favorites) | play(), stop(), search(), U.openEmotes() | deps: UTIL | L14722-14899
-- [PG_UTIL] Utilities page: the launcher for the three floating windows | launch() | deps: PG_FLOW | L14901-14942
-- [PG_KEYS] Keybinds page | keyTile(), card(), ui.refreshKeys | deps: PG_FLOW | L14944-15192
-- [PG_MODCFG] Module Cfg page | numRow(), strRow(), togRow(), optRow(), section search box | deps: PG_FLOW | L15194-15357
-- [PG_PREFS] Preferences page, tab strip (General / Look and feel / Performance / Logs / System) | preftab(), refresh(), refreshSys(), ui.refreshNu | deps: PG_FLOW, PG_LOOK | L15359-15546
-- [ENTRY] apply settings, input wiring, unload, startup | ui.apply, ui.rescale, ui.unload, env.KLOSAD | deps: all | L15548-15782
-- [BOOT]
local VERSION = "1.6.3"
local DIR = "KLOSAD"
local env = (getgenv and getgenv()) or _G
local PROF = { t0 = os.clock(), last = os.clock(), n = {} } -- load timing: run work per stage, printed once at the end (compile time is NOT in here: it happens before line 1)
local function rest(name) -- one frame of rest per stage so executing never freezes the client
	PROF.n[#PROF.n + 1] = name .. " " .. math.floor((os.clock() - PROF.last) * 1000) .. "ms"
	task.wait()
	PROF.last = os.clock()
end
-- the executor's autoexec folder and queue_on_teleport can both start a run after a rejoin / hop. The second run found no env.KLOSAD yet, so both stayed alive and exiting rOSAD only stopped one (lag). Only one run may boot.
if env.KLOSAD_BOOT and os.time() - env.KLOSAD_BOOT < 30 then warn("[KLOSAD] a run is still starting (or one crashed while starting): try again in 30 s"); return end
env.KLOSAD_BOOT = os.time()
-- an autoexec folder runs this before the game is ready: lp, the camera and CoreGui are still nil, so half the script errored out. Wait first.
if not game:IsLoaded() then game.Loaded:Wait(); task.wait(1) end
repeat task.wait() until game:GetService("Players").LocalPlayer and workspace.CurrentCamera
if env.KLOSAD and env.KLOSAD.Unload then pcall(env.KLOSAD.Unload) end
-- every finished run registers its unload here, so a run that lost env.KLOSAD (autoexec + teleport loader, re-exec) is still cleaned up
local olds = env.KLOSAD_ALL or {}
env.KLOSAD_ALL = {} -- emptied first: each unload removes itself from the list, which made ipairs skip every second run
for _, fn in ipairs(olds) do pcall(fn) end
pcall(function() game:GetService("ContextActionService"):UnbindAction("KLOSAD_Shift") end)
pcall(function() game:GetService("ContextActionService"):UnbindAction("KLOSAD_Block") end)
-- a run that errored before the end, or lost env.KLOSAD, leaves its gui, blur and render steps behind; they stack with this run and eat fps
for _, n in ipairs({ "KLSync", "KLSpiderCam", "KLOSAD_Mouse", "KLVoid" }) do pcall(function() game:GetService("RunService"):UnbindFromRenderStep(n) end) end
for _, get in ipairs({ function() return game:GetService("CoreGui") end, function() return game:GetService("Players").LocalPlayer.PlayerGui end, function() return game:GetService("Lighting") end }) do
	pcall(function() for _, o in ipairs(get():GetChildren()) do if o.Name == "KLOSAD" or o.Name == "KLOSAD_Blur" then o:Destroy() end end end)
end
-- [/BOOT]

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

-- [LOGCORE]
-- ===== persistent logger. Installed ONCE per session into env.KLOSAD_LOG and never taken down: closing the logs window, ;unload, ;kill, a relaunch or a re-execute of rOSAD
-- leave it running, so nothing is missed in between and the history is still there when the window comes back. The window (LOGS) only subscribes to it.
-- Records: { n, ts, tab, tag, text, who, wcol, badge }. Tabs keep every line of the session. The LOGS block writes them to a file of their own (KLOSAD/logs/auto); this table is still the live copy.
do
	local LG = env.KLOSAD_LOG
	if not (LG and LG.v == 2) then
		if LG then LG.dead = true end -- an older logger: its hooks stay but go quiet
		LG = { v = 2, tabs = {}, subs = {}, nsub = 0, seq = 0, friends = {} }
		env.KLOSAD_LOG = LG
		local Players, LogService, TCS = game:GetService("Players"), game:GetService("LogService"), game:GetService("TextChatService")
		local plr = Players.LocalPlayer
		local ENT = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'" }
		local function live() return env.KLOSAD_LOG == LG end
		local function clock(t) -- HH:MM:SS.mmm (some executors ship a cut down os.date)
			t = t or tick()
			local ok, s = pcall(os.date, "%H:%M:%S", math.floor(t))
			return (ok and type(s) == "string" and s or "--:--:--") .. (".%03d"):format(math.floor(t % 1 * 1000))
		end
		local function hexc(c) return ("#%02X%02X%02X"):format(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
		local function strip(s) s = tostring(s):gsub("<[^>]+>", ""); s = s:gsub("&(%a+);", ENT); return (s:gsub("[:%s]+$", ""):gsub("^%s+", "")) end

		-- x = { who, wcol (#RRGGBB), t (epoch seconds), badge, pm }
		function LG.add(tab, tag, text, x)
			if not live() then return end
			x = x or {}
			local list = LG.tabs[tab]
			if not list then list = {}; LG.tabs[tab] = list end
			LG.seq = LG.seq + 1
			local body = tostring(text)
			if #body > 2000 then body = body:sub(1, 2000) .. " ..." end -- shortcut: one dumped table is longer than the whole tab is worth drawing, when to upgrade: wrapping long lines in the view
			local r = { n = LG.seq, ts = clock(x.t), tab = tab, tag = tag, text = body, who = x.who, wcol = x.wcol, badge = x.badge, pm = x.pm }
			list[#list + 1] = r

			for id, fn in pairs(LG.subs) do if not pcall(fn, "add", r) then LG.subs[id] = nil end end
			return r
		end
		function LG.sub(fn) LG.nsub = LG.nsub + 1; LG.subs[LG.nsub] = fn; return LG.nsub end
		function LG.unsub(id) LG.subs[id] = nil end
		function LG.clear(tab)
			LG.tabs[tab] = {}
			for id, fn in pairs(LG.subs) do if not pcall(fn, "clear", tab) then LG.subs[id] = nil end end
		end
		function LG.plain(r) -- built once per line: the filter and Save read every line again on each keystroke
			if not r.p then r.p = r.ts .. " [" .. r.tag .. "]" .. (r.badge and (" [" .. r.badge .. "]") or "") .. " " .. (r.who and (r.who .. ": ") or "") .. r.text end
			return r.p
		end

		-- Roblox's default chat name colour: a hash of the name picks one of eight
		local NAMECOL = { Color3.fromRGB(253, 41, 67), Color3.fromRGB(1, 162, 255), Color3.fromRGB(2, 184, 87), BrickColor.new("Bright violet").Color,
			BrickColor.new("Bright orange").Color, BrickColor.new("Bright yellow").Color, BrickColor.new("Light reddish violet").Color, BrickColor.new("Brick yellow").Color }
		function LG.nameColor(p, name)
			if p and p.Team and not p.Neutral then return hexc(p.TeamColor.Color) end -- teams colour the name
			local v, n = 0, #name
			for i = 1, n do
				local c, ri = name:byte(i), n - i + 1
				if n % 2 == 1 then ri = ri - 1 end
				if ri % 4 >= 2 then c = -c end
				v = v + c
			end
			return hexc(NAMECOL[v % #NAMECOL + 1])
		end

		-- ---- players: JOIN / LEFT / HERE with a badge (YOU / FRIEND / BLOCKED / ALT / PLAYER). LG.tagger(p) lets rOSAD add ALT
		local function badge(p)
			if p == plr then return "YOU" end
			local ok, ids = pcall(function() return game:GetService("StarterGui"):GetCore("GetBlockedUserIds") end)
			if ok and type(ids) == "table" and table.find(ids, p.UserId) then return "BLOCKED" end
			if LG.tagger then local ok2, t = pcall(LG.tagger, p); if ok2 and t then return t end end
			return LG.friends[p.UserId] and "FRIEND" or "PLAYER"
		end
		local function pcol(p) return LG.nameColor(p, p.Name) end
		local function plog(tag, p) -- the name carries the colour the game would give it; the badge says what kind of player
			LG.add("Players", tag, ("id %d   %dd old"):format(p.UserId, p.AccountAge), { who = ("%s (@%s)"):format(p.DisplayName, p.Name), wcol = pcol(p), badge = badge(p) })
		end
		Players.PlayerAdded:Connect(function(p) pcall(plog, "JOIN", p) end)
		Players.PlayerRemoving:Connect(function(p) pcall(plog, "LEFT", p) end)

		-- ---- chat: every line you can see, yours included, with the colour the game gives the name (PrefixText colour, team colour, or the default name colour)
		local function chatTag(ch)
			local n = ch and ch.Name or "RBXGeneral"
			if n == "RBXGeneral" then return "CHAT" elseif n == "RBXTeam" then return "TEAM" elseif n:sub(1, 10) == "RBXWhisper" then return "WHISPER" elseif n == "RBXSystem" then return "SYSTEM" end
			return (n:gsub("^RBX", ""):upper():sub(1, 8))
		end
		local function onMsg(msg)
			local src, pre = msg.TextSource, tostring(msg.PrefixText or "")
			local text = tostring(msg.Text or ""):gsub("&(%a+);", ENT)
			if not src then return LG.add("Chat", "SYSTEM", strip(text)) end
			local p = Players:GetPlayerByUserId(src.UserId)
			local c
			for h in pre:gmatch("[cC]olor%s*=%s*[\"']?(#%x%x%x%x%x%x)") do c = h end
			if not c then local r, g, b = pre:match("rgb%((%d+)%s*,%s*(%d+)%s*,%s*(%d+)%)"); if r then c = ("#%02X%02X%02X"):format(r, g, b) end end
			local name = strip(pre)
			if name == "" then name = src.Name end
			LG.add("Chat", chatTag(msg.TextChannel), text, { who = name, wcol = c or LG.nameColor(p, src.Name) })
		end
		local function hook()
			pcall(function()
				if TCS.ChatVersion == Enum.ChatVersion.LegacyChatService then
					local function watch(p) p.Chatted:Connect(function(m, to) pcall(LG.add, "Chat", to and "WHISPER" or "CHAT", m, { who = p.Name, wcol = LG.nameColor(p, p.Name) }) end) end
					for _, p in ipairs(Players:GetPlayers()) do watch(p) end
					Players.PlayerAdded:Connect(watch)
				else
					TCS.MessageReceived:Connect(function(m) pcall(onMsg, m) end)
				end
			end)
			pcall(function()
				LogService.MessageOut:Connect(function(m, k)
					local t = k == Enum.MessageType.MessageError and "ERROR" or k == Enum.MessageType.MessageWarning and "WARN" or k == Enum.MessageType.MessageInfo and "INFO" or "OUTPUT"
					pcall(LG.add, "Console", t, m)
				end)
			end)
			pcall(function() plr.OnTeleport:Connect(function(s) pcall(LG.add, "Console", "INFO", "teleport " .. tostring(s)) end) end)
		end

		-- ---- what already exists when the logger starts: the F9 console history and the chat window that is on screen
		local function backfill()
			pcall(function()
				for _, e in ipairs(LogService:GetLogHistory()) do
					local k = e.messageType
					LG.add("Console", k == Enum.MessageType.MessageError and "ERROR" or k == Enum.MessageType.MessageWarning and "WARN" or k == Enum.MessageType.MessageInfo and "INFO" or "OUTPUT", e.message, { t = e.timestamp })
				end
			end)
			pcall(function() -- best effort: the new chat's message labels (their layout differs between Roblox versions, anything unreadable is skipped)
				local ec = game:GetService("CoreGui"):FindFirstChild("ExperienceChat")
				if not ec then return end
				local seen = {}
				for _, d in ipairs(ec:GetDescendants()) do
					if d.Name == "TextMessage" and (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Parent and not seen[d.Parent] then
						seen[d.Parent] = true
						local pt = d:FindFirstChild("PrefixText") or d.Parent:FindFirstChild("PrefixText", true)
						local rawPre = pt and pt.Text or ""
						local body = strip(d.Text)
						local name = strip(rawPre)
						if name ~= "" and body:sub(1, #name) == name then body = body:sub(#name + 1):gsub("^[:%s]+", "") end
						if body ~= "" then
							local c
							for h in (rawPre .. d.Text):gmatch("[cC]olor%s*=%s*[\"']?(#%x%x%x%x%x%x)") do c = c or h end
							local p = name ~= "" and (Players:FindFirstChild(name) or nil)
							if not p then for _, q in ipairs(Players:GetPlayers()) do if q.DisplayName == name then p = q break end end end
							LG.add("Chat", name == "" and "SYSTEM" or "CHAT", body, name ~= "" and { who = name, wcol = c or LG.nameColor(p, name) } or nil)
						end
					end
				end
			end)
		end

		-- ---- print / warn / rconsole*: the output of every script, through the shared executor globals so other scripts are caught too
		local function join(...) local n, t = select("#", ...), {}; for i = 1, n do t[i] = tostring((select(i, ...))) end; return table.concat(t, " ") end
		local busy = false
		local function wrap(orig, tag)
			return function(...)
				if not busy and live() then busy = true; pcall(LG.add, "Scripts", tag, join(...)); busy = false end
				return orig(...)
			end
		end
		env.print, env.warn = wrap(env.print or print, "PRINT"), wrap(env.warn or warn, "WARN")
		for name, tag in pairs({ rconsoleprint = "CONSOLE", rconsolewarn = "CONSOLE WARN", rconsoleerr = "CONSOLE ERR", consoleprint = "CONSOLE", rconsoleinfo = "CONSOLE" }) do
			if type(env[name]) == "function" then env[name] = wrap(env[name], tag) end
		end

		backfill()
		LG.add("Console", "INFO", ("logger started   place %s   job %s"):format(tostring(game.PlaceId), tostring(game.JobId ~= "" and game.JobId or "studio")))
		hook()
		task.spawn(function() -- friends first so the players already here carry a real badge; a join that beats it reads PLAYER
			pcall(function()
				local pages = Players:GetFriendsAsync(plr.UserId)
				repeat
					for _, f in ipairs(pages:GetCurrentPage()) do LG.friends[f.Id] = true end
					if pages.IsFinished then break end
					pages:AdvanceToNextPageAsync()
				until not live()
			end)
			for _, p in ipairs(Players:GetPlayers()) do pcall(plog, "HERE", p) end
		end)
	end
	LG.MAX = math.huge -- a logger that an older rOSAD started in this session still looks at its cap
end
-- [/LOGCORE]

-- [DATA]
-- >>> BUILTIN: locked pre-installed scripts. Paste each script between its two marker lines.
-- An empty slot is simply not listed under Load scripts (and the matching command falls back to its GITHUB link below).
local BUILTIN = {
	{ name = "Lighting Utility", desc = "Real camera blur, focus presets", src = [==[
-- >>> PASTE LIGHTING UTILITY BELOW THIS LINE <<<

-- >>> PASTE LIGHTING UTILITY ABOVE THIS LINE <<<
]==] },
	{ name = "Cobalt", desc = "Remote spy", src = [==[
-- >>> PASTE COBALT BELOW THIS LINE <<<

-- >>> PASTE COBALT ABOVE THIS LINE <<<
]==] },
	{ name = "Dex", desc = "Explorer", src = [==[
-- >>> PASTE DEX BELOW THIS LINE <<<

-- >>> PASTE DEX ABOVE THIS LINE <<<
]==] },
	{ name = "Kelsec", desc = "In-game executor", src = [==[
-- >>> PASTE KELSEC BELOW THIS LINE <<<

-- >>> PASTE KELSEC ABOVE THIS LINE <<<
]==] },
	{ name = "WorkWell", desc = "Aim assist", src = [==[
-- >>> PASTE WORKWELL BELOW THIS LINE <<<

-- >>> PASTE WORKWELL ABOVE THIS LINE <<<
]==] },
	{ name = "KL HL XP", desc = "Half-life movement and physics", src = [==[
-- >>> PASTE KL HL XP BELOW THIS LINE <<<

-- >>> PASTE KL HL XP ABOVE THIS LINE <<<
]==] },
	{ name = "Mic Up Grass", desc = "Mic Up only: client-side terrain grass on the baseplates (;grass)", src = [==[
-- >>> PASTE MIC UP GRASS BELOW THIS LINE <<<

-- >>> PASTE MIC UP GRASS ABOVE THIS LINE <<<
]==] },
}

-- >>> GITHUB: loadstring links. Use a commit hash in the URL so a repo change can't run unreviewed code.
local GITHUB = {
	{ name = "HLXP", desc = "KL HL XP: half-life movement and physics", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/HLXP.lua" },
	{ name = "Dex++", desc = "Explorer (Dex Plus Plus, stable 3.0)", url = "https://github.com/AZYsGithub/DexPlusPlus/releases/download/stable-3.0/out.lua" },
	{ name = "Kelsec", desc = "In-game executor", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Kelsec.lua" },
	{ name = "WorkWell", desc = "Aim assist", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Workwell%20Aimassist.lua" },
	{ name = "Cobalt", desc = "Remote spy", url = "https://github.com/notpoiu/cobalt/releases/latest/download/Cobalt.luau" },
	{ name = "RSpy", desc = "Remote spy (SimpleSpy V3)", url = "https://raw.githubusercontent.com/infyiff/backup/main/SimpleSpyV3/main.lua" },
	{ name = "ALogger", desc = "Audio logger: logs sounds as they play", url = "https://raw.githubusercontent.com/infyiff/backup/main/audiologger.lua" },
	{ name = "Freeze Instance Saver", desc = "Saves the instance with humanoids and players", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Freeze%20Instance%20Saver.lua" },
	{ name = "LiU", desc = "Lighting Utility", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/LiU%20v9.lua" },
	{ name = "Name Spoofer", desc = "Name spoofer / streamer mode", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Name%20Spoofer.lua" },
	{ name = "No Sit", desc = "Seats can't seat you (used by antisit)", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/No%20Sit.lua" },
	{ name = "Tetris", desc = "Tetris in a window", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Tetris.lua" },
	{ name = "WWA Phantom Forces (Workwell)", desc = "WorkWell aim assist for Phantom Forces", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/WWA%20Phantom%20Forces.lua" },
	{ name = "Tool Properties Editor", desc = "Edits properties for tools (inventory)", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Properties%20Editor.lua" },
	{ name = "VC Bypasser", desc = "Voice chat bypass: prevents you from getting kicked from voice chat", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/VC_Bypass.lua" },
	{ name = "KL PF XP", desc = "Half-Life / GoldSrc style movement in Phantom Forces", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/KL%20PF%20XP.lua" },
	{ name = "Avatar Discovery", desc = "Player discovery: filter by worn items and skin brightness, 3D avatar preview (;avatars)", url = "https://github.com/waterpb/KL-rOSAD-Components/raw/refs/heads/main/Avatar_Discovery.lua" },
	{ name = "Mic Up Grass", desc = "Mic Up only: client-side terrain grass on the baseplates (;grass)", url = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/Mic_Up_Grass.lua" },
}

local WELCOME = {
	[==[Welcome back. rOSAD kept your settings. You're welcome.]==],
	[==[rOSAD loaded in under a second. Just thought you should know.]==],
	[==[Command bar's open. Don't just stare at it.]==],
	[==[Everything loaded. Break something, we'll wait.]==],
	[==[The panel's ready. Your move, hotshot.]==],
	[==[Back already? Respect. Type something.]==],
	[==[Command bar's open. It doesn't bite. Byfron does, but that's different.]==],
	[==[Loaded. Try not to type ;cmds ten times in a row.]==],
	[==[All modules loaded. Nothing has crashed yet. Give it a minute.]==],
	[==[Your settings made it back in one piece. Can't say the same for your last session.]==],
	[==[rOSAD is up. The command bar is open and your excuses are closed.]==],
	[==[Modules ready. Go on, pick a command. Any command.]==],
	[==[Everything's loaded and customizable (or at least some of it). Get to work.]==],
	[==[Welcome back, you menace. Command bar's yours.]==],
	[==[Loaded without a single error. Don't jinx it.]==],
	[==[The cursor's blinking. That's rOSAD's way of saying hurry up.]==],
	[==[Settings restored, loops cleared, ego intact. Let's go.]==],
	[==[You're in. The command bar is open, so use it.]==],
	[==[Ready when you are. Actually, ready before you are. Hurry up.]==],
	[==[Fresh session, clean slate. Go ahead and ruin it.]==],
	[==[Command bar's open. Typos are free, so take your shot.]==],
	[==[Back for another round? Good. The panel's warmed up.]==],
	[==[Everything's loaded. Whatever happens next is on you, chief.]==],
	[==[No errors on startup. That's already better than yesterday.]==],
	[==[rOSAD is awake. The command bar is open. Choose violence (the scripting kind).]==],
	[==[Welcome back. Your last command is still in the history. We saw it.]==],
}

local HOME_MSGS = {
	[==[Welcome to your favourite and trusted open-source admin panel, rOSAD.]==],
	[==[Welcome to rOSAD, for the humble scripters and exploiters.]==],
	[==[Welcome to rOSAD. You're not about to cheat on a game with this, are you? ...Right?]==],
	[==[Be gentle with Byfron. It bites, and that one's not on us.]==],
	[==[Welcome to rOSAD. Everything here is legal. Probably.]==],
	[==[Welcome back. Your admin privileges have been verified by absolutely no one.]==],
	[==[Loaded successfully. Whether it works is between you and the game.]==],
	[==[Welcome to rOSAD. 40% fewer errors than yesterday's build. We counted. Mostly.]==],
	[==[Welcome to rOSAD. Any resemblance to a functioning script is purely intentional.]==],
	[==[Thanks for choosing rOSAD. Your patience has been noted and will be needed.]==],
	[==[rOSAD is open source, so if it breaks, you're technically on the dev team.]==],
	[==[Welcome to rOSAD, where "it works on my machine" is a core design principle.]==],
	[==[Byfron says hi. We told it you were just browsing.]==],
	[==[Welcome. Not responsible for lag, bans, or sudden existential dread.]==],
	[==[Built, broken, and rebuilt more times than we'll admit.]==],
	[==[Structured with care, debugged with questionable patience.]==],
	[==[If something looks too clean, we're as surprised as you are.]==],
	[==[Every bug was found the hard way, usually twice.]==],
	[==[rOSAD loaded. It took a lot of "why is this nil" to get here.]==],
	[==[Somewhere in here is a pcall holding everything together. Nobody knows which one.]==],
	[==[Oh, you're back. Great. Let's go.]==],
	[==[The commands are all documented. Not that anyone checked.]==],
	[==[Customizable (or at least some), so every complaint is technically your fault.]==],
	[==[Customize everything. Break everything. Reset it and pretend it never happened.]==],
	[==[Welcome back, you menace. The command bar missed you.]==],
	[==[Misspelled a command? rOSAD saw it. rOSAD said nothing.]==],
}

local TIPS = {
	"Did you know that you can change your default prefix bind to a custom key? Go to the Keybinds tab.",
	"Type part of a command in the bar and press Tab to complete it.",
	"bind f fly 80 binds F to a command. Manage binds in the Keybinds tab.",
	"Drop your own command files in KLOSAD/commands, then type reload.",
	"Preferences > Reset all effects turns off fly, noclip, esp and more in one click.",
	"Drag the panel by its title bar.",
}
-- [/DATA]

-- [STATE]
-- S = service cache + shared state; ui = functions the UI part fills in
-- FIX: a failed GetService used to return the error text (truthy), so S.barOpen / S.capture etc. were always "set". Now returns nil.
local S = setmetatable({ cons = {}, sel = 1, cur = {}, launched = {}, alive = true }, { __index = function(t, k)
	local ok, v = pcall(game.GetService, game, k)
	if ok then t[k] = v; return v end
end })
-- >>> SELF_URL (optional): if you host this script on GitHub, put its raw link here. Auto execute uses it when there is no local copy.
local SELF_URL = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/refs/heads/main/!%20KL%20rOSAD%20Main.lua"

-- accept the github.com/.../blob/... page link too: the loader needs the raw file
SELF_URL = (SELF_URL:match("^%s*(.-)%s*$"):gsub("^https://github%.com/([^/]+)/([^/]+)/blob/", "https://raw.githubusercontent.com/%1/%2/"))

local ui = {}

local request = (syn and syn.request) or http_request or request
local HAS_FS = (readfile and writefile and listfiles and isfolder and makefolder) and true or false
local HAS_LOAD = pcall(function() return loadstring("return 1")() end)

-- ===== settings ============================================================
local DEFAULTS = {
	theme = "Dark", opacity = 0.8, glow = 75, shadow = 50, banner = {}, accent = "#FF2356", anim = 1, scale = 1, logsGeo = {}, logsOpt = {}, uiMode = "new",
	lines = 12, blur = 1, pos = "Center", barKey = "Semicolon", panelKey = "RightShift",
	toasts = true, bio = "", bios = {}, binds = {}, autoExec = false, avc = false, vcbAuto = true, mod = {}, util = {}, exp = {}, hist = {}, startBar = true, autostart = {},
	fpsOff = 0, renderOff = true, ramHold = true, -- background window: FPS cap (0 = off), 3D rendering off, RAM hold while several clients run
	wps = {}, -- waypoints per experience: { [placeId] = { { name, x, y, z }, ... } }
	kbTabs = {}, kbActive = "default", expIcon = {}, carry = {}, sugCols = false, selfPath = "", aliases = {}, kbDefName = "Default", listenPad = 0, srvRegion = "", srvSort = "Ping", srvDesc = false, srvMax = 50, notifyUsers = {}, nuPoll = 60, plSort = "A-Z", plPoll = 1,
	bakKeep = 259200, -- settings backups kept this long, in seconds (Preferences > Settings backups, 0 = none)
	lazy = true, prefTab = "General", -- build a panel page the first time you open it; the Preferences tab you last looked at
}
local cfg = {}
for k, v in pairs(DEFAULTS) do cfg[k] = v end
cfg.binds = {}
cfg.mod = {}
cfg.exp = {}
cfg.hist = {}
cfg.kbTabs = {}
cfg.expIcon = {}
cfg.banner = {}
cfg.carry = {}
cfg.aliases = {}
cfg.notifyUsers = {}
cfg.bios = {}
cfg.autostart = { onExec = true, items = {} }
cfg.logsGeo = {}
cfg.logsOpt = {}
cfg.util = {} -- Time Tools: its clock settings, cities, presets, window positions. Loaded below from the settings file (it was saved but never read back before)

local function save()
	if not writefile then return end
	pcall(function()
		if makefolder and isfolder and not isfolder(DIR) then makefolder(DIR) end
		writefile(DIR .. "/settings.json", S.HttpService:JSONEncode(cfg))
	end)
end

if readfile and isfile then
	pcall(function()
		if isfile(DIR .. "/settings.json") then
			for k, v in pairs(S.HttpService:JSONDecode(readfile(DIR .. "/settings.json"))) do
				if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then cfg[k] = v end
			end
		end
	end)
end
-- logs options (Preferences > Logs): a missing value takes its default, so an older settings file just works
do
	local D = { font = "Code", size = 9, gap = 1, time = "ms", tags = true, nameCol = true, tint = true, follow = true, tab = "Last", fx = true, keep = 604800 }
	for k, v in pairs(D) do if cfg.logsOpt[k] == nil then cfg.logsOpt[k] = v end end

	if not ({ [86400] = true, [259200] = true, [604800] = true, [1209600] = true })[cfg.logsOpt.keep] then cfg.logsOpt.keep = D.keep end
end
-- background FPS has five settings (0 / 5 / 15 / 30 / 60): an old saved 10 / 20 snaps to the nearest one instead of showing nothing selected
do
	local opts, v, best = { 0, 5, 15, 30, 60 }, tonumber(cfg.fpsOff) or 0, nil
	for _, o in ipairs(opts) do
		if not best or math.abs(o - v) < math.abs(best - v) then best = o end
	end
	cfg.fpsOff = best
end
if not ({ [0] = true, [86400] = true, [259200] = true, [604800] = true })[cfg.bakKeep] then cfg.bakKeep = DEFAULTS.bakKeep end

-- settings backups: KLOSAD/settings.json is copied into KLOSAD/backups when rOSAD loads (that copy is how the last session ended, even after a hard
-- close) and on unload, and every copy older than Preferences > Settings backups is deleted (None deletes them all)
local BAKDIR = DIR .. "/backups"
local function backupCfg()
	if not (writefile and listfiles) then return end
	local keep, now = cfg.bakKeep * 86400, os.time() -- bakKeep is seconds, keep is the age limit (0 = keep none)
	local ok, files = pcall(listfiles, BAKDIR)
	files = ok and type(files) == "table" and files or {}
	if keep > 0 then -- the number in the name is the deadline check's only clock: listfiles gives no timestamps
		pcall(function()
			if makefolder and isfolder and not isfolder(BAKDIR) then makefolder(BAKDIR) end
			writefile(BAKDIR .. "/settings-" .. now .. ".json", S.HttpService:JSONEncode(cfg))
		end)
	end
	if delfile then -- shortcut: deleting old copies needs delfile; an executor without it only piles them up
		for _, f in ipairs(files) do
			local t = tonumber(tostring(f):match("settings%-(%d+)%.json$"))
			if t and (keep == 0 or now - t > keep) then pcall(delfile, f) end
		end
	end
end
backupCfg()


-- Module Cfg defaults: every value-based command has a default and (where it makes sense) a multiplier
local MODDEF = {
	flyDef = 50, flyMult = 1, vflyDef = 50, vflyMult = 1, cflyDef = 50, cflyMult = 1, jumpfly = 50, speedDef = 16, speedMult = 1, jpDef = 50, jpMult = 1, spinDef = 2, spinMult = 1,
	tpMode = "Multiplier", tpDef = 2, tpCap = 10, followRadius = 5, fpsCorner = "TR", islOn = true, islClock = true, islFps = false, islDate = true, islWeek = false, islWeekLong = false, islUtc = true, islZone = true, islZoneN = 1, islTimer = false, islSw = false, isl24 = true, islSecs = true, islBold = true, islDateFmt = 1, islSep = "·", islSize = 10, islAlpha = 0.12, ragdollBlock = true,
	streamMe = "Streamer", streamOthers = "Pasta Hater",
	bpDist = 1.5, bpHeight = 0.5, babyDist = 2.2, babyHeight = 0.5, babyRot = 35, babyLean = 0,
	leftDist = 3, rightDist = 3, -- ;lefta / ;righta: how far beside the target you sit
	afRadius = 15, afThreshold = 120, afRestore = 1.5, atpMin = 40, akMax = 80, aeThreshold = 500, aeDuration = 2,
	afkInterval = 60, spamCount = 3, avHeight = 50, defNotify = true,
	floatStep = 2, floatSpeed = 20, floatCarry = true, floatStyle = "rosad", floatDebug = false, antiManip = true, lockGuard = true, espCustom = false, espColor = "#FF3B3B", actOn = true, actCorner = "BL",
	predOn = false, predMult = 1, srvShow = false, srvHide = 0.5, attachVel = true, attachLead = 0, attachRoot = false, attachWeld = "both", -- attachWeld: "rep" / "weld" / "both" / "off" (on by default, "both", so the weld is always made, see ;attachweld)
	chStyle = "Cross", chLen = 6, chGap = 4, chThick = 2, chOutline = 1, chOutlineAlpha = 1, chColor = "#00FF00", chCursor = false,
	headDist = 1.5, headHeight = 1.5, headSide = 0, headSweep = true, headSweepAmp = 0.5, headSweepSpeed = 10,
	backDist = 1.2, backHeight = 0.5, backSide = 0, backSweep = true, backSweepAmp = 0.5, backSweepSpeed = 20, srvPingMult = 2,
	ph1Mult = 1, spWall = 3, fcDef = 50, fcSens = 1, autoScan = true,
}
for k, v in pairs(MODDEF) do
	if type(cfg.mod[k]) ~= type(v) then cfg.mod[k] = v end
end
if cfg.mod.floatStyle ~= "iy" and cfg.mod.floatStyle ~= "rosad" then cfg.mod.floatStyle = MODDEF.floatStyle end
-- one-time: move saved Back attach values to the standalone script's (sweep on); edits made afterwards stay
if not cfg.mod.backV2 then
	cfg.mod.backV2 = true
	cfg.mod.backDist, cfg.mod.backSweep, cfg.mod.backSweepSpeed = MODDEF.backDist, MODDEF.backSweep, MODDEF.backSweepSpeed
end
-- one-time: the segmented island starts with all its parts on (time, date + day, UTC, city, timer, stopwatch); edits made afterwards stay
if not cfg.mod.islV2 and cfg.uiMode ~= "legacy" then
	cfg.mod.islV2 = true
	for _, k in ipairs({ "islClock", "islDate", "islWeek", "islUtc", "islZone", "islTimer", "islSw" }) do cfg.mod[k] = true end
end

if cfg.uiMode ~= "legacy" then cfg.uiMode = "new" end -- New UI (default) or Legacy UI style; picks the style sheet at boot
if type(cfg.autostart.items) ~= "table" then cfg.autostart.items = {} end
if type(cfg.autostart.onExec) ~= "boolean" then cfg.autostart.onExec = true end
-- [/STATE]

-- [THEME]
-- ===== theme + small helpers ===============================================
local rgb = Color3.fromRGB
-- Colors resolved from the reference deck (tx1=black, bg1=white, bg2=E7E6E6, with the lumMod values applied).
local THEMES = {
	Dark = { panel = rgb(8, 8, 10), panelEdge = rgb(52, 50, 58), inner = rgb(15, 15, 18), edge = rgb(72, 70, 80), bar = rgb(15, 15, 18),
		tabOn = rgb(110, 106, 120), tabOff = rgb(0, 0, 0), row = rgb(32, 31, 37), ctrlOn = rgb(110, 106, 120), ctrlOff = rgb(30, 30, 35),
		btnFill = rgb(40, 40, 46), glass = rgb(0, 0, 0), sheen = rgb(255, 255, 255), text = rgb(255, 255, 255), text2 = rgb(238, 237, 242), sub = rgb(158, 156, 168),
		dim = rgb(112, 110, 124), hint = rgb(122, 122, 134), line = rgb(72, 70, 80), danger = rgb(255, 99, 88), info = rgb(77, 163, 255) },
	Light = { panel = rgb(242, 242, 242), panelEdge = rgb(242, 242, 242), inner = rgb(231, 230, 230), edge = rgb(158, 155, 155), bar = rgb(231, 230, 230),
		tabOn = rgb(138, 134, 134), tabOff = rgb(255, 255, 255), row = rgb(191, 191, 191), ctrlOn = rgb(138, 134, 134), ctrlOff = rgb(250, 250, 250),
		btnFill = rgb(214, 213, 213), glass = rgb(255, 255, 255), sheen = rgb(0, 0, 0), text = rgb(13, 13, 13), text2 = rgb(31, 31, 31), sub = rgb(84, 81, 81),
		dim = rgb(107, 103, 103), hint = rgb(107, 103, 103), line = rgb(138, 134, 134), danger = rgb(206, 38, 30), info = rgb(0, 106, 220) },
}
if not THEMES[cfg.theme] then cfg.theme = "Dark" end
if cfg.pos ~= "Top" and cfg.pos ~= "Bottom" then cfg.pos = "Center" end
-- ===== UI STYLE MODE: New UI (default, dark glass redesign) or Legacy UI (classic look) =====
local NEWUI = cfg.uiMode ~= "legacy"
-- New UI palette overrides the classic theme keys. Everything reads colours through col(), so one change repaints the whole app
local NEWCOL = {
	Dark = { panel = rgb(16, 16, 20), inner = rgb(21, 21, 26), panelEdge = rgb(81, 75, 89), bar = rgb(21, 21, 26), row = rgb(28, 27, 34), ctrlOff = rgb(28, 27, 34),
		btnFill = rgb(37, 36, 43), tabOff = rgb(11, 11, 15), edge = rgb(81, 75, 89), line = rgb(81, 75, 89), text = rgb(242, 240, 245), text2 = rgb(226, 223, 231),
		sub = rgb(181, 176, 188), dim = rgb(133, 128, 140), hint = rgb(133, 128, 140) },
	Light = { panel = rgb(247, 247, 249), inner = rgb(236, 235, 239), panelEdge = rgb(247, 247, 249), bar = rgb(236, 235, 239), row = rgb(206, 205, 213), ctrlOff = rgb(252, 252, 254),
		btnFill = rgb(222, 221, 228), tabOff = rgb(255, 255, 255), edge = rgb(151, 148, 160), line = rgb(151, 148, 160) },
}
local function panelBg() return (NEWUI and NEWCOL[cfg.theme] and NEWCOL[cfg.theme].panel) or THEMES[cfg.theme].panel end

local function parseHex(h)
	if type(h) ~= "string" or not h:match("^#%x%x%x%x%x%x$") then return nil end
	return rgb(tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16))
end
local function hex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
S.accent = parseHex(cfg.accent) or rgb(255, 35, 86)

local function lum(c)
	local function f(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(c.R) + 0.7152 * f(c.G) + 0.0722 * f(c.B)
end
local function contrast(a, b)
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end
-- nudge a color toward white (dark bg) or black (light bg) until it reaches 4.5:1 contrast
local function legible(c, bg)
	local target = lum(bg) > 0.5 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
	for i = 0, 10 do
		local t = c:Lerp(target, i / 10)
		if contrast(t, bg) >= 4.5 then return t end
	end
	return target
end
S.accentText = legible(S.accent, panelBg())

local function col(key)
	if key == "accent" then return S.accent end
	if key == "accentText" then return S.accentText end
	if key == "onAccent" then return lum(S.accent) > 0.4 and rgb(16, 16, 18) or rgb(255, 255, 255) end -- label on a solid accent fill (primary buttons)
	if NEWUI then
		local over = NEWCOL[cfg.theme]
		if over and over[key] then return over[key] end
	end
	return THEMES[cfg.theme][key]
end

-- every themed property is registered here so theme/accent changes repaint live. A plain table on purpose (weak Instance keys can drop rows that still exist): clear() and applyTheme() let go of destroyed rows
local themed = {}
local function paint(inst, prop, key)
	local t = themed[inst]
	if not t then t = {}; themed[inst] = t end
	t[prop] = key
	inst[prop] = col(key)
end
-- decoration (gradients, washes, sheens, glows) is dark mode only: light mode stays flat
S.fxSet = setmetatable({}, { __mode = "k" })
function S.deco(o)
	S.fxSet[o] = true
	o[o:IsA("UIGradient") and "Enabled" or "Visible"] = NEWUI and cfg.theme == "Dark"
	return o
end
function S.applyDeco()
	for o in pairs(S.fxSet) do pcall(function() o[o:IsA("UIGradient") and "Enabled" or "Visible"] = NEWUI and cfg.theme == "Dark" end) end
end
local function applyTheme()
	S.applyDeco()
	for inst, t in pairs(themed) do
		if not inst.Parent then
			themed[inst] = nil
		else
			for prop, key in pairs(t) do pcall(function() inst[prop] = col(key) end) end
		end
	end
end

local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function hl(text, q)
	if q and q ~= "" then
		local i, j = text:lower():find(q:lower(), 1, true)
		if i then
			return esc(text:sub(1, i - 1)) .. '<font color="' .. hex(S.accentText) .. '">' .. esc(text:sub(i, j)) .. "</font>" .. esc(text:sub(j + 1))
		end
	end
	return esc(text)
end

local function mix(a, b)
	local o = {}
	for k, v in pairs(a) do o[k] = v end
	for k, v in pairs(b or {}) do o[k] = v end
	return o
end
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
-- subtle top-to-bottom glass tint for a window surface (New UI only)
function S.glass(f)
	if not NEWUI or not f then return end
	local g = new("UIGradient", { Name = "GlassTint", Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.80, 0.80, 0.88)) }, f)
	return g
end
-- animation speed setting: 0.5x / 1x / 2x / none (0)
-- MOTION. Speed: every tween (and every wait that matches one) lands on one of four lengths: { what the code asks for, real seconds at 1.0x } = press, hover, opening, travelling
local MOTION = { { 0.06, 0.1 }, { 0.1, 0.17 }, { 0.16, 0.28 }, { 0.3, 0.5 } }
local function dur(t)
	if cfg.anim == 0 then return 0 end
	local want, best, bd = t or 0.15, 0, math.huge
	for _, v in ipairs(MOTION) do
		local d = math.abs(v[1] - want)
		if d < bd then best, bd = v[2], d end
	end
	return best / cfg.anim
end
-- Curve: picked by what changes, so the same kind of change feels the same everywhere. Feedback (press, hover) = Quad Out, short and plain. Something moving, growing or resizing = Quint Out: most of the way
-- at once, then a long soft stop. Fades and colours = Sine Out. "exit" = Quad In: it leaves by speeding up. Linear only for lines that show time running out
local function tw(inst, props, t, how)
	if cfg.anim == 0 then
		for k, v in pairs(props) do inst[k] = v end
		return
	end
	local E, d = Enum.EasingStyle, dur(t)
	local style = how == E.Linear and how or (how == "exit" or (t or 0.15) <= 0.12) and E.Quad or (props.Position or props.Size or props.Scale) and E.Quint or E.Sine
	S.TweenService:Create(inst, TweenInfo.new(d, style, how == "exit" and Enum.EasingDirection.In or Enum.EasingDirection.Out), props):Play()
end
S.tw = tw
-- THE way things open and close (windows, menus, sheets, drawers, the bar). f comes from (dx, dy) px away while it fades in, and goes a little way back, twice as fast, when it leaves.
-- It takes no clicks from the moment it starts to leave. f = a CanvasGroup (fades as one) or a plain scrim. after() runs once it is really hidden
S.pops = setmetatable({}, { __mode = "k" }) -- f -> { home, rest, on, at, n }
function S.pop(f, on, dx, dy, after)
	local key = f:IsA("CanvasGroup") and "GroupTransparency" or "BackgroundTransparency"
	local p = S.pops[f] or { rest = key == "GroupTransparency" and 0 or f[key], home = f.Position, at = 0, n = 0 }
	S.pops[f] = p
	if not on and (not f.Visible or p.on == false) then p.on = false return end
	p.on, p.n, f.Interactable = on, p.n + 1, on
	local n = p.n
	if on then
		if not f.Visible then
			p.home = f.Position
			f[key], f.Position = 1, p.home + UDim2.fromOffset(dx, dy)
		end
		p.at, f.Visible = os.clock(), true
		tw(f, { [key] = p.rest }, 0.16)
		tw(f, { Position = p.home }, 0.3)
		return
	end
	if os.clock() - p.at > dur(0.3) then p.home = f.Position end -- moved by its owner since it opened
	tw(f, { [key] = 1, Position = p.home + UDim2.fromOffset(dx * 0.5, dy * 0.5) }, 0.1, "exit")
	local function done()
		if p.n ~= n then return end -- opened again meanwhile
		f.Visible, f.Position = false, p.home
		if after then after() end
	end
	if cfg.anim == 0 then done() else task.delay(dur(0.1) + 0.02, done) end
end
function S.popped(f) return f.Visible and (not S.pops[f] or S.pops[f].on ~= false) end -- open, and not on its way out
-- a page or tab taking the place of another one: it comes in from the side you moved towards
function S.slide(p, dx, dy)
	p.GroupTransparency, p.Position = 1, UDim2.fromOffset(dx, dy)
	tw(p, { GroupTransparency = 0 }, 0.16)
	tw(p, { Position = UDim2.new() }, 0.3)
end

local function keyFromString(s)
	local sl = tostring(s):lower()
	for _, k in ipairs(Enum.KeyCode:GetEnumItems()) do
		if k.Name:lower() == sl or S.UserInputService:GetStringForKeyCode(k):lower() == sl then return k end
	end
end
local function keyStr(name)
	local pre, base = tostring(name):match("^(.*%+)([^%+]+)$") -- "Ctrl+G" -> "Ctrl+" .. keyStr("G")
	if pre then return pre .. keyStr(base) end
	local ok, s = pcall(function() return S.UserInputService:GetStringForKeyCode(Enum.KeyCode[name]) end)
	return (ok and s and s ~= "") and s or name
end

-- command line tokenizer: words, or "quoted text" as one argument
local function split(line)
	local out, buf, inq = {}, "", false
	for ch in line:gmatch(".") do
		if ch == '"' then
			inq = not inq
		elseif ch:find("%s") and not inq then
			if buf ~= "" then out[#out + 1] = buf; buf = "" end
		else
			buf = buf .. ch
		end
	end
	if buf ~= "" then out[#out + 1] = buf end
	return out
end

-- suggestion rank (lower = better): exact 0, prefix 1, name substring 3, description 5, search tags 6, no match nil
local function score(e, q)
	local best
	for _, n in ipairs(e.names) do
		if n == q then return 0 end
		if n:sub(1, #q) == q then best = math.min(best or 9, 1)
		elseif n:find(q, 1, true) then best = math.min(best or 9, 3) end
	end
	if best then return best end
	if e.desc ~= "" and e.desc:lower():find(q, 1, true) then return 5 end
	if e.tags and e.tags ~= "" and e.tags:lower():find(q, 1, true) then return 6 end
end
-- [/THEME]

-- [CMD_CORE]
-- ===== command core ========================================================
local ctx = {
	Players = S.Players, RunService = S.RunService, UIS = S.UserInputService, Lighting = S.Lighting,
	TeleportService = S.TeleportService, HttpService = S.HttpService, StarterGui = S.StarterGui,
	SocialService = S.SocialService, TextChatService = S.TextChatService,
	lp = S.Players.LocalPlayer, cam = workspace.CurrentCamera,
	Commands = {}, Aliases = {}, Meta = {},
	state = { conns = {}, muted = {}, esp = {}, saved = {}, active = {}, loopGen = 0, loopOf = {}, tools = {}, cc = {}, listen = {} },
	httpRequest = request,
}
local lp, state = ctx.lp, ctx.state

-- PORTS: a tiny event bus so loaded modules stay in sync with rOSAD without touching its locals.
-- ctx.bus.on(name, fn, replay) listens (returns a function that stops listening; replay = also get the last payload right now), ctx.bus.fire(name, ...) sends.
-- "look"      rOSAD -> modules  { theme, accent, accentText, opacity, glow, scale, anim }: fired by ui.apply, i.e. on every Look and feel change
-- "unload"    rOSAD -> modules  rOSAD is closing
-- "vcb:cmd"   rOSAD -> VC Bypasser  "open" "close" "toggle" "mute" "unmute" "togglemute" "v1" "v2" "run" "state" "kill"
-- "vcb:state" VC Bypasser -> rOSAD  { open, version, mode, executed, muted, busy }  ({ closed = true } when the module is gone)
ctx.bus = {}
do
	local subs, last = {}, {}
	ctx.bus.last = last
	function ctx.bus.on(name, fn, replay)
		local l = subs[name]
		if not l then l = {}; subs[name] = l end
		l[#l + 1] = fn
		if replay and last[name] then task.spawn(fn, table.unpack(last[name], 1, last[name].n)) end
		return function() local i = table.find(l, fn); if i then table.remove(l, i) end end
	end
	function ctx.bus.fire(name, ...)
		last[name] = table.pack(...)
		local l = subs[name]
		if not l then return end
		for _, fn in ipairs(table.clone(l)) do task.spawn(fn, ...) end
	end
end
function ctx.notify(msg, secs)
	if ui.toast and cfg.toasts then ui.toast(tostring(msg), secs) end
end
-- LOCKED PART GUARD: a teleport or a CFrame write drags an anchored part (a chair, a seat, a locked prop) out of place on YOUR screen only.
-- The server has not moved it and never sends it again, so it stays broken until you rejoin. Anything anchored that our own move disturbed is
-- put back where the server has it. Unanchored things (vehicles, movable props) are left alone, because their CFrame movement is the point.
local LOCK = { at = 0 }
function ctx.lockSnap()
	if cfg.mod.lockGuard == false then return end
	local now = os.clock()
	if now - LOCK.at < 0.5 then return end -- a bind that teleports every frame must not snapshot every frame
	local h = ctx.hum()
	local seat = h and h.SeatPart
	if not (seat and seat.Anchored and seat.Parent) then return end
	LOCK.at = now
	local snap = { { p = seat, cf = seat.CFrame } }
	for _, d in ipairs(seat:GetDescendants()) do
		if d:IsA("BasePart") and d.Anchored then snap[#snap + 1] = { p = d, cf = d.CFrame } end
	end
	task.delay(0.6, function() -- after the move has settled: only what actually shifted goes back
		for _, e in ipairs(snap) do
			local p = e.p
			if p.Parent and p.Anchored and (p.CFrame.Position - e.cf.Position).Magnitude > 0.05 then p.CFrame = e.cf end
		end
	end)
end
function ctx.markMove() state.selfMove = os.clock(); if ctx.lockSnap then ctx.lockSnap() end end -- tells anti teleport "this move was mine"
function ctx.val(k, arg) return (tonumber(arg) or cfg.mod[k .. "Def"]) * (cfg.mod[k .. "Mult"] or 1) end
function ctx.char() -- while blink / ghost is on, every command (fly, speed, noclip, goto ...) acts on the copy you move, not on the frozen real body
	local b = state.blink
	if b and b.fake and b.fake.Parent then return b.fake end
	return lp.Character
end
function ctx.hum() local c = ctx.char(); return c and c:FindFirstChildOfClass("Humanoid") end
function ctx.root() local c = ctx.char(); return c and c:FindFirstChild("HumanoidRootPart") end

-- last seen position of every player, kept while they are in range (used by ctx.reach)
state.seen = state.seen or {} -- filled by the "seenTrack" connection below ctx.connect
-- back from where reach() parked you: back = true also returns you to where you were
function ctx.unpark(back)
	local pk, me = state.parked, ctx.root()
	state.parked = nil
	if not (pk and me) then return end
	if back then ctx.markMove(); me.CFrame = pk.cf end
	me.Anchored = pk.was
end
-- reach(p): the player's HumanoidRootPart, also when they are outside the streaming range (nil if impossible). Waits (yields).
-- 1) RequestStreamAroundAsync at their last seen position; 2) if the body still is not there, park your anchored character at the farthest
-- spot that streams the target in with a 100 stud margin (stream radius - 100, then half that, then on top of the spot). Needs a last seen position.
-- shortcut: the target is searched at where they were last seen; if they moved far since, it fails with a notice
function ctx.reach(p)
	local function rootOf() local c = p.Character; return c and c:FindFirstChild("HumanoidRootPart") end
	local r = rootOf()
	if r or not workspace.StreamingEnabled then return r end
	local seen = state.seen[p.UserId]
	if not seen then ctx.notify(p.Name .. " is out of range and was never seen: no coordinates to load") return nil end
	local function wait4(t)
		local t0 = os.clock()
		repeat
			local x = rootOf()
			if x then return x end
			task.wait(0.1)
		until os.clock() - t0 > t
	end
	ctx.notify(("Loading the area around %s (last seen %d s ago)..."):format(p.Name, math.floor(os.clock() - seen.t)))
	if pcall(function() lp:RequestStreamAroundAsync(seen.pos, 4) end) then
		r = wait4(3)
		if r then return r end
	end
	local me = ctx.root()
	if not me then return nil end
	state.parked = state.parked or { cf = me.CFrame, was = me.Anchored }
	local okR, R = pcall(function() return workspace.StreamingTargetRadius end)
	R = okR and R or 1024
	local far = Vector3.new(me.Position.X - seen.pos.X, 0, me.Position.Z - seen.pos.Z)
	local dir = far.Magnitude > 1 and far.Unit or Vector3.xAxis
	for _, f in ipairs({ 1, 0.5, 0 }) do
		local at = seen.pos + dir * (math.min(math.max(R - 100, 0), far.Magnitude) * f) + Vector3.new(0, 20, 0)
		ctx.markMove(); me.Anchored = true; me.CFrame = CFrame.new(at)
		r = wait4(3)
		if r then return r end
		me = ctx.root() or me
	end
	ctx.unpark(true)
	ctx.notify("Could not load " .. p.Name .. ": they are not where they were last seen")
	return nil
end

function ctx.connect(key, signal, fn)
	if state.conns[key] then state.conns[key]:Disconnect() end
	state.conns[key] = signal:Connect(fn)
end
function ctx.disconnect(key)
	if state.conns[key] then state.conns[key]:Disconnect(); state.conns[key] = nil end
end
-- the live spot of a player, read from workspace each time it is asked for: their body's root, any body part that is
-- in the workspace, the model that carries them, then the last spot seen while they were in range. A body that is not
-- streamed in does not stop it, so a teleport needs no render.
function ctx.livePos(p)
	local c = p.Character
	if c then
		local r = c:FindFirstChild("HumanoidRootPart")
		if r then return r.Position end
		local bp = c:FindFirstChildWhichIsA("BasePart", true)
		if bp then return bp.Position end
		local ok, cf = pcall(function() return c:GetPivot() end)
		if ok and cf and cf.Position.Magnitude > 0.001 then return cf.Position end
	end
	local m = workspace:FindFirstChild(p.Name) -- the model they stand in, when the character link is empty
	if m and m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
		local bp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
		if bp then return bp.Position end
	end
	local seen = state.seen[p.UserId]
	return seen and seen.pos or nil
end

do -- live spot of every player, every frame (for ;goto, ;view and ctx.reach)
	ctx.connect("seenDrop", game:GetService("Players").PlayerRemoving, function(pl) state.seen[pl.UserId] = nil end)
	ctx.connect("seenTrack", game:GetService("RunService").Heartbeat, function()
		local now = os.clock()
		for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
			local pos = ctx.livePos(pl)
			if pos then state.seen[pl.UserId] = { pos = pos, t = now } end
		end
	end)
end

-- antispyblacklist: user IDs that no command can target. ;view, ;goto, ;heada, all / others / random ... skip them, so they fail with the normal "No player matches" notice, with nothing else said. Add user IDs here, separated by commas. A listed player running this script can still use "me".
local antispyblacklist = { 668486568 }
-- me, all, others, random, exact name, or partial name / display name
function ctx.findPlayers(q)
	q = (q or "me"):lower()
	local all, out = {}, {}
	for _, p in ipairs(S.Players:GetPlayers()) do
		if p == lp or not table.find(antispyblacklist, p.UserId) then all[#all + 1] = p end
	end
	if q == "me" then return { lp } end
	if q == "all" then return all end
	if q == "others" then
		for _, p in ipairs(all) do if p ~= lp then out[#out + 1] = p end end
		return out
	end
	if q == "random" then return { all[math.random(#all)] } end
	for _, p in ipairs(all) do if p.Name:lower() == q then return { p } end end -- a username is unique, a display name is not
	for _, p in ipairs(all) do if p.DisplayName:lower() == q then return { p } end end
	for _, p in ipairs(all) do
		if p.Name:lower():sub(1, #q) == q or p.DisplayName:lower():sub(1, #q) == q then out[#out + 1] = p end
	end
	return out
end
function ctx.findPlayer(q)
	local p = ctx.findPlayers(q)[1]
	if not p then ctx.notify("No player matches '" .. tostring(q) .. "'") end
	return p
end

-- shared by serverhop / smallserver
function ctx.hop(sort)
	if not ctx.httpRequest then return ctx.notify("No request function available") end
	local ok, data = pcall(function()
		local res = ctx.httpRequest({
			Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true"):format(game.PlaceId, sort),
			Method = "GET",
		})
		return S.HttpService:JSONDecode(res.Body).data
	end)
	if not ok or type(data) ~= "table" then return ctx.notify("Server list failed, try again in a moment") end
	local ids, tight = {}, {}
	for _, s in ipairs(data) do
		local room = (s.maxPlayers or 0) - (s.playing or 0)
		if s.id ~= game.JobId and room > 0 then table.insert(room > 1 and ids or tight, s.id) end
	end
	table.move(tight, 1, #tight, #ids + 1, ids) -- one free spot is usually gone before you get there: those go last
	if #ids == 0 then return ctx.notify("No server found") end
	ctx.SRV.join(game.PlaceId, ids[1], ids)
end

-- chat hook: one handler that chains the game's own, used by mute and anti spam
function ctx.hookChat()
	if S.chatHooked then return end
	S.chatHooked = true
	state.chat = { spam = false, spamN = 3, hist = {} }
	pcall(function()
		local TCS = S.TextChatService
		-- a script cannot read a callback property: only the executor's getcallbackvalue / getcallbackmember can hand us the game's own handler to chain
		local get = getcallbackvalue or getcallbackmember
		local okp, prev = false, nil
		if get then okp, prev = pcall(get, TCS, "OnIncomingMessage") end
		if type(prev) ~= "function" then okp, prev = false, nil end
		S.chatPrev = { ok = okp, fn = prev } -- unload puts prev back (nil = no handler, so ours never outlives the run)
		TCS.OnIncomingMessage = function(msg)
			local props = (okp and prev(msg)) or Instance.new("TextChatMessageProperties")
			local src = msg.TextSource
			if src then
				local uid = src.UserId
				if state.muted[uid] then props.Text = "" end
				if state.chat.spam and uid ~= lp.UserId then
					local h = state.chat.hist[uid] or {}
					state.chat.hist[uid] = h
					local now, same, key = os.clock(), 0, tostring(msg.Text):lower()
					for i = #h, 1, -1 do
						if now - h[i].t > 10 then table.remove(h, i) elseif h[i].k == key then same = same + 1 end
					end
					h[#h + 1] = { t = now, k = key }
					if same + 1 >= state.chat.spamN then props.Text = "" end
				end
			end
			return props
		end
	end)
end
-- voice: Roblox's own block call first; then every voice input of that player is muted and set to volume 0 in the game itself
local function voiceDevices(uid, on)
	local p = S.Players:GetPlayerByUserId(uid)
	if not p then return end
	state.voiceVol = state.voiceVol or {}
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("AudioDeviceInput") then
			pcall(function()
				if on then
					if state.voiceVol[d] == nil then state.voiceVol[d] = d.Volume end
					d.Muted, d.Volume = true, 0
				else
					d.Muted, d.Volume = false, state.voiceVol[d] or 1
					state.voiceVol[d] = nil
				end
			end)
		end
	end
end
function ctx.setMuted(uid, on)
	state.muted[uid] = on or nil
	if on then ctx.hookChat(); ctx.setListen(uid, false) end
	pcall(function()
		local vc = game:GetService("VoiceChatInternal")
		local call = on and vc.SubscribeBlock or vc.SubscribeUnblock
		-- the method takes one id on some builds and a list on others
		if not pcall(call, vc, uid) then pcall(call, vc, { uid }) end
	end)
	voiceDevices(uid, on)
	if on and not S.voiceLoop then
		S.voiceLoop = true
		task.spawn(function() -- keeps them muted if their voice input is recreated
			while S.alive and next(state.muted) do
				task.wait(2)
				for id in pairs(state.muted) do voiceDevices(id, true) end
			end
			S.voiceLoop = false
		end)
	end
end
-- listen: wires a player's voice input straight into your own audio output (no emitter, so no distance and no panning),
-- like being in a call with them. The game's own proximity wires from that voice are switched off while listening, so nothing doubles.
-- shortcut: needs Audio API voice (Player.AudioDeviceInput) and only searches the player + character for the game's wires, when to upgrade: a game that wires elsewhere or still uses legacy voice.
local function quietWires(uid, rec)
	local p = S.Players:GetPlayerByUserId(uid)
	if not p then return ctx.setListen(uid, false) end
	for _, root in ipairs({ p, p.Character }) do
		for _, w in ipairs(root:GetDescendants()) do
			if w:IsA("Wire") and w.SourceInstance == rec.dev and w.TargetInstance ~= rec.out then
				if rec.wires[w] == nil then rec.wires[w] = w.Enabled end
				if w.Enabled then w.Enabled = false end -- the game switching it back on used to double the voice
			end
		end
	end
end
function ctx.setListen(uid, on)
	local old = state.listen[uid]
	if old then
		state.listen[uid] = nil
		pcall(function() old.out:Destroy() end)
		for w, was in pairs(old.wires) do pcall(function() w.Enabled = was end) end
	end
	if not on then return true end
	local p = S.Players:GetPlayerByUserId(uid)
	local dev = p and p:FindFirstChildWhichIsA("AudioDeviceInput", true)
	if not dev then return false, "Can't route this player's voice: the game doesn't use Audio API voice" end
	local ok = pcall(function()
		local out = Instance.new("AudioDeviceOutput")
		out.Name = "_klListen"
		out.Parent = S.SoundService
		-- voice -> pad (a fader set to the Preferences attenuation) -> your output
		local pad = Instance.new("AudioFader")
		pad.Name = "_klPad"
		pad.Volume = 10 ^ ((tonumber(cfg.listenPad) or 0) / 20)
		pad.Parent = out
		local w1, w2 = Instance.new("Wire"), Instance.new("Wire")
		w1.SourceInstance, w1.TargetInstance, w1.Parent = dev, pad, out
		w2.SourceInstance, w2.TargetInstance, w2.Parent = pad, out, out
		state.listen[uid] = { out = out, dev = dev, wires = {}, pad = pad }
		pcall(quietWires, uid, state.listen[uid]) -- the game's own voice off right now, not at the next sweep
	end)
	if not ok then return false, "Couldn't create the audio route in this executor" end
	if not S.listenLoop then
		S.listenLoop = true
		task.spawn(function() -- re-silences the game's own wires if they are recreated (respawn)
			while S.alive and next(state.listen) do
				for id, r in pairs(state.listen) do pcall(quietWires, id, r) end
				task.wait(0.5)
			end
			S.listenLoop = false
		end)
	end
	return true
end
-- voice activity: an AudioAnalyzer wired to the player's AudioDeviceInput (needs Audio API voice). Only exists while the Players tab is open.
function ctx.vcDrop(uid)
	local m = state.vcm and state.vcm[uid]
	if m then pcall(function() m.an:Destroy() end); state.vcm[uid] = nil end
end
function ctx.vcClear()
	for uid in pairs(state.vcm or {}) do ctx.vcDrop(uid) end
end
function ctx.vcMeter(uid)
	state.vcm, state.vcMiss = state.vcm or {}, state.vcMiss or {}
	local m = state.vcm[uid]
	if m and m.an.Parent and m.dev.Parent then return m end
	if m then ctx.vcDrop(uid) end
	if state.vcMiss[uid] and os.clock() - state.vcMiss[uid] < 3 then return nil end
	state.vcMiss[uid] = os.clock() -- no device yet: try again in 3 seconds, not every frame
	local p = S.Players:GetPlayerByUserId(uid)
	local dev = p and p:FindFirstChildWhichIsA("AudioDeviceInput", true)
	if not dev then return nil end
	pcall(function()
		local an = Instance.new("AudioAnalyzer")
		an.Name = "_klMeter"
		an.Parent = S.SoundService
		local w = Instance.new("Wire")
		w.SourceInstance, w.TargetInstance, w.Parent = dev, an, an
		state.vcm[uid] = { an = an, dev = dev }
	end)
	return state.vcm[uid]
end
-- per player volume: the player's voice input volume (0 = silent, 1 = normal, 2 = double). While muted it is stored and applied on unmute.
local function applyVol(uid, v)
	local p = S.Players:GetPlayerByUserId(uid)
	if not p then if state.vcVol then state.vcVol[uid] = nil end return end
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("AudioDeviceInput") then
			if state.muted[uid] then
				if state.voiceVol and state.voiceVol[d] ~= nil then state.voiceVol[d] = v end
			else
				pcall(function() d.Volume = v end)
			end
		end
	end
end
function ctx.setVoiceVol(uid, v)
	state.vcVol = state.vcVol or {}
	state.vcVol[uid] = math.abs(v - 1) > 0.001 and v or nil
	applyVol(uid, v)
	if next(state.vcVol) and not S.volLoop then
		S.volLoop = true
		task.spawn(function() -- keeps the volume if the voice input is recreated
			while S.alive and next(state.vcVol) do
				task.wait(2)
				for id, vv in pairs(state.vcVol) do applyVol(id, vv) end
			end
			S.volLoop = false
		end)
	end
end
function ctx.applyListenPad() -- Preferences > Voice > listen pad, applied to everyone you are listening to right now
	local v = 10 ^ ((tonumber(cfg.listenPad) or 0) / 20)
	for _, rec in pairs(state.listen) do
		if rec.pad then pcall(function() rec.pad.Volume = v end) end
	end
end
function ctx.rememberLighting()
	local L = ctx.Lighting
	state.saved.light = state.saved.light or { Brightness = L.Brightness, ClockTime = L.ClockTime, FogEnd = L.FogEnd,
		GlobalShadows = L.GlobalShadows, Ambient = L.Ambient }
end

-- keybind tabs: cfg.binds is the Default tab, cfg.kbTabs the custom ones, cfg.kbActive = "none" | "default" | a tab id
function ctx.kbTab()
	for _, t in ipairs(cfg.kbTabs) do
		if t.id == cfg.kbActive then return t end
	end
end
function ctx.bindTable() -- binds of the selected tab (nil = No Keybinds)
	if cfg.kbActive == "none" then return nil end
	local t = ctx.kbTab()
	return t and t.binds or cfg.binds
end
function ctx.activeBinds() -- same, but an experience-specific tab stays silent in any other experience
	local t = ctx.kbTab()
	if t and t.es and t.exp ~= game.GameId then return nil end
	return ctx.bindTable()
end
-- a bind is one command line (string) or a list of them (table, cycles one per press); old saved strings still work
ctx.MODS = { LeftControl = "Ctrl", RightControl = "Ctrl", LeftShift = "Shift", RightShift = "Shift", LeftAlt = "Alt", RightAlt = "Alt" }
function ctx.normKey(s) -- "ctrl+g" -> "Ctrl+G"; a plain key -> its KeyCode name
	local parts = {}
	for p in tostring(s):gmatch("[^%+]+") do parts[#parts + 1] = p end
	local kc = keyFromString(parts[#parts] or s)
	if not kc then return nil end
	local seen, alias = {}, { ctrl = "Ctrl", control = "Ctrl", shift = "Shift", alt = "Alt" }
	for i = 1, #parts - 1 do
		local m = alias[parts[i]:lower()]
		if not m then return nil end
		seen[m] = true
	end
	local out = ""
	for _, m in ipairs({ "Ctrl", "Shift", "Alt" }) do if seen[m] then out = out .. m .. "+" end end
	return out .. kc.Name
end
function ctx.keyName(kc) -- key name with the modifiers currently held ("Ctrl+G"); a modifier on its own stays plain
	if ctx.MODS[kc.Name] then return kc.Name end
	local U, out = S.UserInputService, ""
	if U:IsKeyDown(Enum.KeyCode.LeftControl) or U:IsKeyDown(Enum.KeyCode.RightControl) then out = out .. "Ctrl+" end
	if U:IsKeyDown(Enum.KeyCode.LeftShift) or U:IsKeyDown(Enum.KeyCode.RightShift) then out = out .. "Shift+" end
	if U:IsKeyDown(Enum.KeyCode.LeftAlt) or U:IsKeyDown(Enum.KeyCode.RightAlt) then out = out .. "Alt+" end
	return out .. kc.Name
end
function ctx.bindList(key) -- commands of one key in the selected tab, as a fresh list
	local bt, out = ctx.bindTable(), {}
	local v = bt and bt[key]
	if type(v) == "table" then for _, c in ipairs(v) do out[#out + 1] = c end
	elseif v then out[1] = v end
	return out
end
function ctx.storeBinds(key, list)
	local bt = ctx.bindTable()
	if not bt then return ctx.notify("Keybinds are off. Pick Default or a tab in Keybinds first") end
	if #list == 0 then bt[key] = nil elseif #list == 1 then bt[key] = list[1] else bt[key] = list end
	if ctx.cycle then ctx.cycle[tostring(cfg.kbActive) .. "|" .. key] = nil end
	save()
	if ui.refreshKeys then ui.refreshKeys() end
end
function ctx.setBind(key, line) -- replaces everything on that key; nil / "" removes it
	local nk = ctx.normKey(key)
	if not nk then return ctx.notify("Unknown key: " .. tostring(key)) end
	ctx.storeBinds(nk, (line and line ~= "") and { line } or {})
end
function ctx.addBind(key, line) -- appends a command; two or more cycle on each press
	local nk = ctx.normKey(key)
	if not nk then return ctx.notify("Unknown key: " .. tostring(key)) end
	line = tostring(line):match("^%s*(.-)%s*$")
	if line == "" then return end
	local list = ctx.bindList(nk)
	list[#list + 1] = line
	ctx.storeBinds(nk, list)
end
function ctx.editBind(key, i, dir) -- dir 0 = remove command i, -1 / 1 = move it up / down
	local list = ctx.bindList(key)
	if not list[i] then return end
	if dir == 0 then table.remove(list, i)
	elseif list[i + dir] then list[i], list[i + dir] = list[i + dir], list[i] end
	ctx.storeBinds(key, list)
end
function ctx.fireBind(bt, kc) -- Ctrl+G wins over plain G; a list cycles one command per press
	local name = ctx.keyName(kc)
	local v = bt[name]
	if v == nil then name = kc.Name; v = bt[name] end
	if v == nil then return end
	if type(v) ~= "table" then return ctx.Run(v) end
	if #v == 0 then return end
	ctx.cycle = ctx.cycle or {}
	local id = tostring(cfg.kbActive) .. "|" .. name
	local n = (ctx.cycle[id] or 0) % #v + 1
	ctx.cycle[id] = n
	ctx.Run(v[n])
end
function ctx.setBarKey(s)
	local kc = keyFromString(s)
	if not kc then return ctx.notify("Unknown key: " .. tostring(s)) end
	cfg.barKey = kc.Name
	save()
	ui.apply()
end

function ctx.openTab(name) ui.setPanel(true); ui.selectTab(name) end

-- toggle commands and the command that turns each off (drives "Active effects" + Reset all)
local TOGGLES = {
	fly = "unfly", noclip = "clip", infjump = "uninfjump", follow = "unfollow", view = "unview", esp = "unesp",
	xray = "unxray", fullbright = "unfullbright", freeze = "thaw", invisible = "visible", noanim = "anim",
	float = "unfloat", cfly = "uncfly", jesus = "unjesus", tpwalk = "untpwalk", backpack = "unattach", baby = "unattach",
	headsit = "unattach", facefuck = "unattach", bang = "unattach", lefta = "unattach", righta = "unattach", ragdoll = "unragdoll", spin = "unspin", antifling = "unantifling", antisit = "unantisit",
	antivoid = "unantivoid", antiteleport = "unantiteleport", antiknockback = "unantiknockback", antiattach = "unantiattach",
	antiearrape = "unantiearrape", antiblur = "unantiblur", antiafk = "unantiafk", antispam = "unantispam",
	antifreeze = "unantifreeze", blink = "unblink", ghost = "unghost", streamer = "unstreamer", name = "unname",
	lockmouse = "unlockmouse", ctrllock = "unctrllock", showfps = "unshowfps", hide = "unhide all", jerk = "unjerk", noplayercollision = "playercollision", hidecursor = "unhidecursor", look = "unlook", keepemotes = "unkeepemotes",
}
TOGGLES.spider, TOGGLES.serverpos = "unspider", "unserverpos"
TOGGLES.antigameplaypaused = "unantigameplaypaused"
TOGGLES.autovoid = "unautovoid"
TOGGLES.destroyvoid = "undestroyvoid" -- also turned off by stopall / Reset all effects / exit, so the destroy height always comes back
TOGGLES.autojump = "unautojump"
TOGGLES.norender = "render"
TOGGLES.showpos = "unshowpos"
TOGGLES.timer, TOGGLES.stopwatch = "stoptimer", "stopstopwatch" -- the countdown / stopwatch lines in the feed: right click one to stop it
TOGGLES.iyesp = "uniyesp"
TOGGLES.orbit = "unorbit"
TOGGLES.touch = "untouch"
TOGGLES.emoting = "unemote" -- not a command: the line in Active effects while an emote plays, also stopped by stopall / Reset all effects / exit

TOGGLES.freecam = "unfreecam" -- also turned off by stopall / Reset all effects / exit, so the camera always comes back
TOGGLES.vfly, TOGGLES.flyjump, TOGGLES.swim, TOGGLES.vnoclip = "unfly", "unflyjump", "unswim", "vclip"
TOGGLES.fling, TOGGLES.touchfling = "unfling", "unfling" -- also turned off by stopall / Reset all effects / exit
TOGGLES.playernames = "hidenames" -- also turned off by stopall / Reset all effects / exit
TOGGLES.hideui = "unhideui" -- also turned off by stopall / Reset all effects / exit, so the interface always comes back
-- commands that flip themselves on and off and keep state.active up to date on their own
local SELF = { float = true, blink = true, ghost = true, hide = true }

function ctx.resetAll()
	state.loopGen = state.loopGen + 1
	state.loopOf = {}
	state.noAct = true -- one notice for the whole reset instead of one per command
	for on in pairs(state.active) do
		state.active[on] = nil
		if TOGGLES[on] then pcall(ctx.Run, TOGGLES[on]) end
	end
	state.noAct = nil
	if ui.act then ui.act("stopall", "all effects off") end
end

function ctx.add(names, fn)
	if type(names) == "string" then names = { names } end
	ctx.Commands[names[1]] = fn
	for _, n in ipairs(names) do ctx.Aliases[n:lower()] = names[1] end -- Run looks names up lowercased
end

local NOACT = { panel = true, cmds = true, config = true, cfg = true, ui = true, exit = true, selftest = true, prefix = true, reload = true }
function ctx.Run(line)
	local args = split((line:gsub("^%s*;", "")))
	local name = table.remove(args, 1)
	if not name then return end
	-- loop^<command>: keeps re-running the command until ;break
	local loopName = name:match("^[Ll][Oo][Oo][Pp]%^(.+)$")
	local cmd = ctx.Aliases[(loopName or name):lower()]
	if not cmd then return ctx.notify("Unknown command: " .. (loopName or name)) end
	if loopName then
		local token, fn = {}, ctx.Commands[cmd]
		state.loopOf[cmd] = token
		state.active["loop^" .. cmd] = true
		task.spawn(function()
			while state.loopOf[cmd] == token and S.alive do
				if not (SELF[cmd] and state.active[cmd]) then pcall(fn, table.unpack(args)) end
				task.wait(0.15)
			end
			if state.loopOf[cmd] == nil then state.active["loop^" .. cmd] = nil end
		end)
		return
	end
	local ok, err = pcall(ctx.Commands[cmd], table.unpack(args))
	if not ok then return ctx.notify(cmd .. " error: " .. tostring(err)) end
	local who -- targeted command (<player> first): show the username, not what was typed ("fre" -> Fread)
	local meta = ctx.Meta[cmd]
	if meta and tostring(meta.args):find("^<player") and args[1] and not ({ me = 1, all = 1, others = 1, random = 1 })[args[1]:lower()] then
		local ps = ctx.findPlayers(args[1])
		if #ps == 1 then who = ps[1].Name end
	end
	if ui.act and not state.noAct and not NOACT[cmd] then -- activation notice: "fly 80", "esp on", "esp off"
		local offOf, cnt = nil, 0
		for on, off in pairs(TOGGLES) do if off == cmd then offOf, cnt = on, cnt + 1 end end
		local val = who and table.concat({ who, table.unpack(args, 2) }, " ") or table.concat(args, " ")
		if #val > 30 then val = val:sub(1, 28) .. ".." end
		if cnt > 0 then ui.act(cnt == 1 and offOf or (cmd:gsub("^un", "")), "off")
		elseif SELF[cmd] then if not state.active[cmd] then ui.act(cmd, "off") end -- while it is on it stays in the feed (ui.syncActive)
		elseif TOGGLES[cmd] then -- an effect that turns on stays in the feed instead of popping up (ui.syncActive)
		else ui.act(cmd, val) end
	end
	if SELF[cmd] then return end
	if TOGGLES[cmd] then
		state.active[cmd] = true
		state.who = state.who or {}
		state.who[cmd] = who
		state.val = state.val or {} -- the arguments, shown next to the name in the feed ("fly 80")
		state.val[cmd] = (not who and #args > 0) and table.concat(args, " ") or nil
	else
		for on, off in pairs(TOGGLES) do
			if off == cmd then state.active[on] = nil; if state.who then state.who[on] = nil end; if state.val then state.val[on] = nil end end
		end
	end
end

-- command descriptions for the suggestion list. A command file can override with its own desc / args fields.
local META = {
	view = { "<player>", "Spectate a player" }, unview = { "", "Stop spectating" },
	["goto"] = { "<player>", "Teleport to a player" }, tpto = { "<x> <y> <z>", "Teleport to coordinates" },
	userinfo = { "<player>", "Show name, ID and account age" }, copyid = { "<player>", "Copy a player's user ID" },
	profile = { "<player>", "Copy a player's profile link" }, players = { "", "Open the Players tab" },
	follow = { "<player>", "Walk after a player, teleport closer when they get 200 studs away" }, unfollow = { "", "Stop following" },
	drag = { "<player>", "Hold a player's right hand and be dragged along" }, stand = { "<player>", "Stand beside a player and move with them" },
	fling = { "[player]", "Fling anyone who touches you, or the player you name" }, unfling = { "", "Stop the fling and go back to your spot" },
	push = { "<player | all>", "Push players with the game's own Push tool" }, explode = { "", "Ragdoll and spin for three seconds" },
	friend = { "<player | username | id>", "Open the friend request prompt (not in the server: copies their profile link)" }, unfriend = { "<player>", "Open the unfriend prompt" },
	block = { "<player>", "Open the block prompt" }, unblock = { "<player>", "Open the unblock prompt" },
	mute = { "<player>", "Mute a player's voice and hide their chat" }, unmute = { "<player>", "Hear a player and see their chat again" },
	serverhop = { "", "Join another public server" }, smallserver = { "", "Join the emptiest public server" },
	rejoin = { "", "Rejoins you from the experience" }, jobid = { "", "Copy this server's job ID" },
	placeid = { "", "Copy the place ID" }, serverinfo = { "", "Show player count and uptime" },
	speed = { "[n]", "Set walk speed (default 16)" }, jumppower = { "[n]", "Set jump power (default 50)" },
	gravity = { "[n]", "Set gravity (default 196.2)" }, fov = { "[n]", "Set field of view (default 70)" },
	sit = { "", "Sit down" }, unsit = { "", "Stand up" },
	freeze = { "", "Anchor your character" }, thaw = { "", "Unanchor your character" },
	infjump = { "", "Jump again in mid-air" }, uninfjump = { "", "Turn infinite jump off" },
	noclip = { "", "Walk through walls" }, clip = { "", "Turn noclip off" },
	mousetp = { "", "Teleport to where your mouse points (bind it to a key)" },
	fly = { "[speed]", "Fly with WASD, E up and Q down" }, unfly = { "", "Stop flying" },
	vfly = { "[speed]", "Fly while in a vehicle (WASD, E up, Q down)" }, unvfly = { "", "Stop vehicle flying" },
	flyspeed = { "[n]", "Set the fly speed (saved)" }, vflyspeed = { "[n]", "Set the vehicle fly speed (saved)" },
	cflyspeed = { "[n]", "Set the CFrame fly speed (saved)" }, qefly = { "on|off", "Turn the fly Q / E keys on or off" },
	togglefly = { "", "Fly on or off" }, togglevfly = { "", "Vehicle fly on or off" },
	vnoclip = { "", "Drive through walls (vehicle collision off)" }, vclip = { "", "Give the vehicle its collision back" },
	flyjump = { "", "Hold space to fly up" }, unflyjump = { "", "Stop flying up with space" },
	swim = { "", "Float like in water (gravity off)" }, unswim = { "", "Stop swim mode" },
	reset = { "", "Respawn your character" }, invisible = { "", "Hide your avatar (only you see this)" },
	visible = { "", "Show your avatar again" }, noanim = { "", "Stop your animations" },
	anim = { "", "Turn your animations back on" }, tools = { "", "List the tools in your backpack" },
	esp = { "", "Highlight and tag other players" }, unesp = { "", "Remove player highlights" },
	fullbright = { "", "Light up the whole map" }, unfullbright = { "", "Restore the original lighting" },
	nofog = { "", "Remove fog" }, time = { "[hour]", "Set the time of day (default 14)" },
	xray = { "", "See through walls" }, unxray = { "", "Turn x-ray off" },
	maxzoom = { "[n]", "Set max camera zoom" }, minzoom = { "[n]", "Set min camera zoom" },
	fpscap = { "[n]", "Cap the frame rate (default 60)" }, console = { "", "Open the developer console" },
	cmds = { "", "Show every command" }, prefix = { "<key>", "Change the command bar key" },
	alias = { "<new> <command>", "Make a shortcut for a command" },
	loop = { "<n> <command>", "Run a command n times" }, unloop = { "", "Stop all running loops" },
	bind = { "<key> <command>", "Run a command when you press a key" }, unbind = { "<key>", "Remove a key bind" },
	stopall = { "", "Turn off every active effect" }, reload = { "", "Reload files from KLOSAD/commands" },
	panel = { "", "Open or close the panel" }, selftest = { "", "Run the built-in self check" },
}

-- extra words the search matches on, so "voice" finds mute, "teleport" finds goto, and so on
local TAGS = {
	view = "spectate watch camera", unview = "spectate watch camera", ["goto"] = "teleport tp player move", tpto = "teleport coordinates position",
	userinfo = "age id account info", copyid = "clipboard id", profile = "link url roblox", players = "list people", follow = "walk chase",
	unfollow = "walk chase", friend = "add request social", unfriend = "remove social", block = "report ignore social", unblock = "social",
	mute = "voice vc chat audio silence quiet speak talk", unmute = "voice vc chat audio hear speak talk",
	serverhop = "server change join new lobby", smallserver = "server empty low population", rejoin = "reconnect join again server",
	jobid = "server id", placeid = "game id", serverinfo = "server players uptime", speed = "walkspeed run fast", jumppower = "jump height",
	gravity = "fall float", fov = "camera zoom field view", sit = "seat", freeze = "anchor stop", thaw = "anchor", infjump = "infinite jump air",
	noclip = "wall collide ghost through", clip = "wall collide", mousetp = "teleport cursor click", fly = "flight air", unfly = "flight air",
	vfly = "vehicle car flight air", unvfly = "vehicle car flight air", flyspeed = "speed flight", vflyspeed = "speed vehicle car",
	cflyspeed = "speed cframe flight", qefly = "keys q e flight", togglefly = "flight air", togglevfly = "vehicle car flight",
	vnoclip = "vehicle car collide wall", vclip = "vehicle car collide wall", flyjump = "jump space rise air", unflyjump = "jump space rise air",
	swim = "water float gravity", unswim = "water float gravity",
	reset = "respawn die kill", invisible = "hide transparent", visible = "show transparent", noanim = "animation stop", anim = "animation",
	tools = "backpack items inventory", esp = "wallhack highlight name tag players", xray = "transparent walls see through",
	fullbright = "light bright dark", nofog = "fog view", time = "day night clock", maxzoom = "camera zoom", minzoom = "camera zoom",
	fpscap = "frame rate performance", console = "developer log output", cmds = "list commands help", prefix = "key bind bar",
	alias = "shortcut", loop = "repeat", bind = "key hotkey", stopall = "reset effects off", reload = "files commands",
	fling = "fling touch throw velocity net", unfling = "fling touch throw velocity", drag = "attach hand hold carry pull",
	stand = "attach beside follow stand", push = "push shove tool game", explode = "spin ragdoll fall funny",
}

-- sections for the scroll-all list of the command bar. Add a command's canonical name to a line to move it; anything not listed is "Other".
ctx.CAT_ORDER = { "Movement", "Defense", "Offense", "Players", "Voice", "Camera", "Visuals", "Character", "Privacy", "Server", "Tools", "rOSAD", "Other" }
local CATS = {
	Movement = "float unfloat cfly uncfly fly unfly jesus unjesus tpwalk untpwalk hheight follow unfollow sit unsit ragdoll unragdoll spin unspin look unlook speed jumppower goto tpto ptp mousetp freeze thaw infjump uninfjump noclip clip blink unblink ghost gravity clear",
	Defense = "antiexploit antifling unantifling antisit unantisit antivoid unantivoid antiteleport unantiteleport antiknockback unantiknockback antiattach unantiattach antiearrape unantiearrape antiblur unantiblur antiafk unantiafk antispam unantispam antifreeze unantifreeze",
	Offense = "backpack baby headsit facefuck bang lefta righta unattach",
	Players = "view unview userinfo copyid profile players friend unfriend block unblock hide unhide",
	Voice = "mute unmute listen unlisten nostereo stereo refreshaudio arjvc",
	Camera = "fov maxzoom minzoom freecam lockmouse unlockmouse enableshiftlock ctrllock unctrllock toggleshiftlock crosshair removecrosshair hidecursor unhidecursor",
	Visuals = "fullbright unfullbright esp unesp xray unxray nofog time showfps unshowfps baseplate removebaseplate",
	Character = "reset anim noanim invisible visible jerk unjerk emote unemote keepemotes unkeepemotes touch untouch",
	Privacy = "streamer unstreamer name unname",
	Server = "serverhop smallserver serverinfo rejoin jobid placeid",
	Tools = "hlxp liu dex cobalt kelsec rspy alogger workwell tetris untetris workwellpf properties tooleditor klpfxp kill saveinstance freezesave tools console avatars avatar grass",
	rOSAD = "ui exit cmds config keeposad unkeeposad alias unalias bind unbind loop unloop breakloop prefix fpscap gamedefault text stopall reload panel selftest",
}
CATS.Movement = CATS.Movement .. " spider unspider"
CATS.Defense = CATS.Defense .. " antigameplaypaused unantigameplaypaused aer"
CATS.Visuals = CATS.Visuals .. " serverpos unserverpos"
CATS.Visuals = CATS.Visuals .. " hideui unhideui"
CATS.Server = (CATS.Server or "") .. " region serverbrowser scanregions serverhop leave"
CATS.Players = CATS.Players .. " report"
	CATS.rOSAD = CATS.rOSAD .. " alt all timer stoptimer sw stopwatch stopstopwatch clock calc calculator"
CATS.Visuals = CATS.Visuals .. " playernames hidenames iyesp uniyesp"
CATS.Movement = CATS.Movement .. " orbit unorbit antimanip"
CATS.Tools = CATS.Tools .. " update"
CATS.Movement = CATS.Movement .. " togglenoclip autojump unautojump"
CATS.Movement = CATS.Movement .. " vfly unvfly flyspeed vflyspeed cflyspeed qefly togglefly togglevfly vnoclip vclip flyjump unflyjump swim unswim"
CATS.Visuals = CATS.Visuals .. " norender render showpos unshowpos waypoints setwaypoint waypoint showwaypoints hidewaypoints deletewaypoint clearwaypoints waypointpos"
CATS.Players = CATS.Players .. " staffwatch unstaffwatch rolewatch rolewatchstop rolewatchleave notify ping"
CATS.Tools = CATS.Tools .. " equiptools unequiptools"
CATS.Players = CATS.Players .. " copypos"
CATS.Defense = CATS.Defense .. " void autovoid unautovoid destroyvoid undestroyvoid"
CATS.Offense = CATS.Offense .. " fling touchfling unfling drag stand push explode"
ctx.catOf = {}
for cat, names in pairs(CATS) do
	for w in names:gmatch("%S+") do ctx.catOf[w] = cat end
end

function ctx.register(factory)
	local ok, mod = pcall(factory, ctx)
	if ok and type(mod) == "table" and type(mod.names) == "string" then mod.names = { mod.names } end
	if not ok or type(mod) ~= "table" or type(mod.names) ~= "table" or type(mod.names[1]) ~= "string" then -- names = {} used to stop the whole boot ("table index is nil")
		warn("[KLOSAD] bad command module: " .. tostring(mod))
		return
	end
	if ctx.owned and ctx.owned[mod.names[1]] then return mod end -- a loaded module must not replace rOSAD's launcher: after ;kill its handler is dead
	ctx.add(mod.names, mod.run)
	local m = META[mod.names[1]] or {}
	ctx.Meta[mod.names[1]] = { desc = mod.desc or m[2] or "", args = mod.args or m[1] or "", tags = mod.tags or TAGS[mod.names[1]] or "" }
	return mod
end

function ctx.loadFolder(path)
	if not (HAS_FS and HAS_LOAD and isfolder(path)) then return 0 end
	local n = 0
	for _, file in ipairs(listfiles(path)) do
		if isfolder(file) then
			n = n + ctx.loadFolder(file)
		elseif file:sub(-4) == ".lua" then
			local ok, factory = pcall(function() return loadstring(readfile(file))() end)
			if ok and type(factory) == "function" then
				ctx.register(factory)
				n = n + 1
			else
				warn("[KLOSAD] failed to load " .. file .. ": " .. tostring(factory))
			end
		end
	end
	return n
end

-- self check for the parser and the ranking (type: selftest)
function ctx.selftest()
	local t = split('say "hello world" x')
	assert(#t == 3 and t[2] == "hello world", "split")
	assert(parseHex("#ff0000") and not parseHex("red"), "hex")
	assert(score({ names = { "rejoin" }, desc = "" }, "re") == 1, "prefix rank")
	assert(score({ names = { "freecam" }, desc = "" }, "re") == 3, "substring rank")
	ctx.notify("selftest ok")
end

-- small commands that belong to the panel itself
local function mini(names, fn) ctx.register(function(c) return { names = names, run = fn } end) end
mini({ "stopall", "resetall" }, function() ctx.resetAll() end)
mini({ "reload" }, function() ctx.notify(("Reloaded %d command file(s)"):format(ctx.loadFolder(DIR .. "/commands"))) end)
mini({ "panel" }, function() ui.setPanel(not S.panelOpen) end)
mini({ "unbind" }, function(k) if k then ctx.setBind(k, nil) end end)
mini({ "unloop" }, function() ctx.Run("breakloop") end) -- loop^ loops watch state.loopOf, so bumping loopGen alone never stopped them
mini({ "selftest" }, function() ctx.selftest() end)
-- [/CMD_CORE]

-- [CMD_BUILTIN]
-- ===== built-in command files (generated from admin_cmds, bugs fixed) ======
local CMD = {}
CMD[#CMD + 1] = (function()
-- copyid.lua  |  aliases: copyid  |  args: q
return function(ctx)
	local findPlayer = ctx.findPlayer

	return {
		names = { "copyid" },
		run = function(q)
			local p = findPlayer(q)
			if p and setclipboard then setclipboard(tostring(p.UserId)) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- players.lua  |  aliases: players  |  args: none
return function(ctx)
	return {
		names = { "players" },
		run = function() ctx.openTab("Players") end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- profile.lua  |  aliases: profile  |  args: q
return function(ctx)
	local findPlayer = ctx.findPlayer

	return {
		names = { "profile" },
		run = function(q)
			local p = findPlayer(q)
			if p and setclipboard then setclipboard("https://www.roblox.com/users/" .. p.UserId .. "/profile") end
		end,
	}
end
end)()

CMD[#CMD + 1] = (function()
-- unview.lua  |  aliases: unview, unspectate  |  args: none
return function(ctx)
	local hum, state = ctx.hum, ctx.state

	return {
		names = { "unview", "unspectate" },
		run = function()
			ctx.unpark(true) -- back to where you were if the view had parked you
			state.viewing = nil
			ctx.disconnect("viewChar")
			if state.viewProxy then pcall(function() state.viewProxy:Destroy() end); state.viewProxy = nil end
			if hum() then workspace.CurrentCamera.CameraSubject = hum() end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- userinfo.lua  |  aliases: userinfo  |  args: q
return function(ctx)
	local findPlayer, notify = ctx.findPlayer, ctx.notify

	return {
		names = { "userinfo" },
		run = function(q)
			local p = findPlayer(q)
			if not p then return end
			notify(("%s (@%s) | ID %d | Age %d days"):format(p.DisplayName, p.Name, p.UserId, p.AccountAge))
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- view.lua  |  aliases: view, spectate  |  args: q
return function(ctx)
	local findPlayer, state, lp = ctx.findPlayer, ctx.state, ctx.lp

	return {
		names = { "view", "spectate" },
		run = function(q)
			local p = findPlayer(q)
			if not p or p == lp then return end
			-- your character never moves. While you watch: the area around the target's live position is requested from the server once a second
			-- (RequestStreamAroundAsync, the only streaming control a client has; ReplicationFocus is server side), the camera re-attaches when
			-- either of you respawns, and every name tag shows at any distance (restored when the last view ends). Ends on ;unview or when they leave
			state.viewing = p
			state.viewGen = (state.viewGen or 0) + 1
			state.viewRec = state.viewRec or {} -- shared by back-to-back views, so a switch never records our own far values as the originals
			local my, rec = state.viewGen, state.viewRec
			local function far(o, prop, v)
				rec[o] = rec[o] or {}
				if rec[o][prop] ~= nil then return end
				local ok, old = pcall(function() return o[prop] end)
				if ok and old ~= nil then rec[o][prop] = old; pcall(function() o[prop] = v end) end
			end
			pcall(function() if state.viewProxy then state.viewProxy:Destroy() end end) -- switching views: the old proxy goes
			state.viewProxy = nil
			-- Dex's View Object: the camera subject is the body itself, so a dead humanoid is not a problem, and until the body is
			-- replicated an invisible proxy at their last seen spot holds the camera there while the area is requested.
			local function body()
				local c = p.Character
				if not c then return nil end
				local h = c:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then return h, c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart") end
				return nil, c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart") or h
			end
			ctx.connect("viewChar", p.CharacterAdded, function(c)
				if state.viewing ~= p then return end
				local h = c:FindFirstChildOfClass("Humanoid")
				if h then workspace.CurrentCamera.CameraSubject = h end
			end)
			if not body() and not ctx.livePos(p) then ctx.notify(p.Name .. " has not been in range yet: there is no spot to view", 5) end
			task.spawn(function()
				local asked, mine = 0, nil
				while state.viewGen == my and state.viewing == p do
					if not p.Parent then ctx.notify(p.Name .. " left the server: view ended"); ctx.Run("unview"); break end
					local h, r = body()
					local pos = r and r.Position or ctx.livePos(p)
					if workspace.StreamingEnabled and pos and os.clock() - asked >= 1 then
						asked = os.clock()
						task.spawn(pcall, lp.RequestStreamAroundAsync, lp, pos, 2)
					end
					if not (h or r) and pos then -- Dex's View Object: view the spot while their body is not replicated yet
						if mine and mine.Parent then
							mine.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
						else
							mine = Instance.new("Part")
							mine.Name, mine.Size, mine.Anchored, mine.CanCollide, mine.Transparency = "_klView", Vector3.new(1, 1, 1), true, false, 1
							mine.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
							mine.Parent = workspace
							state.viewProxy = mine
						end
					elseif mine then
						if state.viewProxy == mine then state.viewProxy = nil end
						pcall(function() mine:Destroy() end)
						mine = nil
					end
					local subj = h or r or mine
					local cam = workspace.CurrentCamera
					if subj and cam.CameraSubject ~= subj then cam.CameraSubject = subj end
					for _, pl in ipairs(ctx.Players:GetPlayers()) do
						local c = pl.Character
						local hm, head = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("Head")
						if hm then far(hm, "NameDisplayDistance", 1e5) end
						if head then for _, g in ipairs(head:GetChildren()) do if g:IsA("BillboardGui") then far(g, "MaxDistance", math.huge) end end end
					end
					task.wait(0.25)
				end
				if mine then
					if state.viewProxy == mine then state.viewProxy = nil end
					pcall(function() mine:Destroy() end)
				end
				if not state.viewing and state.viewRec == rec then
					for o, props in pairs(rec) do for k, v in pairs(props) do pcall(function() o[k] = v end) end end
					state.viewRec = nil
				end
			end)
		end,
	}
end
end)()

CMD[#CMD + 1] = (function()
-- viewpart.lua  |  aliases: viewpart, viewp, viewobj, viewobject  |  args: [name]
return function(ctx)
	ctx.catOf.viewpart, ctx.catOf.viewp, ctx.catOf.viewobj, ctx.catOf.viewobject = "Camera", "Camera", "Camera", "Camera"
	return {
		names = { "viewpart", "viewp", "viewobj", "viewobject" },
		run = function(q)
			local cam = workspace.CurrentCamera
			if q and q ~= "" then -- IY's viewpart <name>: the first BasePart with that name, wherever it is in the map
				local want = tostring(q):lower()
				for _, v in ipairs(workspace:GetDescendants()) do
					if v:IsA("BasePart") and v.Name:lower() == want then
						ctx.Run("unview")
						cam.CameraSubject = v
						return ctx.notify("Viewing " .. v:GetFullName() .. " (;unview resets)", 5)
					end
				end
				return ctx.notify("No BasePart named '" .. tostring(q) .. "'")
			end
			local hit = ctx.mouseHit and ctx.mouseHit()
			if not hit then return ctx.notify("Nothing under the mouse") end
			ctx.Run("unview") -- drops a player view; the camera then goes to the part
			cam.CameraSubject = hit.Instance
			ctx.notify("Viewing " .. hit.Instance:GetFullName() .. " (;unview resets)", 5)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- block.lua  |  aliases: block  |  args: q
return function(ctx)
	local findPlayer, StarterGui = ctx.findPlayer, ctx.StarterGui

	return {
		names = { "block" },
		run = function(q)
			local p = findPlayer(q)
			if p then StarterGui:SetCore("PromptBlockPlayer", p) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- friend.lua  |  aliases: friend  |  args: q
return function(ctx)
	local findPlayer, SocialService = ctx.findPlayer, ctx.SocialService

	return {
		names = { "friend" },
		run = function(q)
			local p = ctx.findPlayers(q)[1]
			if not p then -- not in this server: games can only prompt for players who are here, so hand over their profile instead
				local found, uid = pcall(function() return tonumber(q) or ctx.Players:GetUserIdFromNameAsync(q) end)
				if not (found and uid) then return ctx.notify("No player or Roblox user '" .. tostring(q) .. "'", 4) end
				if setclipboard then pcall(setclipboard, "https://www.roblox.com/users/" .. uid .. "/profile") end
				return ctx.notify("Not in this server: Roblox only lets a game send friend requests to players who are here. Their profile link is copied, open it and press Add Friend", 8)
			end
			local ok, err = pcall(function() SocialService:PromptFriendRequest(p) end)
			if not ok then
				ok, err = pcall(function() game:GetService("StarterGui"):SetCore("PromptSendFriendRequest", p) end)
			end
			if not ok then ctx.notify("Friend request failed: " .. tostring(err), 5) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- mute.lua  |  aliases: mute  |  args: q
return function(ctx)
	local findPlayers, lp = ctx.findPlayers, ctx.lp

	return {
		names = { "mute" },
		run = function(q)
			for _, p in ipairs(findPlayers(q)) do
				if p ~= lp then ctx.setMuted(p.UserId, true) end
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unblock.lua  |  aliases: unblock  |  args: q
return function(ctx)
	local findPlayer, StarterGui = ctx.findPlayer, ctx.StarterGui

	return {
		names = { "unblock" },
		run = function(q)
			local p = findPlayer(q)
			if p then StarterGui:SetCore("PromptUnblockPlayer", p) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unfriend.lua  |  aliases: unfriend  |  args: q
return function(ctx)
	local findPlayer, SocialService = ctx.findPlayer, ctx.SocialService

	return {
		names = { "unfriend" },
		run = function(q)
			local p = findPlayer(q)
			if not p then return ctx.notify("Player not found") end
			local ok, err = pcall(function() SocialService:PromptUnfriend(p) end)
			if not ok then
				ok, err = pcall(function() game:GetService("StarterGui"):SetCore("PromptUnfriend", p) end)
			end
			if not ok then ctx.notify("Unfriend failed: " .. tostring(err), 5) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unmute.lua  |  aliases: unmute  |  args: q
return function(ctx)
	local findPlayers = ctx.findPlayers

	return {
		names = { "unmute" },
		run = function(q)
			for _, p in ipairs(findPlayers(q)) do ctx.setMuted(p.UserId, false) end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- jobid.lua  |  aliases: jobid  |  args: none
return function(ctx)
	local notify = ctx.notify

	return {
		names = { "jobid" },
		run = function()
			if setclipboard then setclipboard(game.JobId) end
			notify(game.JobId)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- placeid.lua  |  aliases: placeid  |  args: none
return function(ctx)
	local notify = ctx.notify

	return {
		names = { "placeid" },
		run = function()
			if setclipboard then setclipboard(tostring(game.PlaceId)) end
			notify(game.PlaceId)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- rejoin.lua  |  aliases: rejoin, rj  |  args: none
return function(ctx)
	local TeleportService, Players, lp = ctx.TeleportService, ctx.Players, ctx.lp

	return {
		names = { "rejoin", "rj" },
		run = function()
			if #Players:GetPlayers() == 1 then
				TeleportService:Teleport(game.PlaceId, lp)
			else
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- serverhop.lua  |  aliases: serverhop, shop  |  args: none
return function(ctx)
	local hop = ctx.hop

	return {
		names = { "serverhop", "shop" }, args = "[US / EU / AS / city]", desc = "Hop to another server; with a region, to a scanned server there (run ;scanregions first)",
		run = function(q)
			if q and q ~= "" then return ctx.SRV.hop(q) end
			hop("Desc")
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- serverinfo.lua  |  aliases: serverinfo  |  args: none
return function(ctx)
	local Players, notify = ctx.Players, ctx.notify

	return {
		names = { "serverinfo" },
		run = function()
			notify(("%d players | up %ds"):format(#Players:GetPlayers(), math.floor(workspace.DistributedGameTime)))
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- smallserver.lua  |  aliases: smallserver, lowserver  |  args: none
return function(ctx)
	local hop = ctx.hop

	return {
		names = { "smallserver", "lowserver" },
		run = function()
			hop("Asc")
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- clip.lua  |  aliases: clip  |  args: none
return function(ctx)
	local disconnect = ctx.disconnect

	return {
		names = { "clip", "unnoclip" },
		run = function()
			disconnect("noclip")
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- togglenoclip.lua  |  aliases: togglenoclip  |  args: none
return function(ctx)
	return {
		names = { "togglenoclip" }, desc = "Toggle noclip on / off", tags = "wall collide ghost through",
		run = function() ctx.Run(ctx.state.active.noclip and "clip" or "noclip") end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- fov.lua  |  aliases: fov  |  args: n
return function(ctx)
	return {
		names = { "fov" },
		run = function(n)
			workspace.CurrentCamera.FieldOfView = tonumber(n) or 70 -- the live camera: a game can replace the one ctx.cam saw at load
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- gravity.lua  |  aliases: gravity  |  args: n
return function(ctx)
	return {
		names = { "gravity" },
		run = function(n)
			workspace.Gravity = tonumber(n) or 196.2
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- noclip.lua  |  aliases: noclip  |  args: none
-- Infinite Yield's noclip: every physics step, each part of your character that still collides is made walk-through. ;clip stops it, the game gives collision back. Skips the ;iyfloat pad
return function(ctx)
	local connect, RunService, char = ctx.connect, ctx.RunService, ctx.char

	return {
		names = { "noclip" },
		run = function()
			connect("noclip", RunService.Stepped, function()
				local c = char()
				if not c then return end
				for _, v in ipairs(c:GetDescendants()) do
					if v:IsA("BasePart") and v.CanCollide and v.Name ~= "_iyFloat" then v.CanCollide = false end
				end
			end)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- uninfjump.lua  |  aliases: uninfjump  |  args: none
return function(ctx)
	local disconnect = ctx.disconnect

	return {
		names = { "uninfjump" },
		run = function()
			disconnect("infjump")
		end,
	}
end
end)()

CMD[#CMD + 1] = (function()
-- anim.lua  |  aliases: anim  |  args: none
return function(ctx)
	local char = ctx.char

	return {
		names = { "anim" },
		run = function()
			local a = char() and char():FindFirstChild("Animate")
			if a then a.Disabled = false end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- invisible.lua  |  aliases: invisible  |  args: none
return function(ctx)
	local char = ctx.char

	return {
		names = { "invisible" },
		run = function()
			if not char() then return end
			for _, v in ipairs(char():GetDescendants()) do
				if v:IsA("BasePart") or v:IsA("Decal") then
					if v.Name ~= "HumanoidRootPart" then
						local iv = ctx.state.invis or {}
						ctx.state.invis = iv
						if iv[v] == nil then iv[v] = v.Transparency end -- remembered, so ;visible puts back parts that were see-through on purpose
						v.Transparency = 1
					end
				end
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- noanim.lua  |  aliases: noanim  |  args: none
return function(ctx)
	local hum, char = ctx.hum, ctx.char

	return {
		names = { "noanim" },
		run = function()
			local h = hum()
			if not h then return end
			for _, t in ipairs(h:GetPlayingAnimationTracks()) do t:Stop() end
			local a = char():FindFirstChild("Animate")
			if a then a.Disabled = true end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- reset.lua  |  aliases: reset, respawn  |  args: none
return function(ctx)
	local hum = ctx.hum

	return {
		names = { "reset", "respawn" },
		run = function()
			if hum() then hum().Health = 0 end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- tools.lua  |  aliases: tools  |  args: none
return function(ctx)
	local lp, notify = ctx.lp, ctx.notify

	return {
		names = { "tools" },
		run = function()
			local names = {}
			local bp = lp:FindFirstChildOfClass("Backpack") -- missing for a moment while you respawn
			for _, t in ipairs(bp and bp:GetChildren() or {}) do names[#names + 1] = t.Name end
			notify(#names > 0 and table.concat(names, ", ") or "No tools in your backpack")
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- visible.lua  |  aliases: visible  |  args: none
return function(ctx)
	local char = ctx.char

	return {
		names = { "visible" },
		run = function()
			local iv = ctx.state.invis
			ctx.state.invis = nil
			if not char() then return end
			for _, v in ipairs(char():GetDescendants()) do
				if (v:IsA("BasePart") or v:IsA("Decal")) and v.Name ~= "HumanoidRootPart" then v.Transparency = iv and iv[v] or 0 end
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- console.lua  |  aliases: console  |  args: none
return function(ctx)
	local StarterGui = ctx.StarterGui

	return {
		names = { "console" },
		run = function()
			StarterGui:SetCore("DevConsoleVisible", true)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- esp.lua  |  aliases: esp  |  args: none
return function(ctx)
	local Players, lp, state, connect = ctx.Players, ctx.lp, ctx.state, ctx.connect

	-- team colour unless Module Cfg has a custom colour on
	local function espCol(p)
		if cfg.mod.espCustom then return parseHex(cfg.mod.espColor) or Color3.fromRGB(255, 59, 59) end
		return p.Team and p.TeamColor.Color or Color3.new(1, 1, 1)
	end
	local function paintEsp(p)
		local o = state.esp[p]
		if not o then return end
		local c = espCol(p)
		if o[1].Parent then o[1].FillColor = c; o[1].OutlineColor = c end
		local tl = o[2]:FindFirstChildOfClass("TextLabel")
		if tl then tl.TextColor3 = c end
	end
	function ctx.espRefresh() for p in pairs(state.esp) do paintEsp(p) end end

	local function tag(p)
		if p == lp or not p.Character then return end
		for _, o in ipairs(state.esp[p] or {}) do o:Destroy() end
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.7; hl.Name = "_esp"; hl.Parent = p.Character
		local bb = Instance.new("BillboardGui")
		bb.Name = "_espTag"; bb.Size = UDim2.fromOffset(120, 20)
		bb.AlwaysOnTop = true; bb.StudsOffset = Vector3.new(0, 3, 0)
		local tl = Instance.new("TextLabel", bb)
		tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1
		tl.TextColor3 = Color3.new(1, 1, 1); tl.TextStrokeTransparency = 0
		tl.Text = p.Name -- username, not the display name
		bb.Adornee = p.Character:FindFirstChild("Head"); bb.Parent = p.Character
		state.esp[p] = { hl, bb }
		paintEsp(p)
	end

	local function watch(p)
		if p == lp then return end
		connect("espTeam_" .. p.UserId, p:GetPropertyChangedSignal("TeamColor"), function() paintEsp(p) end)
		connect("espChar_" .. p.UserId, p.CharacterAdded, function()
			task.wait(0.5)
			if ctx.state.conns["espChar_" .. p.UserId] and p.Parent then tag(p) end -- ;unesp during the wait: no new tag
		end)
	end

	return {
		names = { "esp" },
		run = function()
			for _, p in ipairs(Players:GetPlayers()) do tag(p); watch(p) end
			connect("espAdd", Players.PlayerAdded, watch)
			connect("espRem", Players.PlayerRemoving, function(p) -- a player who leaves takes their connections and tags along
				ctx.disconnect("espChar_" .. p.UserId); ctx.disconnect("espTeam_" .. p.UserId)
				for _, o in ipairs(ctx.state.esp[p] or {}) do pcall(function() o:Destroy() end) end
				ctx.state.esp[p] = nil
			end)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- iyesp.lua  |  aliases: iyesp  |  args: none
-- Module goal: Infinite Yield's ESP look. A highlight plus a tag with the name, health, distance and the tool in hand, refreshed
-- 0.2 s. It keeps its own tags, so ;esp and ;iyesp can run together and each removes only its own.
return function(ctx)
	local Players, lp, state, connect = ctx.Players, ctx.lp, ctx.state, ctx.connect
	local function colorOf(p) return p.Team and p.TeamColor.Color or Color3.new(1, 1, 1) end
	local function paint(p)
		local o = state.iyesp[p]
		if not (o and o.bb.Parent and p.Character) then return end
		local h = p.Character:FindFirstChildOfClass("Humanoid")
		local hrp = p.Character:FindFirstChild("HumanoidRootPart")
		local me = ctx.root()
		local hp, mx = h and math.max(0, math.floor(h.Health)) or 0, h and math.max(1, math.floor(h.MaxHealth)) or 100
		local dist = (hrp and me) and math.floor((hrp.Position - me.Position).Magnitude) or 0
		local tool = p.Character:FindFirstChildOfClass("Tool")
		o.tl.Text = ('%s\n<font color="#7CFC7C">%d / %d</font>   %d m%s'):format(p.Name, hp, mx, dist, tool and ("   " .. tool.Name) or "")
		o.hl.FillColor = colorOf(p)
	end
	local function tag(p)
		if p == lp or not p.Character then return end
		local o = state.iyesp[p]
		if o then pcall(function() o.bb:Destroy(); o.hl:Destroy() end) end
		local hl = Instance.new("Highlight")
		hl.Name, hl.FillTransparency, hl.OutlineTransparency = "_iyesp", 0.75, 0
		hl.Parent = p.Character
		local bb = Instance.new("BillboardGui")
		bb.Name, bb.Size, bb.AlwaysOnTop, bb.StudsOffset = "_iyespTag", UDim2.fromOffset(220, 40), true, Vector3.new(0, 3.4, 0)
		local tl = Instance.new("TextLabel")
		tl.Size, tl.BackgroundTransparency, tl.Font = UDim2.fromScale(1, 1), 1, Enum.Font.Code
		tl.TextSize, tl.RichText, tl.TextColor3 = 11, true, Color3.new(1, 1, 1)
		tl.TextStrokeTransparency, tl.TextStrokeColor3 = 0.3, Color3.new(0, 0, 0)
		tl.Parent = bb
		bb.Adornee = p.Character:FindFirstChild("Head"); bb.Parent = p.Character
		state.iyesp[p] = { bb = bb, hl = hl, tl = tl }
		paint(p)
	end
	return {
		names = { "iyesp" },
		desc = "Infinite Yield style ESP: name, health, distance and held tool",
		tags = "esp wallhack highlight name tag health distance",
		run = function()
			state.iyesp = state.iyesp or {}
			for _, p in ipairs(Players:GetPlayers()) do tag(p) end
			connect("iyespAdd", Players.PlayerAdded, function(p)
				task.wait(1)
				if ctx.state.conns.iyespAdd and p.Parent then tag(p) end
			end)
			connect("iyespRem", Players.PlayerRemoving, function(p)
				local o = state.iyesp[p]
				if o then pcall(function() o.bb:Destroy(); o.hl:Destroy() end); state.iyesp[p] = nil end
			end)
			local acc = 0
			connect("iyespTick", ctx.RunService.Heartbeat, function(dt)
				acc = acc + dt
				if acc < 0.2 then return end
				acc = 0
				for _, p in ipairs(Players:GetPlayers()) do
					local o = state.iyesp[p]
					if not (o and o.bb.Parent) then tag(p) else paint(p) end
				end
			end)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- uniyesp.lua  |  aliases: uniyesp  |  args: none
-- Module goal: remove every tag and highlight ;iyesp made, and nothing else.
return function(ctx)
	local state = ctx.state
	return {
		names = { "uniyesp" },
		desc = "Turn Infinite Yield style ESP off",
		run = function()
			ctx.disconnect("iyespAdd"); ctx.disconnect("iyespRem"); ctx.disconnect("iyespTick")
			for p, o in pairs(state.iyesp or {}) do
				pcall(function() o.bb:Destroy(); o.hl:Destroy() end)
				state.iyesp[p] = nil
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- fullbright.lua  |  aliases: fullbright  |  args: none
return function(ctx)
	local Lighting, state = ctx.Lighting, ctx.state

	return {
		names = { "fullbright", "fb" },
		run = function()
			state.saved.light = state.saved.light or {
				Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
			}
			Lighting.Brightness = 2
			Lighting.ClockTime = 14
			Lighting.FogEnd = 1e9
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.new(1, 1, 1)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- maxzoom.lua  |  aliases: maxzoom  |  args: n
return function(ctx)
	local lp = ctx.lp

	return {
		names = { "maxzoom" },
		run = function(n)
			lp.CameraMaxZoomDistance = tonumber(n) or 128
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- minzoom.lua  |  aliases: minzoom  |  args: n
return function(ctx)
	local lp = ctx.lp

	return {
		names = { "minzoom" },
		run = function(n)
			lp.CameraMinZoomDistance = tonumber(n) or 0.5
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- nofog.lua  |  aliases: nofog  |  args: none
return function(ctx)
	local Lighting = ctx.Lighting

	return {
		names = { "nofog" },
		run = function()
			ctx.rememberLighting()
			Lighting.FogEnd = 1e9
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- time.lua  |  aliases: time  |  args: n
return function(ctx)
	local Lighting = ctx.Lighting

	return {
		names = { "time" },
		run = function(n)
			ctx.rememberLighting()
			Lighting.ClockTime = tonumber(n) or 14
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unesp.lua  |  aliases: unesp  |  args: none
return function(ctx)
	local disconnect, state = ctx.disconnect, ctx.state

	return {
		names = { "unesp" },
		run = function()
			disconnect("espAdd"); disconnect("espRem")
			for k in pairs(state.conns) do
				if k:find("^espChar_") or k:find("^espTeam_") then disconnect(k) end
			end
			for p, objs in pairs(state.esp) do
				for _, o in ipairs(objs) do o:Destroy() end
				state.esp[p] = nil
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unfullbright.lua  |  aliases: unfullbright  |  args: none
return function(ctx)
	local Lighting, state = ctx.Lighting, ctx.state

	return {
		names = { "unfullbright", "unfb" },
		run = function()
			for k, v in pairs(state.saved.light or {}) do Lighting[k] = v end
			state.saved.light = nil
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- unxray.lua  |  aliases: unxray  |  args: none
return function(ctx)
	return {
		names = { "unxray" },
		run = function()
			for _, v in ipairs(workspace:GetDescendants()) do
				if v:IsA("BasePart") then v.LocalTransparencyModifier = 0 end
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- xray.lua  |  aliases: xray  |  args: none
return function(ctx)
	local char = ctx.char

	return {
		names = { "xray" },
		run = function()
			for _, v in ipairs(workspace:GetDescendants()) do
				if v:IsA("BasePart") and not (char() and v:IsDescendantOf(char())) and not v.Parent:FindFirstChildOfClass("Humanoid") then -- no character (respawning) = every part counts, not none
					v.LocalTransparencyModifier = 0.7
				end
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- alias.lua  |  aliases: alias  |  args: new, target
return function(ctx)
	local Aliases = ctx.Aliases

	return {
		names = { "alias" },
		run = function(new, target)
			local canon = target and Aliases[target:lower()]
			if new and canon then
				Aliases[new:lower()] = canon
				cfg.aliases[new:lower()] = canon -- saved: comes back on the next start
				save()
				ctx.notify("alias " .. new:lower() .. " = " .. canon)
			else
				ctx.notify("Usage: alias <new> <command>")
			end
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- bind.lua  |  aliases: bind  |  args: key, ...
return function(ctx)
	return {
		names = { "bind" },
		run = function(key, ...)
			if not key then return ctx.notify("Usage: bind <key> <command>") end
			ctx.setBind(key, table.concat({ ... }, " "))
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- loop.lua  |  aliases: loop  |  args: n, ...
return function(ctx)
	local Run, state = ctx.Run, ctx.state

	return {
		names = { "loop" },
		run = function(n, ...)
			local line, count, gen = table.concat({ ... }, " "), math.min(tonumber(n) or 1, 1000), state.loopGen
			task.spawn(function()
				for _ = 1, count do
					if state.loopGen ~= gen then break end
					Run(line)
					task.wait(0.1)
				end
			end)
		end,
	}
end
end)()
CMD[#CMD + 1] = (function()
-- prefix.lua  |  aliases: prefix  |  args: c
return function(ctx)
	return {
		names = { "prefix" },
		run = function(c)
			if c then ctx.setBarKey(c) else ctx.notify("Usage: prefix <key>") end
		end,
	}
end
end)()
for _, factory in ipairs(CMD) do ctx.register(factory) end
-- [/CMD_BUILTIN]

-- [CMD_EXTRA]
rest("BOOT-CMD_BUILTIN")
-- ===== commands from the notes ===============================================
-- (follow, fly, speed, jumppower, goto, tpto, mousetp, sit, freeze, thaw, infjump, fpscap, cmds are redefined here)
do
local mod = cfg.mod
local UIS, RS, Players = ctx.UIS, ctx.RunService, ctx.Players
local function def(names, args, desc, tags, run)
	ctx.register(function() return { names = names, args = args, desc = desc, tags = tags, run = run } end)
end
local function active(n, on) state.active[n] = on or nil end
local lastN = {}
local function dnotify(key, msg)
	if not mod.defNotify then return end
	local now = os.clock()
	if lastN[key] and now - lastN[key] < 3 then return end
	lastN[key] = now
	ctx.notify(msg)
end
local function typing() return UIS:GetFocusedTextBox() ~= nil end
local function down(k) return UIS:IsKeyDown(k) and not typing() end

-- What the game had when we first loaded, for ;gamedefault. Kept in getgenv so running this script again later
-- doesn't "capture" values that an earlier run already changed.
local H0 = ctx.hum()
env.KLOSAD_DEF = env.KLOSAD_DEF or {
	ws = H0 and H0.WalkSpeed or 16, jp = H0 and H0.JumpPower or 50, jh = H0 and H0.JumpHeight or 7.2, ujp = H0 and H0.UseJumpPower,
	hip = H0 and H0.HipHeight or 2, grav = workspace.Gravity, fov = workspace.CurrentCamera.FieldOfView,
	minz = lp.CameraMinZoomDistance, maxz = lp.CameraMaxZoomDistance,
	light = { Brightness = ctx.Lighting.Brightness, ClockTime = ctx.Lighting.ClockTime, FogEnd = ctx.Lighting.FogEnd,
		GlobalShadows = ctx.Lighting.GlobalShadows, Ambient = ctx.Lighting.Ambient },
}
state.defaults = env.KLOSAD_DEF

-- a fresh character has the server's values, before any command touched it
ctx.connect("defCap", lp.CharacterAdded, function(c)

	task.wait(1.5)
	local hh = ctx.hum()
	if state.blink or not hh or hh.Parent ~= c then return end
	local d = state.defaults
	d.ws, d.jp, d.jh, d.ujp, d.hip = hh.WalkSpeed, hh.JumpPower, hh.JumpHeight, hh.UseJumpPower, hh.HipHeight
end)

-- ---- shared helpers other files use (the UI part calls these) ----
function ctx.runSource(src, name)
	if not HAS_LOAD then return ctx.notify("loadstring isn't available in this executor") end
	local fn, err = loadstring(src)
	if not fn then return ctx.notify(name .. ": " .. tostring(err)) end
	task.spawn(function()
		local ok, e = pcall(fn)
		if not ok then ctx.notify(name .. " error: " .. tostring(e)) end
	end)
end
function ctx.fetch(url)
	if request then
		local ok, res = pcall(request, { Url = url, Method = "GET" })
		if ok and res and res.StatusCode == 200 then return res.Body end
		return nil, ok and ("HTTP " .. tostring(res and res.StatusCode)) or tostring(res)
	end
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if ok then return body end
	return nil, tostring(body)
end

-- ===== MODIFIERS =====
def({ "breakloop", "break" }, "[command]", "Stop loop^ loops (all, or just one command)", "stop loop repeat", function(q)
	state.loopGen = state.loopGen + 1
	if q and ctx.Aliases[q:lower()] then
		state.loopOf[ctx.Aliases[q:lower()]] = nil
		state.active["loop^" .. ctx.Aliases[q:lower()]] = nil
	else
		for k in pairs(state.loopOf) do state.active["loop^" .. k] = nil end
		state.loopOf = {}
	end
end)

-- ===== MOVEMENT =====
-- FLOAT: one invisible base that always sits under your feet, wherever you are.
-- It is an anchored, solid part inside your character: mousetp (which excludes your character) and ;noclip skip it, and it goes away
-- with you. Each frame it is placed under your root at a level the step logic keeps. Nothing is ever pushed onto your body, so nothing
-- can fling you (that was the old pad's bug).
-- Step logic: a drop up to "Float: step ignored" is a step, so the level follows the floor and you walk down normally. Anything
-- deeper holds your level and the base catches you there. A climb sets the level to the floor. E / Q move the level and carry you
-- with it. A teleport starts again from your feet.
-- Module goal: one stable floor that never flings, never fights the humanoid, and works in every experience.
local function unfloat()
	ctx.disconnect("float")
	if state.floatPart then state.floatPart:Destroy(); state.floatPart = nil end
	state.floatY = nil
	active("float", nil)
end
local function feetY()
	local r, h = ctx.root(), ctx.hum()
	if not (r and h) then return nil end
	local off = h.RigType == Enum.HumanoidRigType.R6 and 3 or (h.HipHeight + r.Size.Y / 2)
	return r.Position.Y - off
end
local function floatRun(style)
	local c, r = ctx.char(), ctx.root()
	if not (c and r) then return end
	style = (style == "iy" or style == "rosad") and style or cfg.mod.floatStyle or "rosad"
	unfloat()
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide = "_iyFloat", true, true
	p.Size, p.TopSurface, p.BottomSurface = Vector3.new(8, 0.2, 8), Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if cfg.mod.floatDebug then
		p.Transparency, p.Color, p.Material = 0.4, Color3.fromRGB(0, 255, 90), Enum.Material.Neon
	else
		p.Transparency = 1
	end
	p.Parent = c -- in the character: it goes with you, and every mouse / noclip ray already skips the character
	state.floatPart = p
	state.floatY = feetY() or (r.Position.Y - 3.1)
	local step = math.max(tonumber(cfg.mod.floatStep) or 2, 0.1)
	local speed = math.max(tonumber(cfg.mod.floatSpeed) or 20, 1)
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true -- solid things only
	local ex, last = { c }, r.Position
	ctx.connect("float", RS.Heartbeat, function(dt)
		local rr, hh = ctx.root(), ctx.hum()
		if not (p.Parent and rr and hh) then return unfloat() end
		if (rr.Position - last).Magnitude > 30 then state.floatY = feetY() or state.floatY end -- a teleport: start again from your feet
		last = rr.Position
		local d = speed * math.min(dt, 0.1)
		local up, dn = down(Enum.KeyCode.E), down(Enum.KeyCode.Q)
		if up then state.floatY = state.floatY + d; rr.CFrame = rr.CFrame + Vector3.new(0, d, 0) end -- you rise with the level
		if dn then state.floatY = state.floatY - d end -- the base drops away and gravity brings you down
		-- players are never ground
		local k = 1
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= lp and pl.Character then k = k + 1; ex[k] = pl.Character end
		end
		for i = k + 1, #ex do ex[i] = nil end
		params.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(rr.Position, Vector3.new(0, -2000, 0), params)
		local gy = hit and hit.Position.Y or -math.huge
		if not (up or dn) and gy > state.floatY - step then
			state.floatY = gy -- standing, climbing or a small step down: the floor is the level
		elseif style == "iy" then
			local feet = feetY()
			if feet and hh.FloorMaterial == Enum.Material.Air and feet > state.floatY then state.floatY = feet end -- a jump carries it up
		end
		local feet = feetY()
		local baseY = feet and math.min(state.floatY, feet) or state.floatY -- never above your feet: a base that pushes you is what flung you
		p.CFrame = CFrame.new(rr.Position.X, baseY - 0.1, rr.Position.Z)
	end)
	active("float", true)
end
function ctx.floatRestart() -- a style or debug change keeps a running float where it is
	if state.floatPart then floatRun(cfg.mod.floatStyle) end
end
def({ "float" }, "[iy|rosad]", "Put an invisible base under your feet (E up, Q down; run it again to turn it off)", "hover levitate air step platform base", function(a)
	if state.floatPart then return unfloat() end
	floatRun(a and a:lower() or cfg.mod.floatStyle)
end)
def({ "floatstyle", "floatmode" }, "[iy|rosad]", "Float step: iy = any floor below holds the level, rosad = a step down is ignored", "float platform style iy rosad stair", function(a)
	local s = (a or ""):lower()
	if s ~= "iy" and s ~= "rosad" then s = cfg.mod.floatStyle == "iy" and "rosad" or "iy" end
	cfg.mod.floatStyle = s; save()
	ctx.notify("Float style: " .. s)
	ctx.floatRestart()
end)
def({ "unfloat" }, "", "Remove the float base", "hover levitate air step platform", unfloat)

-- ORBIT: circle around a player, client side (Infinite Yield's orbit). Your root is anchored and written every frame, so no mover or
-- seat can fight it. Module goal: stay at a fixed radius and height around a moving target, and stop cleanly on death or a seat.
def({ "orbit" }, "[player] [speed] [distance]", "Circle around a player (client side)", "circle rotate spin around", function(who, spd, dist)
	ctx.Run("unorbit")
	if not who or who == "" or who:lower() == "me" then return ctx.notify("Orbit: name a player (;orbit bob)") end
	local ps = ctx.findPlayers(who)
	local p = ps and ps[1]
	if not p or p == lp then return ctx.notify("Player not found") end
	local r, h = ctx.root(), ctx.hum()
	if not (r and h) then return end
	local s, rad, ang = tonumber(spd) or 1.5, tonumber(dist) or 8, 0
	local was = r.Anchored
	r.Anchored = true
	h.PlatformStand = true
	state.orbitStop = function()
		ctx.disconnect("orbit")
		ctx.disconnect("orbitSeat")
		ctx.disconnect("orbitJump")
		local rr = ctx.root()
		if rr then rr.Anchored = was end
		if ctx.hum() then ctx.hum().PlatformStand = false end
		state.orbitStop = nil
	end
	ctx.connect("orbit", RS.RenderStepped, function(dt)
		local t = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local me = ctx.root()
		if not (t and me and state.orbitStop) then return ctx.Run("unorbit") end
		ang = ang + s * dt
		ctx.markMove()
		me.CFrame = CFrame.lookAt(t.Position + Vector3.new(math.cos(ang) * rad, 2, math.sin(ang) * rad), t.Position)
	end)
	ctx.connect("orbitSeat", h.Seated, function(v) if v then ctx.Run("unorbit") end end)
	ctx.connect("orbitJump", UIS.JumpRequest, function() ctx.Run("unorbit") end) -- jump cancels the orbit, the same way it cancels an attach
	ctx.notify("Orbiting " .. p.Name)
end)
def({ "unorbit" }, "", "Stop orbiting", "circle rotate spin", function()
	if state.orbitStop then state.orbitStop() end
end)

-- Which way ;fly and ;cfly turn you. Roblox's camera script sets CameraRelative for shift lock and first person only: then you face the camera.
-- Otherwise the camera is free: you face where you fly, and you level out and keep your direction when you hover.
local gameSettings = UserSettings():GetService("UserGameSettings")
local function flyFacing(now, cam, dir, dt)
	if gameSettings.RotationType == Enum.RotationType.CameraRelative then return cam.CFrame.Rotation end
	local flat = Vector3.new(1, 0, 1)
	if (dir * flat).Magnitude <= dir.Magnitude * 0.1 then dir = now.LookVector * flat end -- hovering, or straight up / down
	if dir.Magnitude < 1e-4 then return now end
	return now:Lerp(CFrame.lookAlong(Vector3.zero, dir), math.min(dt * 12, 0.5))
end
-- Infinite Yield's cframefly (credit peyton / apeyton): your head is anchored and moved through the camera. There is no
-- BodyMover and no velocity, so anti cheats that watch speed or forces do not see a fly, and a phone thumbstick works
-- because the move comes from the humanoid's MoveDirection, not from key reads.
def({ "cfly", "cframefly" }, "[speed]", "CFrame fly written on your head (bypasses some anti cheats, works on mobile)", "flight air cframe mobile", function(spd)
	local c, h = ctx.char(), ctx.hum()
	if not (c and h) then return end
	local head = c:FindFirstChild("Head")
	if not head then return end
	local s = ctx.val("cfly", spd)
	h.PlatformStand = true
	head.Anchored = true
	state.cflyHead = head
	ctx.connect("cfly", RS.Heartbeat, function(dt)
		local hh, cam, hum = state.cflyHead, workspace.CurrentCamera, ctx.hum()
		if not (hh and hh.Parent and cam and hum) then return ctx.Run("uncfly") end -- respawned: the head went with the old body
		local move = hum.MoveDirection * (s * dt)
		local yaw = CFrame.fromMatrix(Vector3.zero, cam.CFrame.RightVector, Vector3.yAxis) -- the camera without its tilt: MoveDirection is flat, the fly follows the tilt
		local step = cam.CFrame.Rotation * yaw:VectorToObjectSpace(move)
		hh.CFrame = CFrame.new(hh.Position + step) * flyFacing(hh.CFrame.Rotation, cam, step, dt)
	end)
	ctx.connect("cflyJump", UIS.JumpRequest, function() ctx.Run("uncfly") end)
end)
def({ "uncfly", "uncframefly" }, "", "Stop CFrame flying", "flight air cframe", function()
	ctx.disconnect("cfly")
	ctx.disconnect("cflyJump")
	local head = state.cflyHead
	if head and head.Parent then head.Anchored = false end
	state.cflyHead = nil
	if ctx.hum() then ctx.hum().PlatformStand = false end
end)

-- ===== FREECAM: ;freecam / ;fc [speed] =====
-- The camera leaves your character: WASD flies it where it looks, E up, Q down, Shift = 3x speed, hold the right mouse button to look around. The keys are sunk while it is on, so your character stays put.
-- shortcut: no collision for the camera, and a game that forces CameraType back every frame fights it (it is set again each frame). when to upgrade: only if a game breaks it.
def({ "freecam", "fc" }, "[speed]", "Free camera: WASD move, E up, Q down, Shift faster, hold right mouse to look (;unfreecam to stop)", "camera spectate detach cam fly", function(spd)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local speed = tonumber(spd) -- nil = the Module Cfg default, read live every frame
	local pos = cam.CFrame.Position
	local pitch, yaw = cam.CFrame:ToOrientation()
	cam.CameraType = Enum.CameraType.Scriptable
	local CAS = S.ContextActionService
	pcall(CAS.BindActionAtPriority, CAS, "KLOSAD_FC", function() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space)
	ctx.connect("freecam", RS.RenderStepped, function(dt)
		local c = workspace.CurrentCamera
		if c.CameraType ~= Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Scriptable end
		if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			local d, sens = UIS:GetMouseDelta(), 0.004 * (tonumber(mod.fcSens) or 1)
			yaw = yaw - d.X * sens
			pitch = math.clamp(pitch - d.Y * sens, -1.55, 1.55)
		elseif UIS.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		end
		local rot = CFrame.fromOrientation(pitch, yaw, 0)
		local m = Vector3.zero
		if down(Enum.KeyCode.W) then m = m + rot.LookVector end
		if down(Enum.KeyCode.S) then m = m - rot.LookVector end
		if down(Enum.KeyCode.D) then m = m + rot.RightVector end
		if down(Enum.KeyCode.A) then m = m - rot.RightVector end
		if down(Enum.KeyCode.E) then m = m + Vector3.yAxis end -- elevation: E up, Q down
		if down(Enum.KeyCode.Q) then m = m - Vector3.yAxis end
		if m.Magnitude > 0 then pos = pos + m.Unit * (speed or tonumber(mod.fcDef) or 50) * (down(Enum.KeyCode.LeftShift) and 3 or 1) * dt end
		c.CFrame = CFrame.new(pos) * rot
	end)
end)
def({ "unfreecam", "unfc" }, "", "Leave the free camera", "camera spectate detach cam", function()
	ctx.disconnect("freecam")
	pcall(function() S.ContextActionService:UnbindAction("KLOSAD_FC") end)
	if UIS.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then UIS.MouseBehavior = Enum.MouseBehavior.Default end
	local c, h = workspace.CurrentCamera, ctx.hum()
	if c then
		c.CameraType = Enum.CameraType.Custom
		if h and not state.viewing then c.CameraSubject = h end
	end
end)

def({ "fly" }, "[speed]", "Fly with WASD, E up and Q down", "flight air", function(spd)
	local s = ctx.val("fly", spd)
	local r, h = ctx.root(), ctx.hum()
	if not (r and h) then return end
	for _, n in ipairs({ "_flyBV", "_flyBG" }) do
		local o = r:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.one * 1e9; bv.Velocity = Vector3.zero; bv.Name = "_flyBV"
	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.one * 1e9; bg.P = 9e4; bg.Name = "_flyBG"
	bg.CFrame = r.CFrame.Rotation
	bv.Parent, bg.Parent = r, r
	h.PlatformStand = true
	ctx.connect("fly", RS.RenderStepped, function(dt)
		if not bv.Parent then return ctx.Run("unfly") end -- respawned: the movers died with the old body
		local cam = workspace.CurrentCamera
		local d = Vector3.zero
		if down(Enum.KeyCode.W) then d = d + cam.CFrame.LookVector end
		if down(Enum.KeyCode.S) then d = d - cam.CFrame.LookVector end
		if down(Enum.KeyCode.D) then d = d + cam.CFrame.RightVector end
		if down(Enum.KeyCode.A) then d = d - cam.CFrame.RightVector end
		if state.qeOn ~= false then
			if down(Enum.KeyCode.E) then d = d + Vector3.yAxis end
			if down(Enum.KeyCode.Q) then d = d - Vector3.yAxis end
		end
		bv.Velocity = d.Magnitude > 0 and d.Unit * s or Vector3.zero
		bg.CFrame = flyFacing(bg.CFrame, cam, d, dt)
	end)
end)
def({ "unfly" }, "", "Stop flying", "flight air", function()
	ctx.disconnect("fly")
	ctx.disconnect("vfly")
	local r = ctx.root()
	if r then
		for _, n in ipairs({ "_flyBV", "_flyBG" }) do
			local o = r:FindFirstChild(n)
			if o then o:Destroy() end
		end
	end
	if ctx.hum() then ctx.hum().PlatformStand = false end
end)

-- Infinite Yield's vehiclefly: the same movers go on your root, but your humanoid keeps standing. The seat's weld then
-- carries the whole vehicle with you, so you steer the car through the air instead of walking out of it.
def({ "vfly", "vehiclefly" }, "[speed]", "Fly while in a vehicle (WASD, E up, Q down)", "flight air vehicle car seat", function(spd)
	local s = ctx.val("vfly", spd)
	local r = ctx.root()
	if not r then return end
	ctx.Run("unfly") -- one set of movers only
	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.one * 1e9; bv.Velocity = Vector3.zero; bv.Name = "_flyBV"
	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.one * 1e9; bg.P = 9e4; bg.Name = "_flyBG"
	bv.Parent, bg.Parent = r, r
	ctx.connect("vfly", RS.RenderStepped, function()
		if not bv.Parent then return ctx.Run("unfly") end -- respawned or seated again: the movers died
		local cam = workspace.CurrentCamera
		local d = Vector3.zero
		if down(Enum.KeyCode.W) then d = d + cam.CFrame.LookVector end
		if down(Enum.KeyCode.S) then d = d - cam.CFrame.LookVector end
		if down(Enum.KeyCode.D) then d = d + cam.CFrame.RightVector end
		if down(Enum.KeyCode.A) then d = d - cam.CFrame.RightVector end
		if state.qeOn ~= false then
			if down(Enum.KeyCode.E) then d = d + Vector3.yAxis end
			if down(Enum.KeyCode.Q) then d = d - Vector3.yAxis end
		end
		bv.Velocity = d.Magnitude > 0 and d.Unit * s or Vector3.zero
		bg.CFrame = cam.CFrame
	end)
end)
def({ "unvfly", "unvehiclefly" }, "", "Stop vehicle flying", "flight air vehicle car", function() ctx.Run("unfly") end)
def({ "togglefly" }, "", "Fly on or off", "flight air", function() ctx.Run(state.active.fly and "unfly" or "fly") end)
def({ "togglevfly" }, "", "Vehicle fly on or off", "flight air vehicle car", function() ctx.Run(state.active.vfly and "unfly" or "vfly") end)

local function setSpeed(key, label, n)
	if not tonumber(n) then return ctx.notify(label .. ": " .. tostring(cfg.mod[key])) end
	cfg.mod[key] = math.max(tonumber(n), 1); save() -- saved, so the next ;fly / ;vfly / ;cfly uses it
	ctx.notify(label .. ": " .. tostring(cfg.mod[key]))
end
def({ "flyspeed", "flysp" }, "[n]", "Set the fly speed (saved)", "flight air speed", function(n) setSpeed("flyDef", "Fly speed", n) end)
def({ "vflyspeed", "vflysp" }, "[n]", "Set the vehicle fly speed (saved)", "vehicle car flight speed", function(n) setSpeed("vflyDef", "Vehicle fly speed", n) end)
def({ "cflyspeed", "cframeflyspeed" }, "[n]", "Set the CFrame fly speed (saved)", "cframe flight speed", function(n) setSpeed("cflyDef", "CFrame fly speed", n) end)

def({ "qefly", "flyqe" }, "on|off", "Turn the Q / E up-down keys on or off for fly", "flight air keys", function(a)
	local s = (a or ""):lower()
	state.qeOn = not (s == "false" or s == "off" or s == "0" or s == "no") -- no argument turns them back on
	ctx.notify("Fly Q / E keys: " .. (state.qeOn and "on" or "off"))
end)

-- Infinite Yield's vnoclip: every part of the vehicle you sit in stops colliding. ;vclip puts collision back.
local function vehicle()
	local h = ctx.hum()
	local seat = h and h.SeatPart
	local v = seat and seat.Parent
	if v and (v:IsA("Model") or v:IsA("BasePart")) then return v end
	return nil
end
def({ "vnoclip", "vehiclenoclip" }, "", "Drive through walls (vehicle collision off)", "vehicle car collide wall", function()
	local v = vehicle()
	if not v then return ctx.notify("Sit in a vehicle first") end
	state.vSaved = state.vSaved or {}
	ctx.connect("vnoclip", RS.Stepped, function()
		for _, p in ipairs(v:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then
				state.vSaved[p] = true
				p.CanCollide = false
			end
		end
	end)
end)
def({ "vclip", "unvnoclip" }, "", "Give the vehicle its collision back", "vehicle car collide wall", function()
	ctx.disconnect("vnoclip")
	for p in pairs(state.vSaved or {}) do
		if p.Parent then pcall(function() p.CanCollide = true end) end
	end
	state.vSaved = nil
end)

-- Infinite Yield's flyjump: holding space lifts you, on the ground or in the air.
def({ "flyjump" }, "", "Hold space to fly up", "jump space rise air", function()
	ctx.connect("flyjump", RS.Heartbeat, function()
		local r = ctx.root()
		if not (r and down(Enum.KeyCode.Space)) then return end
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(v.X, tonumber(mod.jumpfly) or 50, v.Z)
	end)
end)
def({ "unflyjump" }, "", "Stop flying up with space", "jump space rise air", function() ctx.disconnect("flyjump") end)

-- Infinite Yield's swim: gravity off and the swimming state on, so WASD moves you through the air like water.
def({ "swim" }, "", "Float like in water (gravity off, WASD moves you)", "water float gravity", function()
	if not state.swimGrav then state.swimGrav = workspace.Gravity end
	workspace.Gravity = 0
	local h = ctx.hum()
	if not h then return end
	state.swimStates = state.swimStates or {}
	for _, s in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
		if s ~= Enum.HumanoidStateType.None then
			local ok, on = pcall(function() return h:GetStateEnabled(s) end)
			if ok then state.swimStates[s] = on; pcall(function() h:SetStateEnabled(s, false) end) end
		end
	end
	pcall(function() h:ChangeState(Enum.HumanoidStateType.Swimming) end)
end)
def({ "unswim" }, "", "Stop swim mode", "water float gravity", function()
	workspace.Gravity = state.swimGrav or state.defaults.grav or 196.2
	state.swimGrav = nil
	local h = ctx.hum()
	if h then
		for s, on in pairs(state.swimStates or {}) do pcall(function() h:SetStateEnabled(s, on) end) end
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
	end
	state.swimStates = nil
end)

def({ "jesus" }, "", "Walk on water", "water swim float", function()
	if state.jesusPart then pcall(function() state.jesusPart:Destroy() end) end -- one platform, whatever how often it runs (loop^jesus)
	local plat = Instance.new("Part")
	plat.Name, plat.Anchored, plat.CanCollide, plat.Transparency, plat.Size = "_jesus", true, false, 1, Vector3.new(12, 1, 12)
	plat.Parent = workspace
	state.jesusPart = plat
	local waterY
	ctx.connect("jesus", RS.Heartbeat, function()
		local r, h = ctx.root(), ctx.hum()
		if not (r and h) then return end
		if h:GetState() == Enum.HumanoidStateType.Swimming or h.FloorMaterial == Enum.Material.Water then
			waterY = r.Position.Y - 3.2
		end
		if waterY and r.Position.Y < waterY + 12 then
			plat.CFrame = CFrame.new(r.Position.X, waterY, r.Position.Z)
			plat.CanCollide = true
		else
			plat.CanCollide = false
			if waterY and r.Position.Y >= waterY + 12 then waterY = nil end
		end
	end)
end)
def({ "unjesus" }, "", "Stop walking on water", "water swim", function()
	ctx.disconnect("jesus")
	if state.jesusPart then state.jesusPart:Destroy(); state.jesusPart = nil end
end)

def({ "tpwalk", "cwalk" }, "[multiplier]", "Move faster through CFrame (mode and cap in Module Cfg)", "speed walkspeed fast", function(m)
	local mult = math.min(tonumber(m) or mod.tpDef, mod.tpCap)
	ctx.connect("tpwalk", RS.Heartbeat, function(dt)
		local r, h = ctx.root(), ctx.hum()
		if not (r and h) then return end
		local md = h.MoveDirection
		if md.Magnitude > 0 then
			local extra = (mod.tpMode == "Additive") and mult or h.WalkSpeed * (mult - 1)
			r.CFrame = r.CFrame + md * extra * dt
		end
	end)
end)
def({ "untpwalk", "uncwalk" }, "", "Stop CFrame walking", "speed walkspeed", function() ctx.disconnect("tpwalk") end)

def({ "hheight", "hipheight" }, "[number]", "Change your hip height", "height ground", function(n)
	if ctx.hum() then ctx.hum().HipHeight = tonumber(n) or state.defaults.hip end
end)

-- Goes by the target's coordinates (ctx.livePos), so it keeps going when their body is not loaded. 200 studs away or more: teleport to 90 studs from them.
-- More than 10 studs above you (a jump does not get there): you glide up, like on a ramp, from walking speed and 60 studs/s faster every second, and stay at their height until there is floor under you
def({ "follow" }, "<player> [radius]", "Follow a player and stay within a radius (jumps over obstacles). If they are high above you, you glide up to them. If they get 200 studs away you teleport to 90 studs from them", "walk chase teleport ramp fly", function(q, rad)
	local p = ctx.findPlayer(q)
	if not p then return end
	if tonumber(rad) then state.lastRadius = tonumber(rad) end
	local radius, tpAt, ramp, step = state.lastRadius or mod.followRadius, 0, false, nil
	-- an invisible step under your feet while you glide: you stand on it, so your own walk and idle animations play instead of the falling one
	local function stepUnder(r, h)
		if not (step and step.Parent == r.Parent) then
			if step then step:Destroy() end
			local p, mine = Instance.new("Part"), state.conns.follow
			p.Name, p.Anchored, p.Transparency, p.Size = "_followStep", true, 1, Vector3.new(8, 0.2, 8)
			p.Parent = r.Parent -- in the character: the floor and wall rays of this loop skip it
			step = p
			task.spawn(function() -- gone with the glide, with ;unfollow and with any other way the loop ends
				while p.Parent and ramp and state.conns.follow == mine do RS.Heartbeat:Wait() end
				p:Destroy()
			end)
		end
		step.CFrame = CFrame.new(r.Position - Vector3.new(0, (h.RigType == Enum.HumanoidRigType.R6 and 3 or h.HipHeight + r.Size.Y / 2) + 0.1, 0))
	end
	ctx.connect("follow", RS.Heartbeat, function(dt)
		local r, h, pos = ctx.root(), ctx.hum(), ctx.livePos(p)
		if not (r and h and pos) then return end
		local delta = pos - r.Position
		local flat = Vector3.new(delta.X, 0, delta.Z)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ctx.char(), p.Character }
		params.RespectCanCollide = true
		if delta.Magnitude >= math.max(200, radius) and os.clock() - tpAt > 1 then -- at most once a second, in case the game puts you back
			local side = (flat.Magnitude > 1 and -flat.Unit or Vector3.xAxis) * 90
			local spot
			for i = 0, 7 do -- your side of them first, then around them: the first place with a floor near their height
				local at = pos + CFrame.Angles(0, i * math.pi / 4, 0) * side
				local hit = workspace:Raycast(at + Vector3.new(0, 50, 0), Vector3.new(0, -150, 0), params)
				if hit then spot = hit.Position + Vector3.new(0, h.HipHeight + 3, 0); break end
			end
			-- no floor: they fly high, or the map there is not loaded yet. Go to their height, but never after someone who is over the void
			local loaded = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not spot and (not loaded or workspace:Raycast(pos, Vector3.new(0, -10000, 0), params)) then spot = pos + side end
			if spot then
				tpAt = os.clock()
				ctx.markMove()
				r.CFrame = CFrame.new(spot) * r.CFrame.Rotation
				r.AssemblyLinearVelocity = Vector3.zero
				return
			end
		end
		if delta.Y > 10 then ramp = ramp or h.WalkSpeed end -- the speed of the glide, false = not gliding
		if ramp then
			local floor = workspace:Raycast(r.Position, Vector3.new(0, -10000, 0), params)
			if delta.Y <= 10 and floor and floor.Distance < h.HipHeight + 4 then
				ramp = false
			else
				ramp = math.abs(delta.Y) < 1 and h.WalkSpeed or ramp + 60 * dt
				-- down: never into the floor, and not at all when there is none (they may be falling into the void)
				local low = floor and math.clamp(h.HipHeight + 3 - floor.Distance, -ramp * dt, 0) or 0
				local dy = math.clamp(delta.Y, low, ramp * dt)
				r.CFrame = r.CFrame + Vector3.new(0, dy, 0)
				r.AssemblyLinearVelocity = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
				stepUnder(r, h)
			end
		end
		if flat.Magnitude > radius then
			h:MoveTo(pos - flat.Unit * math.max(radius - 1, 0))
			if not ramp and workspace:Raycast(r.Position - Vector3.new(0, 1.5, 0), flat.Unit * 3, params) then h.Jump = true end
		end
	end)
end)
def({ "unfollow" }, "", "Stop following", "walk chase", function() ctx.disconnect("follow") end)

-- backpack / baby / headsit share one attach loop; jump detaches
-- ===== SERVER SYNC: what the server sees of you =====
-- Prediction: while attached, the position that gets replicated is shifted by the target's velocity times your ping. The shift is made after
-- your frame is simulated and undone first thing in the next frame (RenderStepped, priority First), so your own screen and physics never see it.
-- Server position: a ghost drawn where the server should have you now = your replicated path, delayed by half your ping.
local SYNC = { real = nil, root = nil, hist = {}, parts = {}, gm = nil, bound = nil, ping = 0.1, pingT = 0 }
local function pingSec()
	local ok, v = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and tonumber(v) and v > 0 then return v / 1000 end
	local ok2, w = pcall(function() return lp:GetNetworkPing() * 2 end)
	return ok2 and tonumber(w) or 0.1
end
local function histAt(t)
	local hs = SYNC.hist
	for i = #hs, 1, -1 do
		if hs[i][1] <= t then
			local nx = hs[i + 1]
			if nx then return hs[i][2]:Lerp(nx[2], math.clamp((t - hs[i][1]) / math.max(nx[1] - hs[i][1], 1e-4), 0, 1)) end
			return hs[i][2]
		end
	end
	return hs[1] and hs[1][2]
end
local function ghostClear()
	if SYNC.gm then pcall(function() SYNC.gm:Destroy() end) end
	SYNC.gm, SYNC.parts = nil, {}
end
local function ghostBuild()
	ghostClear()
	local c = ctx.char()
	if not c then return end
	local gm = Instance.new("Folder")
	gm.Name = "_KLServerPos"
	for _, p in ipairs(c:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			local g = Instance.new("Part")
			g.Name, g.Size, g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = p.Name, p.Size, true, false, false, false, false
			g.Material, g.Color, g.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 140, 0), 0.6
			g.Parent = gm
			SYNC.parts[#SYNC.parts + 1] = { src = p, g = g }
		end
	end
	gm.Parent = workspace
	SYNC.gm = gm
end
local function syncStep()
	local r = ctx.root()
	if not r then return end
	local now = os.clock()
	local hs = SYNC.hist
	hs[#hs + 1] = { now, r.CFrame } -- this is what was replicated last frame (shifted if a shift was active)
	while #hs > 2 and now - hs[2][1] > 1.5 do table.remove(hs, 1) end
	if SYNC.real then
		if SYNC.root == r then r.CFrame = SYNC.real end
		SYNC.real = nil
	end
	if now - SYNC.pingT > 0.5 then SYNC.pingT, SYNC.ping = now, pingSec() end
	if SYNC.gm then
		local scf = histAt(now - SYNC.ping / 2 - 0.03)
		if not scf then return end
		local near = (scf.Position - r.Position).Magnitude < math.clamp(tonumber(mod.srvHide) or 0.5, 0, 5)
		for _, e in ipairs(SYNC.parts) do
			if near or not e.src.Parent then
				e.g.Transparency = 1
			else
				e.g.Transparency = 0.6
				e.g.CFrame = scf * r.CFrame:ToObjectSpace(e.src.CFrame)
			end
		end
	end
end
local function syncBind(need)
	if need and not SYNC.bound then
		SYNC.bound = true
		RS:BindToRenderStep("KLSync", Enum.RenderPriority.First.Value, syncStep)
	elseif not need and SYNC.bound then
		SYNC.bound = nil
		pcall(function() RS:UnbindFromRenderStep("KLSync") end)
		if SYNC.real and SYNC.root then pcall(function() SYNC.root.CFrame = SYNC.real end) end
		SYNC.real, SYNC.hist = nil, {}
	end
end
function SYNC.shift(r, cf, off)
	SYNC.real, SYNC.root = cf, r
	r.CFrame = cf + off
end
function ctx.srvApply(on)
	if on then
		ghostBuild()
		ctx.connect("srvChar", lp.CharacterAdded, function()
			task.wait(1.5)
			if mod.srvShow and S.alive then ghostBuild() end
		end)
	else
		ctx.disconnect("srvChar")
		ghostClear()
	end
	active("serverpos", on or nil)
	syncBind(on or mod.predOn)
end
function ctx.srvRefresh()
	local want = mod.srvShow == true
	if want ~= (SYNC.gm ~= nil) then ctx.srvApply(want) else syncBind(want or mod.predOn) end
end
function ctx.syncStop() ctx.srvApply(false); syncBind(false) end
def({ "serverpos" }, "", "Show where the server has you (a ghost; hides when it is close to your position)", "server position lag ping ghost desync", function()
	mod.srvShow = true; save()
	ctx.srvApply(true)
end)
def({ "unserverpos" }, "", "Hide the server position ghost", "server position lag ping ghost desync", function()
	if S.alive then mod.srvShow = false; save() end
	ctx.srvApply(false)
end)
if mod.predOn or mod.srvShow then task.defer(function() if mod.srvShow then ctx.srvApply(true) else syncBind(true) end end) end

-- ATTACH WELD (experimental, ;attachweld): the attach loop below only moves YOUR root onto the target every frame, so the target's position reaches you (and everybody else) a little late.
--   rep  = replicate your root RELATIVE to the target's root (hidden properties PhysicsRepRootPart / PhysicsRepRootRef, needs sethiddenproperty). This is the one that is meant to remove the lag
--   weld = a local WeldConstraint between your root and the target's root, so on your own screen the two are one rigid body
--   both = both of them. Everything is pcall'd and undone by detach(), so a missing executor function just does nothing. Prediction (predOn) is skipped while a weld mode is on
local W = { weld = nil, rep = nil }
local function weldClear()
	if W.weld then pcall(function() W.weld:Destroy() end) end
	W.weld = nil
	local r = W.rep
	W.rep = nil
	if r and r.Parent and sethiddenproperty then
		pcall(sethiddenproperty, r, "PhysicsRepRootPart", nil)
		local IH = env.InstanceHandle
		if IH and IH.new then pcall(function() sethiddenproperty(r, "PhysicsRepRootRef", IH.new(r)) end) end
	end
end
local function weldPre() -- before the loop moves your root: a live weld would drag the target's assembly with it, so open it for that moment
	if W.weld then W.weld.Enabled = false end
end
local function weldPost(r, tr, mode) -- after the loop moved your root onto the target
	local rep, wl = mode == "rep" or mode == "both", mode == "weld" or mode == "both"
	if rep and not sethiddenproperty then rep, wl = nil, true end -- no sethiddenproperty: the replicated offset cannot work, so the real weld is made instead (welding is always applied)
	if wl then
		if not (W.weld and W.weld.Parent) then
			local w = Instance.new("WeldConstraint")
			w.Name = "_KLAttachWeld"
			w.Part0, w.Part1 = r, tr
			w.Parent = r
			W.weld = w
			for _, p in ipairs(r.Parent:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end
		W.weld.Part1 = tr -- the target respawned: new root part
		W.weld.Enabled = true -- re-captures the offset the loop just set (the offsets change live: sweep, Module Cfg)
	elseif W.weld then
		pcall(function() W.weld:Destroy() end)
		W.weld = nil
	end
	if rep and sethiddenproperty then
		pcall(sethiddenproperty, r, "PhysicsRepRootPart", tr)
		local IH = env.InstanceHandle
		if IH and IH.new then pcall(function() sethiddenproperty(r, "PhysicsRepRootRef", IH.new(tr)) end) end
		W.rep = r
	elseif W.rep then
		local keep = W.weld
		W.weld = nil
		weldClear()
		W.weld = keep
	end
end
-- ;lefta / ;righta: a clone beside the target. Our own Animate script is paused and the target's playing tracks are copied onto our humanoid by
-- AnimationId (a new track only when the target starts one), so idle / walk / jump / emotes match. animStop() puts everything back.
local ANIM = { tracks = {}, paused = false }
local function animStop()
	for _, e in ipairs(ANIM.tracks) do pcall(function() e.t:Stop(0.15) end) end
	ANIM.tracks = {}
	if ANIM.paused then
		local c = ctx.char()
		local sc = c and c:FindFirstChild("Animate")
		if sc then pcall(function() sc.Disabled = false end) end
		ANIM.paused = false
	end
end
local function animMirror(tc)
	local c = ctx.char()
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local an = h and h:FindFirstChildOfClass("Animator")
	local th = tc and tc:FindFirstChildOfClass("Humanoid")
	local tan = th and th:FindFirstChildOfClass("Animator")
	if not (c and an and tan) then return end
	if not ANIM.paused then -- the first time: stop the game's own walk / idle and keep the Animate script from starting them again
		local sc = c:FindFirstChild("Animate")
		if sc then pcall(function() sc.Disabled = true end) end
		for _, t in ipairs(an:GetPlayingAnimationTracks()) do pcall(function() t:Stop(0.2) end) end
		ANIM.paused = true
	end
	local want, have = {}, {}
	for _, t in ipairs(tan:GetPlayingAnimationTracks()) do
		local a = t.Animation
		if a and a.AnimationId ~= "" then want[a.AnimationId] = t end
	end
	for i = #ANIM.tracks, 1, -1 do
		local e = ANIM.tracks[i]
		if not want[e.id] then
			pcall(function() e.t:Stop(0.15) end)
			table.remove(ANIM.tracks, i)
		end
	end
	for _, e in ipairs(ANIM.tracks) do have[e.id] = true end
	for id, t in pairs(want) do
		if not have[id] then
			local ok, nt = pcall(function()
				local a = Instance.new("Animation")
				a.AnimationId = id
				return an:LoadAnimation(a)
			end)
			if ok and nt then
				pcall(function() nt:Play(t.Speed, t.WeightCurrent) end)
				ANIM.tracks[#ANIM.tracks + 1] = { id = id, t = nt }
			end
		end
	end
end
local function detach()
	ctx.disconnect("attach"); ctx.disconnect("attachJump")
	weldClear()
	animStop()
	-- the feed entry goes with the attach, however you left it: ;unattach, a jump, or standing up out of the seat
	for on, off in pairs(TOGGLES) do
		if off == "unattach" then
			active(on, nil)
			if state.who then state.who[on] = nil end
			if state.val then state.val[on] = nil end
		end
	end
	state.attach = nil
	local h = ctx.hum()
	if h then
		h.Sit = false
		if state.attachPS then -- heada / backa: undo PlatformStand and stand back up
			h.PlatformStand = false
			h.AutoRotate = true
			h:ChangeState(Enum.HumanoidStateType.GettingUp)
			local r = ctx.root()
			if r then r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero end
		end
	end
	state.attachPS = nil
end
local function attach(kind, q, off)
	local p = ctx.findPlayer(q)
	if not p or p == lp then return end
	detach()
	state.attach = kind
	local ps = kind == "heada" or kind == "backa" or kind == "lefta" or kind == "righta" or kind == "drag" or kind == "stand" -- these use PlatformStand instead of sitting
	state.attachPS = ps or nil
	local h = ctx.hum()
	if h then
		if ps then h.PlatformStand = true else h.Sit = true end
	end
	local t0, sat = os.clock(), false -- sat: you really were seated, so a jump off is not mistaken for the seat not being ready yet
	local lastP, lastT, tvel = nil, 0, Vector3.zero
	local animT = 0
	local prevV, prevT, acc = nil, 0, Vector3.zero
	-- Module Cfg "Attach: follow the target's root part": the torso and head are moved by the target's animations (lean, bob, the change from idle to run), the root part is not, and speed changes are exactly when those animations change. So the torso / head position is taken as a fixed offset from the root part, measured once
	local curHrp
	local rest = {}
	local function cfOf(part)
		if not mod.attachRoot or not (curHrp and curHrp.Parent) or part == curHrp then return part.CFrame end
		local rs = rest[part]
		if not rs then
			rs = curHrp.CFrame:ToObjectSpace(part.CFrame)
			-- the torso and head lean a few degrees forward in the idle / run pose, and this offset is measured once, so a frozen copy of that tilt kept you leaning for the whole attach: keep where the part was, take only its turn
			local lv = rs.LookVector
			rs = CFrame.new(rs.Position) * CFrame.Angles(0, math.atan2(-lv.X, -lv.Z), 0)
			rest[part] = rs
		end
		return curHrp.CFrame * rs
	end
	ctx.connect("attach", ps and RS.PreSimulation or RS.Heartbeat, function()
		if not p.Parent then return ctx.Run("unattach") end -- the target left: let go (it kept anti sit / anti knockback off and you in PlatformStand)
		if not ps then -- you jumped / stood up out of the seat: the attach is over, not just hidden
			local sh = ctx.hum()
			if sh and sh.Sit then sat = true
			elseif sat and os.clock() - t0 > 0.2 then return detach() end
		end
		local r, tc = ctx.root(), p.Character
		local tt = tc and (tc:FindFirstChild("UpperTorso") or tc:FindFirstChild("Torso") or tc:FindFirstChild("HumanoidRootPart"))
		if not (r and tt) then return end
		curHrp = tc:FindFirstChild("HumanoidRootPart")
		local cf
		if kind == "backpack" then
			cf = cfOf(tt) * CFrame.new(0, mod.bpHeight, tonumber(off) or mod.bpDist) * CFrame.Angles(0, math.pi, 0)
		elseif kind == "baby" then
			cf = cfOf(tt) * CFrame.new(0, mod.babyHeight, -(tonumber(off) or mod.babyDist)) * CFrame.Angles(0, math.rad(180 + mod.babyRot), 0) * CFrame.Angles(math.rad(tonumber(mod.babyLean) or 0), 0, 0)
		elseif kind == "drag" or kind == "stand" then -- ;drag holds their right hand, ;stand stands beside them
			local hh = ctx.hum()
			if hh then hh.PlatformStand = true; hh.AutoRotate = false end
			for _, part in ipairs(r.Parent:GetDescendants()) do
				if part:IsA("BasePart") then part.CanCollide = false end
			end
			if kind == "drag" then
				cf = (tc:FindFirstChild("RightHand") or tc:FindFirstChild("Right Arm") or tt).CFrame * CFrame.new(0, -2.5, 1) * CFrame.Angles(-2, -3, 0)
			else
				cf = (curHrp or tt).CFrame * CFrame.new(-3, 1, 0)
			end
			local nw = os.clock()
			if nw - animT > 0.1 then animT = nw; animMirror(tc) end
			r.AssemblyAngularVelocity = Vector3.zero
		elseif ps then -- heada / backa / lefta / righta: offsets + sweep come from Module Cfg (headXxx / backXxx), read every frame so edits apply live
			local pre = kind == "heada" and "head" or "back"
			local side = kind == "lefta" or kind == "righta"
			local d = tonumber(off) or (side and (tonumber(mod[kind == "lefta" and "leftDist" or "rightDist"]) or 3) or mod[pre .. "Dist"])
			if mod[pre .. "Sweep"] and not side then d = math.max(0, d + math.sin(os.clock() * mod[pre .. "SweepSpeed"]) * mod[pre .. "SweepAmp"]) end
			local hh = ctx.hum()
			if hh then
				hh.PlatformStand = true
				if side then hh.AutoRotate = false end -- the humanoid turns the root back to its own facing each step, so without this only the position follows
			end
			for _, part in ipairs(r.Parent:GetDescendants()) do
				if part:IsA("BasePart") then part.CanCollide = false end
			end
			if kind == "heada" then -- in front of the face, turned to look at it
				cf = (tc:FindFirstChild("Head") or tt).CFrame * CFrame.new(mod.headSide, mod.headHeight, -d) * CFrame.Angles(0, math.pi, 0)
			elseif kind == "backa" then -- behind the back, looking the same way as the target
				cf = cfOf(tt) * CFrame.new(mod.backSide, mod.backHeight, d)
			else -- lefta / righta: beside the target, facing the same way; the distance is the argument (default 3 studs, Module Cfg "Left / Right attach: distance")
				cf = cfOf(tt) * CFrame.new(kind == "lefta" and -d or d, 0, 0)
			end
			if side then -- ten times a second is enough: a new track only appears when the target changes animation
				local nw = os.clock()
				if nw - animT > 0.1 then animT = nw; animMirror(tc) end
			end
			r.AssemblyAngularVelocity = Vector3.zero
		else
			local head = tc:FindFirstChild("Head") or tt
			cf = cfOf(head) * CFrame.new(0, head.Size.Y / 2 + (tonumber(off) or 1.6), 0)
		end
		local wm = mod.attachWeld -- "rep" / "weld" / "both" (;attachweld); on by default
		if wm == "off" then wm = nil end
		if wm then weldPre() elseif W.weld or W.rep then weldClear() end
		r.CFrame = cf
		-- your velocity is sent with your position and other clients extrapolate from it between network updates, so zero made you trail a moving target on their screens. Match the target's instead (capped; Module Cfg "Attach: match the target's speed" switches it off)
		local tv, tw = Vector3.zero, nil
		if mod.attachVel ~= false then
			tw = tt.AssemblyAngularVelocity
			if tw.Magnitude > 30 then tw = tw.Unit * 30 end
			tv = tt.AssemblyLinearVelocity + tw:Cross(cf.Position - tt.Position) -- turning swings you round the target: its speed plus the swing speed at your offset (0 when it goes straight)
			if tv.Magnitude > 100 then tv = tv.Unit * 100 end
		end
		-- experimental, off by default (Module Cfg "Attach: acceleration lead"): when the target speeds up or slows down, send a velocity that is already a little ahead, so others do not guess from the old speed
		local lead = tonumber(mod.attachLead) or 0
		if lead > 0 and tw then
			local t2 = os.clock()
			if prevV and t2 > prevT then
				acc = acc:Lerp((tv - prevV) / (t2 - prevT), 0.3)
				if acc.Magnitude > 200 then acc = acc.Unit * 200 end
			end
			prevV, prevT = tv, t2
			tv = tv + acc * math.min(lead, 0.5)
			if tv.Magnitude > 100 then tv = tv.Unit * 100 end
		end
		r.AssemblyLinearVelocity = tv
		if tw then r.AssemblyAngularVelocity = tw end -- other clients extrapolate your turn from this too
		ctx.markMove()
		if wm then weldPost(r, tc:FindFirstChild("HumanoidRootPart") or tt, wm) end
		if mod.predOn and not wm then -- the target's velocity (from its positions) times your ping: where it will be when the server sees you
			local now, pp = os.clock(), tt.Position
			if lastP and now > lastT then tvel = tvel:Lerp((pp - lastP) / (now - lastT), 0.35) end
			lastP, lastT = pp, now
			local off = tvel * (SYNC.ping * (tonumber(mod.predMult) or 1))
			if off.Magnitude > 30 then off = off.Unit * 30 end
			SYNC.shift(r, cf, off)
		end
	end)
	ctx.connect("attachJump", UIS.JumpRequest, detach)
end
def({ "backpack", "bp" }, "<player> [offset]", "Ride on a player's back (jump to detach)", "carry piggyback attach", function(q, o) attach("backpack", q, o) end)
def({ "baby" }, "<player> [offset]", "Sit in front of a player like a baby (jump to detach)", "carry attach", function(q, o) attach("baby", q, o) end)
def({ "headsit" }, "<player>", "Sit on a player's head (jump to detach)", "attach head", function(q) attach("headsit", q) end)
def({ "facefuck", "facef", "heada", "headattach" }, "<player> [distance]", "Attach in front of a player's face, facing them (jump to detach)", "attach head face", function(q, o) attach("heada", q, o) end)
def({ "bang", "fuck", "backa", "backattach" }, "<player> [distance]", "Attach behind a player's back (jump to detach)", "attach back carry", function(q, o) attach("backa", q, o) end)
-- ;lefta / ;righta: a clone beside the target that plays the target's animation. ;lefta 8 (no name) = the closest other player
local function cloneAttach(kind, q, o)
	if q and tonumber(q) then o, q = q, nil end -- a number as the first argument is the distance, so the nearest player is the target
	if not q then
		local r, best, bd = ctx.root(), nil, nil
		for _, pl in ipairs(ctx.findPlayers("others")) do
			local cr = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if r and cr then
				local d = (cr.Position - r.Position).Magnitude
				if not bd or d < bd then best, bd = pl, d end
			end
		end
		if not best then return ctx.notify("No other player to attach to") end
		q = best.Name
	end
	attach(kind, q, o)
end
	def({ "lefta", "leftattach" }, "<player> [distance]", "Attach at a player's left side (default 3 studs) as a clone that copies their animation (jump to detach)", "attach clone animation copy left", function(q, o) cloneAttach("lefta", q, o) end)
	def({ "righta", "rightattach" }, "<player> [distance]", "Attach at a player's right side (default 3 studs) as a clone that copies their animation (jump to detach)", "attach clone animation copy right", function(q, o) cloneAttach("righta", q, o) end)
def({ "drag" }, "<player>", "Hold a player's right hand and be dragged along (jump to detach)", "attach drag hand carry", function(q) attach("drag", q) end)
def({ "stand" }, "<player>", "Stand beside a player and move with them (jump to detach)", "attach stand beside follow", function(q) attach("stand", q) end)
def({ "attachweld", "aweld" }, "[rep|weld|both|off]", "Welds the attach commands (backpack, baby, headsit, heada, backa) to the target for less lag. On by default (rep). rep = replicate your root relative to theirs (needs sethiddenproperty), weld = local weld, both, off. No argument toggles on / off", "attach backpack baby headsit heada backa lag latency weld replication", function(a)
	a = (a or ""):lower()
	if a == "" then a = (mod.attachWeld ~= "off") and "off" or "both" end -- no argument toggles
	if a == "on" then a = "rep" end
	if a == "off" or a == "false" or a == "0" then
		a = "off"
	elseif a ~= "rep" and a ~= "weld" and a ~= "both" then
		return ctx.notify("attachweld: rep, weld, both or off")
	end
	mod.attachWeld = a
	save()
	if (a == "rep" or a == "both") and not sethiddenproperty then
		ctx.notify("Attach weld: " .. a .. " (this executor has no sethiddenproperty, so only the weld part can work)", 5)
	else
		ctx.notify(a ~= "off" and ("Attach weld: " .. a .. " (applies to the next attach, or right away if you are attached)") or "Attach weld off")
	end
end)
def({ "unattach" }, "", "Detach from a player", "backpack baby headsit heada backa lefta righta", detach)

-- ===== VOID: ;void / ;fakeout / ;autovoid =====
-- Switches the destroy height off (NaN, so nothing counts as under it), drops you 25 studs under the real destroy height, waits (default 1 s), puts you back and turns the destroy height on again.
-- ;antivoid is paused while it runs (state.voiding). Ends early if you die or respawn, and ;stopall / exit restores the destroy height.
-- shortcut: it goes to X 0 / Z 0 like Infinite Yield's fakeout, not straight under you. when to upgrade: if the map streams around you.
do
	local busy, back, rootR, tok
	local function finish(ok)
		if not busy then return end
		busy = nil; state.voiding = nil
		if S.orgDestroyH and not S.noVoid then workspace.FallenPartsDestroyHeight = S.orgDestroyH end -- ;destroyvoid keeps it off
		local r = ctx.root()
		if ok and r and r == rootR and back then -- a respawned character stays where the game puts it
			ctx.markMove()
			r.CFrame = back
			r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
	end
	local function void(secs)
		local r, h = ctx.root(), ctx.hum()
		if not (r and h) or h.Health <= 0 then return end
		if state.blink then return ctx.notify("Void: not while blink / ghost is on") end
		if busy then return end
		local T = math.clamp(tonumber(secs) or 1, 0.1, 5)
		local cur = workspace.FallenPartsDestroyHeight
		if cur == cur then S.orgDestroyH = cur end -- keep the real height (a NaN left by an earlier run is not it)
		local base = S.orgDestroyH
		if not base or base < -1e5 then base = -500 end
		back, rootR = r.CFrame, r
		local my = {}
		busy = my
		state.voiding = true -- ;antivoid must not pull you out of it
		workspace.FallenPartsDestroyHeight = 0 / 0
		ctx.markMove()
		r.CFrame = CFrame.new(0, base - 25, 0)
		task.delay(T, function()
			if busy ~= my then return end
			local rr, hh = ctx.root(), ctx.hum()
			finish(S.alive and rr == r and hh and hh.Health > 0) -- died / respawned: only restore the height
		end)
	end
	function ctx.voidStop() tok = nil; finish(true) end
	def({ "void", "fakeout" }, "[seconds]", "Fake out the server: switch the destroy height off, drop 25 studs under it for a second (default 1 s), then come back and switch it on again", "server position exploiter desync fake fakeout", void)
	def({ "autovoid" }, "[seconds between]", "Void again every second (or the interval you give) until ;unautovoid", "server position exploiter attached shake lose follow desync loop", function(iv, dp)
		local every, my = math.max(tonumber(iv) or 1, 0.6), {}
		tok = my
		task.spawn(function()
			while tok == my and S.alive do void(nil, dp); task.wait(every) end
		end)
	end)
	def({ "unautovoid" }, "", "Stop the automatic void", "server position exploiter attached shake desync", function() tok = nil end)
end
def({ "config", "cfg", "conf" }, "", "Open Module Cfg in the panel", "module settings options values defaults", function() ctx.openTab("Module Cfg") end)

-- stand up for real: Sit = false alone leaves the chair's weld on you, so you hang upright in the air ("float").
-- Remove any weld between you and something that is not you (in the seat, or in your root part for custom clickable chairs), then jump once.
function ctx.eject()
	local h, c, r = ctx.hum(), ctx.char(), ctx.root()
	if not (h and c) then return end
	state.ejectAt = os.clock()
	local function strip(holder)
		if not holder then return end
		for _, w in ipairs(holder:GetChildren()) do
			if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
				local a, b = w.Part0, w.Part1
				if a and b and a:IsDescendantOf(c) ~= b:IsDescendantOf(c) then w:Destroy() end
			end
		end
	end
	strip(h.SeatPart); strip(r)
	h.Sit = false
	h:ChangeState(Enum.HumanoidStateType.Jumping)
end
def({ "sit" }, "", "Sit down", "seat", function()
	if state.active.antisit then return ctx.notify("Anti sit is on. Run unantisit first") end
	state.allowSit = os.clock()
	if ctx.hum() then ctx.hum().Sit = true end
end)
def({ "unsit" }, "", "Stand up", "seat", function()
	state.allowSit = os.clock()
	ctx.eject()
end)
def({ "lockguard", "cfguard" }, "[on|off]", "Put anchored parts (chairs, seats, locked props) back where the server has them when a teleport drags them on your screen. Vehicles and loose parts are never touched", "chair seat locked anchored cframe revert desync", function(a)
	local w = (a or ""):lower()
	local on = (w == "" and cfg.mod.lockGuard == false) or w == "on" or w == "true" or w == "1"
	cfg.mod.lockGuard = on; save()
	ctx.notify("Lock guard: " .. (on and "on (anchored parts snap back)" or "off"))
end)

-- ragdoll: the whole body goes stiff (PlatformStand + Physics state, every joint stays intact), so you drop like a plank and everyone sees it, not just you
def({ "ragdoll", "rag" }, "", "Go stiff and fall over until you press space or move (everyone sees it)", "fall limp stiff plank physics", function()
	local h, r = ctx.hum(), ctx.root()
	if not (h and r) then return end
	if state.ragdollStop then state.ragdollStop() end
	h.PlatformStand = true
	h:ChangeState(Enum.HumanoidStateType.Physics)
	local an = h:FindFirstChildOfClass("Animator")
	local frozen = {}
	local function freeze() -- hold the current pose so the limbs stay stiff
		if not an then return end
		for _, t in ipairs(an:GetPlayingAnimationTracks()) do
			if frozen[t] == nil then frozen[t] = t.Speed; pcall(function() t:AdjustSpeed(0) end) end
		end
	end
	freeze()
	r.AssemblyAngularVelocity = r.CFrame.RightVector * 2 -- tips you over even when you stand perfectly straight
	if mod.ragdollBlock then
		pcall(function() ctx.StarterGui:SetCore("ResetButtonCallback", false) end)
		state.resetBlocked = true
	end
	local function stop()
		ctx.disconnect("ragdoll"); ctx.disconnect("ragdollJump")
		for t, sp in pairs(frozen) do pcall(function() t:AdjustSpeed(sp) end) end
		local hh = ctx.hum()
		if hh then hh.PlatformStand = false; hh:ChangeState(Enum.HumanoidStateType.GettingUp) end
		if state.resetBlocked then
			pcall(function() ctx.StarterGui:SetCore("ResetButtonCallback", true) end)
			state.resetBlocked = nil
		end
		state.ragdollStop = nil
		active("ragdoll", nil)
	end
	state.ragdollStop = stop
	ctx.connect("ragdollJump", UIS.JumpRequest, stop)
	ctx.connect("ragdoll", RS.Heartbeat, function()
		local hh = ctx.hum()
		if not hh then return end
		if hh.MoveDirection.Magnitude > 0 then return stop() end
		if not hh.PlatformStand then hh.PlatformStand = true end
		if hh:GetState() ~= Enum.HumanoidStateType.Physics then hh:ChangeState(Enum.HumanoidStateType.Physics) end
		freeze()
	end)
end)
def({ "unragdoll", "unrag" }, "", "Get up from ragdoll", "fall limp stiff physics", function() if state.ragdollStop then state.ragdollStop() end end)

-- ===== SPIDER / WALLWALK: every surface is a floor =====
-- Your "up" becomes the surface normal (walls, ceilings, slopes, edges), gravity pulls you into it. The camera is never touched.
-- Three rays decide the surface: a wall in front of you, the floor under you, and the edge you are walking around.
do
	local SP
	local function toward(a, b, k)
		local v = a:Lerp(b, k)
		if v.Magnitude < 0.05 then v = a:Cross(Vector3.xAxis); if v.Magnitude < 0.05 then v = a:Cross(Vector3.zAxis) end end
		return v.Unit
	end
	local function stopSpider()
		local s = SP
		if not s then return end
		SP = nil
		ctx.disconnect("spiderBeat"); ctx.disconnect("spiderJump")
		pcall(function() RS:UnbindFromRenderStep("KLSpiderCam") end)
		for _, o in ipairs(s.objs) do pcall(function() o:Destroy() end) end
		for _, t in ipairs(s.tracks) do pcall(function() t:Stop(0.1) end) end
		if s.animate and s.animate.Parent then s.animate.Disabled = false end
		local h, r = ctx.hum(), ctx.root()
		if h then h.AutoRotate = s.autoRotate; h.PlatformStand = false; h:ChangeState(Enum.HumanoidStateType.GettingUp) end
		if r then
			local f = Vector3.new(s.face.X, 0, s.face.Z)
			f = f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
			local p = r.Position + Vector3.new(0, 3, 0)
			r.CFrame = CFrame.lookAt(p, p + f)
			r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero
		end
		active("spider", nil)
		if s.ownSit then -- the silent anti sit startSpider turned on goes with it
			local na = state.noAct
			state.noAct = true
			pcall(ctx.Run, "unantisit")
			state.noAct = na
		end
	end
	local function startSpider()
		local h, c, r = ctx.hum(), ctx.char(), ctx.root()
		if not (h and c and r) then return end
		stopSpider()
		local cam = workspace.CurrentCamera
		local s = { up = Vector3.yAxis, dwell = 0, fall = Vector3.zero, face = r.CFrame.LookVector, objs = {}, tracks = {},
			air = 0, jumpT = 0, gT = 0, fT = 0, grounded = false, autoRotate = h.AutoRotate }
		SP = s
		local stand = h.RigType == Enum.HumanoidRigType.R6 and 3 or (h.HipHeight + r.Size.Y / 2) -- root centre to feet
		-- the engine's gravity is cancelled by a force, ours acts along the surface normal
		local att = Instance.new("Attachment"); att.Name = "_SpiderAtt"; att.Parent = r
		local vf = Instance.new("VectorForce")
		vf.Name, vf.Attachment0, vf.RelativeTo, vf.ApplyAtCenterOfMass = "_SpiderVF", att, Enum.ActuatorRelativeTo.World, true
		vf.Parent = r
		s.objs = { att, vf }
		local rp = RaycastParams.new()
		rp.FilterType, rp.RespectCanCollide, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, true, { c }
		-- height (studs above the feet) of the top of the step in front of you; nil = a real wall (higher than Module Cfg step size)
		-- shortcut: one ray down just past the face, so a step whose tread is under 0.35 studs deep or a wall with a ledge right behind it can be misjudged
		local function lowWall(fh, wd, up, feet, st) -- the surface in front is lower than st studs above your feet (its top is found by a ray down just past the face)
			if not (st and st > 0) then return end
			local o = fh.Position + wd * 0.35
			o = o + up * (st + 0.05 - (o - feet):Dot(up))
			local d = workspace:Raycast(o, -up * (st + 0.65), rp)
			if d and d.Normal:Dot(up) > 0.7 then
				local h = (d.Position - feet):Dot(up)
				if h > 0.15 and h <= st + 0.05 then return h end
			end
		end
		-- animations: the game's own walk / idle / fall, played by hand because the humanoid is in the Physics state
		local an, animate = h:FindFirstChildOfClass("Animator"), c:FindFirstChild("Animate")
		local function load(folder, name)
			local f = animate and animate:FindFirstChild(folder)
			local a = f and f:FindFirstChild(name)
			if a and a:IsA("Animation") and an then
				local ok, t = pcall(function() return an:LoadAnimation(a) end)
				if ok and t then s.tracks[#s.tracks + 1] = t; return t end
			end
		end
		if animate and an then
			s.animate = animate
			animate.Disabled = true
			for _, t in ipairs(an:GetPlayingAnimationTracks()) do t:Stop(0.1) end
		end
		local walkT, idleT, fallT = load("walk", "WalkAnim"), load("idle", "Animation1"), load("fall", "FallAnim")
		local function setTrack(t)
			if not t or s.cur == t then return end
			if s.cur then s.cur:Stop(0.15) end
			s.cur = t; t:Play(0.15)
		end
		local controls
		pcall(function() controls = require(lp.PlayerScripts:FindFirstChild("PlayerModule")):GetControls() end)
		local function moveInput()
			if controls then
				local ok, v = pcall(function() return controls:GetMoveVector() end)
				if ok and typeof(v) == "Vector3" then return v.X, -v.Z end
			end
			local x, z = 0, 0
			if down(Enum.KeyCode.W) then z = z + 1 end
			if down(Enum.KeyCode.S) then z = z - 1 end
			if down(Enum.KeyCode.D) then x = x + 1 end
			if down(Enum.KeyCode.A) then x = x - 1 end
			return x, z
		end
		h:ChangeState(Enum.HumanoidStateType.Physics)
		if not state.conns.antisit then -- no seat can sit you mid climb; silent (no activation notice)
			local na = state.noAct
			state.noAct = true
			pcall(ctx.Run, "nosit")
			s.ownSit = true
			state.noAct = na
		end
		ctx.connect("spiderBeat", RS.PreSimulation, function(dt)
			local hh, rr = ctx.hum(), ctx.root()
			if not (hh and rr and rr.Parent == c) then return stopSpider() end
			dt = math.min(dt, 0.1)
			if hh:GetState() ~= Enum.HumanoidStateType.Physics then hh:ChangeState(Enum.HumanoidStateType.Physics) end
			hh.AutoRotate = false
			s.fT = s.fT - dt
			if s.fT <= 0 then -- other players' characters are not surfaces: rays skip them (list refreshed every second)
				s.fT = 1
				local ex = { c }
				for _, pl in ipairs(Players:GetPlayers()) do
					if pl ~= lp and pl.Character then ex[#ex + 1] = pl.Character end
				end
				rp.FilterDescendantsInstances = ex
			end
			vf.Force = Vector3.new(0, rr.AssemblyMass * workspace.Gravity, 0)
			local pos, up = rr.Position, s.up
			-- walk direction: camera relative, flattened onto the surface you stand on
			local ix, iz = moveInput()
			local cf = cam.CFrame
			-- screen-forward along the surface: where the camera looks plus where its top points (facing a wall, W climbs it); a blend, so no jump between the two
			local lv, uv = cf.LookVector, cf.UpVector
			local flat = lv - up * lv:Dot(up)
			-- facing a wall with the camera tilted down: the tilt must not turn W into "down the wall"
			flat = flat - Vector3.yAxis * math.min(flat.Y, 0) * (1 - math.abs(up.Y)) * math.clamp(-4 * lv:Dot(up), 0, 1)
			local look = flat + (uv - up * uv:Dot(up)) * math.abs(lv:Dot(up))
			for _, ax in ipairs({ s.face, Vector3.xAxis, Vector3.zAxis }) do
				if look.Magnitude >= 0.05 then break end
				look = ax - up * ax:Dot(up)
			end
			look = look.Unit
			local right = look:Cross(up).Unit
			local wish = look * iz + right * ix
			if wish.Magnitude > 1 then wish = wish.Unit end
			local moving = wish.Magnitude > 0.1
			-- the same key held over an edge keeps going: past the top of a wall or onto a ceiling the camera's "forward" points back where you came from
			local on = moving and s.wish and s.wish - up * s.wish:Dot(up)
			s.carry = on and on.Magnitude > 0.25 and wish:Dot(on) < 0 and ix * s.ix + iz * s.iz > 0 and (s.carry or up:Dot(s.wUp) < 0.9999)
			if s.carry then wish = on.Unit * wish.Magnitude end
			s.ix, s.iz, s.wUp = ix, iz, up
			-- which surface is the floor now: wall in front > floor under you > the edge you are walking around
			local hit = workspace:Raycast(pos, -up * (stand + 1.5), rp)
			local want, ahead, wh, edge -- edge = the new surface is the side of the part you just walked off; ahead = the new surface is a wall in front of you, wh = the ray hit on it
			if s.turn then -- a wall you walked into is held until you stand on it: the floor is still under you while you turn and used to pull you back
				s.turnT = s.turnT - dt
				if not moving or s.turnT <= 0 or s.jumpT > 0 or up:Dot(s.turn) > 0.98 then s.turn = nil end
			end
			if s.jumpT > 0 then
				s.jumpT = s.jumpT - dt
				hit = nil
			else
				local wd = moving and wish.Unit
				if s.turn then want, ahead = s.turn, true
				elseif wd then
					local reach = math.max(4.5, stand + 1.2) -- further than the body is wide: the turn starts before you touch the wall
					for _, dy in ipairs({ 0, -stand * 0.5 }) do -- chest and knee height, so low walls count too
						local fh = workspace:Raycast(pos + up * dy, wd * reach, rp)
						if fh and s.dwell <= 0 and math.abs(fh.Normal:Dot(up)) < 0.9 then if not lowWall(fh, wd, up, pos - up * stand, mod.spWall) then want, ahead, wh = fh.Normal, true, fh; s.turn, s.turnT = want, 0.6; break end -- lower than Module Cfg wall height (stairs, curbs): not hooked
					end
					end
				end
				if not hit then hit = workspace:Raycast(pos - (wd or s.face) * 1.2, -up * (stand + 1.5), rp) end -- overhanging an edge by up to 1.2 studs still counts as standing on it
				if wd and not want and s.gT < 0.4 and mod.spWall > 0 then -- a step too low to hook (Module Cfg wall height): lifted onto it, your body would stop against it; a box, so a thin fence is not skipped
					local st = workspace:Blockcast(CFrame.lookAlong(pos + wd * 0.9 + up * (mod.spWall + 0.15 - stand), wd, up), Vector3.new(0.2, 0.2, 1.2), -up * (mod.spWall + 0.5), rp)
					if st and st.Normal:Dot(up) > 0.9 and (not hit or (st.Position - hit.Position):Dot(up) > 0.15) then hit = st end
				end
				if not want and hit then want = hit.Normal end
				if not want then
					local ed = wd or s.face -- also when standing still half off an edge
					local eh = workspace:Raycast(pos + ed * 2.4 - up * (stand + 0.15), -ed * 4.2, rp) -- under the feet, reaching back under you: finds the side of a thin roof / fence you just walked off
					if eh then
						want = eh.Normal
						edge, wh = s.gT < 0.4, eh -- just off the ground (0.4 s): pulled round the edge under the lip instead of falling while turning
					end
				end
			end
			s.dwell = s.dwell - dt
			s.gT = hit and 0 or s.gT + dt
			
			if want and (not s.want or want:Dot(s.want) < 0.95) then s.want, s.dwell = want, 0.12 end -- new surface: no other wall switch for 0.2 s (no flip-flop at corners and bumps)
			if want then
				s.air = 0
				s.up = toward(s.up, want, 1 - math.exp(-((ahead or edge) and 14 or 8) * dt)) -- smooth turn; a wall in front or an edge turns faster
			else
				s.air = s.air + dt
				if s.air > 0.6 then s.up = toward(s.up, Vector3.yAxis, 1 - math.exp(-3 * dt)) end
			end
			up = s.up
			local wm = wish.Magnitude
			wish = wish - up * wish:Dot(up) -- the walk direction follows the surface you are turning onto
			if wm > 0 and wish.Magnitude > 0.25 * wm then wish = wish.Unit * wm end -- ...at the same speed (the projection alone shrinks it while the surface turns)
			-- gravity along the normal: a spring holds you at standing height on a surface, in the air you fall along -up
			local vel
			if hit then
				s.fall = Vector3.zero
				vel = up * math.clamp((stand - (pos - hit.Position):Dot(up)) * 14, -30, 30)
			else
				if edge then -- no falling while turning round an edge: carried to the standing spot on the face under the lip
					s.fall = Vector3.zero -- the pull ends with the edge: kept, it threw you off a thin lip
					vel = (wh.Position + want * stand - pos) * 12
					if vel.Magnitude > 40 then vel = vel.Unit * 40 end
				else
					s.fall = s.fall - up * workspace.Gravity * dt
					vel = s.fall
				end
			end
			s.grounded = hit ~= nil
			rr.AssemblyLinearVelocity = wish * hh.WalkSpeed + vel
			s.wish = moving and wish or nil
			-- face the way you walk, feet on the surface
			local fwd = moving and wish.Unit or s.face
			fwd = fwd - up * fwd:Dot(up)
			if fwd.Magnitude < 0.05 then fwd = look end
			fwd = fwd.Unit
			s.face = fwd
			local target = CFrame.fromMatrix(Vector3.zero, fwd:Cross(up).Unit, up, -fwd)
			rr.CFrame = CFrame.new(pos) * rr.CFrame.Rotation:Lerp(target, 1 - math.exp(-12 * dt))
			rr.AssemblyAngularVelocity = Vector3.zero
			if not s.grounded and s.air > 0.25 and fallT then setTrack(fallT)
			elseif moving and s.grounded and walkT then setTrack(walkT); walkT:AdjustSpeed(hh.WalkSpeed / 14.5)
			else setTrack(idleT) end
		end)
		ctx.connect("spiderJump", UIS.JumpRequest, function()
			local hh = ctx.hum()
			if hh and (s.grounded or s.air < 0.15) then
				local jp = hh.UseJumpPower and hh.JumpPower or math.sqrt(2 * workspace.Gravity * hh.JumpHeight)
				s.fall, s.jumpT, s.grounded = s.up * jp, 0.25, false
			end
		end)
		
	end
	def({ "spider", "wallwalk" }, "", "Walk on walls, ceilings and slopes like Spider-Man (jump leaps off the surface)", "wall climb ceiling gravity surface walk", startSpider)
	def({ "unspider", "unwallwalk" }, "", "Stop walking on walls", "wall climb ceiling gravity surface walk", stopSpider)
end

def({ "spin" }, "<rotations per second>", "Spin your character (with fling prevention)", "rotate turn", function(n)
	local rps = ctx.val("spin", n)
	local h = ctx.hum()
	if h then h.AutoRotate = false end
	ctx.connect("spin", RS.Heartbeat, function(dt)
		local r = ctx.root()
		if not r then return end
		r.CFrame = r.CFrame * CFrame.Angles(0, rps * 2 * math.pi * dt, 0)
		r.AssemblyAngularVelocity = Vector3.zero
		local v = r.AssemblyLinearVelocity
		if Vector3.new(v.X, 0, v.Z).Magnitude > 120 then r.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0) end
	end)
end)
def({ "unspin" }, "", "Stop spinning", "rotate turn", function()
	ctx.disconnect("spin")
	if ctx.hum() then ctx.hum().AutoRotate = true end
end)

-- ===== FLING / PUSH / EXPLODE (from the System Broken fling script) =====
-- ;fling: the root gets a huge downward and random sideways speed for one physics step, then the old speed comes back.
-- Whoever touches you during that step is thrown with it. ;fling <player> also puts your root on that player every
-- step (System Broken's target fling) and takes you back to your spot when it stops.
-- shortcut: putting the spot back every step (the old way) stopped the throw, so a touch fling can drift you a little; use ;antivoid if you fall
local flingBack
local function flingTo(tgt)
	ctx.disconnect("fling"); ctx.disconnect("flingKeep"); ctx.disconnect("flingSpace")
	local r = ctx.root()
	flingBack = tgt and r and r.CFrame or nil
	if tgt then -- Space lets go of the player (tgt is the loop's upvalue) and the touch fling keeps running
		ctx.connect("flingSpace", UIS.InputBegan, function(i, gp)
			if gp or i.KeyCode ~= Enum.KeyCode.Space then return end
			tgt = nil; ctx.disconnect("flingSpace")
		end)
	end
	local keep
	ctx.connect("fling", RS.PreSimulation, function()
		local rr = ctx.root()
		if not rr then return end
		keep = rr.AssemblyLinearVelocity
		rr.AssemblyLinearVelocity = Vector3.new(math.random(-150, 150), -25000, math.random(-150, 150))
		if tgt then
			local t = ctx.livePos(tgt)
			if t then ctx.markMove(); rr.CFrame = CFrame.new(t) end
		end
	end)
	ctx.connect("flingKeep", RS.PostSimulation, function()
		local rr = ctx.root()
		if rr and keep then rr.AssemblyLinearVelocity = keep end
	end)
end
def({ "fling" }, "[player]", "Touch fling (anyone who touches you is thrown), or jump on a player and fling them; Space lets go of the player and keeps flinging (off with ;unfling)", "fling touch velocity throw net target", function(q)
	local t
	if q and q ~= "" then
		t = ctx.findPlayers(q)[1]
		if not t then return ctx.notify("No player " .. q) end
		if t == lp then return ctx.notify("You cannot fling yourself") end
	end
	if not ctx.root() then return ctx.notify("No character") end
	flingTo(t)
end)
def({ "touchfling", "tfling" }, "", "Touch fling: anyone who touches you is thrown (off with ;unfling)", "fling touch velocity throw net", function()
	if not ctx.root() then return ctx.notify("No character") end
	flingTo(nil)
end)
def({ "unfling" }, "", "Stop the fling and go back to your spot", "fling touch velocity throw", function()
	ctx.disconnect("fling"); ctx.disconnect("flingKeep"); ctx.disconnect("flingSpace")
	local r, b = ctx.root(), flingBack
	flingBack = nil
	if r and b then ctx.markMove(); r.CFrame = b end
end)

-- ;push: the game's own Push tool, fired at the target's character the way System Broken does it. Only games that have such a tool can push.
def({ "push" }, "<player | all>", "Push players with the game's own Push tool (a game that has one, like System Broken's)", "push shove tool game", function(q)
	local c = ctx.char()
	local tool = c and (c:FindFirstChild("Push") or (lp.Backpack and lp.Backpack:FindFirstChild("Push")))
	if not tool then return ctx.notify("No Push tool in this game") end
	local remote = tool:FindFirstChild("PushTool") or tool:FindFirstChildWhichIsA("RemoteEvent", true)
	if not remote then return ctx.notify("The Push tool has no remote to fire") end
	if tool.Parent ~= c then tool.Parent = c end
	for _, p in ipairs(ctx.findPlayers(q)) do
		if p ~= lp then
			local ch = p.Character
			if ch then pcall(function() remote:FireServer(ch) end); task.wait(0.05) end
		end
	end
end)

-- ;explode: the script's joke button, ragdoll and spin for three seconds
def({ "explode" }, "", "Ragdoll and spin for three seconds like you exploded", "spin ragdoll fall funny", function()
	local h, r = ctx.hum(), ctx.root()
	if not (h and r) then return end
	h.PlatformStand = true
	h:ChangeState(Enum.HumanoidStateType.FallingDown)
	local bav = Instance.new("BodyAngularVelocity")
	bav.Name, bav.MaxTorque, bav.AngularVelocity, bav.Parent = "Spin", Vector3.new(0, math.huge, 0), Vector3.new(0, 150, 0), r
	task.delay(3, function()
		if bav then bav:Destroy() end
		local hh = ctx.hum()
		if hh then hh.PlatformStand = false; hh:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end)
end)

-- ;ptp / ;pulsetp <player> [seconds]: sit on the target for a moment, then go back to where you were
do
	local busy -- os.clock() of the running pulse; a stale value (error mid pulse) expires by itself
	def({ "ptp", "pulsetp" }, "<player> [seconds]", "Pulse teleport: go to a player for a moment (default 1 s), then back to where you were", "teleport pulse return", function(q, t)
		if busy and os.clock() - busy < 31 then return ctx.notify("Pulse teleport is already running") end
		local p, r = ctx.findPlayer(q), ctx.root()
		if not (p and r) then return end
		if not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) then return ctx.notify(p.Name .. " has no character") end
		local secs = math.clamp(tonumber(t) or 1, 0, 30)
		local back, t0 = r.CFrame, os.clock()
		busy = t0
		repeat
			local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not (tr and r.Parent) then break end
			ctx.markMove()
			r.CFrame = tr.CFrame
			RS.Heartbeat:Wait()
		until os.clock() - t0 >= secs or not S.alive
		busy = nil
		if r.Parent then ctx.markMove(); r.CFrame = back; r.AssemblyLinearVelocity = Vector3.zero end
	end)
end

-- ;look <player | near | far | inwall>: your character faces the target (turn only), the camera is not touched; same method as ;spin
do
	local function live(p) -- the target's root part + character, nil while dead / not spawned
		local c = p.Character
		local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
		if h and r and h.Health > 0 then return r, c end
	end
	local function seen(from, r, c) -- true when no wall is between you and the target
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ctx.char(), c }
		return workspace:Raycast(from, r.Position - from, params) == nil
	end
	local function pick(mode, from) -- nearest / farthest player, or (inwall) the nearest one with a clear line to you
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local r, c = live(p)
			if p ~= lp and r then list[#list + 1] = { r = r, c = c, d = (r.Position - from).Magnitude } end
		end
		table.sort(list, function(a, b) if mode == "far" then return a.d > b.d end return a.d < b.d end)
		for _, e in ipairs(list) do
			if mode ~= "inwall" or seen(from, e.r, e.c) then return e.r end
		end
	end
	def({ "look", "lookat" }, "<player | near | far | inwall>", "Face a player without moving the camera (near / far = nearest / farthest, inwall = nearest one not behind a wall)", "aim face turn lock aimbot", function(q)
		local mode, target = tostring(q or ""):lower(), nil
		if mode ~= "near" and mode ~= "far" and mode ~= "inwall" then
			if not q then return ctx.notify("look <player | near | far | inwall>") end
			target = ctx.findPlayer(q)
			if not target then return end
		end
		local tr, nextPick
		ctx.connect("look", RS.Heartbeat, function()
			local r, h = ctx.root(), ctx.hum()
			if not (r and h) then return end
			if target then
				tr = live(target)
			elseif not (tr and tr.Parent) or os.clock() >= (nextPick or 0) then
				nextPick = os.clock() + 0.1
				tr = pick(mode, r.Position)
			end
			h.AutoRotate = tr == nil -- no target (inwall with nobody in view): walk and turn normally
			if not tr then return end
			local d = tr.Position - r.Position
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude < 0.05 then return end
			r.CFrame = CFrame.lookAt(r.Position, r.Position + d)
			r.AssemblyAngularVelocity = Vector3.zero
		end)
	end)
	def({ "unlook", "unlookat" }, "", "Stop looking at a player", "aim face turn lock aimbot", function()
		ctx.disconnect("look")
		local h = ctx.hum()
		if h then h.AutoRotate = true end
	end)
end

-- ;keepemotes / ;kemote: emotes and other animations are not cut off by moving, jumping, falling, sitting...
-- How: the newest non-default animation gets priority Action4 (beats the walk / jump / fall animations) and is played again the moment it stops early.
-- Also: Humanoid:PlayEmote only works while standing on the ground, so when the game's Animate script refuses, the emote is played here instead.
do
	local LOCO = { idle = 1, walk = 1, run = 1, jump = 1, fall = 1, climb = 1, sit = 1, swim = 1, swimidle = 1, toolnone = 1, toolslash = 1, toollunge = 1, mood = 1 }
	local cur, last, hooked, animator, gen, chk = nil, 0, nil, nil, 0, 0 -- kept track, its last seen TimePosition, { bf, orig } of the PlayEmote hook, the Animator we listen to, attach generation (a newer attach cancels an older one), last watcher check
	local mine = setmetatable({}, { __mode = "k" }) -- our hook functions -> the function each one wraps (a hook is never wrapped twice)
	local function emoteLike(t) -- the Animate script's own idle / walk / jump... are not emotes
		local a, an = t.Animation, lp.Character and lp.Character:FindFirstChild("Animate")
		return not (a and an and a:IsDescendantOf(an) and a.Parent and LOCO[a.Parent.Name:lower()])
	end
	local busyAt = 0 -- last time something was walking / jumping / falling / sitting you (the only things a kept animation has to survive)
	local function take(t, quiet)
		if cur ~= t then
			local old = cur
			cur, last = t, 0 -- the same track coming back (our own replay fires AnimationPlayed too) keeps its position
			-- SWITCHING: the animation you were keeping has to stop, or it plays on under the new one for ever (an emote started mid air by playHere is not known to the Animate script, which therefore never stops it). That was the "stuck, cannot switch" bug
			if old and not quiet and old.IsPlaying then pcall(function() old:Stop(0.1) end) end
		end
		pcall(function() t.Priority = Enum.AnimationPriority.Action4 end)
	end
	function ctx.dropEmote() -- ;unemote: stop the kept one and do not play it again
		local t = cur
		cur = nil
		if t then pcall(function() t:Stop(0.15) end) end
	end
	local function unhook()
		local k = hooked
		hooked = nil
		if k and k.bf.Parent then pcall(function() k.bf.OnInvoke = k.orig end) end
	end
	local function playHere(animate, e) -- what Animate does for an emote, minus its "only while standing" check
		local a
		if typeof(e) == "Instance" and e:IsA("Animation") then a = e
		elseif type(e) == "string" then local f = animate:FindFirstChild(e); a = f and f:FindFirstChildOfClass("Animation") end
		local h = ctx.hum()
		local an = h and h:FindFirstChildOfClass("Animator")
		if not (a and an) then return false end
		local ok, t = pcall(function() return an:LoadAnimation(a) end)
		if not (ok and t) then return false end
		take(t); t:Play(0.1)
		return true, t
	end
	local function attach() -- runs for the current character, again after every respawn / when the game swaps the Animator
		gen = gen + 1
		local my = gen
		unhook()
		cur = nil
		local c = lp.Character
		local h = c and c:WaitForChild("Humanoid", 5)
		local an = h and h:WaitForChild("Animator", 5)
		if not an or lp.Character ~= c or my ~= gen then return end
		animator = an
		ctx.connect("kemotePlay", an.AnimationPlayed, function(t) if emoteLike(t) then take(t) end end)
		for _, t in ipairs(an:GetPlayingAnimationTracks()) do if emoteLike(t) then take(t, true) end end
		-- after a respawn the Animate script has only just been cloned in: its PlayEmote function and the callback on it appear a moment later, so wait for them instead of giving up
		local animate = c:WaitForChild("Animate", 10)
		local bf = animate and animate:WaitForChild("PlayEmote", 10)
		if not bf or my ~= gen then return end
		local orig
		for _ = 1, 40 do
			local got, f = pcall(getcallbackmember, bf, "OnInvoke")
			if not got then return end -- no getcallbackmember: emotes still survive moving, they just need you to stand still to start
			if f then orig = f; break end
			task.wait(0.15)
			if my ~= gen or not bf.Parent then return end
		end
		if not orig or my ~= gen then return end
		while mine[orig] do orig = mine[orig] end
		local function hk(e)
			local ok, a, b = pcall(orig, e)
			if ok and a then return a, b end
			return playHere(animate, e)
		end
		mine[hk] = orig
		hooked = { bf = bf, orig = orig }
		bf.OnInvoke = hk
	end
	def({ "keepemotes", "kemote" }, "", "Keep emotes / animations playing while you move, jump, fall or sit; default emotes also start mid air (;unkemote to stop)", "emote animation dance keep uninterrupted air anywher", function()
		ctx.connect("kemoteChar", lp.CharacterAdded, function() task.spawn(attach) end)
		ctx.connect("kemote", RS.Heartbeat, function()
			local h = ctx.hum()
			local now = os.clock()
			if now - chk >= 1 then -- the game swapped the Humanoid / Animator (morph, avatar change): our listener died with it
				chk = now
				local a2 = h and h:FindFirstChildOfClass("Animator")
				if a2 and a2 ~= animator then animator = a2; task.spawn(attach) end
			end
			local t = cur
			if not t then return end
			if not h or h.Health <= 0 then cur = nil; return end
			if h.MoveDirection.Magnitude > 0.05 or h.FloorMaterial == Enum.Material.Air or h.Sit then busyAt = now end
			if t.IsPlaying then last = t.TimePosition; return end
			local len = t.Length -- 0 until the animation has loaded: that is not "ended"
			if len > 0 and not t.Looped and last >= len - 0.25 then cur = nil; return end -- a one-shot that ran to its end
			-- it stopped while you stood still on the ground: nothing walked / jumped / sat you out of it, so you or the game ended it on purpose. Let it go (replaying it is what trapped you in it)
			if now - busyAt > 0.4 then cur = nil; return end
			local pos = last -- read before Play: Play can fire AnimationPlayed
			pcall(function() t:Play(0.1); if pos > 0 then t.TimePosition = pos end end)
		end)
		task.spawn(attach)
	end)
	def({ "unkeepemotes", "unkemote" }, "", "Stop keeping animations (the one playing now is stopped)", "emote animation dance keep uninterrupted", function()
		for _, k in ipairs({ "kemote", "kemoteChar", "kemotePlay" }) do ctx.disconnect(k) end
		gen, animator = gen + 1, nil -- cancels an attach that is still waiting
		unhook()
		local t = cur
		cur = nil
		if t then pcall(function() t:Stop(0.1) end) end
	end)
end

-- plain movement commands, now with the module defaults / multipliers and anti-teleport awareness
def({ "speed", "walkspeed", "ws" }, "[n]", "Set walk speed (default and multiplier in Module Cfg)", "run fast", function(n)
	if ctx.hum() then ctx.hum().WalkSpeed = ctx.val("speed", n) end
end)
def({ "jumppower", "jp" }, "[n]", "Set jump power (default and multiplier in Module Cfg)", "jump height", function(n)
	local h = ctx.hum()
	if not h then return end
	h.UseJumpPower = true
	h.JumpPower = ctx.val("jp", n)
end)
def({ "goto", "tp" }, "<player>", "Teleport to a player", "teleport move", function(q)
	local p = ctx.findPlayer(q)
	local me = ctx.root()
	if not (p and me) then return end
	-- Dex's Teleport To: set the CFrame straight to the target, no streaming wait, no parking.
	-- The spot is read live from workspace (ctx.livePos), so their body does not have to be rendered.
	ctx.markMove()
	local pos = ctx.livePos(p)
	if not pos then return ctx.notify(p.Name .. " is not loaded and was never seen") end
	local spot = CFrame.new(pos + Vector3.new(0, 3, 0)) * (me.CFrame - me.CFrame.Position)
	me.CFrame = spot
	ctx.unpark(false)
	task.delay(0.3, function() -- the game's own teleport check can put you back a beat later: set it once more
		local rr = ctx.root()
		if rr and (rr.Position - spot.Position).Magnitude > 25 then ctx.markMove(); rr.CFrame = spot end
	end)
end)
def({ "tpto" }, "<x> <y> <z>", "Teleport to coordinates", "teleport position", function(x, y, z)
	if ctx.root() then ctx.markMove(); ctx.root().CFrame = CFrame.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0) end
end)
-- ;antiexploit: shakes off somebody who is attached to you (backpack, headsit... or any script that keeps copying your position).
-- You fly away on a straight line, fast but smooth enough that their loop keeps following (a jump would just make them lose you at once), then snap back to where you were in one frame: they are left far away with a delay.
-- Defaults: 100000 studs forward, 10000 up, 2 s out + 0.5 s hold = about 2.5 s in all. Every frame is marked as your own move (anti teleport), velocity stays zero so nothing builds up and you cannot take fall damage.
def({ "antiexploit", "ae" }, "[distance] [height] [seconds]", "Shake off an exploiter who is attached to you: fly 100000 studs away and 10000 up (fast, but smooth enough that they follow), then snap back to where you were. About 2.5 seconds in all", "attach attached exploiter shake lose follow backpack headsit fling", function(dist, height, secs)
	local reset = state.aeReset; state.aeReset = nil -- set by ;aer, read first so an early return never leaves it on
	local r, h = ctx.root(), ctx.hum()
	if not (r and h) or h.Health <= 0 then return end
	if state.antiExploit then return ctx.notify("Anti exploit is already running") end
	local D = math.clamp(tonumber(dist) or 100000, 1000, 1000000)
	local Y = math.clamp(tonumber(height) or 10000, 0, 200000)
	local T = math.clamp(tonumber(secs) or 2, 0.6, 6) -- the flight out
	local HOLD = 0.5 -- time spent out there before snapping back
	local origin = r.CFrame
	local look = Vector3.new(origin.LookVector.X, 0, origin.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(1, 0, 0)
	local rot = origin - origin.Position
	local away = look * D + Vector3.new(0, Y, 0)
	local t0 = os.clock()
	state.antiExploit = true
	ctx.notify("Anti exploit: moving away...", 1.5)
	local function finish(back)
		ctx.disconnect("antiexploit")
		state.antiExploit = nil
		if back == "reset" then -- ;aer: die out there, then put the next body back where you were
			local h = ctx.hum()
			local conn
			conn = lp.CharacterAdded:Connect(function(c)
				conn:Disconnect()
				local r = c:WaitForChild("HumanoidRootPart", 10)
				for _ = 1, 10 do -- a few frames, the game's spawn logic may move you after it
					if not (r and r.Parent) then break end
					ctx.markMove(); r.CFrame = origin
					RS.Heartbeat:Wait()
				end
			end)
			task.delay(15, function() conn:Disconnect() end) -- no respawn came
			ctx.unpark(false)
			if h then h.Health = 0 end
			return
		end
		local rr = ctx.root()
		if rr then
			if back then ctx.markMove(); rr.CFrame = origin end
			rr.AssemblyLinearVelocity, rr.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
		ctx.unpark(false)
	end
	ctx.connect("antiexploit", RS.PreSimulation, function()
		local rr, hh = ctx.root(), ctx.hum()
		if not (rr and hh) or hh.Health <= 0 or not S.alive then return finish(false) end -- died / respawned: stay where the game puts you
		local t = os.clock() - t0
		if t >= T + HOLD then return finish(reset and "reset" or true) end
		ctx.markMove()
		rr.CFrame = CFrame.new(origin.Position + away * math.min(t / T, 1)) * rot
		rr.AssemblyLinearVelocity, rr.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
end)
def({ "aer", "antiexploitreset" }, "[distance] [height] [seconds]", "Anti exploit, but you reset at the far end and are teleported back to where you were once you respawn", "attach attached exploiter shake lose follow backpack headsit fling reset respawn", function(...)
	state.aeReset = true
	ctx.Commands.antiexploit(...)
end)
function ctx.mouseHit(dist) -- the solid thing under the mouse (own character excluded), for mousetp and the dex style tools
	local c, cam = ctx.char(), workspace.CurrentCamera
	if not (c and cam) then return nil end
	local m = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { c }
	return workspace:Raycast(ray.Origin, ray.Direction * (dist or 2000), params)
end
def({ "mousetp", "mtp" }, "", "Teleport to where your mouse points (bind it to a key)", "teleport cursor click", function()
	local r, c, cam = ctx.root(), ctx.char(), workspace.CurrentCamera
	if not (r and c and cam) then return end
	local m = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { c }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not hit then return ctx.notify("Nothing under the mouse") end
	ctx.markMove()
	state.lastTp = { pos = hit.Position, part = hit.Instance and hit.Instance:GetFullName() }
	r.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0)) * (r.CFrame - r.CFrame.Position)
end)
-- the Dex context menu pieces, aimed with the mouse instead of its explorer selection
def({ "fireclick", "clickdetector" }, "", "Fire the ClickDetector under your mouse (Dex's Fire Click Detector)", "click detector button dex", function()
	local hit = ctx.mouseHit(500)
	if not hit then return ctx.notify("Nothing under the mouse") end
	local par = hit.Instance.Parent
	local det = hit.Instance:FindFirstChildWhichIsA("ClickDetector") or (par and par:IsA("Model") and par:FindFirstChildWhichIsA("ClickDetector", true))
	if not det then return ctx.notify("No ClickDetector on that part") end
	if not fireclickdetector then return ctx.notify("This executor has no fireclickdetector") end
	pcall(fireclickdetector, det)
	ctx.notify("Fired " .. det:GetFullName(), 4)
end)
def({ "fireprompt", "fireproximity", "proximityprompt" }, "", "Fire the ProximityPrompt under your mouse (Dex's Fire ProximityPrompt)", "prompt interaction door dex", function()
	local hit = ctx.mouseHit(500)
	if not hit then return ctx.notify("Nothing under the mouse") end
	local par = hit.Instance.Parent
	local pr = hit.Instance:FindFirstChildWhichIsA("ProximityPrompt") or (par and par:IsA("Model") and par:FindFirstChildWhichIsA("ProximityPrompt", true))
	if not pr then return ctx.notify("No ProximityPrompt there") end
	if not fireproximityprompt then return ctx.notify("This executor has no fireproximityprompt") end
	pcall(fireproximityprompt, pr)
	ctx.notify("Fired " .. pr:GetFullName(), 4)
end)
def({ "firetouch", "touchpart" }, "", "Touch the part under your mouse, like walking into it (Dex's Fire TouchTransmitter)", "touch transmitter trigger dex", function()
	local hit, r = ctx.mouseHit(500), ctx.root()
	if not (hit and r) then return ctx.notify("Nothing under the mouse") end
	if not firetouchinterest then return ctx.notify("This executor has no firetouchinterest") end
	pcall(firetouchinterest, r, hit.Instance, 0)
	task.delay(0.1, function() pcall(firetouchinterest, r, hit.Instance, 1) end)
	ctx.notify("Touched " .. hit.Instance:GetFullName(), 4)
end)
-- ;touch: an arm, a leg or the head stretches to the cursor. After the animations ran (Stepped) the parts of the limb get the length they need and their joints are
-- aimed through their Transform. Sizes and joints do not replicate, but in your own physics the hand really is there, so its touches count. Others see a real
-- animation instead (those do replicate): a catalog emote frozen where it stretches that limb, with your body turned so it points at the cursor.
do
	local LIMBS = { -- the R15 parts from the body outward, then the R6 part
		rightarm = { { "RightUpperArm", "RightLowerArm", "RightHand" }, "Right Arm" }, leftarm = { { "LeftUpperArm", "LeftLowerArm", "LeftHand" }, "Left Arm" },
		rightleg = { { "RightUpperLeg", "RightLowerLeg", "RightFoot" }, "Right Leg" }, leftleg = { { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }, "Left Leg" },
		head = { { "Head" }, "Head" },
	}
	local SHORT = { h = "head", la = "leftarm", ra = "rightarm", ll = "leftleg", rl = "rightleg" }
	local SHOWN = { -- what others see, in order of preference: animation id, time of the stretched pose, where the limb points then (x, z from the root). Measured in Studio 2026-12-16
		{ "arms", 116107835122621, 1.87, 0, -1 }, { "rightarm", 120937895234660, 3.33, 0.4, -4.4 }, { "leftarm", 101030063578922, 5.31, -0.7, -3.5 },
		{ "head", 72456626496179, 2.94, 0.2, -2.6 }, { "legs", 85282577240060, 1.77, 0, -1 }, { "rightleg", 100319598771715, 0.3, 3.4, -1.3 }, { "leftleg", 112214689776102, 0.5, 0.7, -3.5 },
	}
	local pose, track, turned -- the SHOWN row in use, its track, the Humanoid whose AutoRotate is off
	local function hide()
		if track then pcall(function() track:Stop(0.1); track:Destroy() end) end
		if turned then pcall(function() turned.AutoRotate = true end) end
		track, turned = nil, nil
	end
	local function show(c)
		local h = c:FindFirstChildOfClass("Humanoid")
		local an = h and h:FindFirstChildOfClass("Animator")
		if not (pose and an) then return end
		if h.RigType ~= Enum.HumanoidRigType.R15 then return ctx.notify("Touch: your character is R6, so only you see the stretch") end
		local ok, t = pcall(an.LoadAnimation, an, new("Animation", { AnimationId = "rbxassetid://" .. pose[2] }))
		if not ok then return ctx.notify("Touch: the pose did not load, so only you see the stretch") end
		t.Priority, t.Looped = Enum.AnimationPriority.Action4, true
		t:Play(0.1, 1, 0)
		t.TimePosition = pose[3]
		track = t
		if h.AutoRotate then turned, h.AutoRotate = h, false end
		task.delay(5, function() if track == t and t.Length == 0 then ctx.notify("Touch: the pose did not load, so only you see the stretch") end end)
	end
	local function face(c, to) -- turns the body so that the limb others see points at the cursor
		local r, h = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
		if not (track and r and h) or h.Sit then return end
		if track.Length > 0 and math.abs(track.TimePosition - pose[3]) > 0.05 then track.TimePosition = pose[3] end -- a time set before it loaded is lost
		local d = (to - r.Position) * Vector3.new(1, 0, 1)
		if d.Magnitude < 1 then return end
		local rot = CFrame.lookAlong(Vector3.zero, d) * CFrame.lookAlong(Vector3.zero, Vector3.new(pose[4], 0, pose[5])):Inverse()
		if rot.LookVector:Dot(r.CFrame.LookVector) < 0.998 then r.CFrame = rot + r.Position end -- about 3.5 degrees. Every write cancels Humanoid:MoveTo, so not every frame
	end
	local want, limbs, char = {}, {}, nil -- names asked for, the limbs of the current character
	local function ends(j) -- part before the joint, joint in that part, joint in the limb part. Newer avatars have AnimationConstraints instead of Motor6Ds
		if j:IsA("Motor6D") then return j.Part0, j.C0, j.C1, j.Part1 end
		local a, b = j.Attachment0, j.Attachment1
		if a and b then return a.Parent, a.CFrame, b.CFrame, b.Parent end
	end
	local function putBack()
		hide()
		for _, limb in ipairs(limbs) do
			if limb.neck then limb.neck:Destroy() end
			for _, s in ipairs(limb) do pcall(function() s.part.Size, s.part.Massless, s.part.CanTouch, s.part.CanCollide, s.joint.Transform = s.size, s.massless, s.canTouch, s.canCollide, CFrame.identity end) end
		end
		limbs, char = {}, nil
	end
	local function grab(c)
		local joints = {}
		for _, j in ipairs(c:GetDescendants()) do
			if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then
				local _, _, _, p = ends(j)
				if p then joints[p] = j end
			end
		end
		for _, name in ipairs(want) do
			local limb = { len = 0 }
			for i, n in ipairs(c:FindFirstChild("UpperTorso") and LIMBS[name][1] or { LIMBS[name][2] }) do
				local p = c:FindFirstChild(n)
				if not (p and joints[p]) then limb = nil; break end
				limb[i] = { part = p, joint = joints[p], size = p.Size, massless = p.Massless, canTouch = p.CanTouch, canCollide = p.CanCollide }
				if i < 3 then limb.len = limb.len + p.Size.Y end
			end
			if not limb then return end -- still loading: try again next frame
			limbs[#limbs + 1] = limb
			if name == "head" or #limb == 1 and name:find("leg") then -- these keep their size and get a neck behind them: the size of an R6 leg is how high you stand
				local h = limb[1].part
				limb.head = name == "head"
				limb.neck = new("Part", { Name = "KLNeck", Shape = Enum.PartType.Cylinder, Color = h.Color, Material = Enum.Material.SmoothPlastic, Massless = true, CanCollide = false, CanTouch = false, CanQuery = false }, c)
				limb.weld = new("Weld", { Part0 = ends(limb[1].joint), Part1 = limb.neck }, limb.neck)
			end
		end
		for _, limb in ipairs(limbs) do for _, s in ipairs(limb) do s.part.Massless, s.part.CanTouch = true, false end end -- a long limb would tip you over
		char = c
		show(c)
	end
	local function stretch(limb, to, dt)
		local tipS = limb[#limb]
		limb.tip = (limb.tip or tipS.part.Position):Lerp(to, 1 - math.exp(-25 * dt))
		tipS.part.CanTouch = (limb.tip - to).Magnitude < 2 -- only the end touches, and not while it is still on its way past other things
		local body, c0 = ends(limb[1].joint)
		if not body then return end
		local from = (body.CFrame * c0).Position
		local d = (limb.tip - from).Magnitude
		if d < 0.5 then return end
		local look, parent, y = CFrame.lookAt(from, limb.tip), body.CFrame, 0
		local last = limb[3] and limb[3].size.Y or 0
		local long = math.max(d - last * 0.8, 0.1)
		for i, s in ipairs(limb) do
			local cf
			if limb.neck then
				local l, w = limb.head and s.size.Z or s.size.Y, s.size.X * (limb.head and 0.4 or 0.9)
				local n = math.max(d - l * 0.9, 0.05)
				cf = look * CFrame.new(0, 0, -(d - l * 0.45)) * (limb.head and CFrame.identity or CFrame.Angles(math.pi / 2, 0, 0)) -- the face or the foot toward the cursor
				limb.neck.Size = Vector3.new(n, w, w)
				limb.weld.C0 = body.CFrame:Inverse() * look * CFrame.new(0, 0, -n / 2) * CFrame.Angles(0, math.pi / 2, 0)
			else
				local l = i == 3 and last or long * s.size.Y / limb.len
				s.part.Size = Vector3.new(s.size.X, l, s.size.Z)
				cf = look * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -(y + l / 2), 0) -- -Y of every part points at the cursor
				y = y + l
			end
			s.part.CanCollide = false -- the Humanoid turns the head's back on every frame: it would push you away from what it touches
			local _, j0, j1 = ends(s.joint)
			if not j0 then return end
			s.joint.Transform = (parent * j0):Inverse() * cf * j1
			parent = cf
		end
	end
	def({ "touch", "stretch" }, "[head/h | leftarm/la | rightarm/ra | leftleg/ll | rightleg/rl | arms | legs | all]", "Stretch a limb to your cursor and touch what you point at (default: right arm). Others see it stretch a few studs toward your cursor (R15)", "arm leg head neck stretch reach hand foot cursor mouse long", function(...)
		local q = table.concat({ ... }, " "):lower():gsub("%a+", SHORT):gsub("%s", "") -- "la", "left arm" and "la rl" all work
		local list = {}
		for name in pairs(LIMBS) do
			if q == "all" or q:find(name, 1, true) or q == "" and name == "rightarm" or (q == "arms" or q == "legs") and name:find(q:sub(1, 3), 1, true) then list[#list + 1] = name end
		end
		if #list == 0 then error("pick head/h, leftarm/la, rightarm/ra, leftleg/ll, rightleg/rl, arms, legs or all", 0) end
		putBack()
		want, pose = list, nil
		local has = {}
		for _, n in ipairs(list) do has[n] = true end
		has.arms, has.legs = has.leftarm and has.rightarm, has.leftleg and has.rightleg
		for _, p in ipairs(SHOWN) do if has[p[1]] then pose = p; break end end
		ctx.connect("touchLimb", RS.Stepped, function(_, dt)
			local c, cam = ctx.char(), workspace.CurrentCamera
			if not (c and cam) then return end
			if char ~= c then putBack(); grab(c) end
			if char ~= c then return end
			local m, hit = UIS:GetMouseLocation(), ctx.mouseHit(1000)
			local ray = cam:ViewportPointToRay(m.X, m.Y)
			local to = hit and hit.Position or ray.Origin + ray.Direction * 60
			face(c, to)
			for _, limb in ipairs(limbs) do stretch(limb, to, dt) end
		end)
	end)
	def({ "untouch", "unstretch" }, "", "Give your arms, legs and head their normal shape back", "arm leg head stretch reach", function()
		ctx.disconnect("touchLimb")
		putBack()
	end)
end
def({ "copypath", "copyobject" }, "", "Copy the full path of the part under your mouse", "clipboard explorer path dex", function()
	local hit = ctx.mouseHit()
	if not hit then return ctx.notify("Nothing under the mouse") end
	if not setclipboard then return ctx.notify("This executor cannot copy") end
	pcall(setclipboard, hit.Instance:GetFullName())
	ctx.notify("Copied " .. hit.Instance:GetFullName(), 4)
end)
ctx.catOf.fireclick, ctx.catOf.fireprompt, ctx.catOf.firetouch, ctx.catOf.copypath = "Tools", "Tools", "Tools", "Tools"
def({ "freeze" }, "", "Anchor your character", "stop lock", function()
	state.selfFrozen = true
	if ctx.root() then ctx.root().Anchored = true end
end)
def({ "thaw", "unfreeze" }, "", "Unanchor your character", "stop lock", function()
	state.selfFrozen = nil
	if ctx.root() then ctx.root().Anchored = false end
end)
-- infinite jump: pushes you up by exactly what a normal jump gives, so jump height and gravity are never touched
def({ "infjump" }, "", "Jump again in mid-air", "infinite air", function()
	ctx.connect("infjump", UIS.JumpRequest, function()
		local r, h = ctx.root(), ctx.hum()
		if not (r and h) then return end
		local v = h.UseJumpPower and h.JumpPower or math.sqrt(2 * workspace.Gravity * h.JumpHeight)
		local cur = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(cur.X, v, cur.Z)
	end)
end)
-- the executor's cap can get reset (focus change, teleport, graphics change), so it is checked once a second and re-applied
do
	local target, last = nil, 0
	-- every call takes a new generation number kept in env: a run that is still alive from before (an autostart run that errored, an old copy) sees it is outdated and drops its own lock instead of flipping the cap back to its old value (e.g. 1000)
	function ctx.lockFps(n)
		target = n
		state.fpsUser = n -- what was asked for, so the background cap can hand it back
		local gen = (tonumber(env.KLOSAD_FPSGEN) or 0) + 1
		env.KLOSAD_FPSGEN = gen
		ctx.disconnect("fpsLock"); ctx.disconnect("fpsFocus")
		if not n then return end
		pcall(setfpscap, n)
		ctx.connect("fpsLock", RS.Heartbeat, function()
			if env.KLOSAD_FPSGEN ~= gen then ctx.disconnect("fpsLock"); ctx.disconnect("fpsFocus"); return end
			local want = state.focusFps or target -- the background cap wins while the window is out of focus
			if not want then return end
			local t = os.clock()
			if t - last < 1 then return end
			last = t
			if getfpscap then
				local ok, cur = pcall(getfpscap)
				if ok and type(cur) == "number" and math.abs(cur - want) < 0.5 then return end
			end
			pcall(setfpscap, want)
		end)
		ctx.connect("fpsFocus", UIS.WindowFocused, function()
			if env.KLOSAD_FPSGEN == gen then pcall(setfpscap, state.focusFps or target) end
		end)
	end
end
def({ "fpscap", "fps", "fpsmax" }, "[number|off]", "Cap the frame rate (default 60, stays locked; off removes it)", "frame rate performance", function(n)
	if not setfpscap then return ctx.notify("This executor has no setfpscap") end
	local w = n and tostring(n):lower()
	if w == "off" or w == "unlock" then
		ctx.lockFps(nil); pcall(setfpscap, 0)
		return ctx.notify("FPS cap removed")
	end
	ctx.lockFps(tonumber(n) or 60)
end)

-- ===== PERFORMANCE: focus, background FPS, rendering, RAM hold =================================
-- "Is the Roblox window in front" comes from isrbxactive() where the executor has it: the window events miss whole alt-tabs on some
-- setups and fire for the wrong window on others, so an event only triggers an immediate check and a 0.5 s poll is the truth.
do
	local native = (function() local ok = pcall(function() return isrbxactive() end); return ok end)()
	local shown, quality, gcT, wasOff = true, nil, 0, false
	state.focusActive, state.multi = true, nil -- multi: nil = not known yet (no relay running), false = the relay saw this client alone
	-- the hold works off the relay's answer when it has one; without the relay it still runs, because a 2 GB background client is the thing
	-- it exists for. Only a relay that says "you are the only client" turns it off.
	local function ramOn() return cfg.ramHold and state.multi ~= false and not state.focusActive end
	-- a script cannot hand memory back: only the process owner can. The relay empties the working set of every Roblox client on this PC
	-- (Windows EmptyWorkingSet), which is the number Task Manager shows. Pages the game touches again come back, so it repeats on the timer below.
	function ctx.ramTrim()
		if not request then return end
		pcall(request, { Url = "http://127.0.0.1:47653/trim", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = S.HttpService:JSONEncode({}) })
	end
	local function qualitySet(low) -- IY's antilag value (level 1); put back exactly what the game had
		local ok, s = pcall(settings)
		if not (ok and type(s) == "table" and s.Rendering) then return end
		if low then
			if quality == nil then quality = s.Rendering.QualityLevel end
			pcall(function() s.Rendering.QualityLevel = 1 end)
		elseif quality ~= nil then
			local q = quality
			quality = nil
			pcall(function() s.Rendering.QualityLevel = q end)
		end
	end
	-- called on every change: background cap, 3D rendering, RAM hold. Safe to call at any time.
	function ctx.perfApply()
		local off = not state.focusActive
		local cap = tonumber(cfg.fpsOff) or 0
		state.focusFps = (off and cap > 0) and cap or nil
		-- only touch the executor's cap when there is something to apply: a background cap, your own ;fpscap, or one we set before
		local fpsWant = state.focusFps or state.fpsUser
		if setfpscap and (fpsWant or state.fpsHeld) then pcall(setfpscap, fpsWant or 0); state.fpsHeld = fpsWant end
		local want3d = not ((off and cfg.renderOff) or state.noRender) -- ;norender keeps 3D off whatever the focus does
		if want3d ~= shown then
			if pcall(function() RS:Set3dRenderingEnabled(want3d) end) then shown = want3d end
		end
		qualitySet(ramOn())
		if (off and not wasOff) or not ramOn() then gcT = 0 end -- first second in the background, then every 20 s
		wasOff = off
	end
	ctx.perfApply()
	local function setFocus(on)
		if state.focusActive == on then return end
		state.focusActive = on
		ctx.perfApply()
	end
	ctx.connect("focusIn", UIS.WindowFocused, function() setFocus(true) end)
	ctx.connect("focusOut", UIS.WindowFocusReleased, function() setFocus(false) end)
	task.spawn(function()
		while S.alive do
			if native then
				local ok, v = pcall(isrbxactive)
				if ok then setFocus(v and true or false) end
			end
			-- Roblox drops the executor's cap on a focus change (some executors do it too): while a background cap is
			-- expected, put it back. Without this the window hit 5 FPS for a moment and then went back to uncapped.
			if state.focusFps and setfpscap then
				local okc, cur = false, nil
				if getfpscap then okc, cur = pcall(getfpscap) end
				if not (okc and type(cur) == "number" and math.abs(cur - state.focusFps) < 0.5) then pcall(setfpscap, state.focusFps) end
			end
			if ramOn() and os.clock() - gcT > 20 then
				gcT = os.clock()
				pcall(collectgarbage, "collect") -- nothing a script frees is handed back until Lua collects
				ctx.ramTrim() -- and the working set goes back to Windows, which is the 2 GB Task Manager shows
			end
			task.wait(0.5)
		end
		state.focusActive = true -- the script is going away but the client is not: give rendering, quality and the cap back
		ctx.perfApply()
	end)
end

-- ===== DEFENSE =====
local function setNoCollide(char, on)
	for _, v in ipairs(char:GetDescendants()) do
		if v:IsA("BasePart") then
			if on then
				if state.cc[v] == nil then state.cc[v] = v.CanCollide end
				v.CanCollide = false
			elseif state.cc[v] ~= nil then
				v.CanCollide = state.cc[v]
				state.cc[v] = nil
			end
		end
	end
end

def({ "antifling", "af" }, "[radius] [threshold] [restore time]", "Turn off collision with fast-moving players until they calm down", "fling protect safe collision", function(rad, thr, rest)
	local radius, thresh, restore = tonumber(rad) or mod.afRadius, tonumber(thr) or mod.afThreshold, tonumber(rest) or mod.afRestore
	for p in pairs(state.afFlagged or {}) do if p.Character then setNoCollide(p.Character, false) end end -- a re-run (new radius) first gives back the old run's players
	local flagged = {}
	state.afFlagged = flagged
	ctx.connect("antifling", RS.Stepped, function()
		local r = ctx.root()
		if not r then return end
		local now = os.clock()
		for _, p in ipairs(Players:GetPlayers()) do
			local pc = p.Character
			local pr = pc and pc:FindFirstChild("HumanoidRootPart")
			if p ~= lp and pr then
				local fast = pr.AssemblyLinearVelocity.Magnitude > thresh or pr.AssemblyAngularVelocity.Magnitude > thresh / 3
				if fast and (pr.Position - r.Position).Magnitude <= radius then
					if not flagged[p] then dnotify("af", "Anti fling: " .. p.DisplayName .. " is moving fast") end
					flagged[p] = now
				end
				if flagged[p] then
					if now - flagged[p] > restore then
						flagged[p] = nil
						setNoCollide(pc, false)
					else
						setNoCollide(pc, true)
					end
				end
			end
		end
	end)
end)
def({ "unantifling", "unaf" }, "", "Turn anti fling off", "fling protect", function()
	ctx.disconnect("antifling")
	for p in pairs(state.afFlagged or {}) do
		if p.Character then setNoCollide(p.Character, false) end
	end
	state.afFlagged = {}
end)

def({ "antisit", "nosit" }, "", "Stop forced sitting: seats can't seat you (No Sit component)", "seat lock", function()
	if _G.__NoSitCleanup then pcall(_G.__NoSitCleanup) end
	local url
	for _, g in ipairs(GITHUB) do
		if g.name == "No Sit" then url = g.url end
	end
	local body = url and ctx.fetch(url)
	if body then
		local fn = HAS_LOAD and loadstring(body) -- no loadstring: straight to the built-in fallback below
		if fn and pcall(fn) then state.noSitComponent = true end -- the guard below still runs, so welded chairs are handled too
	end
	-- fallback if the component can't be downloaded: stand back up whenever something sits you down
	if not state.noSitComponent then ctx.notify("No Sit component unavailable, using the built-in version") end
	ctx.connect("antisit", RS.Heartbeat, function()
		local h = ctx.hum()
		if not h then return end
		if (h.Sit or h.SeatPart) and not state.attach and not (state.allowSit and os.clock() - state.allowSit < 1.5)
			and os.clock() - (state.ejectAt or 0) > 0.4 then
			ctx.eject()
			dnotify("sit", "Anti sit: stood you back up")
		end
	end)
end)
def({ "unantisit", "unnosit" }, "", "Turn anti sit off", "seat lock", function()
	if _G.__NoSitCleanup then pcall(_G.__NoSitCleanup) end
	state.noSitComponent = nil
	ctx.disconnect("antisit")
end)

def({ "antivoid" }, "[height]", "Catch you before the void and put you back on safe ground", "fall void teleport safe", function(hgt)
	local margin = tonumber(hgt) or mod.avHeight
	local safe
	ctx.connect("antivoid", RS.Heartbeat, function()
		local r, h = ctx.root(), ctx.hum()
		if not (r and h) then return end
		if h.FloorMaterial ~= Enum.Material.Air then safe = r.CFrame end
		local fpdh = workspace.FallenPartsDestroyHeight
		if fpdh < -1e5 then fpdh = -500 end
		if safe and not state.voiding and r.Position.Y < fpdh + margin then
			ctx.markMove()
			r.CFrame = safe + Vector3.new(0, 3, 0)
			r.AssemblyLinearVelocity = Vector3.zero
			dnotify("void", "Anti void: put you back")
		end
	end)
end)
def({ "unantivoid" }, "", "Turn anti void off", "fall void safe", function() ctx.disconnect("antivoid") end)

-- ;destroyvoid / ;novoid: switches the destroy height off (NaN, so nothing counts as under it) until ;undestroyvoid.
-- shortcut: ;antivoid does nothing while it is on (it reads the destroy height); when to upgrade: if you want both, make antivoid use S.orgDestroyH.
def({ "destroyvoid", "novoid" }, "", "Switch the destroy height off so nothing is destroyed for falling into the void (back on with ;undestroyvoid)", "fall void destroy height fallen parts safe", function()
	local cur = workspace.FallenPartsDestroyHeight
	if cur == cur then S.orgDestroyH = cur end -- keep the real height (a NaN left by an earlier run is not it)
	S.noVoid = true
	workspace.FallenPartsDestroyHeight = 0 / 0
end)
def({ "undestroyvoid", "udv", "unnovoid" }, "", "Put the destroy height back", "fall void destroy height fallen parts safe", function()
	S.noVoid = nil
	local o = S.orgDestroyH
	if o then workspace.FallenPartsDestroyHeight = o end
end)

def({ "antiteleport", "antitp" }, "[min distance]", "Revert sudden position changes you didn't cause", "teleport safe lock", function(m)
	local minD, last, lastRoot = tonumber(m) or mod.atpMin, nil, nil
	ctx.connect("antiteleport", RS.Heartbeat, function()
		local r = ctx.root()
		if not r then last = nil; return end
		if r ~= lastRoot then lastRoot, last = r, nil end
		local pos = r.Position
		if last and (pos - last).Magnitude > minD and not (state.selfMove and os.clock() - state.selfMove < 0.6) then
			r.CFrame = CFrame.new(last) * (r.CFrame - r.CFrame.Position)
			dnotify("tp", "Anti teleport: reverted a move")
		else
			last = pos
		end
	end)
end)
def({ "unantiteleport", "unantitp" }, "", "Turn anti teleport off", "teleport safe", function() ctx.disconnect("antiteleport") end)

def({ "antiknockback", "antipush" }, "[max speed]", "Clamp your velocity so pushes and explosions don't launch you", "push launch fling safe", function(m)
	local maxS = tonumber(m) or mod.akMax
	ctx.connect("antiknockback", RS.Heartbeat, function()
		local r = ctx.root()
		if not r or state.active.fly or state.active.cfly or state.attach then return end
		local v = r.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		local y = math.clamp(v.Y, -300, maxS)
		if flat.Magnitude > maxS or y ~= v.Y then
			r.AssemblyLinearVelocity = (flat.Magnitude > maxS and flat.Unit * maxS or flat) + Vector3.new(0, y, 0)
		end
	end)
end)
def({ "unantiknockback", "unantipush" }, "", "Turn anti knockback off", "push launch safe", function() ctx.disconnect("antiknockback") end)

-- ANTI MANIPULATION: while you fly, vehicle-fly, CFrame-fly or float, a game script can still move your root, turn you, or throw you.
-- It guards those modes only, so walking, jumping and normal play are never touched. Our own moves are trusted (ctx.markMove), and
-- a fly mover that turns you with the camera is trusted too, because that turn is the player's. Module goal: keep the position and
-- the facing the player's own mode set, and stop an explosion or a game mover from launching you.
function ctx.antiManip()
	ctx.disconnect("antimanip")
	if cfg.mod.antiManip == false then return end
	local last, warned = nil, 0
	ctx.connect("antimanip", RS.Heartbeat, function()
		local r = ctx.root()
		if not r then last = nil; return end
		local on = state.active.fly or state.active.vfly or state.active.cfly or state.active.float
		if not on or (state.selfMove and os.clock() - state.selfMove < 0.35) then last = r.CFrame; return end
		local cf = r.CFrame
		if last then
			local jump = (cf.Position - last.Position).Magnitude
			local turn = math.deg(math.acos(math.clamp(cf.LookVector:Dot(last.LookVector), -1, 1)))
			local steer = state.active.fly or state.active.vfly or state.active.cfly -- they turn you themselves: that turn is yours
			if jump > 60 or (turn > 150 and not steer) then
				r.CFrame = last
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero
				if os.clock() - warned > 4 then warned = os.clock(); dnotify("antimanip", "Anti manipulation: put you back") end
			end
		end
		local v = r.AssemblyLinearVelocity
		if v.Magnitude > 600 then r.AssemblyLinearVelocity = v.Unit * 600 end -- no mover can launch you past this
		last = r.CFrame
	end)
end
def({ "antimanip", "antimanipulation" }, "[on|off]", "Stop the game from moving, turning or throwing you while you fly or float", "teleport rotate launch protect fly safe", function(a)
	local w = (a or ""):lower()
	local on = (w == "" and cfg.mod.antiManip == false) or w == "on" or w == "true" or w == "1"
	cfg.mod.antiManip = on; save()
	ctx.antiManip()
	ctx.notify("Anti manipulation: " .. (on and "on" or "off"))
end)
ctx.antiManip()

def({ "antiattach" }, "", "Stop players welded or attached to you from moving you", "carry headsit weld safe collision", function()
	for p in pairs(state.aaFlagged or {}) do if p.Character then setNoCollide(p.Character, false) end end
	local flagged, acc = {}, 0
	state.aaFlagged = flagged
	local function joined(a, b)
		for _, v in ipairs(a:GetDescendants()) do
			if v:IsA("JointInstance") or v:IsA("WeldConstraint") then
				local p0, p1 = v.Part0, v.Part1
				if (p0 and p0:IsDescendantOf(b)) or (p1 and p1:IsDescendantOf(b)) then return true end
			end
		end
		return false
	end
	ctx.connect("antiattach", RS.Heartbeat, function(dt)
		acc = acc + dt
		if acc < 0.2 then return end
		acc = 0
		local c = ctx.char()
		if not c then return end
		for _, p in ipairs(Players:GetPlayers()) do
			local pc = p.Character
			if p ~= lp and pc then
				if joined(pc, c) or joined(c, pc) then
					if not flagged[p] then dnotify("aa", "Anti attach: " .. p.DisplayName) end
					flagged[p] = true
				elseif flagged[p] then
					flagged[p] = nil
					setNoCollide(pc, false)
				end
			end
		end
	end)
	ctx.connect("antiattachStep", RS.Stepped, function()
		for p in pairs(flagged) do
			if p.Character then setNoCollide(p.Character, true) end
		end
	end)
end)
def({ "unantiattach" }, "", "Turn anti attach off", "carry headsit weld safe", function()
	ctx.disconnect("antiattach"); ctx.disconnect("antiattachStep")
	for p in pairs(state.aaFlagged or {}) do
		if p.Character then setNoCollide(p.Character, false) end
	end
	state.aaFlagged = {}
end)

def({ "antiearrape", "antiloud" }, "[threshold] [duration]", "Lower sounds that spike past a loudness threshold (RMS)", "voice vc audio loud volume sound mute", function(thr, dur)
	local threshold, duration = tonumber(thr) or mod.aeThreshold, tonumber(dur) or mod.aeDuration
	local sounds, win, rescan = {}, {}, 0
	state.aeOrig = state.aeOrig or {}
	local orig = state.aeOrig
	ctx.connect("antiearrape", RS.Heartbeat, function(dt)
		rescan = rescan - dt
		if rescan <= 0 then
			rescan = 3
			sounds = {}
			for _, v in ipairs(workspace:GetDescendants()) do
				if v:IsA("Sound") then sounds[#sounds + 1] = v end
			end
			pcall(function()
				for _, v in ipairs(S.SoundService:GetDescendants()) do
					if v:IsA("Sound") then sounds[#sounds + 1] = v end
				end
			end)
		end
		for _, snd in ipairs(sounds) do
			if snd.Parent and snd.IsPlaying then
				local w = win[snd]
				if not w then w = { sum = 0, n = 0, t = 0 }; win[snd] = w end
				local l = snd.PlaybackLoudness
				w.sum, w.n, w.t = w.sum + l * l, w.n + 1, w.t + dt
				if w.t >= duration then
					local adj = (orig[snd] and snd.Volume > 0) and (orig[snd] / snd.Volume) or 1
					local rms = math.sqrt(w.sum / math.max(w.n, 1)) * adj
					if rms > threshold then
						if orig[snd] == nil then orig[snd] = snd.Volume end
						snd.Volume = orig[snd] * 0.15
						dnotify("ear", "Anti ear rape: lowered a loud sound")
					elseif orig[snd] ~= nil then
						snd.Volume = orig[snd]
						orig[snd] = nil
					end
					win[snd] = nil
				end
			end
		end
	end)
end)
def({ "unantiearrape", "unantiloud" }, "", "Turn anti ear rape off and restore volumes", "voice vc audio loud volume sound", function()
	ctx.disconnect("antiearrape")
	for snd, v in pairs(state.aeOrig or {}) do
		if snd.Parent then snd.Volume = v end
	end
	state.aeOrig = {}
end)

local FX = { blur = "BlurEffect", color = "ColorCorrectionEffect", bloom = "BloomEffect", dof = "DepthOfFieldEffect", sunrays = "SunRaysEffect" }
def({ "antiblur", "antieffects" }, "[blur|color|bloom|dof|sunrays|all]", "Strip blur and screen effects from your camera and lighting", "screen effects visual", function(which)
	which = (which or "all"):lower()
	state.abOff = state.abOff or {}
	local off = state.abOff
	local function kill(o)
		if o.Name == "KLOSAD_Blur" then return end
		for k, cls in pairs(FX) do
			if (which == "all" or which == k) and o:IsA(cls) then
				if off[o] == nil then off[o] = o.Enabled end
				pcall(function() o.Enabled = false end)
			end
		end
	end
	for _, o in ipairs(ctx.Lighting:GetDescendants()) do kill(o) end
	for _, o in ipairs(workspace.CurrentCamera:GetDescendants()) do kill(o) end
	ctx.connect("antiblurL", ctx.Lighting.DescendantAdded, kill)
	ctx.connect("antiblurC", workspace.CurrentCamera.DescendantAdded, kill)
	ctx.connect("antiblur", RS.Heartbeat, function()
		for o in pairs(off) do
			if o.Parent and o.Enabled then o.Enabled = false end
		end
	end)
end)
def({ "unantiblur", "unantieffects" }, "", "Turn anti blur off and bring the effects back", "screen effects visual", function()
	ctx.disconnect("antiblur"); ctx.disconnect("antiblurL"); ctx.disconnect("antiblurC")
	for o, was in pairs(state.abOff or {}) do
		if o.Parent then pcall(function() o.Enabled = was end) end
	end
	state.abOff = {}
end)

def({ "antiafk" }, "[interval]", "Stop the idle kick by simulating input", "idle kick afk", function(iv)
	local interval, acc = tonumber(iv) or mod.afkInterval, 0
	local function poke()
		pcall(function()
			local VU = game:GetService("VirtualUser")
			VU:CaptureController()
			VU:ClickButton2(Vector2.new())
		end)
	end
	ctx.connect("antiafk", lp.Idled, poke)
	ctx.connect("antiafkTick", RS.Heartbeat, function(dt)
		acc = acc + dt
		if acc >= interval then acc = 0; poke() end
	end)
end)
def({ "unantiafk" }, "", "Turn anti afk off", "idle kick afk", function() ctx.disconnect("antiafk"); ctx.disconnect("antiafkTick") end)

def({ "antispam", "antichatspam" }, "[messages per interval]", "Hide chat from players who repeat messages too fast", "chat spam flood mute", function(n)
	ctx.hookChat()
	state.chat.spam, state.chat.spamN = true, tonumber(n) or mod.spamCount
end)
def({ "unantispam", "unantichatspam" }, "", "Turn anti spam off", "chat spam flood", function()
	if state.chat then state.chat.spam = false; state.chat.hist = {} end
end)

def({ "antifreeze" }, "", "Un-anchor yourself if something locks you in place", "anchor stuck lock", function()
	ctx.connect("antifreeze", RS.Heartbeat, function()
		local r = ctx.root()
		if r and r.Anchored and not state.selfFrozen and not state.blink and not state.parked then -- ;goto parks you anchored while the target streams in
			r.Anchored = false
			dnotify("freeze", "Anti freeze: un-anchored you")
		end
	end)
end)
def({ "unantifreeze" }, "", "Turn anti freeze off", "anchor stuck lock", function() ctx.disconnect("antifreeze") end)

-- anti gameplay paused: with streaming on, Roblox pauses YOU when the area around you is not loaded: Player.GameplayPaused turns true (a property of the player, set by the client),
-- your character stops and "gameplay paused" shows. The old version read workspace.GameplayPaused, which does not exist, so it never did anything.
-- Four things: StreamingIntegrityMode is set to Disabled (original remembered for ;unantipause), the pause notice is hidden (GuiService:SetGameplayPausedNotificationEnabled),
-- and lp.GameplayPaused is forced back to false every frame and the moment it flips. Each write is tried as a normal property write first, then through sethiddenproperty.
-- shortcut: if the server itself freezes your character while paused (not just the client), this cannot undo that part
do
	local saved
	local function get(o, p)
		local ok, v = pcall(function() return o[p] end)
		if ok then return v end
		if gethiddenproperty then
			local ok2, v2 = pcall(gethiddenproperty, o, p)
			if ok2 then return v2 end
		end
	end
	local function set(o, p, v)
		if pcall(function() o[p] = v end) and get(o, p) == v then return true end
		if sethiddenproperty then return pcall(sethiddenproperty, o, p, v) end
		return false
	end
	local function unpause()
		if get(lp, "GameplayPaused") then
			pcall(function() if setthreadidentity then setthreadidentity(8) end end) -- the write needs a high identity on some executors
			set(lp, "GameplayPaused", false)
			dnotify("pause", "Anti gameplay paused: un-paused you")
		end
	end
	def({ "antigameplaypaused", "antipause" }, "", "Stop the game from pausing you (the \"gameplay paused\" state when streaming can't keep up)", "pause paused streaming freeze stuck lag loading gameplay", function()
		if saved == nil then saved = get(workspace, "StreamingIntegrityMode") or false end
		set(workspace, "StreamingIntegrityMode", Enum.StreamingIntegrityMode.Disabled)
		pcall(function() S.GuiService:SetGameplayPausedNotificationEnabled(false) end)
		-- every frame step, and the moment the property flips (the paused state can skip Heartbeat)
		ctx.connect("antipause", RS.Heartbeat, unpause)
		ctx.connect("antipauseR", RS.RenderStepped, unpause)
		ctx.connect("antipauseS", RS.Stepped, unpause)
		pcall(function() ctx.connect("antipauseC", lp:GetPropertyChangedSignal("GameplayPaused"), unpause) end)
		unpause()
		-- what this client reports, so a failure is visible instead of silent
		ctx.notify(("Anti pause on. Player.GameplayPaused: %s. StreamingIntegrityMode: %s (%s)"):format(tostring(get(lp, "GameplayPaused")), tostring(get(workspace, "StreamingIntegrityMode")),
			get(workspace, "StreamingIntegrityMode") == Enum.StreamingIntegrityMode.Disabled and "set to Disabled" or "could not be changed"), 8)
	end)
	def({ "unantigameplaypaused", "unantipause" }, "", "Turn anti gameplay paused off", "pause paused streaming gameplay", function()
		for _, k in ipairs({ "antipause", "antipauseR", "antipauseS", "antipauseC" }) do ctx.disconnect(k) end
		pcall(function() S.GuiService:SetGameplayPausedNotificationEnabled(true) end)
		if saved then set(workspace, "StreamingIntegrityMode", saved) end
		saved = nil
	end)
end

-- ===== POSITION SPOOFING: ;blink / ;ghost =====
-- One design, nothing patched on top of anything:
--   * The REAL body (lp.Character) is never swapped, so no CharacterAdded fires and the game and every script keep seeing the same character. It is frozen where it is:
--     anchored (the server gets no more position updates, everyone keeps seeing you standing there) and drawn at 50% for you.
--   * The real body gets NO INPUT, of any kind, for as long as blink / ghost is on. The game's control script writes Humanoid.Jump and Humanoid:Move every frame, so:
--     right before physics (PreSimulation and Stepped) Jump is forced to false and Move is forced to zero, after the control script has written them; and Jump is put back to
--     false the instant anything sets it. On top of that every humanoid state except Dead is disabled (it cannot jump, fall, land, sit, climb), the Animate script is off and its
--     playing animation tracks are frozen (no jump / walk animation reaches anyone). The locks only come off after the real body has been restored.
--   * A client-only COPY of your character is what you walk around in. It is driven by the same movement input (PlayerModule move vector, Space, touch jump), the camera follows it,
--     and ctx.char() hands it to every other command (fly, speed, noclip, goto ...) while it exists.
--   * blink: switching off moves the real body to where the copy ended up. ghost: it just drops the copy, so you are back at the start.
-- the Roblox menu's Reset button normally kills only the copy. While blink is on it goes through this hook instead: the copy ends, the real body dies, you respawn.
-- resetHook(false) gives the menu its normal Reset back
local function resetHook(on)
	if state.blinkReset then pcall(function() state.blinkReset:Destroy() end); state.blinkReset = nil end
	if not on then
		if not state.resetBlocked then pcall(function() ctx.StarterGui:SetCore("ResetButtonCallback", true) end) end
		return
	end
	pcall(function()
		local ev = Instance.new("BindableEvent")
		state.blinkReset = ev
		ev.Event:Connect(function()
			local b = state.blink
			local real = b and b.real
			if b then pcall(ctx.Run, "unblink") end -- control goes back to the real body first
			resetHook(false)
			local h = (real and real.Parent and real:FindFirstChildOfClass("Humanoid")) or ctx.hum()
			if h then h.Health = 0 end
		end)
		ctx.StarterGui:SetCore("ResetButtonCallback", ev)
	end)
end

local BLINK_CONNS = { "blinkDeath", "blinkChar", "blinkNC", "blinkGuard", "blinkMove", "blinkJump", "blinkAnim" } -- everything that drives the copy
local BLINK_LOCKS = { "blinkLockPre", "blinkLockStep", "blinkLockJump" } -- everything that keeps input off the real body

local function blinkOff()
	local b = state.blink
	if not b then return end
	state.blink = nil -- from here ctx.char() is the real body again
	for _, k in ipairs(BLINK_CONNS) do ctx.disconnect(k) end
	local fr = b.fake and b.fake:FindFirstChild("HumanoidRootPart")
	local landed = fr and fr.CFrame
	resetHook(false)
	local cam = workspace.CurrentCamera
	local rh
	if b.real and b.real.Parent then
		local rr = b.real:FindFirstChild("HumanoidRootPart")
		rh = b.real:FindFirstChildOfClass("Humanoid")
		if rh then rh.Jump = false; pcall(rh.Move, rh, Vector3.zero, false) end
		if b.thaw then pcall(b.thaw) end -- states and animations back BEFORE it is moved / unanchored; the input locks are still on
		if rr then
			rr.AssemblyLinearVelocity = Vector3.zero
			rr.AssemblyAngularVelocity = Vector3.zero
			if landed and not b.ghost then ctx.markMove(); rr.CFrame = landed end -- blink: the real body (and so the server) jumps to where the copy ended up
			rr.Anchored = state.selfFrozen and true or false
		end
		for part, t in pairs(b.alpha) do
			if part.Parent then part.Transparency = t end
		end
	end
	b.locked = false -- only now may input reach the real body again
	for _, k in ipairs(BLINK_LOCKS) do ctx.disconnect(k) end
	if b.fake then b.fake:Destroy() end
	local h = (rh and rh.Health > 0 and rh) or ctx.hum()
	if h and cam and not state.viewing then cam.CameraSubject = h end
	active("blink", nil); active("ghost", nil)
end

local function blinkOn(ghost)
	local real, rr, rh = ctx.char(), ctx.root(), ctx.hum()
	if not (real and rr and rh) then return ctx.notify("No character to blink with") end
	-- the copy. Clone() skips anything with Archivable off, so turn it on for the copy and put it back
	local wasArch = {}
	for _, d in ipairs(real:GetDescendants()) do
		if d.Archivable == false then wasArch[#wasArch + 1] = d; pcall(function() d.Archivable = true end) end
	end
	real.Archivable = true
	local okc, fake = pcall(function() return real:Clone() end)
	for _, d in ipairs(wasArch) do pcall(function() d.Archivable = false end) end
	local fh = okc and fake and fake:FindFirstChildOfClass("Humanoid")
	local fr0 = okc and fake and fake:FindFirstChild("HumanoidRootPart")
	if not (fh and fr0) then
		if okc and fake then fake:Destroy() end
		return ctx.notify("Couldn't copy your character")
	end
	-- the copy must be free to move: a clone keeps whatever the original had (anchored by ;freeze, PlatformStand and BodyVelocity from ;fly)
	fr0.Anchored = false
	fh.PlatformStand, fh.Sit = false, false
	for _, d in ipairs(fake:GetDescendants()) do
		if d:IsA("BodyMover") or d:IsA("VectorForce") or d:IsA("LineForce") then pcall(function() d:Destroy() end) end
		if d:IsA("LuaSourceContainer") then pcall(function() d.Disabled = true end) end -- the copy is not your Character, so its scripts must not run
	end

	-- THE REAL BODY: frozen, drawn at 50%, and cut off from every input
	local b = { real = real, fake = fake, ghost = ghost, alpha = {}, locked = true }
	for _, v in ipairs(real:GetDescendants()) do
		if v:IsA("BasePart") or v:IsA("Decal") then
			b.alpha[v] = v.Transparency
			v.Transparency = math.max(v.Transparency, 0.5)
		end
	end
	rh.Jump = false
	pcall(rh.Move, rh, Vector3.zero, false)
	rr.AssemblyLinearVelocity = Vector3.zero
	rr.AssemblyAngularVelocity = Vector3.zero
	rr.Anchored = true
	-- every humanoid state off except Dead, so jump / fall / land / sit / climb cannot start whatever any script does; Animate off; playing tracks frozen in place
	local oldStates, oldSpeed, animate = {}, {}, real:FindFirstChild("Animate")
	local oldAnimate = animate and animate:IsA("LuaSourceContainer") and animate.Disabled
	for _, st in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
		if st ~= Enum.HumanoidStateType.Dead and st ~= Enum.HumanoidStateType.None then
			local okS, was = pcall(rh.GetStateEnabled, rh, st)
			if okS then oldStates[st] = was; pcall(rh.SetStateEnabled, rh, st, false) end
		end
	end
	if oldAnimate ~= nil then animate.Disabled = true end
	local ran = rh:FindFirstChildOfClass("Animator")
	local function freeze(t) if oldSpeed[t] == nil then oldSpeed[t] = t.Speed end pcall(t.AdjustSpeed, t, 0) end
	if ran then
		for _, t in ipairs(ran:GetPlayingAnimationTracks()) do freeze(t) end
		ctx.connect("blinkAnim", ran.AnimationPlayed, freeze)
	end
	function b.thaw()
		for st, was in pairs(oldStates) do pcall(rh.SetStateEnabled, rh, st, was) end
		for t, sp in pairs(oldSpeed) do pcall(t.AdjustSpeed, t, sp) end
		if oldAnimate ~= nil and animate.Parent then animate.Disabled = oldAnimate end
	end
	-- the input locks: the control script writes Jump and Move every frame (render step), so they are overwritten right before physics runs, and Jump is undone the moment it is set
	local function lock()
		if b.locked and rh.Parent then
			if rh.Jump then rh.Jump = false end
			rh:Move(Vector3.zero, false)
		end
	end
	ctx.connect("blinkLockPre", RS.PreSimulation, lock)
	ctx.connect("blinkLockStep", RS.Stepped, lock)
	ctx.connect("blinkLockJump", rh:GetPropertyChangedSignal("Jump"), function()
		if b.locked and rh.Jump then rh.Jump = false end
	end)

	-- the copy goes live
	fake.Name = real.Name
	fake.Parent = workspace
	local cam = workspace.CurrentCamera
	if not state.viewing then cam.CameraSubject = fh end
	state.blink = b
	active(ghost and "ghost" or "blink", true)

	-- your input drives the copy only
	local controls
	pcall(function() controls = require(lp.PlayerScripts:WaitForChild("PlayerModule", 3)):GetControls() end)
	local function kd(k) return UIS:IsKeyDown(k) and not UIS:GetFocusedTextBox() end
	-- the copy's Animate script does not run (it is not your Character), so play the same animations ourselves
	local tracks, cur = {}, nil
	do
		local an = fake:FindFirstChild("Animate")
		local animator = fh:FindFirstChildOfClass("Animator")
		if not animator then animator = Instance.new("Animator"); animator.Parent = fh end
		for _, name in ipairs({ "idle", "walk", "run", "jump", "fall", "climb", "sit" }) do
			local f = an and an:FindFirstChild(name)
			local a = f and f:FindFirstChildWhichIsA("Animation", true)
			if a then
				local ok, t = pcall(function() return animator:LoadAnimation(a) end)
				if ok and t then tracks[name] = t end
			end
		end
	end
	local function play(name, speed)
		if cur ~= name then
			if cur and tracks[cur] then tracks[cur]:Stop(0.15) end
			cur = name
			if tracks[name] then tracks[name]:Play(0.15) end
		end
		if speed and tracks[name] then tracks[name]:AdjustSpeed(speed) end
	end
	local HS = Enum.HumanoidStateType
	ctx.connect("blinkMove", RS.RenderStepped, function()
		if not (state.blink == b and fake.Parent and fh.Parent) then return end
		local mv
		if controls then
			local ok, v = pcall(controls.GetMoveVector, controls)
			if ok and typeof(v) == "Vector3" then mv = v end
		end
		if not mv then -- no PlayerModule (custom controls): plain WASD
			mv = Vector3.new((kd(Enum.KeyCode.D) and 1 or 0) - (kd(Enum.KeyCode.A) and 1 or 0), 0, (kd(Enum.KeyCode.S) and 1 or 0) - (kd(Enum.KeyCode.W) and 1 or 0))
		end
		fh:Move(mv, true)
		if kd(Enum.KeyCode.Space) then fh.Jump = true end
		if not state.viewing and cam.CameraSubject ~= fh then cam.CameraSubject = fh end -- the camera script puts it back on your real humanoid now and then (not while ;view watches someone)
		local r = fake:FindFirstChild("HumanoidRootPart")
		local st = fh:GetState()
		local sp = r and Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude or 0
		if st == HS.Climbing then play("climb")
		elseif st == HS.Seated then play("sit")
		elseif st == HS.Jumping then play("jump")
		elseif st == HS.Freefall or st == HS.FallingDown then play("fall")
		elseif sp > 0.5 then play(tracks.run and "run" or "walk", math.clamp(sp / 16, 0.3, 2))
		else play("idle") end
	end)
	ctx.connect("blinkJump", UIS.JumpRequest, function() if fh.Parent then fh.Jump = true end end) -- touch jump button
	-- the frozen body must not collide with the copy standing inside it
	ctx.connect("blinkNC", RS.Stepped, function()
		for part in pairs(b.alpha) do
			if part.Parent and part:IsA("BasePart") then part.CanCollide = false end
		end
	end)
	ctx.connect("blinkDeath", fh.Died, function()
		blinkOff()
		pcall(function() if rh.Parent then rh.Health = 0 end end) -- the real body dies too, so the game respawns you
	end)
	-- the game gave you a new character (it respawned you): drop the copy and hand the camera over
	ctx.connect("blinkChar", lp.CharacterAdded, function(c)
		if state.blink == b and c ~= b.real then blinkOff() end
	end)
	-- safety net: if anything makes this inconsistent, blink ends by itself, says why, and you are never left stuck
	ctx.connect("blinkGuard", RS.Heartbeat, function()
		if state.blink ~= b then
			if state.blinkReset and not state.blink then resetHook(false) end
			return
		end
		local why
		if not (b.fake and b.fake.Parent) then why = "the copy was removed"
		elseif not b.fake:FindFirstChildOfClass("Humanoid") then why = "the copy lost its humanoid"
		elseif not (b.real and b.real.Parent) then why = "your real body is gone"
		elseif not b.real:FindFirstChildOfClass("Humanoid") then why = "your real body lost its humanoid" end
		if why then
			blinkOff()
			ctx.notify("Blink ended on its own: " .. why, 6)
		end
	end)
	resetHook(true)
end
def({ "blink" }, "", "Look frozen to everyone else while you keep moving (toggle)", "lag teleport spoof position", function()
	if state.blink then blinkOff() else blinkOn(false) end
end)
def({ "ghost", "ghostblink" }, "", "Like blink, but sends you back to where you started (toggle)", "lag teleport spoof position", function()
	if state.blink then blinkOff() else blinkOn(true) end
end)
def({ "unblink", "unghost" }, "", "Turn blink / ghost off (either name works for both); also frees you if a blink went wrong", "lag spoof position ghost", function()
	if state.blink then return blinkOff() end
	-- nothing to turn off: make sure a failed blink did not leave you frozen or looking at nothing
	resetHook(false)
	for _, k in ipairs(BLINK_LOCKS) do ctx.disconnect(k) end
	local r, h = ctx.root(), ctx.hum()
	if r and r.Anchored and not state.selfFrozen and not state.parked then r.Anchored = false end
	if h then workspace.CurrentCamera.CameraSubject = h end
end)

-- ===== NAMES: driven by your Name Spoofer component (getgenv().NameSpoof) =====
-- The component keeps its "other players" names in a constant, so before running it the names from Module Cfg
-- (comma separated) are written into that constant, and it starts switched off.
local function spoofer() return env.NameSpoof end
local function loadSpoofer()
	if spoofer() and not state.spoofStale then return spoofer() end
	if spoofer() and spoofer().Destroy then pcall(spoofer().Destroy) end
	local url
	for _, g in ipairs(GITHUB) do
		if g.name == "Name Spoofer" then url = g.url end
	end
	local body, err = url and ctx.fetch(url)
	if not body then ctx.notify("Name Spoofer: download failed (" .. tostring(err) .. ")"); return nil end
	local list = {}
	for raw in tostring(mod.streamOthers):gmatch("[^,]+") do
		local n = raw:match("^%s*(.-)%s*$")
		if n ~= "" then list[#list + 1] = string.format("%q", n) end
	end
	if #list == 0 then list[1] = '"Player"' end
	body = body:gsub("local OTHER_NAMES = %b{}", function() return "local OTHER_NAMES = {" .. table.concat(list, ", ") .. "}" end, 1)
	body = body:gsub("local ENABLED = %a+", function() return "local ENABLED = false" end, 1)
	body = body:gsub("local SPOOF_OTHERS = %a+", function() return "local SPOOF_OTHERS = false" end, 1)
	if not HAS_LOAD then ctx.notify("Name Spoofer needs loadstring (this executor has none)"); return nil end
	local fn, e = loadstring(body)
	if not fn then ctx.notify("Name Spoofer: " .. tostring(e)); return nil end
	local ok, e2 = pcall(fn)
	if not ok then ctx.notify("Name Spoofer error: " .. tostring(e2)); return nil end
	state.spoofStale = false
	return spoofer()
end
function ctx.reloadSpoofer() -- Module Cfg calls this when the streamer names change
	if spoofer() then state.spoofStale = true end
	if ctx.streamOthersOn and ctx.streamOthersOn() then ctx.streamOthers(false); ctx.streamOthers(true) end
end
-- Native "everyone else" half of streamer mode (the component only reliably renames you): other players get the names
-- from Module Cfg on their Player / Humanoid display names, and every text label in CoreGui / PlayerGui (leaderboard,
-- chat, nametags) that shows their real name or display name is rewritten. ;unstreamer puts it all back.
do
	local SO = { on = false, map = {}, real = {}, n = 0, txt = {}, cons = {}, hooked = {} }
	local function alias(p)
		if SO.map[p] then return SO.map[p] end
		local list = {}
		for n in tostring(mod.streamOthers):gmatch("[^,]+") do
			n = n:match("^%s*(.-)%s*$")
			if n ~= "" then list[#list + 1] = n end
		end
		if #list == 0 then list[1] = "Player" end
		local i = SO.n
		SO.n = i + 1
		local a = list[i % #list + 1]
		if i >= #list then a = a .. " " .. (math.floor(i / #list) + 1) end
		SO.map[p], SO.real[p] = a, { p.Name, p.DisplayName }
		return a
	end
	local function scrub(o)
		if o:FindFirstAncestor("KLOSAD") then return end
		local t = o.Text
		SO.set = SO.set or {}
		if t == "" or t == SO.set[o] then return end -- our own rewrite firing Text changed: a real name inside an alias used to rewrite forever
		local new = t
		for p, r in pairs(SO.real) do
			for _, nm in ipairs(r) do
				if #nm >= 3 and SO.map[p] and new:find(nm, 1, true) then
					new = new:gsub((nm:gsub("%p", "%%%0")), (SO.map[p]:gsub("%%", "%%%%")))
				end
			end
		end
		if new ~= t then
			SO.txt[o], SO.set[o] = t, new -- the latest original, so ;unstreamer restores current text
			o.Text = new
		else
			SO.txt[o], SO.set[o] = nil, nil
		end
	end
	local function hook(o)
		if not (o:IsA("TextLabel") or o:IsA("TextButton")) then return end
		scrub(o)
		if SO.hooked[o] then return end
		SO.hooked[o] = true
		SO.cons[#SO.cons + 1] = o:GetPropertyChangedSignal("Text"):Connect(function() scrub(o) end)
	end
	local function roots()
		local r = {}
		local ok, cg = pcall(function() return game:GetService("CoreGui") end)
		if ok and cg then r[#r + 1] = cg end
		local pg = lp:FindFirstChildOfClass("PlayerGui")
		if pg then r[#r + 1] = pg end
		return r
	end
	local function scan()
		for _, root in ipairs(roots()) do
			local ok, list = pcall(function() return root:GetDescendants() end)
			if ok then
				for i, o in ipairs(list) do
					if SO.on then pcall(hook, o) end
					if i % 400 == 0 then task.wait() end
				end
			end
		end
	end
	local function apply(p)
		if p == lp then return end
		local a = alias(p)
		pcall(function() p.DisplayName = a end)
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h then pcall(function() h.DisplayName = a end) end
	end
	function ctx.streamOthersOn() return SO.on end
	function ctx.streamOthers(on)
		ctx.disconnect("soAdd"); ctx.disconnect("soTick")
		for _, c in ipairs(SO.cons) do c:Disconnect() end
		if SO.on then -- put everything back
			for p, r in pairs(SO.real) do
				pcall(function() p.DisplayName = r[2] end)
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if h then pcall(function() h.DisplayName = r[2] end) end
			end
			for o, t in pairs(SO.txt) do
				if o.Parent then pcall(function() o.Text = t end) end
			end
		end
		SO.on, SO.map, SO.real, SO.n, SO.cons = on and true or false, {}, {}, 0, {}
		SO.txt, SO.hooked = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
		if not on then return end
		for _, p in ipairs(Players:GetPlayers()) do apply(p) end
		ctx.connect("soAdd", Players.PlayerAdded, function(p)
			apply(p)
			task.delay(0.5, scan)
		end)
		local last = 0
		ctx.connect("soTick", RS.Heartbeat, function()
			local t = os.clock()
			if t - last < 2 then return end
			last = t
			for p, a in pairs(SO.map) do
				if not p.Parent then
					SO.map[p], SO.real[p] = nil, nil -- both: scrub indexed map[p] for a real name still listed and errored
				else
					if p.DisplayName ~= a then pcall(function() p.DisplayName = a end) end
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if h and h.DisplayName ~= a then pcall(function() h.DisplayName = a end) end
				end
			end
		end)
		for _, root in ipairs(roots()) do
			SO.cons[#SO.cons + 1] = root.DescendantAdded:Connect(function(o) pcall(hook, o) end)
		end
		task.spawn(scan)
	end
end
def({ "streamer", "streamermode" }, "", "Hide your name and everyone else's (names set in Module Cfg)", "name hide spoof privacy", function()
	local c = loadSpoofer()
	if not c then return end
	c.Name, c.Enabled, c.Others = mod.streamMe, true, false
	ctx.streamOthers(true)
end)
def({ "unstreamer", "unstreamermode" }, "", "Turn streamer mode off", "name hide spoof privacy", function()
	ctx.streamOthers(false)
	local c = spoofer()
	if c then c.Enabled, c.Others = false, false end
end)
def({ "name", "spoof" }, "<name>", "Spoof your own name", "name hide spoof", function(...)
	local n = table.concat({ ... }, " ")
	if n == "" then return ctx.notify("Usage: name <name>") end
	local c = loadSpoofer()
	if not c then return end
	c.Name, c.Enabled, c.Others = n, true, false
end)
def({ "unname", "unspoof" }, "", "Stop spoofing your name", "name spoof", function()
	local c = spoofer()
	if c then c.Enabled, c.Others = false, false end
end)

-- ===== SERVER REGIONS: ;region and the Servers tab =====
-- A server's region is where its public IP is. join-game-instance (Roblox client User-Agent, logged in) returns that IP, a batch lookup turns it into a city,
-- TeleportToPlaceInstance joins. Servers are checked 4 at a time and cached for the session, the lookup is one request per 12 servers.
local SRV = { byId = {}, ip = {}, busy = false, stop = false }
ctx.SRV = SRV
do
	local csrf
	local G = (getgenv and getgenv()) or _G
	local function jdec(s) local ok, v = pcall(S.HttpService.JSONDecode, S.HttpService, s); return ok and v or nil end
	local function hdr(res, name)
		for k, v in pairs(res.Headers or {}) do if tostring(k):lower() == name then return v end end
	end
	local function cookie() -- only used when the executor's request does not already send your login
		for _, n in ipairs({ "getrbxcookie", "get_roblox_cookie", "getrobloxcookie", "getcookie" }) do
			if type(G[n]) == "function" then
				local ok, c = pcall(G[n])
				if ok and type(c) == "string" and #c > 20 then return c end
			end
		end
	end
	-- three ways to reach gamejoin with your login, the first one that works is remembered (SRV.mode):
	-- internal = the engine's own request (carries your session), api = HttpRbxApiService, request = the executor's request with a cookie
	local URL = "https://gamejoin.roblox.com/v1/join-game-instance"
	local function viaInternal(body)
		pcall(function() if setthreadidentity then setthreadidentity(8) end end) -- RequestInternal needs a high identity
		local res
		for _ = 1, 2 do
			res = nil
			local ok, rq = pcall(function()
				return S.HttpService:RequestInternal({ Url = URL, Method = "POST", Headers = { ["Content-Type"] = "application/json", ["x-csrf-token"] = csrf }, Body = body })
			end)
			if not (ok and rq) then return nil, "RequestInternal blocked: " .. tostring(rq):sub(1, 90) end
			local okS, errS = pcall(function() rq:Start(function(_, r) res = r or false end) end)
			if not okS then return nil, "Start failed: " .. tostring(errS):sub(1, 90) end
			local t = os.clock()
			while res == nil and os.clock() - t < 10 do task.wait(0.05) end
			if type(res) ~= "table" then return nil, "no answer in 10 s" end
			if res.StatusCode == 403 and hdr(res, "x-csrf-token") then csrf = hdr(res, "x-csrf-token") else break end
		end
		return { StatusCode = res.StatusCode, Body = res.Body }
	end
	local function viaApi(body)
		local ok, out = pcall(function()
			return game:GetService("HttpRbxApiService"):PostAsyncFullUrl(URL, body, Enum.ThrottlingPriority.Default, Enum.HttpContentType.ApplicationJson)
		end)
		if ok and type(out) == "string" then return { StatusCode = 200, Body = out } end
		return nil, "HttpRbxApiService: " .. tostring(out):sub(1, 90)
	end
	-- executors differ on whether they honour the Cookie header, the Cookies field or both, so try each and remember the one Roblox accepts (SRV.how)
	local HOW = { "both", "header", "table" }
	local function send(o, how, c)
		o.Headers = o.Headers or {}
		o.Headers["User-Agent"] = "Roblox/WinInet"
		if how ~= "table" then o.Headers.Cookie = ".ROBLOSECURITY=" .. c end
		if how ~= "header" then o.Cookies = { [".ROBLOSECURITY"] = c } end
		local ok, r = pcall(request, o)
		if ok and type(r) == "table" then return r end
	end
	local function viaRequest(body)
		SRV.cookie = SRV.cookie or cookie()
		if not SRV.cookie then return nil, "needs your cookie (start region-relay.py)" end
		local res
		for _, how in ipairs(SRV.how and { SRV.how } or HOW) do
			for _ = 1, 2 do
				res = send({ Url = URL, Method = "POST", Body = body, Headers = { ["Content-Type"] = "application/json", Referer = "https://www.roblox.com/", Origin = "https://www.roblox.com", ["x-csrf-token"] = csrf } }, how, SRV.cookie)
				if not res then return nil end
				if res.StatusCode == 403 and hdr(res, "x-csrf-token") then csrf = hdr(res, "x-csrf-token") else break end
			end
			if res.StatusCode ~= 401 then SRV.how = how; break end
		end
		return res
	end
	local function authCheck() -- bad cookie, or a cookie the executor never sent? status per way of attaching it, and what the executor really sends
		local c, out = tostring(SRV.cookie), {}
		for _, how in ipairs(HOW) do
			local r = send({ Url = "https://users.roblox.com/v1/users/authenticated", Method = "GET" }, how, c)
			local b = r and tostring(r.Body) or ""
			out[#out + 1] = how .. "=" .. (r and (tostring(r.StatusCode) .. "/" .. (b:match('"code":(%d+)') or "-") .. "." .. (b:match('"subcode":(%d+)') or "-")) or "fail")
		end
		local e = send({ Url = "https://httpbin.org/headers", Method = "GET" }, "header", "TEST")
		return "cookie check: " .. table.concat(out, " ") .. " | len " .. #c .. (c:find("_|WARNING", 1, true) and "" or " | no _|WARNING prefix")
			.. (e and (tostring(e.Body):find("ROBLOSECURITY=TEST", 1, true) and " | executor sends the Cookie header" or " | executor DROPS the Cookie header") or " | echo test failed")
	end
	local function viaRelay(body) -- region-relay.py on this PC does the gamejoin call with your cookie (proper cookie + csrf); nil when it is not running
		local ok, r = pcall(request, { Url = "http://127.0.0.1:47653/join", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
		SRV.relay = ok and type(r) == "table" and tonumber(r.StatusCode) ~= nil -- false = region-relay.py is not running (Home shows "Relay inactive")
		if SRV.relay then return { StatusCode = r.StatusCode, Body = r.Body } end
	end
	local MODES, ORDER = { relay = viaRelay, internal = viaInternal, api = viaApi, request = viaRequest }, { "relay", "internal", "api", "request" }
	local function resolve(placeId, jobId)
		local body = S.HttpService:JSONEncode({ placeId = placeId, isTeleport = false, gameId = jobId, gameJoinAttemptId = S.HttpService:GenerateGUID(false) })
		local notes = {}
		for _, m in ipairs(SRV.mode and { SRV.mode } or ORDER) do
			local res, why = MODES[m](body)
			if not res then
				notes[#notes + 1] = m .. ": " .. (why or "unavailable")
			else
				if res.StatusCode == 429 then return nil, "rate" end
				if res.StatusCode == 200 then
					local d = jdec(res.Body)
					local js = d and d.joinScript
					local ep = js and js.UdmuxEndpoints and js.UdmuxEndpoints[1]
					local ip = (ep and ep.Address) or (js and js.MachineAddress)
					if type(ip) == "string" and not ip:match("^10%.") then
						SRV.mode = m
						SRV.byId[jobId] = { ip = ip, t = os.time() }
						return SRV.byId[jobId]
					end
					-- the relay answers as your account, so a refused join (status 12) is that account's own answer. Say the one thing that can be
					-- fixed instead of stacking it with the executor modes that cannot talk to gamejoin at all ("dangerous call").
					if m == "relay" and d and d.status and d.status ~= 2 and not d.joinScript then
						local why = tostring(d.message or "")
						if why:lower():find("maturity", 1, true) then
							return nil, "the relay account cannot join this experience (content maturity setting). Set Content maturity on that account (Roblox Settings) or run region-relay.py with an account that can join it"
						end
						return nil, "Roblox refused the join for the relay account: " .. (why ~= "" and why or ("status " .. tostring(d.status)))
					end
					-- a reply with a joinScript can carry a login ticket, so the raw body is only shown when there is none
					local raw = (d and d.joinScript) and "" or (" | status " .. tostring(d and d.status) .. " " .. (tostring(res.Body or ""):gsub("%s+", " ")):sub(1, 160))
					notes[#notes + 1] = m .. ": " .. ((d and d.message) or "reply has no server address") .. raw
				else
					local extra = ((tostring(res.Body or ""):gsub("%s+", " "))):sub(1, 90)
					if m == "request" and res.StatusCode == 401 then
						SRV.authNote = SRV.authNote or authCheck()
						extra = extra .. " | " .. SRV.authNote .. (csrf and "" or " | no csrf token received")
					end
					notes[#notes + 1] = m .. ": HTTP " .. tostring(res.StatusCode) .. " " .. extra
				end
			end
		end
		SRV.mode = nil
		return nil, table.concat(notes, " | ")
	end
	-- region lookup helpers, one table (R) so the script's local count does not grow.
	-- R.ST = US state codes; R.N2C = state name -> code. shortcut: DC counts as a state; territories (PR, GU...) come back as countries, so they match by country name
	local R = { ST = { al = "alabama", ak = "alaska", az = "arizona", ar = "arkansas", ca = "california", co = "colorado", ct = "connecticut", de = "delaware", dc = "district of columbia", fl = "florida", ga = "georgia", hi = "hawaii", id = "idaho", il = "illinois", ["in"] = "indiana", ia = "iowa", ks = "kansas", ky = "kentucky", la = "louisiana", me = "maine", md = "maryland", ma = "massachusetts", mi = "michigan", mn = "minnesota", ms = "mississippi", mo = "missouri", mt = "montana", ne = "nebraska", nv = "nevada", nh = "new hampshire", nj = "new jersey", nm = "new mexico", ny = "new york", nc = "north carolina", nd = "north dakota", oh = "ohio", ok = "oklahoma", ["or"] = "oregon", pa = "pennsylvania", ri = "rhode island", sc = "south carolina", sd = "south dakota", tn = "tennessee", tx = "texas", ut = "utah", vt = "vermont", va = "virginia", wa = "washington", wv = "west virginia", wi = "wisconsin", wy = "wyoming" },
		N2C = { ["washington dc"] = "DC", ["washington d c"] = "DC" }, CLASH = {},
		-- names people type that the lookup spells differently -> country code
		ALIAS = { usa = "us", uk = "gb", ["u s"] = "us", ["u s a"] = "us", america = "us", ["united states of america"] = "us", britain = "gb", ["great britain"] = "gb", uae = "ae", emirates = "ae", holland = "nl", ["czech republic"] = "cz", czechia = "cz", turkey = "tr", turkiye = "tr", ["ivory coast"] = "ci", burma = "mm", swaziland = "sz", eswatini = "sz", macedonia = "mk", ["north macedonia"] = "mk", ["viet nam"] = "vn", ["cape verde"] = "cv", ["east timor"] = "tl", ["republic of korea"] = "kr", ["hong kong sar"] = "hk" }, FOLD = {} }
	for c, n in pairs(R.ST) do R.N2C[n] = c:upper() end
	-- state codes that are also country codes (CA = Canada): a bare "ca" stays the country, the state is "us-ca"
	for c in ("AL AR AZ CA CO DE GA ID IL IN KY LA MA MD ME MN MO MS MT NC NE PA SC SD TN VA"):gmatch("%a+") do R.CLASH[c:lower()] = true end
	-- UTF-8 Latin-1 letters (second byte after \195) -> plain letter, so "São Paulo" = "sao paulo"
	for ch, sp in pairs({ a = { 128, 133, 160, 165 }, c = { 135, 135, 167, 167 }, e = { 136, 139, 168, 171 }, i = { 140, 143, 172, 175 }, n = { 145, 145, 177, 177 }, o = { 146, 150, 152, 152, 178, 182, 184, 184 }, u = { 153, 156, 185, 188 }, y = { 157, 157, 189, 189, 191, 191 } }) do
		for k = 1, #sp, 2 do for b = sp[k], sp[k + 1] do R.FOLD[string.char(b)] = ch end end
	end
	function R.norm(s) -- lowercase, no accents, punctuation = space: "Washington, D.C." -> "washington d c"
		s = tostring(s):lower():gsub("\195([\128-\191])", R.FOLD):gsub("[^%w%s]", " "):gsub("%s+", " ")
		return (s:gsub("^ ", ""):gsub(" $", ""))
	end
	SRV.R = R
	local function put(r, ip)
		if not r or not r.city or r.city == "" then return end
		local cc, region, country = r.countryCode or r.country_code or "", r.regionName or r.region or "", r.country or ""
		local st = tostring(r.region_code or (type(r.region) == "string" and #r.region <= 3 and r.region) or ""):upper() -- ip-api sends the code as region, ipwho.is as region_code
		if cc:upper() == "US" and st == "" then st = R.N2C[R.norm(region)] or "" end
		SRV.ip[ip] = { label = r.city .. ", " .. (cc:upper() == "US" and st ~= "" and st or cc), cc = cc:upper(), st = st, cont = (r.continentCode or r.continent_code or ""):upper(), t = os.time(),
			key = R.norm(r.city .. " " .. region .. " " .. country .. " " .. cc .. " " .. (r.continent or "")) }
	end
	local function geo(ips) -- one batch request; per IP fallback over https
		local q = {}
		for _, ip in ipairs(ips) do q[#q + 1] = { query = ip, fields = "status,country,countryCode,region,regionName,city,query,continent,continentCode" } end
		local ok, res = pcall(request, { Url = "http://ip-api.com/batch", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = S.HttpService:JSONEncode(q) })
		local arr = ok and res and res.StatusCode == 200 and jdec(res.Body)
		if arr then
			for _, r in ipairs(arr) do if r.status == "success" then put(r, r.query) end end
			return true
		end
		for _, ip in ipairs(ips) do
			local body = ctx.fetch("https://ipwho.is/" .. ip)
			local r = body and jdec(body)
			if r and r.success then put(r, ip) end
		end
		return next(SRV.ip) ~= nil
	end

	-- persistent cache (KLOSAD/servers.json): server id -> { ip, scan time } and ip -> region + lookup time, so a rejoin or re-exec does not rescan.
	-- Several clients (alts) share the file, so every save first merges what the others wrote instead of overwriting it.
	local FILE, TTL, IPTTL = DIR .. "/servers.json", 6 * 3600, 14 * 86400 -- shortcut: servers close on their own, so ids older than 6 h are dropped (raise TTL if you scan rarely); an IP keeps its place 14 days. A cache from before the state update has no lookup time and is looked up again
	function SRV.load()
		if not (HAS_FS and isfile and isfile(FILE)) then return end
		local okR, raw = pcall(readfile, FILE)
		local d, now = okR and jdec(raw), os.time()
		if type(d) ~= "table" then return end
		for id, e in pairs(d.ids or {}) do
			if type(e) == "table" and type(e.ip) == "string" and type(e.t) == "number" and now - e.t < TTL and not SRV.byId[id] then SRV.byId[id] = e end
		end
		for ip, r in pairs(d.ips or {}) do
			if type(r) == "table" and r.label and r.key and r.cont and type(r.t) == "number" and now - r.t < IPTTL and not SRV.ip[ip] then SRV.ip[ip] = r end
		end
	end
	function SRV.save()
		if not (HAS_FS and writefile) then return end
		SRV.load()
		local ids, ips, now = {}, {}, os.time()
		for id, e in pairs(SRV.byId) do if e.ip and e.t and now - e.t < TTL then ids[id] = e end end
		for ip, r in pairs(SRV.ip) do if r.t and now - r.t < IPTTL then ips[ip] = r end end
		local ok, err = pcall(function()
			if not isfolder(DIR) then makefolder(DIR) end
			writefile(FILE, S.HttpService:JSONEncode({ ids = ids, ips = ips }))
		end)
		if not ok and not SRV.saveWarned then SRV.saveWarned = true; ctx.notify("Region cache not saved: " .. tostring(err), 8) end
	end
	pcall(function() SRV.load(); SRV.loaded = 0; for _ in pairs(SRV.byId) do SRV.loaded = SRV.loaded + 1 end end)
	function SRV.running() return SRV.busy and os.clock() - (SRV.beat or 0) < 90 end -- a scan that died leaves busy set; 90 s without progress means it is dead and a new scan may start
	function SRV.region(id) local e = SRV.byId[id]; return e and SRV.ip[e.ip] end
	function SRV.match(id, q)
		local r = SRV.region(id)
		if not r then return false end
		q = R.norm(q); q = R.ALIAS[q] or q
		local us = q:match("^us (%a%a)$") -- "us-tx" / "us tx": that state only
		if us then return r.cc == "US" and r.st == us:upper() end
		local code = R.N2C[q] -- a full state name is that state only: "virginia" is not "west virginia"
		if code and r.cc == "US" then return r.st == code end
		if #q <= 2 then -- codes: country, continent, or a state code that is not also a country code. "us", "eu", "as" are not a piece of a name ("us" is inside "australia")
			local c = q:upper()
			return r.cc == c or r.cont == c or (r.cc == "US" and r.st == c and not R.CLASH[q])
		end
		return (" " .. r.key .. " "):find(" " .. q .. " ", 1, true) ~= nil -- whole words: "india" is not "indiana" (a partial word like "frank" no longer matches)
	end
	function SRV.list(placeId) -- follows the page cursor (up to 10 pages); Roblox often sends fewer than 100 servers per page while more pages exist
		local out, cursor = {}, nil
		for _ = 1, 10 do
			local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true%s"):format(placeId, cursor and ("&cursor=" .. cursor) or "")
			local body, err = ctx.fetch(url)
			local d = body and jdec(body)
			if not (d and d.data) then return out, err or "bad reply" end
			for _, s in ipairs(d.data) do out[#out + 1] = s end
			cursor = d.nextPageCursor
			if not cursor then break end
			task.wait(0.3) -- spaced out so the list call itself does not hit the rate limit
		end
		return out
	end
	-- checks the servers in chunks of 12 (4 at a time); onChunk(chunk) after each chunk, return true to stop; onChunk(nil) when finished
	function SRV.scan(placeId, servers, onChunk)
		if SRV.running() then return false end
		SRV.busy, SRV.stop, SRV.err, SRV.okN, SRV.failN, SRV.beat = true, false, nil, 0, 0, os.clock()
		-- the cap counts Roblox join requests (new servers only); servers already cached cost none, and the IP lookup is not Roblox
		local left, use = math.clamp(tonumber(cfg.srvMax) or 50, 1, 100), {}
		for _, s in ipairs(servers) do
			if (SRV.byId[s.id] and SRV.byId[s.id].ip) or left > 0 then
				if not (SRV.byId[s.id] and SRV.byId[s.id].ip) then left = left - 1 end
				use[#use + 1] = s
			end
		end
		servers = use
		task.spawn(function()
			local i = 1
			while i <= #servers and not SRV.stop and S.alive do
				local chunk = {}
				for j = i, math.min(i + 11, #servers) do chunk[#chunk + 1] = servers[j] end
				i = i + 12
				local nxt, running = 1, 0
				for _ = 1, 4 do
					running = running + 1
					task.spawn(function()
						while not SRV.stop do
							local s = chunk[nxt]
							if not s then break end
							nxt = nxt + 1
							if not (SRV.byId[s.id] and SRV.byId[s.id].ip) then
								local e, why
								for try = 1, 3 do
									local ok, a, b = pcall(resolve, placeId, s.id) -- an error here used to kill the worker, leave the scan hanging and block every later scan
									if ok then e, why = a, b else e, why = nil, tostring(a) end
									SRV.beat = os.clock()
									if why ~= "rate" or SRV.stop then break end
									task.wait(3 * try) -- rate limited: back off and retry this server instead of ending the whole scan
								end
								if e then
									SRV.okN = SRV.okN + 1
								else
									SRV.failN = SRV.failN + 1
									if why == "rate" or (SRV.okN == 0 and SRV.failN >= 4) then
										SRV.err = why == "rate" and "Roblox rate limit, try again in a minute" or why
										SRV.stop = true
									end
								end
								task.wait(0.2)
							end
						end
						running = running - 1
					end)
				end
				while running > 0 do task.wait(0.05) end
				local need, seen = {}, {}
				for _, s in ipairs(chunk) do
					local e = SRV.byId[s.id]
					if e and not SRV.ip[e.ip] and not seen[e.ip] then seen[e.ip] = true; need[#need + 1] = e.ip end
				end
				if #need > 0 and not geo(need) then SRV.err = SRV.err or "IP lookup failed (ip-api.com / ipwho.is)"; SRV.stop = true end
				SRV.save() -- every chunk, so a join / teleport / re-exec in the middle of a scan keeps what was found
				if onChunk and onChunk(chunk) then break end
			end
			SRV.busy = false
			if onChunk then onChunk(nil) end
		end)
		return true
	end
	-- joining keeps retrying while the server is full, with no "server is full" popup (Roblox's own error prompt is held back while it runs).
	-- SRV.joining = { id } while it runs; the Servers tab turns that server's Join button into Cancel (SRV.onJoin redraws it)
	function SRV.cancelJoin(quiet)
		local j = SRV.joining
		if not j then return end
		j.stop, SRV.joining = true, nil
		for _, c in ipairs(j.conns) do pcall(function() c:Disconnect() end) end
		pcall(function() if j.prompt and j.prompt.Parent then j.prompt.Enabled = j.was end end)
		if not quiet then ctx.notify("Join cancelled", 3) end
		if SRV.onJoin then SRV.onJoin() end
	end
	-- ids (optional, id is its first entry): a hop. A server that is full or gone is skipped and the next one is tried, instead of retrying the same one
	function SRV.join(placeId, id, ids)
		SRV.save()
		SRV.cancelJoin(true) -- joining another server replaces the attempt that is running
		local TS, GS = S.TeleportService, S.GuiService
		local j = { id = id, stop = false, conns = {}, res = nil }
		SRV.joining = j
		pcall(function()
			j.prompt = S.CoreGui:FindFirstChild("RobloxPromptGui")
			if j.prompt then j.was = j.prompt.Enabled; j.prompt.Enabled = false end
		end)
		local function hush() pcall(function() GS:ClearError() end) end
		j.conns[1] = TS.TeleportInitFailed:Connect(function(_, res) j.res = res; hush() end)
		j.conns[2] = GS.ErrorMessageChanged:Connect(hush)
		j.conns[3] = lp.OnTeleport:Connect(function(st) if st == Enum.TeleportState.InProgress then j.going = true end end)
		ctx.notify(ids and "Server hop: looking for a server with room..." or "Joining server... it keeps retrying if it is full. Press Cancel to stop", 5)
		if SRV.onJoin then SRV.onJoin() end
		task.spawn(function()
			local errs, fatal, at = 0, nil, 1
			while not j.stop and SRV.joining == j and S.alive do
				j.res, j.going = nil, false
				local ok, err = pcall(function() TS:TeleportToPlaceInstance(placeId, id, lp) end)
				local pause = 2
				if ok then
					errs = 0
					local t = os.clock()
					while not j.stop and j.res == nil and os.clock() - t < (j.going and 60 or 12) do task.wait(0.1) end
					local r = j.res
					if r == Enum.TeleportResult.Flooded then pause = 5
					elseif ids and not j.stop and r ~= Enum.TeleportResult.IsTeleporting then
						if r == nil then pcall(function() TS:TeleportCancel() end) end -- Roblox can wait on a full server for minutes without an answer
						at, pause = at + 1, 1
						id = ids[at]
						if id then
							j.id = id
							ctx.notify(("Server full, trying the next one (%d / %d)"):format(at, #ids), 2)
							if SRV.onJoin then SRV.onJoin() end
						else
							fatal = "Every server was full. Try again in a moment"
						end
					elseif r == Enum.TeleportResult.GameEnded or r == Enum.TeleportResult.GameNotFound then fatal = "That server no longer exists"
					elseif r == Enum.TeleportResult.Unauthorized then fatal = "You are not allowed to join that server"
					elseif r == nil then pause = 3 end -- no answer: the teleport is probably still going
				else
					errs = errs + 1
					if errs >= 8 then fatal = "Teleport failed: " .. tostring(err) end
				end
				if fatal then break end
				local t2 = os.clock()
				while not j.stop and os.clock() - t2 < pause do task.wait(0.1) end
			end
			if fatal and SRV.joining == j then
				SRV.cancelJoin(true)
				ctx.notify(fatal, 5)
			end
		end)
	end
	-- this server's public IP from the Roblox client log (the lines the RobloxServerInfo tool reads): no request and no login needed.
	-- shortcut: needs an executor whose readfile / listfiles can go up out of workspace (../), several clients = the newest log wins, and right after a hop inside the same place the log can still name the old server for a moment, when to upgrade: ask the executor for its own log path
	function SRV.logIp()
		if not (listfiles and readfile) then return nil end
		for depth = 1, 5 do
			local ok, files = pcall(listfiles, ("../"):rep(depth) .. "Roblox/logs")
			local logs = {}
			for _, f in ipairs(ok and type(files) == "table" and files or {}) do
				if f:lower():find("player", 1, true) and f:sub(-8) == "last.log" then logs[#logs + 1] = f end
			end
			table.sort(logs, function(a, b) return a > b end) -- the file name carries the start time
			for _, f in ipairs(logs) do
				local okR, body = pcall(readfile, f)
				if okR and type(body) == "string" then
					local pid, ip
					for p in body:gmatch("placeid:(%d+), join_time") do pid = p end
					for _, pat in ipairs({ "UDMUX Address = ([%d%.]+), Port", "serverId: ([%d%.]+)|%d+", "Creating connection to ([%d%.]+):%d+" }) do
						for a in body:gmatch(pat) do ip = a end
						if ip then break end
					end
					if ip and not ip:match("^10%.") and (not pid or pid == tostring(game.PlaceId)) then return ip end
				end
			end
		end
	end
	-- this server's own region (Home tab): the client log, else the cache / one gamejoin lookup of this JobId. Returns the label, or nil + why
	function SRV.here()
		local id = game.JobId
		if id == "" then return nil, "no job id" end
		local e = SRV.byId[id]
		if not (e and e.ip) then
			local ip = SRV.logIp() -- not stored in byId: a stale log must never stick to this job id
			if ip then
				e = { ip = ip }
			else
				local r, why = resolve(game.PlaceId, id)
				if not r then return nil, why end
				e = r
			end
		end
		if not SRV.ip[e.ip] and not geo({ e.ip }) then return nil, "IP lookup failed" end
		SRV.save()
		local rg = SRV.ip[e.ip]
		return rg and rg.label
	end
	-- first server that matches and has room
	function SRV.find(servers, q)
		for _, s in ipairs(servers) do
			if s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 1) and SRV.match(s.id, q) then return s end
		end
	end
end
def({ "region", "joinregion" }, "<region>", "Join a server in a region: city, country or code (singapore, de, texas, us-tx, frankfurt, us). Checks servers 4 at a time and joins the first match with room", "server region location ping hop join", function(...)
	local q = table.concat({ ... }, " ") -- "new york" arrives as two arguments
	if q == "" then return ctx.notify("Usage: region <city / country / code>") end
	q = q:lower()
	local pid = game.PlaceId
	ctx.notify("Looking for a server in " .. q .. "...", 4)
	local list, err = SRV.list(pid, 2)
	if #list == 0 then return ctx.notify("Server list failed: " .. tostring(err), 5) end
	local hit = SRV.find(list, q)
	if hit then return SRV.join(pid, hit.id) end
	local found = false
	if not SRV.scan(pid, list, function(chunk)
		if not chunk then
			if not found then ctx.notify(SRV.err or ("No server with room in '" .. q .. "' among " .. #list .. " checked"), 6) end
			return
		end
		local s = SRV.find(chunk, q)
		if s then found = true; SRV.stop = true; SRV.join(pid, s.id); return true end
	end) then ctx.notify("A region scan is already running", 4) end
end)

-- ;serverhop <region> / ;scanregions / ;serverbrowser: work on the cache the scans fill, nothing here scans by itself
function SRV.hop(q)
	q = q:lower()
	local pid = game.PlaceId
	local list, err = SRV.list(pid, 1)
	if #list == 0 then return ctx.notify("Server list failed: " .. tostring(err), 5) end
	local hits, ids = {}, {}
	for _, s in ipairs(list) do
		if s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 1) and SRV.match(s.id, q) then hits[#hits + 1] = s end
	end
	if #hits == 0 then return ctx.notify("No scanned server in '" .. q .. "'. Run ;scanregions first", 5) end
	table.sort(hits, function(a, b) return (a.ping or 9e9) < (b.ping or 9e9) end)
	for i, s in ipairs(hits) do ids[i] = s.id end
	SRV.join(pid, ids[1], ids)
end
def({ "scanregions", "scanservers" }, "", "Scan the regions of this game's public servers (up to Preferences > Servers to scan); saved for ;serverhop and the Servers tab. Good for autostart", "server region scan ping", function()
	local pid = game.PlaceId
	local list, err = SRV.list(pid, 1)
	if #list == 0 then return ctx.notify("Server list failed: " .. tostring(err), 5) end
	if not SRV.scan(pid, list, function(chunk)
		if not chunk then ctx.notify(SRV.err or ("Region scan done: " .. SRV.okN .. " new servers checked"), 5) end
	end) then ctx.notify("A region scan is already running", 4) end
end)
def({ "serverbrowser", "server", "servers" }, "", "Open the server browser (Servers tab)", "server region list join", function() ctx.openTab("Servers") end)
def({ "leave", "leavegame" }, "", "Leave the game (closes the Roblox client)", "exit quit shutdown disconnect close", function() game:Shutdown() end)

-- ===== VOICE: listen / unlisten (same routing as the Players page button), nostereo / stereo =====
def({ "listen" }, "<player>", "Listen to a player's voice chat from anywhere (the game's own voice from them is muted for you)", "voice vc audio hear", function(q)
	if not q or q == "" then return ctx.notify("Usage: listen <player>") end
	local p = ctx.findPlayer(q)
	if not p then return end
	local ok, why = ctx.setListen(p.UserId, true)
	ctx.notify(ok and ("Listening to " .. p.Name) or why, ok and 3 or 5)
end)
def({ "unlisten" }, "[player]", "Stop listening to a player's voice chat (no name = stop all)", "voice vc audio hear", function(q)
	if not q or q == "" then
		local n = 0
		for uid in pairs(state.listen) do ctx.setListen(uid, false); n = n + 1 end
		return ctx.notify(n > 0 and "Stopped listening to everyone" or "You weren't listening to anyone")
	end
	local p = ctx.findPlayer(q)
	if not p then return end
	ctx.setListen(p.UserId, false)
	ctx.notify("Stopped listening to " .. p.Name)
end)



-- nostereo: every Wire AudioListener -> AudioDeviceOutput gets a Mono -> Stereo mixer pair in between, so the sound is
-- downmixed to one channel (centered) while the emitter distance volume stays. ;stereo points the wires back.
do
	local NS = { on = false, rec = {}, cons = {} }
	local function undo(w, r)
		NS.rec[w] = nil
		pcall(function() if w.Parent then w.TargetInstance = r.out end end)
		pcall(function() r.mono:Destroy() end)
		pcall(function() r.st:Destroy() end)
	end
	local function try(w)
		if not NS.on or NS.rec[w] or not w.Parent then return end
		local src, dst = w.SourceInstance, w.TargetInstance
		if not (src and dst and src:IsA("AudioListener") and dst:IsA("AudioDeviceOutput")) or dst.Name == "_klListen" then return end
		local ok = pcall(function()
			local mono = Instance.new("AudioChannelMixer")
			mono.Name, mono.Layout, mono.Parent = "_klNS", Enum.AudioChannelLayout.Mono, S.SoundService
			local st = Instance.new("AudioChannelMixer")
			st.Name, st.Layout, st.Parent = "_klNS", Enum.AudioChannelLayout.Stereo, S.SoundService
			local a, b = Instance.new("Wire"), Instance.new("Wire")
			a.SourceInstance, a.TargetInstance, a.Parent = mono, st, mono
			b.SourceInstance, b.TargetInstance, b.Parent = st, dst, st
			NS.rec[w] = { out = dst, mono = mono, st = st }
			w.TargetInstance = mono
		end)
		if not ok and NS.rec[w] then undo(w, NS.rec[w]) end
	end
	function ctx.noStereo(on)
		for _, c in ipairs(NS.cons) do c:Disconnect() end
		NS.cons = {}
		NS.on = on and true or false
		for w, r in pairs(NS.rec) do undo(w, r) end
		if not on then return true end
		local roots = { S.Players, S.SoundService, workspace }
		for _, root in ipairs(roots) do
			NS.cons[#NS.cons + 1] = root.DescendantAdded:Connect(function(o)
				if o:IsA("Wire") then task.delay(0.2, try, o) end
			end)
		end
		task.spawn(function()
			for _, root in ipairs(roots) do
				local ok, list = pcall(function() return root:GetDescendants() end)
				if ok then
					for i, o in ipairs(list) do
						if o:IsA("Wire") then try(o) end
						if i % 2000 == 0 then task.wait() end
					end
				end
			end
			if NS.on and next(NS.rec) == nil then
				ctx.notify("No proximity voice wires found yet: this game may not use the Audio API for voice. It will apply if they appear.", 6)
			end
		end)
		return true
	end
	def({ "nostereo", "mono" }, "", "Voice chat in mono: everyone centered, proximity volume kept", "voice vc audio stereo pan", function()
		ctx.noStereo(true)
		ctx.notify("Voice chat stereo off")
	end)
	def({ "stereo" }, "", "Back to normal voice chat stereo", "voice vc audio stereo pan", function()
		ctx.noStereo(false)
		ctx.notify("Voice chat stereo on")
	end)
end

-- ===== AUDIO: re-scan mic / speaker drivers =====
-- Asking the engine for its device list again makes it re-enumerate the OS drivers; selecting the default afterwards un-sticks "NoSound Driver".
-- shortcut: tries SoundService first, then VoiceChatInternal (names differ per build), when to upgrade: if neither exists on your client, add the AudioDeviceInput route
do
	local function nosound(n) return tostring(n):lower():find("nosound", 1, true) ~= nil end
	local function rescan(svc, get, set) -- returns chosen name, device count; nil if this service can't list devices
		local ok, names, guids, idx = pcall(function() return svc[get](svc) end)
		if not (ok and type(names) == "table" and #names > 0) then return nil end
		local pick = (tonumber(idx) and names[idx]) and idx or 1
		if nosound(names[pick]) then
			for j, n in ipairs(names) do
				if not nosound(n) then pick = j; break end
			end
		end
		pcall(function() svc[set](svc, names[pick], type(guids) == "table" and guids[pick] or "") end)
		return tostring(names[pick]), #names
	end
	def({ "refreshaudio", "refreshdevices" }, "", "Re-scan audio drivers and re-select the default mic and speaker (fixes \"NoSound Driver\")", "audio mic microphone speaker output input driver device voice vc nosound", function()
		local out, bad = {}, false
		for _, k in ipairs({ { "Mic", "GetInputDevices", "SetInputDevice", "GetMicDevices", "SetMicDevice" },
			{ "Speaker", "GetOutputDevices", "SetOutputDevice", "GetSpeakerDevices", "SetSpeakerDevice" } }) do
			local name, n = rescan(S.SoundService, k[2], k[3])
			if not name then name, n = rescan(S.VoiceChatInternal, k[4], k[5]) end
			if name then
				out[#out + 1] = ("%s: %s (%d found)"):format(k[1], name, n)
				if nosound(name) then bad = true end
			end
		end
		if #out == 0 then
			return ctx.notify("Couldn't read the device list from this client. Restart the Windows Audio service (or replug the device), then run this again", 7)
		end
		ctx.notify("Audio re-scanned. " .. table.concat(out, " | ") .. (bad and ". Roblox still only sees NoSound: the driver itself is broken in Windows, fix it there first" or ""), 7)
	end)
end

-- ===== HIDE: a player's avatar and every sound from them, client side only =====
-- Avatar: parts / decals / name tag / effects under their character are made invisible. Sounds: every Sound in their character
-- (footsteps, held guns) is moved into a silent SoundGroup, All of it is put back by ;unhide. Voice and chat are muted too (;mute), ;unhide undoes that.
-- shortcut: only sounds that live inside the character are caught (a sound a game plays from a part elsewhere is not), when to upgrade: tag sounds by nearest hidden character position
do
	local H = {} -- uid -> { rec = { instance -> { prop -> { original } } } }
	local grp
	local function group()
		if not (grp and grp.Parent) then
			grp = Instance.new("SoundGroup")
			grp.Name, grp.Volume, grp.Parent = "_klHide", 0, S.SoundService
		end
		return grp
	end
	local function setp(h, inst, prop, val)
		local ok, old = pcall(function() return inst[prop] end)
		if not ok then return end
		local r = h.rec[inst]
		if not r then r = {}; h.rec[inst] = r end
		if r[prop] == nil then r[prop] = { old } end -- boxed, so an original of nil still counts as stored
		pcall(function() inst[prop] = val end)
	end
	local function cover(h, o)
		if o:IsA("BasePart") then setp(h, o, "LocalTransparencyModifier", 1)
		elseif o:IsA("Decal") or o:IsA("Texture") then setp(h, o, "Transparency", 1)
		elseif o:IsA("BillboardGui") or o:IsA("SurfaceGui") or o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Highlight") then setp(h, o, "Enabled", false)
		elseif o:IsA("Humanoid") then setp(h, o, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
		elseif o:IsA("Sound") then setp(h, o, "SoundGroup", group())
		elseif o:IsA("AudioPlayer") then setp(h, o, "Volume", 0) end
	end
	local Q, qh, qt = {}, 1, 0
	ctx.connect("hideQ", RS.Heartbeat, function() -- parts / sounds added to a hidden character are covered 40 per frame, so a game spawning many cannot stall a frame
		for _ = 1, 40 do
			if qh > qt then
				if qt > 0 then Q, qh, qt = {}, 1, 0 end
				return
			end
			local e = Q[qh]
			Q[qh], qh = nil, qh + 1
			if H[e[3]] == e[1] and e[2].Parent then pcall(cover, e[1], e[2]) end
		end
	end)
	local function watch(p, h)
		local key = "hide_" .. p.UserId
		local function char(c)
			if not c then return end
			for _, o in ipairs(c:GetDescendants()) do cover(h, o) end
			ctx.connect(key .. "d", c.DescendantAdded, function(o) qt = qt + 1; Q[qt] = { h, o, p.UserId } end) -- tools, sounds and accessories added later (covered by hideQ)
		end
		char(p.Character)
		ctx.connect(key, p.CharacterAdded, function(c) task.defer(char, c) end)
	end
	function ctx.isHidden(uid) return H[uid] ~= nil end
	function ctx.hidePlayer(uid, on)
		local h = H[uid]
		if not on then
			if not h then return false end
			H[uid] = nil
			ctx.disconnect("hide_" .. uid); ctx.disconnect("hide_" .. uid .. "d")
			for inst, props in pairs(h.rec) do
				for prop, box in pairs(props) do pcall(function() inst[prop] = box[1] end) end
			end
			if h.muted and state.muted[uid] then ctx.setMuted(uid, false) end -- only if hide muted them
			if not next(H) and grp then pcall(function() grp:Destroy() end); grp = nil end
			state.active.hide = next(H) and true or nil
			return true
		end
		local p = S.Players:GetPlayerByUserId(uid)
		if h or not p or p == lp then return false end
		h = { rec = {} } -- a plain table: weak Instance keys can drop a part that still exists, and ;unhide would leave it invisible
		H[uid] = h
		if not state.muted[uid] then h.muted = true; ctx.setMuted(uid, true) end -- gone for good: voice and chat muted too
		watch(p, h)
		state.active.hide = true
		return true
	end
	ctx.connect("hideLeave", Players.PlayerRemoving, function(p) ctx.hidePlayer(p.UserId, false) end)
	def({ "hide" }, "<player>", "Make a player gone: avatar hidden, every sound from their character silenced, voice and chat muted (;unhide undoes it)", "hide invisible mute footsteps audio avatar gun", function(q)
		if not q then return ctx.notify("Usage: hide <player>") end
		local n = 0
		for _, p in ipairs(ctx.findPlayers(q)) do
			if ctx.hidePlayer(p.UserId, true) then n = n + 1 end
		end
		ctx.notify(n > 0 and ("Hid " .. n .. " player(s)") or "Nobody to hide")
	end)
	def({ "unhide" }, "<player|all>", "Show a hidden player again (no name = everyone)", "hide show visible unmute", function(q)
		local n = 0
		if not q or q:lower() == "all" then
			for uid in pairs(H) do
				if ctx.hidePlayer(uid, false) then n = n + 1 end
			end
		else
			for _, p in ipairs(ctx.findPlayers(q)) do
				if ctx.hidePlayer(p.UserId, false) then n = n + 1 end
			end
		end
		ctx.notify(n > 0 and ("Unhid " .. n .. " player(s)") or "Nobody was hidden")
	end)
end

-- ===== PLACEHOLDER1: a tool that plays an animation while equipped (ported from an Infinite Yield command) =====
-- Fixes vs the original: no global flag, no endless busy loop (it stops on unequip / death / ;unplaceholder1), speed is live from Module Cfg.
do
	local P = {}
	local function stopAnim()
		P.run = nil
		if P.track then pcall(function() P.track:Stop(0) end); P.track = nil end
	end
	local function startAnim()
		local h = ctx.hum()
		if not h then return end
		local token = {}
		P.run = token
		task.spawn(function()
			local r15 = h.RigType == Enum.HumanoidRigType.R15
			local a = Instance.new("Animation")
			a.AnimationId = r15 and "rbxassetid://698251653" or "rbxassetid://72042024"
			local ok, track = pcall(function() return (h:FindFirstChildOfClass("Animator") or h):LoadAnimation(a) end)
			if not ok or not track then return ctx.notify("jerk: couldn't load the animation") end
			if P.run ~= token then return end
			P.track = track
			local lo, hi = 0.6, r15 and 0.7 or 0.65
			track.Priority = Enum.AnimationPriority.Action
			track:Play(0)
			track:AdjustSpeed(0) -- the time position is driven by hand below, so it can run backwards too
			local t, dir = lo, 1
			while P.run == token and S.alive do
				local dt = task.wait()
				t = t + dir * math.max(P.speed or tonumber(mod.ph1Mult) or 1, 0.05) * dt -- base speed 1; the Module Cfg value multiplies it, read live
				if t >= hi then t, dir = hi, -1 elseif t <= lo then t, dir = lo, 1 end
				track.TimePosition = t
			end
			pcall(function() track:Stop(0) end)
		end)
	end
	local function strip()
		stopAnim()
		for _, k in ipairs({ "ph1Eq", "ph1Un", "ph1Died" }) do ctx.disconnect(k) end
		for _, root in ipairs({ lp:FindFirstChildOfClass("Backpack"), ctx.char() }) do
			for _, t in ipairs(root and root:GetChildren() or {}) do
				if t:IsA("Tool") and (t.Name == "Jerk" or t.Name == "Placeholder1") then t:Destroy() end -- "Placeholder1": the tool an older version made
			end
		end
		P.tool = nil
	end
	def({ "jerk", "placeholder1" }, "[animation speed]", "Get the Jerk tool (equip it to play the animation); with a number it spawns with that speed, or changes the speed of the one you have", "tool animation hand gesture speed", function(sp)
		local n = tonumber(sp)
		if sp and not n then return ctx.notify("jerk: the speed has to be a number") end
		local bp, h = lp:FindFirstChildOfClass("Backpack"), ctx.hum()
		if not (bp and h) then return end
		if P.tool and (P.tool.Parent == bp or P.tool.Parent == ctx.char()) then
			if n then P.speed = n; return ctx.notify("jerk speed: " .. n) end
			return ctx.notify("jerk is already in your inventory")
		end
		P.speed = n
		stopAnim() -- a tool left over from before a death can still have a parent (the old character): it is not yours any more, drop its animation first
		local t = Instance.new("Tool")
		t.Name, t.ToolTip, t.RequiresHandle, t.CanBeDropped = "Jerk", "Jerk", false, false
		t.Parent = bp
		P.tool = t
		ctx.connect("ph1Eq", t.Equipped, function() stopAnim(); startAnim() end)
		ctx.connect("ph1Un", t.Unequipped, stopAnim)
		ctx.connect("ph1Died", h.Died, stopAnim)
	end)
	def({ "unjerk", "unplaceholder1" }, "", "Remove the Jerk tool from your inventory", "tool animation remove", strip)
end

-- ===== PLAYER COLLISION =====
do
	local was = setmetatable({}, { __mode = "k" }) -- parts that were solid before we made them walk-through
	local function restore()
		for part in pairs(was) do pcall(function() part.CanCollide = true end) end
		was = setmetatable({}, { __mode = "k" })
	end
	def({ "noplayercollision", "noplayercollide", "nopc", "nopcol", "nopcollide", "noplayercollusion" }, "", "Walk through other players (client side)", "collide collision collusion ghost pass through players", function()
		local function sweep() -- the humanoid / game switches collision back on every frame: set it again right before physics, whatever it reads now
			for _, p in ipairs(Players:GetPlayers()) do
				local c = p ~= lp and p.Character
				for _, part in ipairs(c and c:GetChildren() or {}) do
					if part:IsA("BasePart") then
						if part.CanCollide then was[part] = true end
						part.CanCollide = false
					end
				end
			end
		end
		ctx.connect("noPlayerCol", RS.Stepped, sweep)
		ctx.connect("noPlayerCol2", RS.PreSimulation, sweep)
	end)
	def({ "playercollision", "playercollide", "pc", "pcol", "pcollide", "playercollusion" }, "", "Other players are solid again (undoes ;noplayercollision)", "collide collision collusion players", function()
		ctx.disconnect("noPlayerCol")
		ctx.disconnect("noPlayerCol2")
		restore()
	end)
end

-- ===== ALTS: ;alt / ;all and the Accounts list, through region-relay.py (one relay for every client on this PC) =====
do
	local HS, BASE = S.HttpService, "http://127.0.0.1:47653/alt"
	state.alts = {} -- userId -> info of the OTHER accounts connected to the relay
	local function post(path, t)
		local ok, r = pcall(request, { Url = BASE .. path, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = HS:JSONEncode(t) })
		if ok and type(r) == "table" and r.StatusCode == 200 then
			local ok2, d = pcall(HS.JSONDecode, HS, r.Body)
			if ok2 and type(d) == "table" then return d end
		end
	end
	local sig = ""
	task.spawn(function()
		local fails = 0
		while S.alive do
			local d = post("/ping", { id = tostring(lp.UserId), userId = lp.UserId, name = lp.Name, displayName = lp.DisplayName, placeId = game.PlaceId, jobId = game.JobId })
			if d then
				fails = 0
				local wasMulti = state.multi
				state.pid, state.multi = tonumber(d.you) or state.pid, (tonumber(d.n) or 1) > 1 -- this client's own PID comes from the relay, see owner_pid()
				if wasMulti ~= state.multi then ctx.perfApply() end
				local alts, parts = {}, {}
				for _, a in ipairs(d.alts or {}) do alts[a.userId] = a; parts[#parts + 1] = a.userId .. ":" .. tostring(a.jobId) end
				table.sort(parts)
				local s = table.concat(parts, ",")
				if s ~= sig then sig, state.alts, state.altsRev = s, alts, (state.altsRev or 0) + 1 end
				for _, c in ipairs(d.cmds or {}) do
				if type(c) == "string" and not (c:lower():match("^%s*;?alt%f[%A]") or c:lower():match("^%s*;?all%f[%A]")) then -- never alt inside alt: no loops between clients
					ctx.notify("alt: " .. c)
						task.spawn(ctx.Run, c)
					end
				end
			else
				fails = fails + 1 -- relay not running: back off to every 5 s
				if sig ~= "" then sig, state.alts, state.altsRev = "", {}, (state.altsRev or 0) + 1 end
				if state.multi then state.multi = nil; ctx.perfApply() end -- relay gone: who else is running is unknown again, so the hold stays on (only the trim needs the relay)
			end
			task.wait(fails > 3 and 5 or 1.5)
		end
	end)
	-- LOCAL POSE: zero lag between the clients on this PC. Each one posts its own root CFrame ~20x a second; a pose that comes back for a player
	-- on this PC is written onto that player's root every rendered frame, so on your other client they stand where their own client has them
	-- instead of an interpolation interval behind, and an attach to them is exact. Silent with one client, or with no relay.
	local POSE, meId = {}, tostring(lp.UserId)
	RS:BindToRenderStep("KLPose", Enum.RenderPriority.Last.Value, function()
		if not S.alive then return pcall(function() RS:UnbindFromRenderStep("KLPose") end) end
		local now = os.clock()
		for id, e in pairs(POSE) do
			if now - e.t < 2 then
				local pl = S.Players:GetPlayerByUserId(tonumber(id) or 0)
				local r = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if r then r.CFrame = r.CFrame:Lerp(CFrame.new(table.unpack(e.p)), 0.3) end
			end
		end
	end)
	task.spawn(function()
		while S.alive do
			local r, wait = ctx.root(), 0.5
			if r and state.multi ~= false then
				local d = post("/pose", { id = meId, p = { r.CFrame:GetComponents() } })
				if d then
					local got = {}
					for k, v in pairs(d.poses or {}) do
						if type(v) == "table" and #v == 12 then got[k] = { p = v, t = os.clock() } end
					end
					POSE, wait = got, 0.05
				else
					POSE = {} -- relay gone: back to exactly what the server sends
				end
			elseif not r then
				POSE = {}
			end
			task.wait(wait)
		end
	end)
	-- alt: the OTHER clients run it (you do not); all: every client, this one included. "@name" narrows it to one alt
	local function bcast(withSelf, ...)
		local a = { ... }
		local to = "others"
		if a[1] and a[1]:sub(1, 1) == "@" then to = table.remove(a, 1):sub(2):lower() end
		local text = table.concat(a, " ")
		if text == "" then return ctx.notify("Usage: " .. (withSelf and "all" or "alt") .. " (@altname) <command>") end
		local low = text:lower()
		if low:match("^;?alt%f[%A]") or low:match("^;?all%f[%A]") then return ctx.notify("Not inside alt / all") end
		local d = post("/send", { from = tostring(lp.UserId), to = to, cmd = text })
		if withSelf then task.spawn(ctx.Run, text) end
		if not d then return ctx.notify("The relay does not answer (start region-relay.py)" .. (withSelf and ", ran it here only" or "")) end
		local n = d.sent or 0
		ctx.notify(n > 0 and ("Sent to %d account(s): %s"):format(n, text) or "No other account is connected to the relay")
	end
	def({ "alt", "alts" }, "(@altname) <command>", "Run a command on your OTHER clients (not this one). @name = only that alt, nothing = all of them (needs region-relay.py running)", "alt alts multi instance accounts everywhere execute run", function(...) bcast(false, ...) end)
	def({ "all" }, "(@altname) <command>", "Run a command on this client AND your other clients (needs region-relay.py running)", "alt alts multi instance accounts everywhere execute run every", function(...) bcast(true, ...) end)
	-- while the @alt part is being typed, the bar suggests your connected alts (Tab fills "@name ")
	local function altChoices(i, partial)
		local out = {}
		if i == 1 and partial:sub(1, 1) == "@" then
			for _, a in pairs(state.alts or {}) do
				out[#out + 1] = { text = "@" .. a.name, desc = (a.displayName and a.displayName ~= "") and a.displayName or "" }
			end
		end
		return out
	end
	ctx.Meta.alt.complete, ctx.Meta.all.complete = altChoices, altChoices
end

-- ===== PORTED FROM INFINITE YIELD: commands rOSAD did not have (all client-side, nothing a game can see as a cheat call) =====
do
	def({ "equiptools", "usetools" }, "", "Equip every tool in your backpack", "tools inventory use hold", function()
		local bp, h = lp:FindFirstChildOfClass("Backpack"), ctx.hum()
		if not (bp and h) then return end
		for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then pcall(function() h:EquipTool(t) end) end end
	end)
	def({ "unequiptools" }, "", "Unequip every tool you are holding", "tools inventory holster put away", function()
		local h = ctx.hum()
		if h then pcall(function() h:UnequipTools() end) end
	end)
	def({ "autojump", "ajump" }, "", "Jump again the moment you land while you are moving", "auto jump bunny hop bhop", function()
		ctx.connect("autojump", RS.Heartbeat, function()
			local h = ctx.hum()
			if h and h.MoveDirection.Magnitude > 0.1 and h:GetState() == Enum.HumanoidStateType.Running then h.Jump = true end
		end)
	end)
	def({ "unautojump" }, "", "Stop auto jumping", "auto jump bunny hop bhop", function() ctx.disconnect("autojump") end)
	def({ "norender" }, "", "Turn 3D rendering off (the biggest CPU / GPU / RAM saving there is; the interface keeps drawing)", "performance lag fps memory boost", function()
		if not pcall(function() RS:Set3dRenderingEnabled(false) end) then return ctx.notify("This executor cannot turn 3D rendering off") end
		state.noRender = true
		if ctx.perfApply then ctx.perfApply() end
		ctx.notify("3D rendering off (;render brings it back)")
	end)
	def({ "render" }, "", "Turn 3D rendering back on", "performance lag fps memory", function()
		state.noRender = nil
		if ctx.perfApply then ctx.perfApply() end
	end)
	def({ "copypos", "copyp" }, "", "Copy your position to the clipboard", "clipboard coordinates where", function()
		local r = ctx.root()
		if not r then return end
		if setclipboard then setclipboard(("%.0f, %.0f, %.0f"):format(r.Position.X, r.Position.Y, r.Position.Z)); ctx.notify("Position copied") end
	end)
end

-- ===== MOUSE =====
local UISv = UIS
def({ "lockmouse" }, "", "Lock the mouse to the centre, like shift lock", "shiftlock cursor camera", function()
	ctx.connect("lockmouse", RS.RenderStepped, function()
		if not S.mouseFree then UISv.MouseBehavior = Enum.MouseBehavior.LockCenter end
	end)
end)
def({ "unlockmouse" }, "", "Unlock the mouse", "shiftlock cursor camera", function()
	ctx.disconnect("lockmouse")
	UISv.MouseBehavior = Enum.MouseBehavior.Default
end)
def({ "enableshiftlock", "enablesl", "shiftlock" }, "", "Turn shift lock on as an option in the Roblox client", "mouse lock camera", function()
	pcall(function() lp.DevEnableMouseLock = true end)
	ctx.notify("Shift lock enabled")
end)
local function bindLock(key) -- the key PlayerModule's MouseLockController listens on (what Shift does); IY does the same
	return pcall(function()
		local cam = lp.PlayerScripts:WaitForChild("PlayerModule", 5):WaitForChild("CameraModule", 5)
		local mlc = cam:WaitForChild("MouseLockController", 5)
		local b = mlc:FindFirstChild("BoundKeys")
		if not b then
			b = Instance.new("StringValue")
			b.Name, b.Parent = "BoundKeys", mlc
		end
		b.Value = key
	end)
end
def({ "ctrllock", "controllock" }, "", "Make Left Ctrl the shift lock button instead of Shift", "mouse lock camera", function()
	if not bindLock("LeftControl") then return ctx.notify("Could not rebind shift lock (try ;enableshiftlock first)", 5) end
	ctx.notify("Shift lock is now Left Ctrl")
end)
def({ "unctrllock", "uncontrollock" }, "", "Put shift lock back on Shift", "mouse lock camera", function()
	if not bindLock("LeftShift") then return ctx.notify("Could not rebind shift lock (try ;enableshiftlock first)", 5) end
end)

-- shift lock toggle through Roblox's own camera controller (what the Shift key does), for when the Shift keys are taken
def({ "toggleshiftlock", "shl" }, "", "Toggle shift lock (for when the Shift key is taken)", "mouse lock camera shift", function()
	local ok, err = pcall(function()
		require(lp.PlayerScripts:WaitForChild("PlayerModule", 3)):GetCameras().activeMouseLockController:OnMouseLockToggled()
	end)
	if not ok then ctx.notify("Shift lock toggle failed (" .. tostring(err) .. "). Try ;enableshiftlock first", 5) end
end)

-- ===== CROSSHAIR: static CS style crosshair, look is set in Module Cfg (mode, length, gap, thickness, outline, colour) =====
-- "Replace Roblox cursor" on: the crosshair follows the mouse and the real cursor is hidden. Off: fixed at the screen center, and the real cursor is hidden only while the mouse is locked to the center (otherwise you see it).
do
	local CH = { gui = nil, root = nil, prevIcon = nil }
	local function rect(parent, x, y, w, h, color, alpha, z)
		new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
			BackgroundTransparency = 1 - alpha, BorderSizePixel = 0, ZIndex = z }, parent)
	end
	local function build()
		local M = cfg.mod
		local len = math.max(0, math.floor(tonumber(M.chLen) or 0))
		local gap = math.floor(tonumber(M.chGap) or 0)
		local th = math.max(1, math.floor(tonumber(M.chThick) or 1))
		local ol = math.max(0, math.floor(tonumber(M.chOutline) or 0))
		local oa = math.clamp(tonumber(M.chOutlineAlpha) or 1, 0, 1)
		local col = parseHex(M.chColor) or rgb(0, 255, 0)
		local h1 = math.floor(th / 2)
		local od = th % 2 -- odd thickness: the line sits on one pixel, so the far side arms start 1px later to keep the gap symmetric
		local rects = {}
		if M.chStyle == "Dot" then
			rects[1] = { -h1, -h1, th, th }
		elseif len > 0 then
			rects[#rects + 1] = { -h1, gap + od, th, len } -- bottom
			rects[#rects + 1] = { -(gap + len), -h1, len, th } -- left
			rects[#rects + 1] = { gap + od, -h1, len, th } -- right
			if M.chStyle ~= "T" then rects[#rects + 1] = { -h1, -(gap + len), th, len } end -- top (a T has none)
		end
		CH.root:ClearAllChildren()
		if ol > 0 and oa > 0 then
			for _, r in ipairs(rects) do rect(CH.root, r[1] - ol, r[2] - ol, r[3] + ol * 2, r[4] + ol * 2, rgb(0, 0, 0), oa, 1) end
		end
		for _, r in ipairs(rects) do rect(CH.root, r[1], r[2], r[3], r[4], col, 1, 2) end
	end
	local GuiService = game:GetService("GuiService")
	-- the real cursor is hidden only while the mouse is locked to the center (LockCenter): shift lock, first person
	local function place()
		ctx.disconnect("chFollow")
		if cfg.mod.chCursor then
			if CH.prevIcon == nil then CH.prevIcon = UIS.MouseIconEnabled end
			ctx.connect("chFollow", RS.RenderStepped, function()
				local m = UIS:GetMouseLocation()
				CH.root.Position = UDim2.fromOffset(m.X, m.Y)
				UIS.MouseIconEnabled = false
			end)
		else
			CH.root.Position = UDim2.fromScale(0.5, 0.5)
			local gsz = CH.gui and CH.gui.AbsoluteSize
			if gsz then CH.root.Position = UDim2.fromOffset(math.floor(gsz.X / 2), math.floor(gsz.Y / 2)) end -- whole pixel, no half pixel blur on odd screen sizes
			ctx.connect("chFollow", RS.RenderStepped, function() -- the cursor would only sit next to the fixed crosshair
				local hide = UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and not S.mouseFree and not GuiService.MenuIsOpen
				if hide then
					if CH.prevIcon == nil then CH.prevIcon = UIS.MouseIconEnabled end
					UIS.MouseIconEnabled = false
				elseif CH.prevIcon ~= nil and not ctx.cursorOff then
					UIS.MouseIconEnabled = CH.prevIcon; CH.prevIcon = nil
				end
			end)
		end
	end
	function ctx.crosshair(on)
		if not on then
			ctx.disconnect("chFollow")
			if CH.gui then pcall(function() CH.gui:Destroy() end) end
			CH.gui, CH.root = nil, nil
			CH.prevIcon = nil
			if not ctx.cursorOff then UIS.MouseIconEnabled = true end -- the cursor is back once the crosshair is gone, also in first person (;hidecursor still keeps it hidden)
			return
		end
		if not CH.gui then
			CH.gui = new("ScreenGui", { Name = "KLCrosshair", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
			CH.root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.5, 0.5) }, CH.gui)
			local ok = pcall(function() CH.gui.Parent = (gethui and gethui()) or S.CoreGui end)
			if not ok or not CH.gui.Parent then CH.gui.Parent = lp:WaitForChild("PlayerGui") end
		end
		build(); place()
	end
	-- Module Cfg calls this after any value changes, so the crosshair updates live
	function ctx.onMod(key)
		key = tostring(key)
		if CH.gui and key:match("^ch%u") then build(); place() end
		if key:match("^esp") and ctx.espRefresh then ctx.espRefresh() end
		if (key:match("^srv") or key:match("^pred")) and ctx.srvRefresh then ctx.srvRefresh() end
		if key == "actCorner" and ui.actLayout then ui.actLayout() end
		if key == "antiManip" and ctx.antiManip then ctx.antiManip() end
		if key == "floatDebug" and ctx.floatRestart then ctx.floatRestart() end
	end
end
def({ "crosshair", "xhair" }, "", "Show a static CS style crosshair (mode, length, gap, thickness, outline, colour in Module Cfg)", "aim reticle cs dot", function()
	ctx.crosshair(true)
end)
def({ "removecrosshair", "nocrosshair", "uncrosshair" }, "", "Remove the crosshair", "aim reticle cs", function()
	ctx.crosshair(false)
	ctx.notify("Crosshair removed")
end)

-- ===== HIDE CURSOR: keeps the Roblox cursor hidden; ui.syncMouse shows it again while the panel or command bar is open =====
do
	local prev
	function ctx.hideCursor(on)
		ctx.disconnect("hideCursor")
		ctx.cursorOff = on and true or false
		if not on then
			if prev ~= nil then UIS.MouseIconEnabled = prev; prev = nil end
			return
		end
		if prev == nil then prev = UIS.MouseIconEnabled end
		ctx.connect("hideCursor", RS.RenderStepped, function()
			if not S.mouseFree then UIS.MouseIconEnabled = false end
		end)
	end
	def({ "hidecursor", "hidemouse" }, "", "Hide the Roblox cursor (it still shows while the panel or command bar is open)", "mouse pointer cursor hide invisible", function() ctx.hideCursor(true) end)
	def({ "unhidecursor", "unhidemouse" }, "", "Show the Roblox cursor again", "mouse pointer cursor show", function() ctx.hideCursor(false) end)
end

-- ===== PERFORMANCE / DISPLAY =====
def({ "showfps", "showperf", "showping" }, "", "Show FPS and ping in a corner (corner in Preferences; ;showpos grows out of it)", "performance frame rate latency overlay", function()
	if ui.showHud then ui.showHud(true) end
	active("showfps", true)
end)
def({ "unshowfps", "hidefps", "unshowping", "hideping", "unshowperf", "hideperf" }, "", "Hide the FPS / ping overlay", "performance overlay", function()
	if ui.showHud then ui.showHud(false) end
	active("showfps", nil)
end)
def({ "showpos", "coords", "stats" }, "", "Add coordinates, speed, yaw / pitch, state, HP and the camera (position, direction, zoom, what it points at) under the FPS / ping pill", "position coordinates speed rotation overlay hud stats where camera aim look direction compass", function()
	if ui.showPos then ui.showPos(true) end
	active("showpos", true)
end)
def({ "unshowpos" }, "", "Hide the ;showpos overlay", "position coordinates overlay", function()
	if ui.showPos then ui.showPos(false) end
	active("showpos", nil)
end)

-- ===== WAYPOINTS (from Infinite Yield): saved per experience in settings.json =====
do
	local parts = {}
	local function list()
		cfg.wps = type(cfg.wps) == "table" and cfg.wps or {}
		local t = cfg.wps[tostring(game.PlaceId)]
		if type(t) ~= "table" then t = {}; cfg.wps[tostring(game.PlaceId)] = t end
		return t
	end
	local function find(name)
		name = tostring(name or ""):lower()
		for i, w in ipairs(list()) do if w[1]:lower() == name then return w, i end end
	end
	local function label(w) return ("%s  (%d, %d, %d)"):format(w[1], w[2], w[3], w[4]) end
	local function hide()
		for _, p in ipairs(parts) do pcall(function() p:Destroy() end) end
		parts, state.wpShow = {}, nil
	end
	local function show()
		hide()
		state.wpShow = true
		for _, w in ipairs(list()) do
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.Transparency, p.Size = "KLWaypoint", true, false, 1, Vector3.new(1, 1, 1)
			p.CFrame = CFrame.new(w[2], w[3], w[4])
			local bb = Instance.new("BillboardGui", p)
			bb.AlwaysOnTop, bb.Size, bb.StudsOffset = true, UDim2.fromOffset(140, 22), Vector3.new(0, 2, 0)
			local tl = Instance.new("TextLabel", bb)
			tl.BackgroundTransparency, tl.Size, tl.Text, tl.TextColor3, tl.TextScaled = 1, UDim2.fromScale(1, 1), w[1], Color3.new(1, 1, 1), true
			tl.TextStrokeTransparency = 0.3
			p.Parent = workspace
			parts[#parts + 1] = p
		end
	end
	local function add(name, x, y, z)
		local t = list()
		name = (name and tostring(name) ~= "") and tostring(name) or ("WP" .. (#t + 1))
		t[#t + 1] = { name, math.floor(x), math.floor(y), math.floor(z) }
		save()
		if state.wpShow then show() end
		ctx.notify("Waypoint: " .. label(t[#t]))
	end
	def({ "setwaypoint", "swp", "savepos", "spos" }, "[name]", "Save a waypoint where you stand", "waypoint save position remember", function(name)
		local r = ctx.root()
		if r then add(name, r.Position.X, r.Position.Y, r.Position.Z) end
	end)
	def({ "waypointpos", "wpp" }, "<name> <x> <y> <z>", "Save a waypoint at the coordinates given", "waypoint position coordinates", function(name, x, y, z)
		x, y, z = tonumber(x), tonumber(y), tonumber(z)
		if not (name and x and y and z) then return ctx.notify("Usage: waypointpos <name> <x> <y> <z>") end
		add(name, x, y, z)
	end)
	def({ "waypoints" }, "", "List the waypoints saved for this experience", "waypoint list positions", function()
		local t, out = list(), {}
		if #t == 0 then return ctx.notify("No waypoints saved here") end
		for i, w in ipairs(t) do out[i] = label(w) end
		ctx.notify(table.concat(out, "\n"), 8)
	end)
	def({ "waypoint", "wp", "lpos", "loadpos" }, "[name]", "Teleport to a waypoint (no name = the last one saved)", "waypoint goto teleport position", function(name)
		local t = list()
		if #t == 0 then return ctx.notify("No waypoints saved here") end
		local w = name and find(name) or t[#t]
		if not w then return ctx.notify("No waypoint called '" .. tostring(name) .. "'") end
		local r = ctx.root()
		if not r then return end
		ctx.markMove()
		r.CFrame = CFrame.new(w[2], w[3], w[4])
		ctx.notify("Teleported to " .. w[1])
	end)
	def({ "showwaypoints", "showwp" }, "", "Draw every waypoint in the world", "waypoint show markers", show)
	def({ "hidewaypoints", "hidewp" }, "", "Hide the waypoint markers", "waypoint hide markers", hide)
	def({ "deletewaypoint", "dwp" }, "<name>", "Delete a waypoint", "waypoint remove delete", function(name)
		local w, i = find(name)
		if not w then return ctx.notify("No waypoint called '" .. tostring(name) .. "'") end
		table.remove(list(), i)
		save()
		if state.wpShow then show() end
		ctx.notify("Deleted waypoint " .. w[1])
	end)
	def({ "clearwaypoints", "cwp" }, "", "Delete every waypoint saved for this experience", "waypoint clear all", function()
		cfg.wps[tostring(game.PlaceId)] = {}
		save()
		hide()
		ctx.notify("Waypoints cleared")
	end)
end

-- ===== STAFF / ROLE WATCH (from Infinite Yield): tell me who to worry about =====
do
	local ROLES = { "mod", "admin", "staff", "dev", "founder", "owner", "supervis", "manager", "management", "executive", "president", "chairman", "chairwoman", "chairperson", "director" }
	local RW = { group = 0, role = "", leave = false }
	local function roleOf(p, gid)
		local ok, r = pcall(function() return p:GetRoleInGroup(gid) end)
		return (ok and r) and tostring(r) or ""
	end
	local function staffOf(p)
		local ok, inRbx = pcall(function() return p:IsInGroup(1200769) end)
		if ok and inRbx then return "Roblox Employee" end
		local r = roleOf(p, game.CreatorId)
		local low = r:lower()
		for _, k in ipairs(ROLES) do if low:find(k, 1, true) then return r end end
	end
	def({ "staffwatch" }, "", "Tell me when someone from this game's group with a staff-like rank joins", "staff notify watch group admin moderator alert", function()
		if game.CreatorType ~= Enum.CreatorType.Group then return ctx.notify("Staffwatch: this experience is not owned by a group") end
		ctx.connect("staffwatch", S.Players.PlayerAdded, function(p)
			task.spawn(function()
				local r = staffOf(p)
				if r then ctx.notify("Staffwatch: " .. p.Name .. " is " .. r, 8) end
			end)
		end)
		local n = 0
		for _, p in ipairs(S.Players:GetPlayers()) do if staffOf(p) then n = n + 1 end end
		ctx.notify(n > 0 and ("Staffwatch on: " .. n .. " staff already here") or "Staffwatch on")
	end)
	def({ "unstaffwatch" }, "", "Stop staffwatch", "staff notify watch", function()
		ctx.disconnect("staffwatch")
		ctx.notify("Staffwatch off")
	end)
	def({ "rolewatch" }, "<group id> [role]", "Tell me when someone from that group joins with that role (no role = anyone in the group)", "staff notify group role watch alert", function(gid, ...)
		gid = tonumber(gid)
		if not gid then return ctx.notify("Usage: rolewatch <group id> [role]") end
		RW.group, RW.role = gid, table.concat({ ... }, " ")
		ctx.connect("rolewatch", S.Players.PlayerAdded, function(p)
			task.spawn(function()
				local r = roleOf(p, RW.group)
				if r == "" or (RW.role ~= "" and r:lower() ~= RW.role:lower()) then return end
				if RW.leave then return pcall(function() lp:Kick("Rolewatch: " .. p.Name .. " joined as " .. r) end) end
				ctx.notify("Rolewatch: " .. p.Name .. " is " .. r, 8)
			end)
		end)
		ctx.notify("Rolewatch: group " .. gid .. (RW.role ~= "" and (" role " .. RW.role) or ""))
	end)
	def({ "rolewatchstop", "unrolewatch" }, "", "Stop rolewatch", "staff notify group role watch", function()
		ctx.disconnect("rolewatch")
		RW.group, RW.role, RW.leave = 0, "", false
		ctx.notify("Rolewatch off")
	end)
	def({ "rolewatchleave" }, "", "Rolewatch kicks you out instead of only telling you", "staff notify group role leave kick", function()
		RW.leave = not RW.leave
		ctx.notify(RW.leave and "Rolewatch: leaving when someone joins" or "Rolewatch: notify only")
	end)
	def({ "notify" }, "<text>", "Show yourself a notice with that text", "notice message toast", function(...)
		local t = table.concat({ ... }, " ")
		ctx.notify(t ~= "" and t or "notify", 6)
	end)
	def({ "ping" }, "", "Show your ping", "latency ms lag", function()
		local ok, v = pcall(function() return S.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		ctx.notify(ok and ("Ping: " .. math.floor(v) .. " ms") or "Ping unavailable")
	end)
end

-- ===== HIDE UI: ;hideui / ;unhideui =====
-- Hides EVERY interface on your screen and gives it back exactly as it was. Two layers, because Roblox's official switches alone leave parts of its UI up
-- (the Roblox button, the menu, the player list kept showing):
--  1) the actual ScreenGuis: every one in CoreGui (Roblox's top bar with the Roblox button, menu, chat and mic buttons, player list, backpack, chat window,
--     emotes, health ...), in PlayerGui (the game's own HUDs, menus, shops ...) and in gethui(). Enabled is switched off, and an Enabled listener on each one
--     puts it straight back to off if Roblox or the game switches it on again; new ScreenGuis are caught the moment they are added
--  2) the official switches as well, so Roblox's own state agrees: SetCoreGuiEnabled for every CoreGui type, SetCore("TopbarEnabled"), and the TextChatService
--     chat window, input bar and chat bubbles
-- Each original value is recorded the first time it is changed, so ;unhideui restores what the game had, never a blanket "on". Left alone on purpose: rOSAD's
-- own panel and bar (you need them to run ;unhideui), RobloxPromptGui / RobloxNetworkGui (kick, disconnect and purchase prompts), and TouchGui (hiding the
-- touch controls would take away movement on mobile).
do
	local H = { on = false, gen = 0, core = {}, top = nil, chat = {}, guis = {}, conns = {}, hooked = {} }
	local SKIP = { KLOSAD = true, KLCrosshair = true, TouchGui = true, RobloxPromptGui = true, RobloxNetworkGui = true }
	local function roots()
		local r = {}
		if S.CoreGui then r[#r + 1] = S.CoreGui end
		local pg = lp:FindFirstChildOfClass("PlayerGui")
		if pg then r[#r + 1] = pg end
		if gethui then
			local ok, g = pcall(gethui)
			if ok and typeof(g) == "Instance" and g ~= S.CoreGui and g ~= pg then r[#r + 1] = g end
		end
		return r
	end
	local function chatCfgs()
		local out = {}
		for _, cls in ipairs({ "ChatWindowConfiguration", "ChatInputBarConfiguration", "BubbleChatConfiguration" }) do
			local o = ctx.TextChatService:FindFirstChildOfClass(cls)
			if o then out[#out + 1] = o end
		end
		return out
	end
	local function take(g) -- one ScreenGui: remember its state, switch it off, and keep it off
		if not g:IsA("ScreenGui") or SKIP[g.Name] then return end
		if H.guis[g] == nil then
			H.guis[g] = g.Enabled
			H.conns[#H.conns + 1] = g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if H.on then pcall(function() if g.Enabled then g.Enabled = false end end) end
			end)
		end
		if g.Enabled then g.Enabled = false end
	end
	-- one pass; my = the run it belongs to. GetCore / SetCore can yield, so a pass that was overtaken by ;unhideui stops before it writes anything
	local function apply(my)
		local SG = ctx.StarterGui
		local function current() return H.on and H.gen == my end
		if not current() then return end
		for _, root in ipairs(roots()) do
			if not H.hooked[root] then
				H.hooked[root] = true
				H.conns[#H.conns + 1] = root.ChildAdded:Connect(function(c) -- a new interface is hidden the moment it appears, not at the next pass
					if H.on then task.defer(pcall, take, c) end
				end)
			end
			for _, g in ipairs(root:GetChildren()) do pcall(take, g) end
		end
		for g in pairs(H.guis) do if not g.Parent then H.guis[g] = nil end end
		for _, t in ipairs(Enum.CoreGuiType:GetEnumItems()) do
			if t ~= Enum.CoreGuiType.All then
				local ok, was = pcall(SG.GetCoreGuiEnabled, SG, t)
				if ok and type(was) == "boolean" then
					if H.core[t] == nil then H.core[t] = was end
					if was then pcall(SG.SetCoreGuiEnabled, SG, t, false) end
				end
			end
		end
		for _, o in ipairs(chatCfgs()) do
			local ok, v = pcall(function() return o.Enabled end)
			if ok then
				if H.chat[o] == nil then H.chat[o] = v end
				if v then pcall(function() o.Enabled = false end) end
			end
		end
		local okT, topOn = pcall(SG.GetCore, SG, "TopbarEnabled") -- last: this one can wait for Roblox to register it
		if not current() then return end
		if okT and type(topOn) == "boolean" then
			if H.top == nil then H.top = topOn end
			if topOn then pcall(SG.SetCore, SG, "TopbarEnabled", false) end
		end
	end
	local function restore()
		local SG = ctx.StarterGui
		for _, c in ipairs(H.conns) do pcall(function() c:Disconnect() end) end -- the keep-it-off listeners go first, so restoring is not fought
		for g, was in pairs(H.guis) do
			if g.Parent then pcall(function() g.Enabled = was end) end
		end
		for t, was in pairs(H.core) do pcall(SG.SetCoreGuiEnabled, SG, t, was) end
		if H.top ~= nil then pcall(SG.SetCore, SG, "TopbarEnabled", H.top) end
		for o, was in pairs(H.chat) do pcall(function() o.Enabled = was end) end
		H.core, H.top, H.chat, H.guis, H.conns, H.hooked = {}, nil, {}, {}, {}, {}
	end
	def({ "hideui", "hidegui" }, "", "Hide every interface: Roblox button, menu, player list, chat and mic buttons, backpack and the game's own GUIs (rOSAD's panel and bar stay usable)", "ui gui hud interface topbar menu roblox button playerlist chat mic voice buttons clean screenshot record clip", function()
		if H.on then return end
		H.on, H.gen = true, H.gen + 1
		local my = H.gen
		if ui.actHolder then ui.actHolder.Visible = false end -- the activation notices are interface too
		task.spawn(function()
			while H.on and H.gen == my and S.alive do
				pcall(apply, my)
				task.wait(0.5)
			end
		end)
	end)
	def({ "unhideui", "showui", "unhidegui" }, "", "Bring every interface back exactly as it was before ;hideui", "ui gui hud interface topbar menu roblox button playerlist chat mic voice buttons show restore", function()
		H.on, H.gen = false, H.gen + 1 -- stops the watcher and cancels a pass that is still waiting
		restore()
		if ui.actHolder then ui.actHolder.Visible = true end
	end)
end

-- ===== UPDATE: ;update <liu | all> =====
-- Downloads the newest data of a tool from GitHub. Each target is one entry in TARGETS (title, desc, run), so another script is one more entry.
-- liu: the Lighting Utility preset list is ONE text file with one preset per line, "LUTPRESET::<name>::{json}". Every line becomes its own file
-- "<name>.json" (the json alone) in PRESET_DIR. A preset that is already there and identical is left untouched, a changed one is overwritten, a new one is added.
do
	local PRESETS_URL = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/refs/heads/main/Liu%20Stock%20Presets.json"
	local PRESET_DIR = "LightingUtilityPresets" -- inside the executor workspace folder (Potassium\\workspace)
	local function ensureDir(path) -- makefolder is not recursive on every executor: one level at a time
		local cur = ""
		for seg in path:gmatch("[^/]+") do
			cur = cur == "" and seg or (cur .. "/" .. seg)
			if not isfolder(cur) then makefolder(cur) end
		end
	end
	local function fileName(n) -- "Blush Pink" -> "Blush Pink"; characters Windows cannot have in a file name are dropped
		local s = (n:gsub('[\\/:*?"<>|%c]', ""))
		s = (s:gsub("^%s+", ""):gsub("[%s%.]+$", ""))
		return s
	end
	local function updateLiu()
		ctx.notify("LiU: downloading presets...", 3)
		local body, err = ctx.fetch(PRESETS_URL)
		if not body then return ctx.notify("LiU: download failed (" .. tostring(err) .. ")", 6) end
		body = body:gsub("^\239\187\191", "") -- a byte order mark in front of the first line
		local okD, errD = pcall(ensureDir, PRESET_DIR)
		if not okD then return ctx.notify("LiU: can't create " .. PRESET_DIR .. " (" .. tostring(errD) .. ")", 6) end
		local new, upd, same, bad, n = 0, 0, 0, 0, 0
		for line in body:gmatch("[^\r\n]+") do
			local name, js = line:match("^%s*LUTPRESET::(.-):+(%b{})%s*$")
			local fn = name and fileName(name)
			local okJ, dec = pcall(S.HttpService.JSONDecode, S.HttpService, js or "")
			if fn and fn ~= "" and okJ and type(dec) == "table" then
				local path = PRESET_DIR .. "/" .. fn .. ".json"
				local had = isfile(path)
				local okR, old = false, nil
				if had then okR, old = pcall(readfile, path) end
				if okR and old == js then
					same = same + 1
				elseif pcall(writefile, path, js) then
					if had then upd = upd + 1 else new = new + 1 end
				else
					bad = bad + 1
				end
			elseif line:match("%S") then
				bad = bad + 1 -- not a preset line, or its json is broken
			end
			n = n + 1
			if n % 10 == 0 then task.wait() end
		end
		if new + upd + same + bad == 0 then return ctx.notify("LiU: the downloaded file has no presets", 6) end
		ctx.notify(("LiU presets: %d new, %d updated, %d unchanged%s (%s)"):format(new, upd, same, bad > 0 and (", " .. bad .. " skipped") or "", PRESET_DIR), 7)
	end
	local function updateRosad() -- download the newest rOSAD, check it, keep it as the KLOSAD copy and restart into it
		if SELF_URL == "" then return ctx.notify("rOSAD: no SELF_URL set to download from", 6) end
		if not HAS_LOAD then return ctx.notify("rOSAD update needs loadstring, this executor has none", 6) end
		ctx.notify("rOSAD: downloading the newest version...", 3)
		local body, err = ctx.fetch(SELF_URL)
		if not body then return ctx.notify("rOSAD: download failed (" .. tostring(err) .. ")", 6) end
		body = body:gsub("^\239\187\191", "")
		if not (body:find("KL rOSAD v", 1, true) and body:find("local BUILTIN", 1, true)) then return ctx.notify("rOSAD: that file is not rOSAD, nothing changed", 6) end
		local fn, perr = loadstring(body)
		if not fn then return ctx.notify("rOSAD: the download does not compile (" .. tostring(perr) .. "), nothing changed", 8) end
		local ver, path = body:match('local VERSION = "([^"]+)"') or "?", DIR .. "/KL_rOSAD.lua"
		local same = pcall(function() assert(readfile(path) == body) end)
		local sp = cfg.selfPath -- the .lua you keep in the workspace (what Autostart / auto execute run): it must get the update too
		local spOld = sp ~= "" and isfile(sp) and sp ~= path and select(2, pcall(readfile, sp))
		local spStale = type(spOld) == "string" and spOld ~= body
		if same and ver == VERSION and not spStale then return ctx.notify("rOSAD is up to date (v" .. VERSION .. ")", 4) end
		pcall(function()
			if not isfolder(DIR) then makefolder(DIR) end
			writefile(path, body)
		end)
		if spStale then
			pcall(writefile, sp .. ".bak", spOld) -- one backup of your old file, in case it had your own edits
			if pcall(writefile, sp, body) then ctx.notify("rOSAD: also updated " .. sp .. " (old one kept as .bak)", 5)
			else ctx.notify("rOSAD: could not write " .. sp .. ", only the " .. path .. " copy was updated", 7) end
		end
		ctx.notify("rOSAD v" .. ver .. " downloaded, restarting...", 3)
		task.delay(0.6, function() task.spawn(fn) end) -- the new run's boot unloads this one
	end
	local TARGETS = {
		rosad = { desc = "rOSAD itself: download the newest version from GitHub and restart into it", run = updateRosad },
		liu = { desc = "Lighting Utility: download its presets, one .json per preset", run = updateLiu },
	}
	local TARGET_ALIAS = { klosad = "rosad", osad = "rosad", self = "rosad", script = "rosad", lighting = "liu", lightingutility = "liu", liupresets = "liu", presets = "liu" }
	def({ "update" }, "<liu | rosad | all>", "Download the newest data of a tool from GitHub (liu = Lighting Utility's presets, one .json file per preset; rosad = rOSAD itself)", "update download github presets lighting liu refresh", function(q)
		q = tostring(q or ""):lower()
		if q == "" then return ctx.notify("Usage: update <liu | rosad | all>") end
		if not (writefile and readfile and isfile and isfolder and makefolder) then return ctx.notify("update needs file access, this executor has none", 5) end
		if q == "all" then
			local keys = {}
			for k in pairs(TARGETS) do if k ~= "rosad" then keys[#keys + 1] = k end end -- all = data only; rosad restarts the script, so it is asked for by name
			table.sort(keys)
			for _, k in ipairs(keys) do TARGETS[k].run() end
			return
		end
		local t = TARGETS[TARGET_ALIAS[q] or q]
		if not t then return ctx.notify("Unknown update target '" .. q .. "'. Try: liu, rosad, all") end
		t.run()
	end)
	ctx.Meta.update.complete = function(i) -- the bar suggests the targets while the first argument is typed
		local out = {}
		if i == 1 then
			for k, t in pairs(TARGETS) do out[#out + 1] = { text = k, desc = t.desc } end
			out[#out + 1] = { text = "all", desc = "Update every target" }
		end
		return out
	end
end

-- ===== PLAYER NAMES: ;playernames / ;hidenames =====
-- Puts every other player's username above their head at any distance, through walls (AlwaysOnTop, no max distance), also when their avatar is hidden or invisible.
-- It is its own tag (not Roblox's name tag), kept in a folder outside the characters, so ;hide, ;invisible, the game's name tag settings and blink / ghost do not
-- touch it. The tag follows a player's head again after each respawn. ;hidenames removes them all.
-- shortcut: a player whose character is not loaded (StreamingEnabled, far away) has no body to hang the tag on, so it shows when they stream in, when to upgrade:
-- draw it on an anchored marker at their last seen position (state.seen).
do
	local N = { tags = {}, folder = nil }
	local function holder() -- one folder, kept out of the characters
		if N.folder and N.folder.Parent then return N.folder end
		local f = Instance.new("Folder")
		f.Name = "_klPlayerNames"
		pcall(function() f.Parent = (gethui and gethui()) or S.CoreGui end)
		if not f.Parent then f.Parent = lp:FindFirstChildOfClass("PlayerGui") end
		N.folder = f
		return f
	end
	local function sweep()
		local here = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				here[p] = true
				local c = p.Character
				local part = c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart"))
				local t = N.tags[p]
				if not (t and t.gui.Parent) then
					local g = Instance.new("BillboardGui")
					g.Name, g.Size, g.AlwaysOnTop, g.MaxDistance, g.LightInfluence, g.ResetOnSpawn = "_klName", UDim2.fromOffset(200, 20), true, math.huge, 0, false
					local l = Instance.new("TextLabel")
					l.Size, l.BackgroundTransparency, l.Text, l.Font, l.TextSize = UDim2.fromScale(1, 1), 1, p.Name, Enum.Font.GothamBold, 14
					l.TextStrokeTransparency, l.TextStrokeColor3 = 0, Color3.new(0, 0, 0)
					l.Parent = g
					g.Parent = holder()
					t = { gui = g, label = l }
					N.tags[p] = t
				end
				if part ~= t.gui.Adornee then
					t.gui.Adornee = part
					t.gui.StudsOffset = Vector3.new(0, (part and part.Name == "Head") and 2.2 or 4.6, 0)
				end
				t.label.TextColor3 = p.Team and p.TeamColor.Color or Color3.new(1, 1, 1)
			end
		end
		for p, t in pairs(N.tags) do -- a player who left takes the tag along
			if not here[p] then pcall(function() t.gui:Destroy() end); N.tags[p] = nil end
		end
	end
	def({ "playernames", "usernames", "shownames" }, "", "Show every player's username above them at any distance, through walls, even when their avatar is hidden (;hidenames turns it off)", "name username tag nametag overhead esp player distance far visible show", function()
		sweep()
		local acc = 0
		ctx.connect("playerNames", RS.Heartbeat, function(dt)
			acc = acc + dt
			if acc < 0.25 then return end
			acc = 0
			pcall(sweep)
		end)
	end)
	def({ "hidenames", "unplayernames", "unusernames" }, "", "Remove the username tags that ;playernames added", "name username tag nametag overhead hide remove off", function()
		ctx.disconnect("playerNames")
		for p, t in pairs(N.tags) do pcall(function() t.gui:Destroy() end); N.tags[p] = nil end
		if N.folder then pcall(function() N.folder:Destroy() end); N.folder = nil end
	end)
end

-- ===== REPORT: ;report <type> <player> <reason> [additional] =====
-- Players:ReportAbuse is LocalUserSecurity, so the engine refuses it from a normal script ("dangerous call"), and ReportAbuseV3 is
-- RobloxScriptSecurity. ;report therefore tries the engine call with the thread identity raised, then the abuse-report POST Roblox's
-- own report menu sends (region-relay.py holds the cookie and the csrf token for it), then copies the text and opens the menu.
-- One player at a time, never me / all / others / random. The bar fills in types, players and reasons: see Meta.report.complete.
do
	local TYPES = {
		chat = { swearing = "Swearing", bullying = "Bullying", scamming = "Scamming", dating = "Dating", personal = "Personal Question", links = "Offsite Links" },
		username = { inappropriate = "Inappropriate Username" },
		voice = { swearing = "Swearing", bullying = "Bullying", scamming = "Scamming", dating = "Dating", personal = "Personal Question", links = "Offsite Links" },
		exploit = { cheating = "Cheating/Exploiting" },
	}
	local TYPE_DESC = { chat = "Something they said in chat", voice = "Something they said in voice chat", username = "Their username", exploit = "Cheating / exploiting" }
	local function keys(t) local k = {} for n in pairs(t) do k[#k + 1] = n end table.sort(k) return table.concat(k, ", ") end
	local function native(p, reason, note) -- the engine call: the executor's thread identity is what blocks it, so raise it for the call
		local old = getthreadidentity and getthreadidentity()
		if setthreadidentity then pcall(setthreadidentity, 8) end
		local ok, err = pcall(function() ctx.Players:ReportAbuse(p, reason, note) end)
		if setthreadidentity then pcall(setthreadidentity, old or 2) end -- never leave it raised, whatever getthreadidentity did
		return ok, err
	end
	-- the endpoint Roblox's report menu posts to; the relay adds your user id and the csrf token, so the script never holds the cookie
	local function api(p, reason, note)
		local body = S.HttpService:JSONEncode({ tags = {
			ENTRY_POINT = { valueList = { { data = "website" } } },
			REPORTED_ABUSE_VECTOR = { valueList = { { data = "user_profile" } } },
			REPORTED_ABUSE_CATEGORY = { valueList = { { data = reason } } },
			REPORTER_COMMENT = { valueList = { { data = note ~= "" and note or reason } } },
			REPORT_TARGET_USER_ID = { valueList = { { data = tostring(p.UserId) } } },
		} })
		local ok, r = pcall(request, { Url = "http://127.0.0.1:47653/report", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
		if ok and type(r) == "table" then return tonumber(r.StatusCode), tostring(r.Body or "") end
	end
	def({ "report" }, "<type> <player> <reason> [additional]", "Report a player to Roblox (types: chat, voice, username, exploit). The bar fills in types, players and reasons", "report abuse moderation chat voice exploit cheating scam bully swear", function(tp, who, rs, ...)
		if not (tp and who) then return ctx.notify("Usage: report <type> <player> <reason> [additional]") end
		local T = TYPES[tp:lower()]
		if not T then return ctx.notify("Unknown report type '" .. tp .. "'. Types: " .. keys(TYPES), 5) end
		if ({ me = 1, all = 1, others = 1, random = 1 })[who:lower()] then return ctx.notify("Report one player by name") end
		local p = ctx.findPlayer(who)
		if not p then return end
		if p == lp then return ctx.notify("You can't report yourself") end
		local reason, extra = rs and T[rs:lower()], { ... }
		if not reason then
			local only, n = nil, 0
			for _, v in pairs(T) do only, n = v, n + 1 end
			if n == 1 and not rs then reason = only
			else return ctx.notify("Pick a reason for " .. tp:lower() .. ": " .. keys(T), 6) end
		end
		local note = table.concat(extra, " "):sub(1, 200)
		-- the report has no voice category of its own: a voice report goes in with the normal reason and a tag in the comment
		if tp:lower() == "voice" then note = (("[Voice chat] " .. note):gsub("%s+$", "")):sub(1, 200) end
		local ok, err = native(p, reason, note)
		if ok then return ctx.notify("Reported " .. p.Name .. " for " .. reason .. (note ~= "" and (": " .. note) or ""), 5) end
		local code, body = api(p, reason, note)
		if code == 200 or code == 201 then return ctx.notify("Reported " .. p.Name .. " for " .. reason .. " (profile report through the API" .. (tp:lower() == "voice" and "; no voice recording attached" or "") .. ")", 6) end
		-- a dead relay answers with status 0 (or nothing at all), which is not an HTTP error worth showing as one
		local why = (code and code > 0) and ("engine: " .. tostring(err):sub(1, 40) .. "; report API HTTP " .. code .. ": " .. body:sub(1, 70))
			or ("engine: " .. tostring(err):sub(1, 40) .. "; no report relay: start region-relay.py")
		local text = ("%s | %s%s"):format(p.Name, reason, note ~= "" and (" | " .. note) or "")
		if setclipboard then pcall(setclipboard, text) end
		-- not GuiService:SetMenuIsOpen(true): it switches the game's input off (no movement, no mouse) and nothing closes it again
		ctx.notify("Could not send the report (" .. why .. "). Press Esc > Report > Person > " .. p.Name .. " > " .. reason .. (setclipboard and ". Your note is copied." or ""), 12)
	end)
	ctx.Meta.report.complete = function(i, partial, prev) -- i = which argument is being typed, prev = the ones before it
		local out = {}
		if i == 1 then
			for k in pairs(TYPES) do out[#out + 1] = { text = k, desc = TYPE_DESC[k] } end
		elseif i == 2 then
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= lp then out[#out + 1] = { text = pl.Name, desc = pl.DisplayName ~= pl.Name and pl.DisplayName or "" } end
			end
		elseif i == 3 then
			for k, v in pairs(TYPES[(prev[1] or ""):lower()] or {}) do out[#out + 1] = { text = k, desc = v } end
		end
		table.sort(out, function(a, b) return a.text:lower() < b.text:lower() end)
		return out
	end
end

-- ===== CHAT =====
def({ "text", "chat", "say", "t" }, "<message>", "Send a chat message", "say talk message", function(...)
	local msg = table.concat({ ... }, " ")
	if msg == "" then return ctx.notify("Usage: text <message>") end
	local ok = pcall(function() ctx.TextChatService.TextChannels.RBXGeneral:SendAsync(msg) end)
	if not ok then
		pcall(function() game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All") end)
	end
end)

-- ===== RESET =====
local function mode(list)
	local count, best, bc = {}, nil, 0
	for _, v in ipairs(list) do
		local k = math.floor(v * 100 + 0.5)
		count[k] = (count[k] or 0) + 1
		if count[k] > bc then best, bc = v, count[k] end
	end
	return best
end
-- A client can't ask the server for its own values after changing them, but other players' humanoids still carry what the
-- server gave them. The most common value among them is the best "server default" available.
local function serverHumanoid()
	local ws, jp, jh, ujp = {}, {}, {}, {}
	for _, p in ipairs(Players:GetPlayers()) do
		local hh = p ~= lp and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hh then
			ws[#ws + 1] = hh.WalkSpeed
			if hh.UseJumpPower then jp[#jp + 1] = hh.JumpPower else jh[#jh + 1] = hh.JumpHeight end
			ujp[#ujp + 1] = hh.UseJumpPower and 1 or 0
		end
	end
	return mode(ws), mode(jp), mode(jh), mode(ujp)
end
def({ "gamedefault", "default", "reffect", "reseteffects" }, "", "Reset every command's changes back to the server's defaults", "reset restore undo", function()
	ctx.resetAll()
	local d, h = state.defaults, ctx.hum()
	local ws, jp, jh, ujp = serverHumanoid()
	if h then
		local useJP
		if ujp ~= nil then useJP = ujp == 1 else useJP = d.ujp ~= false end
		h.WalkSpeed = ws or d.ws
		h.UseJumpPower = useJP
		h.JumpPower, h.JumpHeight = jp or d.jp, jh or d.jh
		h.HipHeight, h.AutoRotate, h.PlatformStand = d.hip, true, false
		workspace.CurrentCamera.CameraSubject = h
	end
	workspace.Gravity = d.grav
	workspace.CurrentCamera.FieldOfView = d.fov
	pcall(function()
		lp.CameraMinZoomDistance = S.StarterPlayer.CameraMinZoomDistance
		lp.CameraMaxZoomDistance = S.StarterPlayer.CameraMaxZoomDistance
	end)
	for k, v in pairs(state.saved.light or d.light) do ctx.Lighting[k] = v end
	state.saved.light = nil
	ctx.lockFps(nil)
	if setfpscap then pcall(setfpscap, 60) end
	ctx.notify("Back to the game's defaults")
end)

-- ;clear / ;cls [effect...]: no argument = switch off every movement effect and put speed, jump and gravity back to the
-- server's values; with one or more effects (fly, noclip, ws, jp, gravity...) only those
do
	local MOVE = { "fly", "cfly", "noclip", "float", "jesus", "tpwalk", "infjump", "spin", "look", "freeze", "follow" }
	local function off(what) -- what = canonical command name; true if it knows how to clear it
		local h, d = ctx.hum(), state.defaults
		if what == "gravity" then workspace.Gravity = d.grav; return true end
		if what == "speed" or what == "jumppower" then -- value commands have no off switch: restore what the server gave
			local ws, jp, jh, ujp = serverHumanoid()
			if h and what == "speed" then h.WalkSpeed = ws or d.ws end
			if h and what == "jumppower" then
				if ujp ~= nil then h.UseJumpPower = ujp == 1 else h.UseJumpPower = d.ujp ~= false end
				h.JumpPower, h.JumpHeight = jp or d.jp, jh or d.jh
			end
			return true
		end
		if TOGGLES[what] then ctx.Run(TOGGLES[what]); state.active[what] = nil; return true end
	end
	def({ "clear", "cls" }, "[effect...]", "Clear movement effects (fly, noclip, float, walkspeed...), or only the ones you name", "reset stop off movement", function(...)
		local want = { ... }
		if #want == 0 then
			for _, n in ipairs(MOVE) do if state.active[n] then off(n) end end
			for _, n in ipairs({ "speed", "jumppower", "gravity" }) do off(n) end
			return ctx.notify("Cleared movement effects")
		end
		for _, q in ipairs(want) do
			local c = ctx.Aliases[q:lower()]
			if not (c and off(c)) then ctx.notify("Can't clear \"" .. q .. "\"") end
		end
	end)
end

-- ===== GAME SPECIFIC =====
-- place ids from the two game pages: MIC UP 18+ and MIC UP
local MICUP = { [15546218972] = true, [6884319169] = true }
-- endless SmoothPlastic floor: tiles of up to 2048 studs (the part size limit) on a fixed grid, kept as a 3 x 3 block around you AND around the camera focus
-- (spectating far away), re-placed only when one of them crosses into another grid cell, so at most 18 parts ever exist. The game's own baseplate
-- (648 x 16 x 648 at 8, -8, -482) is found by size + position, never by name, and is left alone: only its top height, color and textures are copied.
-- The tiles sit 0.05 studs under its top, so inside its footprint they are hidden by it (no z-fighting) and outside it they look the same
do
	local B = { cells = {} }
	local function gameBase()
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("BasePart") and (o.Size - Vector3.new(648, 16, 648)).Magnitude < 0.5 and (o.Position - Vector3.new(8, -8, -482)).Magnitude < 0.5 then return o end
		end
	end
	function ctx.baseplate(on)
		ctx.disconnect("baseplate")
		for _, e in pairs(B.cells) do pcall(e.v.Destroy, e.v); pcall(e.c.Destroy, e.c) end
		B.cells, state.baseParts = {}, {}
		if not on then return true end
		-- The floor is only added OUTSIDE the game's own ground (the baseplate + the extra platforms). It never overlaps a part, so nothing can z-fight and nothing is cut around.
		local base, top = gameBase(), nil
		if base then
			top = base.Position.Y + base.Size.Y / 2
		else -- the game changed its baseplate: the part you stand on is the reference
			local r = ctx.root()
			if not r then return false, "No character" end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { ctx.char() }
			local hit = workspace:Raycast(r.Position, Vector3.new(0, -300, 0), params)
			if not (hit and hit.Instance:IsA("BasePart")) then return false, "Stand on the baseplate first, then run baseplate" end
			base, top = hit.Instance, hit.Position.Y
		end
		-- footprint of the ground = the baseplate plus every extra platform at the same height (parts named "platform", or inside a folder called extra_room)
		local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
		local function add(p)
			if math.abs(p.Position.Y + p.Size.Y / 2 - top) > 0.5 then return end -- only parts whose top is at ground level
			local c, s = p.CFrame, p.Size
			local rv, uv, lv = c.RightVector, c.UpVector, c.LookVector
			local hx = (math.abs(rv.X) * s.X + math.abs(uv.X) * s.Y + math.abs(lv.X) * s.Z) / 2 -- half width along X, rotation included
			local hz = (math.abs(rv.Z) * s.X + math.abs(uv.Z) * s.Y + math.abs(lv.Z) * s.Z) / 2
			minX, maxX = math.min(minX, p.Position.X - hx), math.max(maxX, p.Position.X + hx)
			minZ, maxZ = math.min(minZ, p.Position.Z - hz), math.max(maxZ, p.Position.Z + hz)
		end
		add(base)
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("BasePart") and o ~= base and (o.Name == "platform" or (o.Parent and o.Parent.Name == "extra_room")) then add(o) end
		end
		local x0, z0 = minX, minZ
		local W, D = math.min(maxX - minX, 2048), math.min(maxZ - minZ, 2048) -- one tile = exactly the size of that footprint (a part is 2048 studs at most), so the footprint itself is cell 0,0 and is skipped
		local tex = {}
		for _, t in ipairs(base:GetChildren()) do if t:IsA("Texture") then tex[#tex + 1] = t end end
		local color = rgb(25, 25, 25) -- very dark grey
		-- baseplateoffset: DROP = how far (studs) the floor sits under the ground level. 0 = level with it; the floor never overlaps the game's parts, so 0 is safe. THICK = the see-through skin (thin, so no side walls show where tiles meet)
		local THICK, DROP = 0.1, 0 -- baseplateoffset
		local function make()
			local v = Instance.new("Part")
			v.Name, v.Anchored, v.CanCollide, v.CanTouch, v.CanQuery, v.CastShadow, v.Locked = "_baseplateExt", true, false, false, false, false, true
			v.Material, v.Transparency, v.Color, v.Reflectance = Enum.Material.SmoothPlastic, 0.5, color, 0.1 -- 50% opacity, 10% reflectance
			v.TopSurface, v.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			v.Size = Vector3.new(W, THICK, D)
			for _, t in ipairs(tex) do
				local c = t:Clone()
				c.Parent = v
			end
			v.Parent = workspace
			local c = Instance.new("Part") -- invisible 16 stud slab: the part you actually stand on
			c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CastShadow, c.Locked, c.Transparency = "_baseplateExtCol", true, true, false, false, true, 1
			c.Size = Vector3.new(W, 16, D)
			c.Parent = workspace
			return { v = v, c = c }
		end
		local function sync()
			local want = {}
			local function around(pos) -- 5 x 5 cells around you and around the camera focus, never cell 0,0 (the game's own ground)
				if not pos then return end
				local cx, cz = math.floor((pos.X - x0) / W), math.floor((pos.Z - z0) / D)
				for dx = -2, 2 do
					for dz = -2, 2 do
						local ix, iz = cx + dx, cz + dz
						if ix ~= 0 or iz ~= 0 then want[ix .. "," .. iz] = Vector2.new(ix, iz) end
					end
				end
			end
			local me = ctx.root()
			around(me and me.Position)
			around(workspace.CurrentCamera and workspace.CurrentCamera.Focus.Position)
			local free = {}
			for k, e in pairs(B.cells) do
				if not want[k] or not e.v.Parent or not e.c.Parent then
					B.cells[k] = nil
					if e.v.Parent and e.c.Parent then free[#free + 1] = e else pcall(e.v.Destroy, e.v); pcall(e.c.Destroy, e.c) end
				end
			end
			for k, c in pairs(want) do
				if not B.cells[k] then
					local e = table.remove(free) or make() -- move a tile that is no longer needed before making a new one
					local px, pz = x0 + (c.X + 0.5) * W, z0 + (c.Y + 0.5) * D
					e.v.CFrame = CFrame.new(px, top - DROP - THICK / 2, pz)
					e.c.CFrame = CFrame.new(px, top - DROP - 8, pz)
					B.cells[k] = e
				end
			end
			for _, e in ipairs(free) do e.v:Destroy(); e.c:Destroy() end
			local list = {}
			for _, e in pairs(B.cells) do list[#list + 1] = e.v; list[#list + 1] = e.c end
			state.baseParts = list -- ;cleanup and unload read it
		end
		sync()
		local acc = 0
		ctx.connect("baseplate", S.RunService.Heartbeat, function(dt)
			acc = acc + dt
			if acc < 0.25 then return end
			acc = 0
			sync()
		end)
		return true
	end
end
def({ "baseplate" }, "", "Endless smooth plastic baseplate in MIC UP / MIC UP 18+: very dark grey, 50% opacity, 10% reflectance, with the game's own texture; the game's baseplate stays as it is. Follows you and the camera", "map floor ground mic up glass infinite endless", function()
	if not (MICUP[game.PlaceId] or tostring(game.Name):lower():find("mic up", 1, true)) then
		return ctx.notify("baseplate only works in MIC UP and MIC UP 18+ (this is place " .. game.PlaceId .. ")", 5)
	end
	local ok, why = ctx.baseplate(true)
	ctx.notify(ok and "Baseplate extended: endless smooth plastic floor (only you can see and stand on it)" or why, 5)
end)

def({ "removebaseplate", "nobaseplate" }, "", "Remove the baseplate that ;baseplate added (the game's own was never touched)", "map floor ground delete void", function()
	if #(state.baseParts or {}) == 0 then return ctx.notify("No extended baseplate to remove") end
	ctx.baseplate(false)
	ctx.notify("Removed the extended baseplate")
end)

-- ===== PLAYER PROFILE =====
-- target resolution for ;player: user id or exact username, then exact display name(s), then the start of either, then anywhere in either. Returns the best tier; more than one = ambiguous
function ctx.matchPlayers(q, all)
	all = all or S.Players:GetPlayers()
	local ql, id, tiers = tostring(q):lower(), tonumber(q), { {}, {}, {}, {} }
	for _, p in ipairs(all) do
		local n, d = p.Name:lower(), p.DisplayName:lower()
		local t = ((id and p.UserId == id) or n == ql) and 1 or d == ql and 2 or (n:sub(1, #ql) == ql or d:sub(1, #ql) == ql) and 3 or (n:find(ql, 1, true) or d:find(ql, 1, true)) and 4 or nil
		if t then table.insert(tiers[t], p) end
	end
	for _, t in ipairs(tiers) do if #t > 0 then return t end end
	return {}
end
do -- ;selftest also checks the matching
	local st0 = ctx.selftest
	function ctx.selftest()
		local A, B, C = { Name = "Fread", DisplayName = "Bob", UserId = 11 }, { Name = "bobby", DisplayName = "Rob", UserId = 22 }, { Name = "xbobx", DisplayName = "Bob", UserId = 33 }
		local all = { A, B, C }
		assert(ctx.matchPlayers("fread", all)[1] == A and #ctx.matchPlayers("fread", all) == 1, "player: exact username")
		assert(#ctx.matchPlayers("bob", all) == 2, "player: a shared display name is ambiguous")
		assert(ctx.matchPlayers("bobb", all)[1] == B, "player: start of a name")
		assert(ctx.matchPlayers("22", all)[1] == B, "player: user id")
		assert(#ctx.matchPlayers("zzz", all) == 0, "player: no match")
		st0()
	end
end
def({ "player" }, "<player>", "Open the Players tab, or straight into a player's profile (username, display name or user id; the start is enough)", "profile card avatar outfit friends info players", function(q)
	if not q or q == "" or q:lower() == "all" or q:lower() == "others" then
		if ui.closeProfile then ui.closeProfile(true) end
		return ctx.openTab("Players")
	end
	local list = q:lower() == "me" and { lp } or ctx.matchPlayers(q)
	if #list == 1 then return ui.openProfile(list[1]) end
	if ui.closeProfile then ui.closeProfile(true) end
	ctx.openTab("Players")
	if #list == 0 then return ctx.notify("No player in this server matches '" .. q .. "'", 4) end
	if ui.plSearch then ui.plSearch(q) end
	local names = {}
	for i = 1, math.min(#list, 4) do names[i] = list[i].Name end
	ctx.notify(("%d players match '%s': %s%s. Pick one in the list"):format(#list, q, table.concat(names, ", "), #list > 4 and ", ..." or ""), 5)
end)

-- ===== TOOLS =====
-- source: a filled BUILTIN slot first, then the matching GITHUB link
local TOOLS = {
	liu = { title = "LiU", names = { "liu", "lighting", "lightingutility" }, builtin = "Lighting Utility", github = "LiU" },
	dex = { title = "Dex++", names = { "dex", "explorer", "dexpp" }, builtin = "Dex", github = "Dex++" },
	cobalt = { title = "Cobalt", names = { "cobalt", "cspy", "cobaltspy" }, builtin = "Cobalt", github = "Cobalt" },
	kelsec = { title = "Kelsec", names = { "kelsec", "executor", "exec" }, builtin = "Kelsec", github = "Kelsec" },
	workwell = { title = "WorkWell", names = { "workwell" }, builtin = "WorkWell", github = "WorkWell" },
	hlxp = { title = "KL HL XP", names = { "hlxp" }, builtin = "KL HL XP", github = "HLXP", handle = "__HLXP_SHUTDOWN",
		onKill = function() if env.__HLXP_SHUTDOWN then pcall(env.__HLXP_SHUTDOWN) end end },
	vcb = { title = "VC Bypasser", names = { "vcb", "vcbypass" }, github = "VC Bypasser", own = true, onKill = function() ctx.bus.fire("vcb:cmd", "kill") end, onOpen = function() ctx.bus.fire("vcb:cmd", "open") end },
	rspy = { title = "RSpy", names = { "rspy", "simplespy", "remotespy" }, github = "RSpy" },
	alogger = { title = "ALogger", names = { "alogger", "audiologger" }, github = "ALogger" },
	tetris = { title = "Tetris", names = { "tetris" }, github = "Tetris" },
	wwapf = { title = "WWA Phantom Forces", names = { "workwellpf", "wwapf" }, github = "WWA Phantom Forces (Workwell)" },
	tooleditor = { title = "Tool Properties Editor", names = { "tooleditor", "properties", "toolproperties" }, github = "Tool Properties Editor" },
	klpfxp = { title = "KL PF XP", names = { "klpfxp", "pfxp" }, github = "KL PF XP" },
	-- own = true: the module cleans up after itself (its window is not swept by ;kill's name match); ;kill calls its Unload
	avatars = { title = "Avatar Discovery", names = { "avatars", "avatar" }, github = "Avatar Discovery", handle = "AvatarDiscovery", own = true, onKill = function() if env.AvatarDiscovery then pcall(env.AvatarDiscovery.Unload) end end },
	grass = { title = "Mic Up Grass", names = { "grass" }, builtin = "Mic Up Grass", github = "Mic Up Grass", handle = "KLGrass", own = true, onKill = function() if env.KLGrass then pcall(env.KLGrass.Unload) end end },
}
local TOOL_BY = {}
for key, t in pairs(TOOLS) do
	for _, n in ipairs(t.names) do TOOL_BY[n] = key end
end
local function toolSource(t)
	for _, b in ipairs(BUILTIN) do
		if b.name == t.builtin and (b.src:gsub("%-%-[^\n]*", "")):match("%S") then return b.src end
	end
	if t.github then
		for _, g in ipairs(GITHUB) do
			if g.name == t.github then
				local body, err = ctx.fetch(g.url)
				if body then return body end
				return nil, "download failed (" .. tostring(err) .. ")"
			end
		end
	end
	return nil, "no source yet. Paste it into the '" .. tostring(t.builtin) .. "' slot in KL_rOSAD.lua, or add a GITHUB link for it"
end
local function guiRoots()
	local t = {}
	pcall(function() t[#t + 1] = S.CoreGui end)
	pcall(function() t[#t + 1] = lp.PlayerGui end)
	if gethui then pcall(function() t[#t + 1] = gethui() end) end
	return t
end
local function snapshot()
	local s = {}
	for _, root in ipairs(guiRoots()) do
		for _, c in ipairs(root:GetChildren()) do s[c] = true end
	end
	return s
end
-- ;kill puts back what a tool is known to change, as it was in this server just before the tool loaded
ctx.KILL = {} -- on ctx, not a local: Luau caps locals at 200 per function
ctx.KILL.revert = { liu = { lighting = true, camera = true }, hlxp = { movement = true, camera = true }, klpfxp = { movement = true, camera = true } }
ctx.KILL.light = { "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "FogColor", "FogStart", "FogEnd", "ExposureCompensation", "GlobalShadows", "ColorShift_Top", "ColorShift_Bottom", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
ctx.KILL.hum = { "UseJumpPower", "WalkSpeed", "JumpPower", "JumpHeight", "HipHeight", "MaxSlopeAngle", "AutoRotate", "CameraOffset", "PlatformStand" }
function ctx.KILL.isEffect(o) return o:IsA("PostEffect") or o:IsA("Sky") or o:IsA("Atmosphere") end
function ctx.KILL.save(what)
	local saved = {}
	local function keep(get, props)
		local o = get()
		if not o then return end
		for _, p in ipairs(props) do
			local ok, v = pcall(function() return o[p] end)
			if ok then saved[#saved + 1] = { get, p, v } end
		end
	end
	if what.lighting then
		keep(function() return S.Lighting end, ctx.KILL.light)
		for _, o in ipairs(S.Lighting:GetChildren()) do
			if o:IsA("PostEffect") and o.Name ~= "KLOSAD_Blur" then keep(function() return o end, { "Enabled" }) end
		end
	end
	if what.camera then
		keep(function() return workspace.CurrentCamera end, { "CameraType", "FieldOfView" })
		keep(function() return lp end, { "CameraMaxZoomDistance", "CameraMinZoomDistance", "CameraMode" })
	end
	if what.movement then
		keep(function() return workspace end, { "Gravity" })
		keep(function() return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") end, ctx.KILL.hum) -- looked up again on restore: you may have respawned
	end
	return saved
end
function ctx.KILL.restore(st)
	for _, o in ipairs(st.fx or {}) do pcall(function() o:Destroy() end) end
	for _, s in ipairs(st.saved or {}) do
		pcall(function()
			local o = s[1]()
			if o then o[s[2]] = s[3] end
		end)
	end
end
local killTool -- defined below
local function openTool(key)
	local t, st = TOOLS[key], state.tools[key]
	local M = t.own and t.handle and env[t.handle]
	if M and not M.dead then -- our own modules hide their window, not the ScreenGui: ask the module itself
		if M.open then M.open() else M.cmd("open") end
		return
	end
	if st then
		local shown = t.onOpen ~= nil -- a minimizing tool (VC Bypasser) is never reloaded: it may be mid-bypass
		local alive = false
		for _, g in ipairs(st.guis) do
			if g.Parent then
				alive = true
				pcall(function()
					if g:IsA("ScreenGui") then g.Enabled = true end
					for _, c in ipairs(g:GetChildren()) do
						if c:IsA("GuiObject") and c.Visible then shown = true end
					end
				end)
			end
		end
		if alive and shown and not (t.own and t.handle) then
			if t.onOpen then t.onOpen() end -- a tool that only minimizes (VC Bypasser) is told to come back
			return ctx.notify(t.title .. " reopened")
		end
		killTool(key, true) -- closed, with at most an empty or hidden window left: shut it down and load it fresh
	end
	local src, err = toolSource(t)
	if not src then return ctx.notify(t.title .. ": " .. err, 5) end
	local before = snapshot()
	st = { guis = {}, conns = {}, fx = {} }
	state.tools[key] = st
	local what = ctx.KILL.revert[key]
	if what then
		st.saved = ctx.KILL.save(what)
		if what.lighting then
			st.conns[#st.conns + 1] = S.Lighting.ChildAdded:Connect(function(o)
				if o.Name ~= "KLOSAD_Blur" and ctx.KILL.isEffect(o) then st.fx[#st.fx + 1] = o end
			end)
		end
	end
	-- every new ScreenGui that appears in the next 25 seconds belongs to this tool (tools build theirs late), so ;kill can remove it
	-- shortcut: a window the game opens in those 25 seconds is also caught, when to upgrade: run the tool with a wrapped Instance.new
	local function track(c)
		if c.Name ~= "KLOSAD" and not before[c] and c:IsA("ScreenGui") then st.guis[#st.guis + 1] = c end
	end
	for _, root in ipairs(guiRoots()) do
		st.conns[#st.conns + 1] = root.ChildAdded:Connect(track)
	end
	ctx.runSource(src, t.title)
	task.delay(25, function()
		for _, cn in ipairs(st.conns) do cn:Disconnect() end
		st.conns = {}
	end)
end
-- a tool that was started some other way (executor, another script) is found by its window name
local function killByName(key)
	if TOOLS[key].own then return false end -- the tool cleans up after itself: VC Bypasser's mic button / hud outlive its panel and must not be swept by name ("vcb" matched VCBypass_Mic)
	local words, n = { key, TOOLS[key].title:lower() }, 0
	for _, root in ipairs(guiRoots()) do
		for _, g in ipairs(root:GetChildren()) do
			local nm = g.Name:lower()
			if nm ~= "klosad" then
				for _, w in ipairs(words) do
					if nm:sub(1, #w) == w then pcall(function() g:Destroy() end); n = n + 1; break end -- start of the name only: "dex" was inside the game's "Index"
				end
			end
		end
	end
	return n > 0
end
-- true only if something was actually closed, so ;kill never says "closed" when nothing happened
function killTool(key, force)
	if key == "vcb" and not force then return false end -- VC Bypasser survives ;kill all, ;exit and any internal sweep: only ;kill vcb (force) closes it
	local st = state.tools[key]
	if not st then
		local handle = TOOLS[key].handle -- started some other way (executor): its own shutdown still works
		if not (handle and env[handle]) then return false end
		TOOLS[key].onKill()
		return true
	end
	for _, cn in ipairs(st.conns or {}) do cn:Disconnect() end
	if TOOLS[key].onKill then pcall(TOOLS[key].onKill) end -- tools with their own shutdown get to disconnect their connections
	local n = 0
	for _, g in ipairs(st.guis) do
		if g.Parent and not TOOLS[key].own then pcall(function() g:Destroy() end); n = n + 1 end -- a gui that showed up in the 25 s window (the V2 mic button) is not the tool's panel
	end
	ctx.KILL.restore(st) -- after the tool's own shutdown and windows, so nothing of theirs overwrites it
	state.tools[key] = nil
	S.launched["tool:" .. key] = nil
	return n > 0 or TOOLS[key].onKill ~= nil or st.saved ~= nil
end
ctx.openTool = openTool
-- Load scripts rows use this, so a tool started from the panel is the same tool ;kill knows about
ctx.toolKey = { ["Dex++"] = "dex", Dex = "dex", Cobalt = "cobalt", Kelsec = "kelsec", WorkWell = "workwell",
	["Lighting Utility"] = "liu", LiU = "liu", HLXP = "hlxp", ["KL HL XP"] = "hlxp", RSpy = "rspy", ALogger = "alogger",
	Tetris = "tetris", ["WWA Phantom Forces (Workwell)"] = "wwapf", ["Tool Properties Editor"] = "tooleditor", ["KL PF XP"] = "klpfxp", ["VC Bypasser"] = "vcb", ["Avatar Discovery"] = "avatars", ["Mic Up Grass"] = "grass" }
ctx.killTools = function()
	for key in pairs(TOOLS) do
		killTool(key)
		killByName(key)
	end
end
def({ "hlxp" }, "", "Load KL HL XP (half-life movement and physics)", "movement physics half life", function() openTool("hlxp") end)
def({ "liu", "lighting", "lightingutility" }, "", "Open LiU (Lighting Utility)", "lighting camera blur shaders", function()
	local show = state.tools.liu and env.__LiUtOpen
	if show and ctx.quiet.liu then ctx.quiet.liu = nil return end -- Autostart again (respawn) and it is already running: leave it as it is
	if show and show() then return end -- running: minimized or hidden, the menu comes back
	openTool("liu")
end)
def({ "dex", "explorer", "dexpp" }, "", "Open Dex++ Explorer (loads once, then reopens)", "explorer instances tree", function() openTool("dex") end)
def({ "cobalt", "cspy", "cobaltspy" }, "", "Open Cobalt remote spy", "remote spy", function() openTool("cobalt") end)
def({ "kelsec", "executor", "exec" }, "", "Open Kelsec, the in-game executor (loads once, then reopens)", "execute script run", function() openTool("kelsec") end)
def({ "rspy", "simplespy", "remotespy" }, "", "Open RSpy (SimpleSpy V3 remote spy)", "remote spy", function() openTool("rspy") end)
def({ "alogger", "audiologger" }, "", "Open ALogger (logs sounds as they play)", "audio sound log", function() openTool("alogger") end)
def({ "workwell" }, "", "Open WorkWell aim assist", "aim assist", function() openTool("workwell") end)
def({ "tetris" }, "", "Load Tetris (;untetris closes it)", "game play", function() openTool("tetris") end)
def({ "untetris" }, "", "Unload Tetris", "game close stop", function()
	local a = killTool("tetris")
	local b = killByName("tetris")
	ctx.notify((a or b) and "Tetris closed" or "Tetris isn't loaded")
end)
-- ;vcb opens the VC Bypasser panel (loads the module once). ;vcb mute / unmute / v1 / v2 / run / close talk to it through the ports (ctx.bus), and it reports back its state
ctx.bus.on("vcb:state", function(s) state.vcb = (s and not s.closed) and s or nil end)
-- closing the VC Bypasser only minimizes it: its name then sits in the notification feed (bottom corner) as a line that lights up on hover / click and opens it again
ui.actClick = ui.actClick or {}
ui.actClick.vcbypass = function() ctx.bus.fire("vcb:cmd", "open") end
function ui.vcbText() -- nothing after the name until a bypass is running
	local s = state.vcb
	if s and s.executed then return s.muted and "muted" or "bypassed" end
end
def({ "vcb", "vcbypass" }, "[mute|unmute|v1|v2|run|close]", "Opens the voice chat bypass module. Prevents you from getting kicked from voice chat (optional: mute, unmute, v1, v2, run or close)", "voice chat vc bypass kick mute", function(a)
	local cmd = (a or ""):lower()
	if cmd == "" then cmd = "toggle" end
	if state.vcb then return ctx.bus.fire("vcb:cmd", cmd) end
	openTool("vcb")
	task.spawn(function()
		for _ = 1, 40 do if state.vcb then break end task.wait(0.25) end
		if state.vcb and cmd ~= "toggle" and cmd ~= "open" then ctx.bus.fire("vcb:cmd", cmd) end -- a fresh load opens its panel by itself
	end)
end)
-- ;avatars and ;grass: rOSAD owns the commands. The module loads once (openTool), then is driven through its getgenv handle.
local function ext(key, handle, a, run)
	local M = env[handle]
	if M and not M.dead then return run(M) end
	openTool(key)
	if a == "" then return end -- a fresh load opens its own window
	task.spawn(function()
		for _ = 1, 40 do
			M = env[handle]
			if M and not M.dead then return run(M) end
			task.wait(.25)
		end
	end)
end
def({ "avatars", "avatar" }, "[refresh|close]", "Avatar discovery: filter players by worn items, female keywords and skin brightness, preview their 3D avatar (;kill avatars closes it)", "avatar accessories headless korblox crown opal female skin brightness preview player discover", function(a)
	a = (a or ""):lower()
	ext("avatars", "AvatarDiscovery", a, function(M)
		if a == "refresh" then M.open(); M.refreshAll() elseif a == "close" then M.close() else M.toggle() end
	end)
end)
local MICUP = { [15546218972] = true, [6884319169] = true } -- Mic Up 18+ and the normal game; keep in step with Mic Up Grass
def({ "grass" }, "[on|off|size N|offset N|margin N|blade N|color #hex|avoid|open|close]", "Mic Up only: client-side terrain grass on the baseplates (;kill grass removes it)", "mic up grass terrain baseplate lawn nature blades", function(a)
	if not MICUP[game.PlaceId] then return ctx.notify("Grass only works in Mic Up", 4) end
	a = a or ""
	ext("grass", "KLGrass", a, function(M) M.cmd(a) end)
end)
ctx.owned = { avatars = true, grass = true } -- must come after both defs above: register() refuses owned names
def({ "workwellpf", "wwapf" }, "", "Load WorkWell for Phantom Forces (;kill wwapf closes it)", "aim assist phantom forces pf", function() openTool("wwapf") end)
def({ "properties", "tooleditor" }, "", "Load the Tool Properties Editor (;kill tooleditor closes it)", "tool properties edit inventory", function() openTool("tooleditor") end)
def({ "klpfxp", "pfxp" }, "", "Load KL PF XP, Half-Life / GoldSrc movement in Phantom Forces (;kill klpfxp closes it)", "movement phantom forces pf half life", function() openTool("klpfxp") end)
def({ "kill" }, "<tool>", "Close a loaded tool: dex, kelsec, cobalt, rspy, alogger, workwell, liu, hlxp, tetris, wwapf, tooleditor, klpfxp, avatars, grass, all", "close unload stop tool", function(q)
	if not q then return ctx.notify("Usage: kill <dex|kelsec|cobalt|rspy|alogger|workwell|liu|hlxp|tetris|wwapf|tooleditor|klpfxp|avatars|grass|all>") end
	q = q:lower()
	if q == "all" then ctx.killTools(); return ctx.notify("Closed every loaded tool") end
	local key = TOOL_BY[q]
	if not key then return ctx.notify("Unknown tool: " .. q) end
	-- both ways, no "or": the tracked windows AND anything whose name matches
	local a = killTool(key, true) -- an explicit ;kill <tool> is the one way to close VC Bypasser
	local b = killByName(key)
	ctx.notify((a or b) and (TOOLS[key].title .. " closed") or (TOOLS[key].title .. " isn't loaded"))
end)

ctx.Meta.kill.complete = function(i)
	local out = {}
	if i ~= 1 then return out end
	for key, t in pairs(TOOLS) do
		out[#out + 1] = { text = key, desc = t.title .. (state.tools[key] and "  ·  loaded" or "") }
	end
	out[#out + 1] = { text = "all", desc = "Close every loaded tool" }
	return out
end

def({ "saveinstance", "save" }, "[dec]", "Save the game without humanoids and players (dec = decompile scripts)", "save map download place", function(a)
	if not saveinstance then return ctx.notify("This executor has no saveinstance") end
	local dec = a and (a:lower() == "dec" or a:lower() == "decompile") or false
	local ignore = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then ignore[#ignore + 1] = p.Character end
	end
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("Humanoid") and v.Parent then ignore[#ignore + 1] = v.Parent end
	end
	ctx.notify("Saving...")
	task.spawn(function()
		local ok, e = pcall(saveinstance, { Decompile = dec, SavePlayers = false, IgnoreList = ignore, ExcludeNames = {}, mode = "optimized" })
		if not ok then ok, e = pcall(saveinstance) end
		ctx.notify(ok and "Saved to your executor's workspace folder" or ("Save failed: " .. tostring(e)))
	end)
end)
def({ "freezesave", "fsave", "freezesaveinstance" }, "[dec]", "Save the game with humanoids and players (Freeze Instance Saver)", "save map download place", function(a)
	env.KLOSAD_DECOMPILE = a and (a:lower() == "dec" or a:lower() == "decompile") or false
	for _, g in ipairs(GITHUB) do
		if g.name == "Freeze Instance Saver" then
			local body, err = ctx.fetch(g.url)
			if body then return ctx.runSource(body, g.name) end
			return ctx.notify(g.name .. ": download failed (" .. tostring(err) .. ")")
		end
	end
end)
def({ "ui", "openui" }, "", "Open the panel", "panel window", function() ui.setPanel(true) end)
def({ "exit" }, "", "Exit rOSAD and every tool it started", "quit close unload", function()
	ctx.killTools()
	if env.NameSpoof and env.NameSpoof.Destroy then pcall(env.NameSpoof.Destroy) end
	if _G.__NoSitCleanup then pcall(_G.__NoSitCleanup) end
	ui.unload()
end)
def({ "cmds", "cmd", "commands" }, "", "Open the Commands tab", "help list", function() ctx.openTab("Commands") end)

-- ===== AUTO FEATURES =====
-- Persistence: the script can't read its own source, so it finds the file you saved in the workspace (cfg.selfPath) and keeps a copy in KLOSAD/.
-- The loader (queued for teleports, dropped in autoexec) runs that file first (patched versions are picked up on the next start), then the copy, then SELF_URL.
local function loaderLine()
	local paths = {}
	if cfg.selfPath ~= "" then paths[#paths + 1] = ("%q"):format(cfg.selfPath) end
	paths[#paths + 1] = ("%q"):format(DIR .. "/KL_rOSAD.lua")
	-- link first (the GitHub file is the newest), then the saved copies; a failure is shown as a notification, not only in the console
	return ('local g = (getgenv and getgenv()) or _G if g.KLOSAD_LD and os.time() - g.KLOSAD_LD < 30 then return end g.KLOSAD_LD = os.time() if not game:IsLoaded() then game.Loaded:Wait() end task.wait(1) local ok, e = pcall(function() if "%s" ~= "" then local okh, src = pcall(game.HttpGet, game, "%s") local fn = okh and type(src) == "string" and loadstring(src) if fn then fn() return end end for _, p in ipairs({%s}) do if isfile and isfile(p) then loadstring(readfile(p))() return end end error("no copy of KL_rOSAD.lua found (and the link did not load)") end) if not ok then warn("[KLOSAD autoexec] " .. tostring(e)) pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "KL rOSAD autoexec", Text = tostring(e):sub(1, 180), Duration = 12 }) end) end'):format(SELF_URL, SELF_URL, table.concat(paths, ", "))
end
local function isSelf(body)
	return type(body) == "string" and body:find("KL rOSAD v", 1, true) and body:find("open-source admin/dev panel", 1, true) and body:find("local BUILTIN", 1, true) and true or false
end
-- refresh (manual ;keeposad): re-read the saved script and renew the KLOSAD copy. Otherwise any copy that exists is enough.
local function ensureCopy(refresh)
	local path = DIR .. "/KL_rOSAD.lua"
	if not (isfile and writefile and readfile and listfiles and isfolder) then return false end
	if not refresh and (isfile(path) or (cfg.selfPath ~= "" and isfile(cfg.selfPath))) then return true end
	local src, checked = nil, 0
	local function try(f)
		local ok, body = pcall(readfile, f)
		if ok and isSelf(body) then src = { f = f, body = body } end
		return src ~= nil
	end
	local function scan(dir, depth)
		local ok, files = pcall(listfiles, dir)
		if not ok then return end
		for _, f in ipairs(files) do
			if src then return end
			if isfolder(f) then
				if depth < 2 then scan(f, depth + 1) end
			else
				local ext = f:lower():match("%.(%w+)$")
				local norm = f:gsub("\\", "/")
				-- skip our own KLOSAD copy: selfPath must point at the file the user keeps
				if (ext == "lua" or ext == "luau" or ext == "txt") and norm:sub(-#path) ~= path and checked < 300 then
					checked = checked + 1
					try(f)
				end
			end
		end
	end
	if not (cfg.selfPath ~= "" and isfile(cfg.selfPath) and try(cfg.selfPath)) then
		scan("", 0)
		if not src then scan(".", 0) end
	end
	if not src then
		if isfile(path) then return true end
		-- nothing on disk: download it from GitHub (SELF_URL) so ;keeposad / auto execute never needs a hand-saved file
		if SELF_URL ~= "" then
			local body = ctx.fetch(SELF_URL)
			if isSelf(body) then
				pcall(function()
					if makefolder and not isfolder(DIR) then makefolder(DIR) end
					writefile(path, body)
				end)
				if isfile(path) then ctx.notify("rOSAD: no local copy found, downloaded it from GitHub to " .. path, 5) end
			end
		end
		return isfile(path)
	end
	cfg.selfPath = src.f
	save()
	pcall(function()
		if makefolder and not isfolder(DIR) then makefolder(DIR) end
		writefile(path, src.body)
	end)
	return true
end
local AUTOPATHS = { "../autoexec/KLOSAD_autoload.lua", "autoexec/KLOSAD_autoload.lua", "../../autoexec/KLOSAD_autoload.lua",
	"../autoexecute/KLOSAD_autoload.lua", "autoexecute/KLOSAD_autoload.lua", "../Autoexecute/KLOSAD_autoload.lua", "../Autoexec/KLOSAD_autoload.lua" }
function ctx.setAutoExec(on, quiet)
	cfg.autoExec = on and true or false
	save()
	ctx.disconnect("autoTp")
	if on then
		local have = ensureCopy(not quiet) or SELF_URL ~= ""
		local line = loaderLine()
		local queued = queue_on_teleport and pcall(queue_on_teleport, line) -- covers server hops, rejoins and teleports
		-- queue_on_teleport only lasts for the next teleport and some executors drop it: queue again the moment a teleport starts
		if queue_on_teleport then
			ctx.connect("autoTp", lp.OnTeleport, function() pcall(queue_on_teleport, loaderLine()) end)
		end
		local placed = {} -- covers opening Roblox fresh: the executor's own autoexec folder. Most executors only let scripts write inside the workspace, so this can stay empty
		if writefile then
			pcall(function()
				if makefolder and isfolder and not isfolder(DIR) then makefolder(DIR) end
				writefile(DIR .. "/KLOSAD_autoload.lua", line)
			end)
			for _, p in ipairs(AUTOPATHS) do
				if pcall(writefile, p, line) and isfile and isfile(p) then placed[#placed + 1] = p end
			end
		end
		if quiet and have then return end
		if not have then
			ctx.notify("Can't find a copy of this script to load next time. Save it once in your executor's workspace folder (.lua or .txt, any name), then run ;keeposad again", 10)
		elseif #placed > 0 then
			ctx.notify("Auto execute on. Loader written to " .. placed[1] .. ", it runs on join, hops and rejoins", 7)
		elseif queued then
			ctx.notify("Auto execute on for hops and teleports. This executor can't write to its autoexec folder: copy " .. DIR .. "/KLOSAD_autoload.lua into it once so rOSAD also starts when you open Roblox", 10)
		else
			ctx.notify("This executor can't write to its autoexec folder and has no queue_on_teleport: copy " .. DIR .. "/KLOSAD_autoload.lua into the autoexec folder once", 10)
		end
	elseif not quiet then
		ctx.notify("Auto execute off")
		pcall(function()
			if delfile and isfile then
				for _, p in ipairs(AUTOPATHS) do
					if isfile(p) then delfile(p) end
				end
			end
		end)
	end
end
def({ "keeposad" }, "", "Run rOSAD automatically when you join a game or hop servers", "auto execute autoexec startup persist", function() ctx.setAutoExec(true) end)
def({ "unkeeposad" }, "", "Stop running rOSAD automatically", "auto execute autoexec startup", function() ctx.setAutoExec(false) end)

local avcTimer
-- the ban hooks are always on, so the countdown shows with auto rejoin off too. cfg.avc only decides whether it rejoins when the countdown ends (read at that moment, so switching it mid-countdown works)
local function banned()
	if avcTimer then return end
	local my = os.clock()
	avcTimer, state.vcban = my, my + 300
	ctx.notify(cfg.avc and "Voice chat ban detected. Rejoining in 5 minutes" or "Voice chat ban detected", 6)
	task.delay(300, function()
		if avcTimer ~= my then return end
		avcTimer, state.vcban = nil, nil
		if cfg.avc and S.alive then ctx.Run("rejoin") end
	end)
end
function ctx.vcbanText() -- the countdown line in the corner feed
	local left = math.max(0, math.ceil((state.vcban or 0) - os.clock()))
	return (cfg.avc and "rejoin in " or "") .. ("%d:%02d"):format(left // 60, left % 60)
end
local avcHow
function ctx.setAvc(on, quiet)
	cfg.avc = on and true or false
	save()
	if not avcHow then
		-- 1) the engine event (blocked on some executors, so it is only tried)
		pcall(function()
			local vc = game:GetService("VoiceChatInternal")
			ctx.connect("avc", vc.PlayerModerated, function(uid)
				if uid == lp.UserId then banned() end
			end)
			avcHow = "event"
		end)
		-- 2) also watch CoreGui for Roblox's own "voice chat suspended" message (chat messages are ignored); runs next to the event because the event can connect and still never fire. banned() is guarded by avcTimer, so a double hit is harmless
		pcall(function()
			local cg = game:GetService("CoreGui")
			local function look(o)
				if not (o:IsA("TextLabel") or o:IsA("TextButton")) or not o.Parent then return end
				if o:FindFirstAncestor("KLOSAD") or o:FindFirstAncestor("ExperienceChat") or o:FindFirstAncestor("Chat") then return end
				local s = o.Text:lower()
				if s:find("voice chat", 1, true) and (s:find("suspend", 1, true) or s:find("banned", 1, true)) then banned() end
			end
			ctx.connect("avc", cg.DescendantAdded, function(o) task.delay(0.3, look, o) end)
			avcHow = avcHow and (avcHow .. " + UI watch") or "UI watch"
		end)
	end
	if quiet then return end
	if not on then return ctx.notify("Auto rejoin on VC ban off") end
	ctx.notify(avcHow and ("Auto rejoin on VC ban on (" .. avcHow .. ")") or "Couldn't hook VC ban detection in this executor", 5)
end
def({ "arjvc", "avc", "arvc", "autorejoinvc" }, "[on|off]", "Toggle: rejoin 5 minutes after a voice chat ban (on / off sets it)", "voice vc ban rejoin auto", function(a)
	local on = not cfg.avc
	if a == "on" then on = true elseif a == "off" then on = false end
	ctx.setAvc(on)
end)
-- ===== AUTOSTART: scripts that start when rOSAD runs, and again after every respawn if their "after reset" switch is on =====
local function autoSource(it)
	if it.kind == "builtin" then
		for _, b in ipairs(BUILTIN) do
			if b.name == it.ref then return b.src end
		end
	elseif it.kind == "github" then
		for _, g in ipairs(GITHUB) do
			if g.name == it.ref then return ctx.fetch(g.url) end
		end
	elseif it.kind == "local" then
		local ok, body = pcall(readfile, it.ref)
		if ok then return body end
	elseif it.kind == "url" then
		return ctx.fetch(it.ref)
	end
	return nil, "script not found"
end
-- commands that take you out of the game never run from autostart (exec or respawn), whatever they are called (aliases resolve to the real name)
local LEAVES = { rejoin = true, serverhop = true, smallserver = true, region = true, leave = true }
function ctx.leaves(line)
	local l = tostring(line):lower():gsub("^%s*;?", ""):gsub("^loop%^", "") -- loop^rejoin, "all rejoin" and "alt @name rejoin" leave too
	local w, rest = l:match("^(%S+)%s*(.*)$")
	if w == "all" or w == "alt" then return ctx.leaves((rest:gsub("^@%S+%s*", ""))) end
	return w ~= nil and LEAVES[ctx.Aliases[w] or w] == true
end
ctx.quiet = {} -- tools Autostart is loading right now: LiU starts minimized, Mic Up Grass without its window, VC Bypasser closes once it is on (they read this)
function ctx.autoRun(it)
	local w = it.kind == "cmd" and it.ref:lower():match("%a+")
	local tool = ctx.toolKey[it.name] or (w and ctx.Aliases[w] or w)
	if tool then
		ctx.quiet[tool] = true
		task.delay(30, function() ctx.quiet[tool] = nil end) -- a load that failed must not hide the window later
	end
	if it.kind == "cmd" and ctx.leaves(it.ref) then return ctx.notify("Autostart skipped '" .. it.ref .. "': leave / rejoin / hop commands never run on startup", 5) end
	if it.kind == "cmd" then return task.spawn(ctx.Run, it.ref) end -- a command line, e.g. "antiearrape"
	local key = ctx.toolKey[it.name]
	if key then return ctx.openTool(key) end -- known tools go through the same loader as ;dex etc., so a second run just reopens
	task.spawn(function()
		local src, err = autoSource(it)
		if src then ctx.runSource(src, it.name) else ctx.notify("Autostart " .. it.name .. ": " .. tostring(err or "failed"), 5) end
	end)
end
function ctx.runAutostart(reason)
	if not S.alive then return end -- the delayed start (2 s after exec, 1 s after respawn) of a run that was unloaded meanwhile
	for _, it in ipairs(cfg.autostart.items) do
		if reason == "exec" or it.respawn then ctx.autoRun(it) end
	end
end
def({ "autostart" }, "", "Launch (relaunch) everything in Autostart now, like on execute", "startup launch run exec relaunch autorun", function() ctx.runAutostart("exec") end)
ctx.connect("autoRespawn", lp.CharacterAdded, function(c)

	task.wait(1)
	ctx.runAutostart("respawn")
end)
if cfg.autoExec then task.defer(function() ctx.setAutoExec(true, true) end) end
task.defer(function() ctx.setAvc(cfg.avc, true) end) -- hooks the ban watch even with auto rejoin off (the countdown)

-- ;cleanup [game|scripts]: frees what a client script can free. Roblox gives scripts no way to force the engine's own garbage collection, so this is best effort.
do
	local function mb() local ok, v = pcall(function() return S.Stats:GetTotalMemoryUsageMb() end); return ok and v or 0 end
	function ctx.cleanup(q)
		q = tostring(q or ""):lower()
		local all = q == "" or q == "all"
		local doS, doG = all or q == "scripts" or q == "script", all or q == "game"
		if not (doS or doG) then return ctx.notify("Usage: ;cleanup [game|scripts] (nothing = both)") end
		local m0, k0, out = mb(), collectgarbage("count"), {}
		if doS then
			local n = 0
			for _, fn in ipairs(table.clone(env.KLOSAD_ALL or {})) do if fn ~= ui.unload then pcall(fn); n = n + 1 end end -- stray rOSAD runs
			for _, get in ipairs({ function() return S.CoreGui end, function() return lp.PlayerGui end, function() return S.Lighting end }) do
				pcall(function()
					for _, o in ipairs(get():GetChildren()) do
						if (o.Name == "KLOSAD" and o ~= ui.gui) or (o.Name == "KLOSAD_Blur" and o ~= ui.blur) then o:Destroy(); n = n + 1 end
					end
				end)
			end
			for i = #(state.baseParts or {}), 1, -1 do if not state.baseParts[i].Parent then table.remove(state.baseParts, i) end end
			out[#out + 1] = n .. " stray run/gui removed"
			pcall(collectgarbage, "collect")
		end
		if doG then
			if cleardrawcache and pcall(cleardrawcache) then out[#out + 1] = "drawing cache cleared" end
		end
		task.wait(0.5)
		out[#out + 1] = ("Lua %.1f > %.1f MB, client %.0f > %.0f MB"):format(k0 / 1024, collectgarbage("count") / 1024, m0, mb())
		ctx.notify("Cleanup: " .. table.concat(out, ", "), 6)
	end
	def({ "cleanup", "clean" }, "[game|scripts]", "Free memory: stray rOSAD runs, Lua garbage, drawing cache (nothing = both)", "memory leak optimize clear gc fps lag", ctx.cleanup)
end

-- user notifier: a card (ui.alertUser) when a listed username is in the server, now or when they join; Preferences shows each user's status,
-- polled every cfg.nuPoll seconds in ONE batched request. Exact username, any case.
do
	local info, seen, last, csrf = {}, {}, 0, ""
	ctx.nuInfo = info
	local GREEN, GREY = Color3.fromRGB(60, 200, 90), Color3.fromRGB(150, 150, 150)
	local KIND = { [0] = { "Offline", GREY }, [1] = { "Online", Color3.fromRGB(80, 160, 255) }, [2] = { "In game", GREEN }, [3] = { "In Studio", Color3.fromRGB(255, 160, 50) }, [4] = { "Invisible", GREY } }
	local function inServer(n) for _, p in ipairs(S.Players:GetPlayers()) do if p.Name:lower() == n then return p end end end
	local function redraw() if S.panelOpen and ui.tab == "Preferences" and ui.refreshNu then ui.refreshNu() end end
	local function entry(n) local e = info[n]; if not e then e = { user = n }; info[n] = e end; return e end
	local function hdr(res, name) for k, v in pairs(res.Headers or {}) do if tostring(k):lower() == name then return v end end end
	-- the engine's own request carries your login (presence needs it); the executor's request is the fallback
	local function post(url, tbl)
		local body, res = S.HttpService:JSONEncode(tbl), nil
		for _ = 1, 2 do
			res = nil
			local ok, rq = pcall(function() return S.HttpService:RequestInternal({ Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json", ["x-csrf-token"] = csrf }, Body = body }) end)
			if not (ok and rq and pcall(function() rq:Start(function(_, r) res = r or false end) end)) then res = nil; break end
			local t = os.clock()
			while res == nil and os.clock() - t < 10 do task.wait(0.05) end
			if type(res) ~= "table" then res = nil; break end
			local tok = res.StatusCode == 403 and hdr(res, "x-csrf-token")
			if not tok then break end
			csrf = tok
		end
		if not (res and res.StatusCode == 200) and request then
			local ok, r = pcall(request, { Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
			if ok and type(r) == "table" and (r.StatusCode == 200 or not res) then res = r end
		end
		if res and res.StatusCode == 200 then
			local ok, v = pcall(S.HttpService.JSONDecode, S.HttpService, res.Body)
			return ok and v or nil, "bad reply"
		end
		return nil, res and ("HTTP " .. tostring(res.StatusCode)) or "no response"
	end
	local function check(p)
		if p == lp or seen[p.UserId] or not table.find(cfg.notifyUsers, p.Name:lower()) then return end
		seen[p.UserId] = true
		local e = entry(p.Name:lower())
		e.id, e.user, e.display = p.UserId, p.Name, p.DisplayName
		if ui.alertUser then ui.alertUser(p.UserId, p.Name, p.DisplayName) end
		redraw()
	end
	function ctx.nuScan() for _, p in ipairs(S.Players:GetPlayers()) do check(p) end end
	local function remove(n, msg)
		n = tostring(n or ""):lower():gsub("^@", "")
		if n == "all" then cfg.notifyUsers = {}; table.clear(info) else
			local i = table.find(cfg.notifyUsers, n)
			if not i then return ctx.notify("Not on the notify list: " .. n) end
			table.remove(cfg.notifyUsers, i); info[n] = nil
		end
		save(); redraw()
		ctx.notify(msg or "Notify list updated")
	end
	function ctx.nuRemove(n) remove(n) end
	function ctx.nuAdd(q)
		local added = {}
		for n in tostring(q or ""):gmatch("[^%s,@]+") do
			n = n:lower()
			if not table.find(cfg.notifyUsers, n) then table.insert(cfg.notifyUsers, n); added[#added + 1] = n end
		end
		if #added == 0 then return ctx.notify("Usage: ;notifyuser <username> (or already on the list)") end
		save(); ctx.nuScan(); redraw()
		last = -math.huge -- poll their status now
		ctx.notify("Will alert when in the server: " .. table.concat(added, ", "))
	end
	-- activity text + dot color for a listed name. Roblox has no "idle": Online covers it, Offline adds how long ago they were last seen
	function ctx.nuStatus(n)
		local e = info[n]
		if inServer(n) then return "In this server", GREEN end
		if not e or e.kind == nil then return e and e.why or "checking…", GREY end
		local k = KIND[e.kind] or KIND[0]
		local t = k[1]
		if e.kind == 2 and e.loc and e.loc ~= "" then t = t .. ": " .. e.loc
		elseif e.kind == 0 and e.last then
			local ok, ts = pcall(function() return DateTime.fromIsoDate(e.last).UnixTimestamp end)
			if ok and ts then
				local m = math.max(0, math.floor((os.time() - ts) / 60))
				t = ("%s · last seen %s"):format(t, m < 60 and m .. "m" or m < 2880 and math.floor(m / 60) .. "h" or math.floor(m / 1440) .. "d")
			end
		end
		return t, k[2]
	end
	function ctx.nuPoll()
		local byId, ids, need, bad = {}, {}, {}, {}
		for _, n in ipairs(cfg.notifyUsers) do
			local e, p = entry(n), inServer(n)
			if p then e.id, e.user, e.display = p.UserId, p.Name, p.DisplayName end
			if not e.id then
				local ok, id = pcall(S.Players.GetUserIdFromNameAsync, S.Players, n)
				if ok then e.id = id elseif tostring(id):lower():find("valid") then bad[#bad + 1] = n else e.why = "lookup failed" end
			end
			if e.id then
				byId[e.id] = e; ids[#ids + 1] = e.id
				if not e.display then need[#need + 1] = e.id end
			end
		end
		for _, n in ipairs(bad) do remove(n, "No Roblox user called " .. n) end
		if #need > 0 then
			for _, u in ipairs((post("https://users.roblox.com/v1/users", { userIds = need, excludeBannedUsers = false }) or {}).data or {}) do
				local e = byId[u.id]
				if e then e.user, e.display = u.name, u.displayName end
			end
		end
		if #ids > 0 then
			local r, why = post("https://presence.roblox.com/v1/presence/users", { userIds = ids })
			for _, u in ipairs(r and r.userPresences or {}) do
				local e = byId[u.userId]
				if e then e.kind, e.loc, e.last, e.why = u.userPresenceType, u.lastLocation, u.lastOnline, nil end
			end
			if not r then for _, e in pairs(byId) do e.why = "status unavailable (" .. tostring(why) .. ")" end end
		end
		redraw()
	end
	ctx.connect("nuAdd", S.Players.PlayerAdded, check)
	ctx.connect("nuLeft", S.Players.PlayerRemoving, function(p) seen[p.UserId] = nil end)
	task.delay(3, ctx.nuScan) -- after the gui exists
	task.spawn(function()
		task.wait(4)
		while S.alive do
			if #cfg.notifyUsers > 0 then last = os.clock(); pcall(ctx.nuPoll) end
			repeat task.wait(2) until not S.alive or os.clock() - last >= math.max(15, cfg.nuPoll)
		end
	end)
	def({ "notifyuser", "nuser" }, "<username> [more]", "Alert card whenever this username is in the server (list + status in Preferences)", "notify alert watch user player join friend", function(...) ctx.nuAdd(table.concat({ ... }, " ")) end)
	def({ "unnotifyuser", "unuser" }, "<username|all>", "Remove a username from the notify list", "notify alert watch remove", ctx.nuRemove)
end
end

-- extra command files from KLOSAD/commands (same format, override built-ins with the same name)
ctx.loadFolder(DIR .. "/commands")
-- aliases made with ;alias are saved in the settings; restored here, after every command (including the command files) exists
for a, canon in pairs(cfg.aliases) do
	if ctx.Commands[canon] then ctx.Aliases[a] = canon end
end
ctx.register(function()
	return { names = { "unalias" }, args = "<alias>", desc = "Remove an alias made with alias", tags = "shortcut remove delete", run = function(a)
		a = a and a:lower()
		if a and cfg.aliases[a] then
			cfg.aliases[a] = nil; ctx.Aliases[a] = nil; save()
			ctx.notify("Removed alias " .. a)
		else
			ctx.notify("No saved alias called " .. tostring(a))
		end
	end }
end)
-- [/CMD_EXTRA]

-- [UI_SHARED]
rest("CMD_EXTRA")
-- ===== UI: shared pieces ===================================================
-- Everything below is laid out in the reference deck's own 1080p pixels (panel 685x443, bar 647x51).
-- ui.rescale() zooms it to the real screen, so at 1080p / 100% it matches the reference 1:1.
-- fs(): pt -> px at 1080p, nudged 8% up because Source Sans runs a little smaller than Bahnschrift at the same size.
local function fs(pt) return math.floor(pt * 4 / 3 * 1.08 + 0.5) end
local FONT, FONT_B, FONT_CODE = Enum.Font.SourceSans, Enum.Font.SourceSansSemibold, Enum.Font.Code
local BTN_ON, BTN_OFF = 0.2, 0.25 -- fill transparency of a selected / normal button

local gui = new("ScreenGui", { Name = "KLOSAD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function() gui.Parent = S.CoreGui end)
if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
ui.gui = gui
ui.blur = new("BlurEffect", { Name = "KLOSAD_Blur", Size = 0 }, S.Lighting)

-- UI Opacity is relative: every fill in the panel (tiles, cards, buttons, fields, washes) has a raw transparency designed at 80 %, and is scaled by opacity / 0.8 (20 % -> x0.25, 50 % -> x0.625, 100 % -> x1.25). Scaled elements carry the attribute "raw"; ui.apply rescales them live
S.opK = math.clamp(tonumber(cfg.opacity) or 0.8, 0.2, 1) / 0.8
function S.opx(tr) return math.clamp(1 - (1 - tr) * S.opK, 0, 1) end
function S.winTr() return (1 - math.clamp(tonumber(cfg.opacity) or 0.8, 0.2, 1)) ^ (S.NEWUI and 1.55 or 1) end -- a window's own fill. New UI: 80 % = 0.08, or the text of the window behind reads through
local ord = 0
local function nx() ord = ord + 1; return ord end

-- ===== STYLE SHEET: the one place that says how the UI looks. Widgets read from here, nothing invents its own number =====
-- rCtrl: buttons, option chips, text fields, cards, toasts, tooltips. rPane: windows, big tiles, popups. Smaller shapes (bars, dots, knobs) are clamped to a pill by the corner radius itself
-- Two style sheets share every widget: Legacy UI (the classic look) and New UI (the default dark glass redesign)
local ST_LEGACY = {
	rCtrl = 5, rPane = 8,
	ctrlEdge = 0.7, cardEdge = 0.55,
	btnPt = 9,
	hoverTint = 0.4,
	press = 0.97,
	fill = { hover = 0.15, press = 0.3 },
	glow = { idle = 1, hover = 0.82, press = 0.65, onIdle = 0.55, onHover = 0.4, onPress = 0.3, cardHover = 0.88 },
	slider = { halo = 0.8, haloHeld = 0.6, aura = 0.82, auraHeld = 0.6, swell = 1.06, lift = 1.12 },
}
local ST = NEWUI and {
	rCtrl = 10, rPane = 14, -- larger, softer corners for the dark glass surfaces
	ctrlEdge = 0.8, cardEdge = 0.66,
	btnPt = 9,
	hoverTint = 0.55,
	press = 0.97,
	fill = { hover = 0.2, press = 0.34 },
	glow = { idle = 1, hover = 0.8, press = 0.62, onIdle = 0.5, onHover = 0.34, onPress = 0.26, cardHover = 0.93 },
	slider = { halo = 0.78, haloHeld = 0.55, aura = 0.8, auraHeld = 0.55, swell = 1.06, lift = 1.12 },
} or ST_LEGACY
S.NEWUI, S.ST = NEWUI, ST
-- surface presets of the New UI: fill key, transparency at 80 % UI Opacity, corner, edge transparency. S.surf(parent, kind, x, y, w, h)
ST.timer, ST.stopw = rgb(54, 216, 120), rgb(242, 92, 98) -- a running timer / stopwatch, in Time Tools and on the island
ST.surf = {
	card = { "row", 0.55, ST.rPane, 0.8 }, -- a group of content inside a window
	well = { "glass", 0.75, ST.rPane, 0.7 }, -- darkened page area that cards sit on
	strip = { "ctrlOff", 0.55, ST.rCtrl, 0.75 }, -- toolbar / tab bar behind buttons
}
-- WINDOW LIGHTING: two separate layers of UIStroke rings (a stroke draws outside its frame, so the translucent window itself is never tinted).
-- 1. Shadow (Look and feel > Shadow Opacity): black, wide and faint, logarithmic falloff (quick at the window, then a long tail), lighter at the top than at the bottom.
-- 2. Glow (Look and feel > Glow Opacity): the accent, close to the edge and gone within a few px, only around the lit corner, which travels around the window (S.haloSpin).
-- They used to share the same 20 px at similar strength, and accent under black reads as mud. Now the glow is drawn over the shadow and is gone after 16 px, where only the long faint tail is left.
-- Dark only; the lit edge shows in both themes, nothing shows in Legacy UI.
-- Companion modules call this too (KLOSAD.S.halo). line = the window's own border stroke, if it should turn neutral while the lit edge is there.
-- A clipping frame would cut its own children, so its halo is a sibling that follows it. H.color = another colour than the accent, H.glow = false leaves only the shadow,
-- H.on = false hides all of it; call H.sync() after a change. H.still = true keeps the light in one place
S.halos = {}
S.col = col -- companion modules read the palette from here
-- strengths for rings of growing thickness, so that what they add up to at a distance d (0..1 of the reach) is peak * fall(d). Returns thickness and transparency per ring
function S.rings(count, reach, bend, peak, fall)
	local t, tr, outer = {}, {}, 0
	for i = 1, count do t[i] = reach * (i / count) ^ bend end
	for i = count, 1, -1 do
		local a = peak * fall(((t[i - 1] or 0) + t[i]) / 2 / reach)
		tr[i] = (1 - a) / (1 - outer)
		outer = a
	end
	return t, tr
end
local function fallShadow(d) return 1 - math.log(1 + 9 * d) / math.log(10) end
local function fallGlow(d) return (1 - d) ^ 2 end
function S.halo(f, radius, line)
	local out = f.ClipsDescendants or f:IsA("CanvasGroup")
	local root = new("Frame", { Name = "Halo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Interactable = false }, out and f.Parent or f)
	local H = { f = f, root = root, on = true, glow = true }
	local shade, lit, spin = {}, {}, {}
	local function ring(thick, color, rot, keys)
		local r = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false }, root)
		new("UICorner", { CornerRadius = UDim.new(0, radius) }, r)
		local s = new("UIStroke", { Thickness = thick, Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
		for i, k in ipairs(keys) do keys[i] = NumberSequenceKeypoint.new(k[1], k[2]) end
		local g = new("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(keys) }, s)
		if rot ~= 90 then spin[#spin + 1] = g end
		return s
	end
	local M, N, reach, GLOW = 16, 7, 44, 16 -- rings and reach (px) of the shadow and of the glow
	for i, t in ipairs((S.rings(M, reach, 1.5, 0, fallShadow))) do shade[i] = ring(t, Color3.new(0, 0, 0), 90, { { 0, 0.3 + 0.6 * (i * 0.618 % 1) }, { 1, 0.1 * (i * 0.38 % 1) } }) end -- each ring its own slope: equal ones all round to the next 8 bit step at the same height, which shows as a line
	for i, t in ipairs((S.rings(N, GLOW, 1, 0, fallGlow))) do lit[i] = ring(t, S.accent, 15, { { 0, 0 }, { 0.3, 0.6 }, { 0.55, 1 }, { 1, 1 } }) end
	local edge = ring(1, S.accent, 15, { { 0, 0.25 }, { 0.25, 0.6 }, { 0.6, 1 }, { 1, 1 } })
	function H.sync()
		local new, dark = cfg.uiMode ~= "legacy", cfg.theme == "Dark"
		root.Visible = H.on and new and (not out or f.Visible)
		local _, st = S.rings(M, reach, 1.5, dark and 0.44 * math.clamp((tonumber(cfg.shadow) or 50) / 100, 0, 1) or 0, fallShadow)
		local _, gt = S.rings(N, GLOW, 1, dark and H.glow and 0.5 * math.clamp((tonumber(cfg.glow) or 75) / 100, 0, 1) or 0, fallGlow)
		for i, s in ipairs(shade) do s.Transparency = st[i] end
		for i, s in ipairs(lit) do s.Color, s.Transparency = H.color or S.accent, gt[i] end
		edge.Color, edge.Transparency = H.color or S.accent, H.glow and 0 or 1
		if line then line.Color, line.Thickness, line.Transparency = col(new and "edge" or "accent"), new and 1 or 1.5, new and 0.15 or 0.1 end
	end
	if out then
		local function follow() root.AnchorPoint, root.Position, root.Size, root.ZIndex = f.AnchorPoint, f.Position, f.Size, f.ZIndex end
		for _, p in ipairs({ "AnchorPoint", "Position", "Size", "ZIndex" }) do f:GetPropertyChangedSignal(p):Connect(follow) end
		f:GetPropertyChangedSignal("Visible"):Connect(H.sync)
		follow()
	end
	function H.turn(a) for _, g in ipairs(spin) do g.Rotation = a end end
	H.sync()
	S.halos[#S.halos + 1] = H
	return H
end
-- the lit edge and its glow travel around every window that is on screen, one lap in 7 s at Animation Speed 1x (ENTRY calls this every frame)
local lap = 15
function S.haloSpin(dt)
	if cfg.anim == 0 then return end
	lap = (lap + dt * 360 / 7 * cfg.anim) % 360
	for _, H in ipairs(S.halos) do
		local o = not H.still and H.root or nil
		while o and o:IsA("GuiObject") do o = o.Visible and o.Parent or nil end
		if o then H.turn(lap) end
	end
end
function S.haloSync()
	for i = #S.halos, 1, -1 do
		local H = S.halos[i]
		if H.f.Parent and H.root.Parent then H.sync() else table.remove(S.halos, i) end -- a closed companion module took its window with it
	end
end
-- WINDOW PRESET: every floating rOSAD window goes through here, so they all share one surface, border and glow, and ui.apply keeps all of them on UI Opacity.
-- thick / tr = the accent border of that window in Legacy UI
S.wins = {}
function S.chrome(f, thick, tr)
	S.wins[#S.wins + 1] = f
	paint(f, "BackgroundColor3", "panel")
	f.BackgroundTransparency = S.winTr()
	new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, f)
	local line = new("UIStroke", { Thickness = NEWUI and 1 or thick, Transparency = NEWUI and 0.15 or tr, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	paint(line, "Color", NEWUI and "edge" or "accent")
	if not NEWUI then return end
	S.glass(f)
	S.halo(f, ST.rPane)
end
assert(ST.rPane > ST.rCtrl and ST.rCtrl >= ST_LEGACY.rCtrl, "style sheet: corner tokens")
function S.surf(parent, kind, x, y, w, h)
	local k = ST.surf[kind]
	return S.fr(parent, x, y, w, h, k[1], k[2], k[3], "edge", 1, k[4])
end
-- frame at design-pixel position; fillKey nil = no fill
local function fr(parent, x, y, w, h, fillKey, tr, r, strokeKey, st, str, class) -- class: "CanvasGroup" for what S.pop opens
	local f = new(class or "Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		BackgroundTransparency = fillKey and tr or 1 }, parent)
	if fillKey then paint(f, "BackgroundColor3", fillKey) end
	if S.opScope and fillKey and fillKey ~= "accent" and w >= 14 and h >= 14 then f:SetAttribute("raw", tr); f.BackgroundTransparency = S.opx(tr) end
	if r then
		if S.opScope then r = r <= ST.rCtrl and ST.rCtrl or ST.rPane end -- inside the panel only two corner sizes exist (the command bar above is its own pill)
		new("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	end

	if strokeKey then
		paint(new("UIStroke", { Thickness = st or 1, Transparency = (S.opScope and strokeKey == "edge") and ST.cardEdge or (str or 0), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f), "Color", strokeKey)
	end
	return f
end

S.fr = fr
-- text box of the reference: zero insets, top aligned
local function txt(parent, str, pt, key, x, y, w, h, props)
	local o = new("TextLabel", mix({ BackgroundTransparency = 1, BorderSizePixel = 0, Text = str, TextSize = fs(pt), Font = FONT,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, props), parent)
	paint(o, "TextColor3", key)
	return o
end
-- button variants. key: nil / "btnFill" = secondary (quiet fill), "ctrlOff" / "ctrlOn" = toggle chip (ctrlOn = selected: accent tint + accent label),
-- "primary" = the one main action of a row or page (solid accent, bold contrasting label), "danger" = removes something or throws you out (red label, red tint on hover),
-- "ghost" = glyph / icon button (no fill until hover). Any other theme key = a secondary button with that fill. Disabled = b.Active false (st() dims it).
-- A button that already exists (S.btnSt) tweens to the new look through its st(); a new one is set directly
local VARIANT = {
	primary = { fill = "accent", text = "onAccent", tr = 0, bold = true },
	danger = { fill = "btnFill", text = "danger", tint = "danger", edge = true },
	ghost = { fill = "text", text = "text", tr = 1 },
	tab = { fill = "text", text = "sub", tr = 1 }, -- a tab you are not on (the one you are on is "ctrlOn")
	ctrlOn = { fill = "accent", text = "accentText", tr = 0.78, edge = true, on = true },
}
S.btnV = setmetatable({}, { __mode = "k" }) -- button -> its variant
local function setFill(b, key, tr)
	local v = VARIANT[key or "btnFill"] or { fill = key or "btnFill", text = "text", edge = true }
	local raw = v.tr or tr or BTN_OFF
	local f, stroke = S.btnSt[b], b:FindFirstChildOfClass("UIStroke")
	local old = b.BackgroundColor3
	S.btnV[b] = v
	paint(b, "BackgroundColor3", v.fill)
	paint(b, "TextColor3", v.text)
	b.Font = v.bold and FONT_B or FONT
	b:SetAttribute("raw", raw) -- UI Opacity rescales it live (ui.apply)
	b:SetAttribute("base", S.opx(raw))
	b:SetAttribute("on", v.on == true)
	if stroke then
		paint(stroke, "Color", v.on and "accent" or "edge")
		stroke.Enabled = v.edge == true
	end
	if f then
		b.BackgroundColor3 = old -- the change tweens in st() instead of popping
		f()
	else
		b.BackgroundTransparency = S.opx(raw)
		if stroke then stroke.Transparency = v.on and 0.35 or ST.ctrlEdge end
	end
end
-- reference button: 1px edge, 8px corners, text 9pt, label centred. Hover and press are animated.

-- ONE hover rule for the whole UI. Enter turns it on, and it stays on until the mouse is really outside the object's rectangle (checked every frame while hovered).
-- Roblox fires MouseLeave when a glow / sheen / child appears over the object, which made hover flicker off and never stay lit. fn(true) / fn(false)
-- one mouse hit test for the hover rule and the input block below it. GetMouseLocation is measured from the top of the
-- window while a GUI's AbsolutePosition starts under the topbar, so both were one inset off (S.spotDY is that inset:
-- the cursor light already corrected for it, the hover / block rectangles did not)
function S.mouseIn(o, m)
	local p, z = o.AbsolutePosition, o.AbsoluteSize
	m = m or S.UserInputService:GetMouseLocation()
	local y = m.Y - (S.spotDY or 0)
	return m.X >= p.X and m.X <= p.X + z.X and y >= p.Y and y <= p.Y + z.Y
end
function S.hover(o, fn)
	local on = false
	local function inside() return S.mouseIn(o) end
	local function shown() -- really on screen: it has a size and no ancestor is hidden
		if o.AbsoluteSize.X <= 0 then return false end
		local p = o
		while p and p:IsA("GuiObject") do
			if not p.Visible then return false end
			p = p.Parent
		end
		return true
	end
	local function start()
		if on then return end
		on = true
		fn(true)
		task.spawn(function()
			repeat S.RunService.Heartbeat:Wait() until not (S.alive and o.Parent and inside())
			on = false
			if S.alive and o.Parent then fn(false) end
		end)
	end
	o.MouseEnter:Connect(start)
	-- Roblox only fires MouseEnter when the mouse MOVES. A list that rebuilds its cards (a player joins, a friend loads...) puts a fresh card under a still mouse, which then never lit up,
	-- so the highlight seemed to vanish while the mouse had not left. Look once the layout has placed the new object.
	task.spawn(function()
		for _ = 1, 3 do
			S.RunService.Heartbeat:Wait()
			if not (S.alive and o.Parent) then return end
			if o.AbsoluteSize.X > 0 then break end
		end
		if on or not shown() then return end
		if inside() then start() end
	end)
end
-- THE control look: every button, option chip and strip tab. Six states (idle / hover / focus / press / selected / disabled) all go through st(),
-- so they share one curve, one set of durations and the same parts: fill, hairline (variants with an edge), press scale. Every number comes from ST
S.btnSt = setmetatable({}, { __mode = "kv" }) -- button -> its st(), so setFill can retarget a live button. Weak values too: st() holds its button, and Luau has no ephemerons, so weak keys alone kept every destroyed button
local function btn(parent, str, x, y, w, h, key, tr, cb, pt)
	local b = new("TextButton", { Text = str, TextSize = fs((pt and pt >= 12) and pt or ST.btnPt), Font = FONT, AutoButtonColor = false, BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, parent)
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, b)
	local stroke = new("UIStroke", { Thickness = 1, Transparency = ST.ctrlEdge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	paint(stroke, "Color", "edge")
	setFill(b, key, tr)
	local sc = new("UIScale", {}, b)
	local hot, down, wasLive = false, false, true
	local function st() -- the single place that decides how the button looks
		local v, live = S.btnV[b] or { fill = "btnFill", text = "text", edge = true }, b.Active -- never nil, even if the variant entry was lost
		local h2, d2 = hot and live, down and live
		local base = col(v.fill)
		local c = d2 and base:Lerp(Color3.new(0, 0, 0), 0.18) or h2 and base:Lerp(col(v.tint or "text"), v.tint and 0.25 or 0.08) or base
		tw(b, { BackgroundColor3 = c, BackgroundTransparency = math.max((b:GetAttribute("base") or 0) - (d2 and ST.fill.press or h2 and ST.fill.hover or 0), 0) }, 0.1)
		if live ~= wasLive then wasLive = live; b.TextTransparency = live and 0 or 0.55 end
		stroke.Enabled = v.edge == true
		if v.edge then tw(stroke, { Color = v.on and S.accent or h2 and col("edge"):Lerp(col("text"), ST.hoverTint) or col("edge"), Transparency = (v.on or h2) and 0.35 or ST.ctrlEdge }, 0.1) end
		tw(sc, { Scale = d2 and ST.press or 1 }, 0.1)
	end
	S.btnSt[b] = st
	S.hover(b, function(v) hot = v; if not v then down = false end; st() end)
	b.SelectionGained:Connect(function() hot = true; st() end) -- keyboard / gamepad focus looks like hover
	b.SelectionLost:Connect(function() hot = false; down = false; st() end)
	b:GetPropertyChangedSignal("Active"):Connect(st) -- disabling dims the label at once
	b.MouseButton1Down:Connect(function() down = true; st() end)
	b.MouseButton1Up:Connect(function() down = false; st() end)
	b.MouseButton1Click:Connect(function() if b.Active then cb(b) end end)
	return b
end
-- reference text field: 1px edge, 8px corners, 10px left inset. The styled Frame holds a plain TextBox, because
-- UIPadding / UIStroke on the TextBox itself shifts the caret. Returns the TextBox; its Frame is o.Parent.
local function input(parent, ph, x, y, w, h, pt, fillKey, tr, props)
	if NEWUI then fillKey, tr = "tabOff", 0.4 end -- every New UI field is a recessed well, whatever the caller asked for
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, BackgroundTransparency = S.opx(tr or BTN_OFF) }, parent)
	f:SetAttribute("raw", tr or BTN_OFF)
	paint(f, "BackgroundColor3", fillKey or "ctrlOff")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, f)
	local stroke = new("UIStroke", { Thickness = 1, Transparency = ST.ctrlEdge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	paint(stroke, "Color", "edge")
	-- focus glow: accent rising from the bottom edge, same recipe as buttons (created before the TextBox so the text stays on top)
	local glow = new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false }, f)
	paint(glow, "BackgroundColor3", "accent")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, glow)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 0) }) }, glow)
	local o = new("TextBox", mix({ BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", PlaceholderText = ph, ClearTextOnFocus = false, Font = FONT,
		TextSize = fs(pt or 11), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0) }, props), f)
	paint(o, "TextColor3", "text"); paint(o, "PlaceholderColor3", "hint")

	local focused, hv = false, { f = false, o = false }
	local function edge()
		local hot = hv.f or hv.o
		tw(stroke, { Color = focused and S.accent or hot and col("edge"):Lerp(col("text"), ST.hoverTint) or col("edge"), Thickness = focused and not NEWUI and 2 or 1, Transparency = focused and 0 or hot and 0.4 or ST.ctrlEdge }, 0.1) -- hover only lifts the edge (like a button), the accent and its glow mean "you are typing here"
		tw(glow, { BackgroundTransparency = focused and (NEWUI and ST.glow.hover or ST.glow.onIdle) or ST.glow.idle }, 0.1)
	end
	o.Focused:Connect(function() focused = true; edge() end)
	o.FocusLost:Connect(function() focused = false; edge() end)
	for k, g in pairs({ f = f, o = o }) do
		S.hover(g, function(v) hv[k] = v; edge() end) -- the shared hover rule: stays on until the mouse is really outside
		-- (leaving is handled by S.hover)
	end
	return o
end
local function scroller(parent, x, y, w, h)
	local sc = new("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = col("dim"), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, parent)
	paint(sc, "ScrollBarImageColor3", NEWUI and "dim" or "accent")
	if NEWUI then sc.ScrollBarImageTransparency = 0.45 end
	return sc
end
local function clear(container)
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("GuiObject") then
			themed[c] = nil -- rebuilt lists let go of their rows in the theme registry (it is not weak, see paint)
			for _, d in ipairs(c:GetDescendants()) do themed[d] = nil end
			c:Destroy()
		end
	end
end
local function empty(parent, str)
	if NEWUI then -- empty state: a quiet card with the text in its middle
		local c = fr(parent, 0, 0, 0, 84, "ctrlOff", 0.7, ST.rCtrl, "edge", 1, 0.8)
		c.Size, c.LayoutOrder = UDim2.new(1, 0, 0, 84), nx()
		txt(c, str, 10, "sub", 0, 0, 0, 0, { Size = UDim2.new(1, -48, 1, 0), Position = UDim2.fromOffset(24, 0), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		return
	end
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, LayoutOrder = nx() }, parent)
	txt(f, str, 10, "sub", 17, 14, 480, 34, { TextWrapped = true })
end
local function thumb(kind, id, size) return ("rbxthumb://type=%s&id=%d&w=%d&h=%d"):format(kind, id, size, size) end
local function conn(signal, fn) S.cons[#S.cons + 1] = signal:Connect(fn) end

-- ONE slider look for every slider (notched settings sliders and the per player volume slider): 4 px track, accent fill with a soft glow, white knob with a shadow and an accent halo.
-- hover: halo fades in and the knob swells a little. held: knob lifts, halo and glow get stronger. P.place(f) moves everything, f = 0..1 along the track. Looks from ST.slider
function S.sliderParts(parent, x, y, w, pad)
	local TW, K = w - pad * 2, ST.slider
	local hit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 23) }, parent)
	local function deco(class, props, par) props.Interactable, props.BorderSizePixel = false, 0; return new(class, props, par) end -- decoration never takes the mouse from the slider
	local track = deco("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, pad, 0.5, 0), Size = UDim2.fromOffset(TW, 4), BackgroundTransparency = 0.55 }, hit)
	paint(track, "BackgroundColor3", "edge")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = deco("Frame", { Size = UDim2.fromOffset(0, 4) }, track)
	paint(fill, "BackgroundColor3", "accent")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local aura = deco("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = K.aura }, fill)
	paint(aura, "BackgroundColor3", "accent")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, aura)
	local halo = deco("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = 2 }, hit)
	paint(halo, "BackgroundColor3", "accent")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, halo)
	local shadow = deco("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.82, ZIndex = 3 }, hit)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, shadow)
	local knob = deco("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, hit)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	new("UIStroke", { Thickness = 0.5, Color = Color3.new(0, 0, 0), Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, knob)
	local ks = new("UIScale", {}, knob)
	local P = { hit = hit, track = track, TW = TW }
	local hot, held = false, false
	local function look()
		tw(halo, { BackgroundTransparency = held and K.haloHeld or hot and K.halo or 1 }, 0.1)
		tw(aura, { BackgroundTransparency = held and K.auraHeld or K.aura }, 0.1)
		tw(ks, { Scale = held and K.lift or hot and K.swell or 1 }, 0.1)
	end
	function P.held(on) held = on; look() end
	S.hover(hit, function(v) hot = v; look() end)
	function P.place(f, t) -- f 0..1 along the track; t = tween time (nil = follow the finger directly)
		local p, sz = UDim2.new(0, pad + f * TW, 0.5, 0), UDim2.fromOffset(f * TW, 4)
		if t then
			tw(knob, { Position = p }, t); tw(shadow, { Position = p }, t); tw(halo, { Position = p }, t); tw(fill, { Size = sz }, t)
		else
			knob.Position, shadow.Position, halo.Position, fill.Size = p, p, p, sz
		end
	end
	return P
end
-- hover glow for list cards (same recipe as buttons / fields): the hairline drifts toward the accent and a faint accent glow rises from the bottom edge
function S.lit(f)
	local st, cr = f:FindFirstChildOfClass("UIStroke"), f:FindFirstChildOfClass("UICorner")
	local glow = new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Interactable = false }, f) -- under the card's own content
	paint(glow, "BackgroundColor3", "text") -- a lit card is washed in the text colour, never the accent: accent on accent had no contrast
	if cr then new("UICorner", { CornerRadius = cr.CornerRadius }, glow) end
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0) }) }, glow)
	local rest
	S.hover(f, function(v)
		if v then local k = st and themed[st] and themed[st].Color; rest = st and (k and col(k) or st.Color) end -- the painted colour, not one caught mid tween
		tw(glow, { BackgroundTransparency = v and ST.glow.cardHover or ST.glow.idle }, 0.16)
		if st and rest then tw(st, { Color = v and rest:Lerp(col("text"), ST.hoverTint) or rest }, 0.16) end
	end)
end
-- notched slider (iOS style): the knob follows the finger / mouse freely, the value snaps to the nearest notch and the knob settles into it on release. opts = { { label, value }, ... } in track order. Look = S.sliderParts
function S.notch(parent, y, x, w, opts, key, after, tbl)
	local n, LW = #opts, 40
	local tw0 = w - LW - 8 -- hit area; the label sits to the right of it
	local UIS = S.UserInputService
	local P = S.sliderParts(parent, x, y, tw0, 10)
	local hit, track = P.hit, P.track
	for i = 1, n do -- notch dots
		local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new((i - 1) / (n - 1), 0, 0.5, 0), Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0, BackgroundTransparency = 0.6, ZIndex = 2 }, track)
		paint(d, "BackgroundColor3", "text")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
	end
	local lbl = txt(parent, "", 10, "accentText", x + tw0 + 8, y, LW, 23, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
	local cur
	local function find()
		local v, best, bd = tbl[key], 1, math.huge
		if type(v) ~= "number" then return 1 end
		for i, o in ipairs(opts) do
			local d = math.abs(o[2] - v)
			if d < bd then best, bd = i, d end
		end
		return best
	end
	local function near(f) return math.clamp(math.floor(f * (n - 1) + 0.5) + 1, 1, n) end
	cur = find()
	lbl.Text = opts[cur][1]
	P.place((cur - 1) / (n - 1))
	local moveC, endC
	local gx, gw = 0, 1 -- track position / width frozen when the drag starts (a live UI Scaling change would move the track under the cursor)
	local function commit()
		local v = opts[cur][2]
		if tbl[key] ~= v then
			tbl[key] = v; save()
			if after then after(v) else ui.apply() end
		end
	end
	local function drag(px)
		local f = math.clamp((px - gx) / gw, 0, 1)
		local c = near(f)
		if c ~= cur then
			cur = c; lbl.Text = opts[c][1]
			if key ~= "scale" then commit() end -- live while held; UI Scaling waits for release (it would resize the slider under your cursor)
		end
		P.place(f)
	end
	local function finish()
		if moveC then moveC:Disconnect(); moveC = nil end
		if endC then endC:Disconnect(); endC = nil end
		P.held(false)
		P.place((cur - 1) / (n - 1), 0.16) -- settles into the notch
		commit()
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if moveC then return end
		gx, gw = track.AbsolutePosition.X, math.max(track.AbsoluteSize.X, 1)
		P.held(true) -- the knob lifts while held
		drag(i.Position.X)
		moveC = UIS.InputChanged:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then drag(m.Position.X) end
		end)
		endC = UIS.InputEnded:Connect(function(e)
			if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then finish() end
		end)
	end)
	return hit
end
-- On / Off switch (track + knob, accent track when on): a setting you flip never looks like a button you press. tbl[key] is true / false; after(v) runs on change (else ui.apply)
S.swLook = setmetatable({}, { __mode = "kv" }) -- switch -> its look(); the click handler holds look, so a live switch stays listed
function S.syncSwitches() for _, f in pairs(S.swLook) do pcall(f) end end -- a command can change a setting behind the panel (;arvc, ;keeposad)
function S.switch(parent, x, y, tbl, key, after)
	local hit = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(42, 23) }, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, hit)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(19, 19), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Interactable = false }, hit)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	new("UIStroke", { Thickness = 0.5, Color = Color3.new(0, 0, 0), Transparency = 0.8 }, knob)
	local ks = new("UIScale", {}, knob)
	local function look(t)
		local on = tbl[key] == true
		local k, pos, tr = on and "accent" or "edge", UDim2.new(0, on and 21 or 2, 0.5, 0), on and 0 or 0.35
		if t then
			local c = hit.BackgroundColor3
			paint(hit, "BackgroundColor3", k)
			hit.BackgroundColor3 = c
			tw(hit, { BackgroundColor3 = col(k), BackgroundTransparency = tr }, 0.16)
			tw(knob, { Position = pos }, 0.16)
		else
			paint(hit, "BackgroundColor3", k)
			hit.BackgroundTransparency, knob.Position = tr, pos
		end
	end
	look()
	S.swLook[hit] = look
	S.hover(hit, function(v) -- off: the track lights up too; on: it is full accent already
		tw(ks, { Scale = v and 1.08 or 1 }, 0.1)
		if tbl[key] ~= true then tw(hit, { BackgroundTransparency = v and 0.1 or 0.35 }, 0.1) end
	end)
	hit.MouseButton1Click:Connect(function()
		tbl[key] = not (tbl[key] == true); save()
		look(true)
		if after then after(tbl[key]) else ui.apply() end
	end)
	return hit
end
-- segmented control: one reference button per option, selected = lighter fill. Three or more numeric options become a notched slider instead, On / Off a switch. tbl defaults to cfg; after() runs on change.
local function seg(parent, y, xs, w, opts, key, after, tbl)
	tbl = tbl or cfg
	if #opts == 2 and opts[1][2] == true and opts[2][2] == false then return S.switch(parent, xs[2] + w - 42, y, tbl, key, after) end -- right aligned where the two buttons were
	local allNum = #opts >= 3
	for _, o in ipairs(opts) do if type(o[2]) ~= "number" then allNum = false end end
	if allNum then return S.notch(parent, y, xs[1], xs[#xs] + w - xs[1], opts, key, after, tbl) end
	if NEWUI then fr(parent, xs[1] - 3, y - 3, xs[#xs] + w - xs[1] + 6, 29, "tabOff", 0.5, ST.rCtrl, "edge", 1, ST.cardEdge) end -- the options read as one control
	local bs = {}
	local function refresh()
		for _, o in ipairs(bs) do
			local on = tbl[key] == o.v
			setFill(o.b, on and "ctrlOn" or "ctrlOff", on and BTN_ON or BTN_OFF)
		end
	end
	for i, o in ipairs(opts) do
		bs[i] = { v = o[2], b = btn(parent, o[1], xs[i], y, w, 23, "ctrlOff", BTN_OFF, function()
			tbl[key] = o[2]; save(); refresh()
			if after then after(o[2]) else ui.apply() end
		end) }
	end
	refresh()
end

-- toast: slides up and fades in
do
	local t = new("TextLabel", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70),
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.1, BorderSizePixel = 0,
		Font = FONT, TextSize = fs(11), TextWrapped = true, Visible = false, ZIndex = 50, ClipsDescendants = true }, gui)
	paint(t, "BackgroundColor3", "bar"); paint(t, "TextColor3", "text")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, t)
	paint(new("UIStroke", { Thickness = 1, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, t), "Color", NEWUI and "edge" or "accent")
	-- time-left line along the bottom edge (the padding is 14 / 8, so it reaches out to the edges)
	local prog = new("Frame", { Position = UDim2.new(0, -14, 1, 6), Size = UDim2.new(1, 28, 0, 2), BorderSizePixel = 0, BackgroundTransparency = 0.2 }, t)
	paint(prog, "BackgroundColor3", "accent")
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, t)
	new("UISizeConstraint", { MaxSize = Vector2.new(520, 300) }, t)
	ui.toastScale = new("UIScale", {}, t)
	local id, lastMsg, COPIED = 0, "", "Copied to clipboard"
	t.Active = true -- click the toast to copy its text
	t.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and t.Visible and lastMsg ~= "" and t.Text ~= COPIED and setclipboard then
			pcall(setclipboard, lastMsg)
			ui.toast(COPIED, 1.5)
		end
	end)
	function ui.toast(msg, secs)
		id = id + 1
		local my = id
		t.Text = msg
		if msg ~= COPIED then lastMsg = msg end
		t.Visible = true
		t.Position = UDim2.new(0.5, 0, 1, -50)
		t.BackgroundTransparency, t.TextTransparency = 1, 1
		tw(t, { Position = UDim2.new(0.5, 0, 1, -70), BackgroundTransparency = 0.1, TextTransparency = 0 }, 0.2)
		prog.BackgroundTransparency, prog.Size = 0.2, UDim2.new(1, 28, 0, 2)
		if cfg.anim ~= 0 then
			S.TweenService:Create(prog, TweenInfo.new(secs or 3, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2), BackgroundTransparency = 0.2 }):Play() -- also cancels the previous toast's fade-out of the line
		end
		task.delay(secs or 3, function()
			if id == my then
				tw(t, { BackgroundTransparency = 1, TextTransparency = 1, Position = UDim2.new(0.5, 0, 1, -60) }, 0.16, "exit") -- sinks back where it came from
				tw(prog, { BackgroundTransparency = 1 }, 0.16, "exit")
				task.delay(dur(0.16) + 0.05, function() if id == my then t.Visible = false end end)
			end
		end)
	end
end
-- confirm popup: one at a time, above everything. Destructive buttons call this instead of acting on the first click; Cancel, Escape and a
-- click on the dimmer all just close it, and the action only runs from the red button.
do
	local cur
	local function close()
		local c = cur
		if not c then return end
		cur = nil
		pcall(function() c.conn:Disconnect() end)
		if cfg.anim ~= 0 and c.card and c.card.Parent then
			c.dim.Active = false
			c.dim.Interactable = false
			tw(c.card, { GroupTransparency = 1 }, 0.1, "exit")
			tw(c.scale, { Scale = 0.97 }, 0.1, "exit")
			tw(c.dim, { BackgroundTransparency = 1 }, 0.1, "exit")
			task.delay(dur(0.1), function() pcall(function() c.holder:Destroy() end) end)
		else
			pcall(function() c.holder:Destroy() end)
		end
	end
	function ui.confirm(title, text, onYes, yesLabel)
		close()
		local dim = new("TextButton", { Name = "KLConfirm", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 900 }, gui)
		tw(dim, { BackgroundTransparency = 0.45 }, 0.16)
		local card = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(368, 172),
			BackgroundTransparency = 0.02, BorderSizePixel = 0, ZIndex = 901, Active = true, GroupTransparency = 1 }, dim)
		local cs = new("UIScale", { Scale = cfg.anim == 0 and 1 or 0.96 }, card)
		tw(card, { GroupTransparency = 0 }, 0.16)
		tw(cs, { Scale = 1 }, 0.16)
		paint(card, "BackgroundColor3", "panel")
		new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, card)
		S.glass(card)
		paint(new("UIStroke", { Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card), "Color", "edge")
		txt(card, title or "Are you sure?", 12, "text", 18, 16, 332, 20, { Font = FONT_B })
		txt(card, text or "", 9, "sub", 18, 42, 332, 60, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		btn(card, "Cancel", 128, 128, 104, 26, "btnFill", BTN_OFF, close)
		btn(card, yesLabel or "Delete", 240, 128, 110, 26, "danger", nil, function() close(); if onYes then onYes() end end)
		dim.MouseButton1Click:Connect(close) -- the card sits on top of it, so this is only the click outside
		cur = { holder = dim, dim = dim, card = card, scale = cs, conn = S.UserInputService.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.Escape then close() end end) }
	end
end

-- activation notices: a small stack in a screen corner (Preferences: Active effects list / corner). One line per command with its value, fades in and out
do
	local CORNER = { TL = { 0, 0 }, TR = { 1, 0 }, BL = { 0, 1 }, BR = { 1, 1 } }
	local holder = new("Frame", { Name = "ActFeed", BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 40 }, gui)
	local lay = new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	ui.actScale = new("UIScale", {}, holder)
	local items, n = {}, 0
	ui.actHolder, ui.actCorner = holder, CORNER -- the active effects feed below lives in the same stack
	function ui.actLayout()
		local c = CORNER[cfg.mod.actCorner] or CORNER.BL
		holder.AnchorPoint = Vector2.new(c[1], c[2])
		holder.Position = UDim2.new(c[1], c[1] == 0 and 16 or -16, c[2], c[2] == 0 and 16 or -16)
		lay.HorizontalAlignment = c[1] == 0 and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
		lay.VerticalAlignment = c[2] == 0 and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
		if ui.actReorder then ui.actReorder() end
	end
	function ui.act(label, value)
		if not cfg.mod.actOn then return end
		local txt = (value and value ~= "") and ("<b>%s</b>  %s"):format(esc(label), esc(value)) or ("<b>%s</b>"):format(esc(label))
		local e = items[label]
		if not (e and e.l.Parent) then
			n = n + 1
			local top = (CORNER[cfg.mod.actCorner] or CORNER.BL)[2] == 0
			local l = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, TextTransparency = 1,
				BorderSizePixel = 0, Font = FONT, TextSize = fs(10), RichText = true, Text = txt, LayoutOrder = top and -n or n, ZIndex = 40 }, holder)
			paint(l, "BackgroundColor3", "bar"); paint(l, "TextColor3", "text")
			new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, l)
			new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, l)
			local st = new("UIStroke", { Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, l)
			paint(st, "Color", NEWUI and "edge" or "accent")
			e = { l = l, st = st, id = 0 }
			items[label] = e
		end
		e.l.Text = txt
		e.id = e.id + 1
		local my = e.id
		tw(e.l, { BackgroundTransparency = 0.1, TextTransparency = 0 }, 0.12)
		tw(e.st, { Transparency = 0.4 }, 0.12)
		task.delay(2.5, function()
			if e.id ~= my or not e.l.Parent then return end
			tw(e.l, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.15)
			tw(e.st, { Transparency = 1 }, 0.15)
			task.delay(dur(0.15) + 0.05, function()
				if e.id ~= my then return end
				pcall(function() e.l:Destroy() end)
				if items[label] == e then items[label] = nil end
			end)
		end)
	end
	ui.actLayout()
end

-- active effects: one line per effect that is ON, kept in the corner stack until it is turned off. Read from state.active every 0.2 s, so every way an effect can end
-- (command, death, jump, reset all, a script) removes its line. One-shot commands and "off" still pop up and fade (ui.act above). Look: the pop-up pill with an accent dot
do
	local H, CORNER = ui.actHolder, ui.actCorner
	local pers, seq = {}, 0
	local function order(e) -- active lines hug the corner: under the pop-ups in a bottom corner, above them in a top corner
		local top = (CORNER[cfg.mod.actCorner] or CORNER.BL)[2] == 0
		return top and (-1000000 + e.seq) or (1000000 + e.seq)
	end
	function ui.actReorder()
		for _, e in pairs(pers) do
			if e.l.Parent then e.l.LayoutOrder = order(e) end
		end
	end
	local UTILNAME = { timer = "Timer", stopwatch = "Stopwatch" } -- the two clock lines of the Utilities windows
	local function textOf(k)
		local d = (k == "vcbypass" and ui.vcbText and ui.vcbText()) or (k == "vcban" and ctx.vcbanText())
			or (UTILNAME[k] and ui.utilLine and ui.utilLine(k)) or (state.who and state.who[k]) or (state.val and state.val[k])
		return ('<font color="%s">●</font>  <b>%s</b>%s'):format(hex(S.accent), esc(k == "vcbypass" and "VC Bypass" or k == "vcban" and "VC ban" or UTILNAME[k] or k), d and ("  " .. esc(tostring(d):sub(1, 26))) or "")
	end
	local function drop(k, e)
		pers[k] = nil
		tw(e.l, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.15)
		tw(e.st, { Transparency = 1 }, 0.15)
		task.delay(dur(0.15) + 0.05, function() pcall(function() e.l:Destroy() end) end)
	end
	function ui.syncActive()
		local want = cfg.mod.actOn and state.active or {}
		if state.vcb and state.vcb.open == false then -- the minimized VC Bypasser: a line in this feed (also with active notices off, it is the way back)
			local w = {}
			for k in pairs(want) do w[k] = true end
			w.vcbypass = true
			want = w
		end
		if state.vcban then -- the VC ban countdown: always in the feed, also with active notices off
			local w = {}
			for k in pairs(want) do w[k] = true end
			w.vcban = true
			want = w
		end
		if ui.utilOn then -- the running timer and stopwatch: always in the feed, also with active notices off
			local w
			for _, k in ipairs({ "timer", "stopwatch" }) do
				if ui.utilOn(k) then
					if not w then w = {}; for kk in pairs(want) do w[kk] = true end end
					w[k] = true
				end
			end
			if w then want = w end
		end
		for k, e in pairs(pers) do
			if not want[k] or not e.l.Parent then drop(k, e) end
		end
		for k in pairs(want) do
			local text, e = textOf(k), pers[k]
			if not e then
				seq = seq + 1
				local l = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, TextTransparency = 1,
					BorderSizePixel = 0, Font = FONT, TextSize = fs(10), RichText = true, Text = text, ZIndex = 40 }, H)
				paint(l, "BackgroundColor3", "bar"); paint(l, "TextColor3", "text")
				new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, l)
				new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, l)
				local st = new("UIStroke", { Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, l)
				paint(st, "Color", NEWUI and "edge" or "accent")
				e = { l = l, st = st, seq = seq, text = text }
				l.Active = true
				l.InputBegan:Connect(function(inp) -- right click: a small confirm, then that one effect stops
					if inp.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
					local kk = k
					ui.confirm("Turn off " .. tostring(kk) .. "?", "Its line leaves this list and the effect stops now.", function()
						local off = TOGGLES[kk]
						if off then ctx.Run(off) else state.active[kk] = nil; if ui.syncActive then ui.syncActive() end end
					end, "Turn off")
				end)
				local go = ui.actClick and ui.actClick[k] -- a line with a click action (ui.actClick[name] = fn) is a button: it lights up on hover and press, like a rOSAD chip
				if go then
					l.Active = true
					local sc = new("UIScale", {}, l)
					local hot, down = false, false
					local function lit()
						local a = down and 0.34 or hot and 0.2 or 0 -- how far the fill drifts toward the accent
						tw(l, { BackgroundColor3 = col("bar"):Lerp(S.accent, a), BackgroundTransparency = (down or hot) and 0.02 or 0.1 }, 0.1)
						tw(st, { Transparency = down and 0 or hot and 0.05 or 0.3 }, 0.1)
						tw(sc, { Scale = down and ST.press or 1 }, 0.08)
					end
					l.MouseEnter:Connect(function() hot = true; lit() end)
					l.MouseLeave:Connect(function() hot, down = false, false; lit() end)
					l.InputBegan:Connect(function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then down = true; lit(); pcall(go) end
					end)
					l.InputEnded:Connect(function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then down = false; lit() end
					end)
				end
				l.LayoutOrder = order(e)
				pers[k] = e
				tw(l, { BackgroundTransparency = 0.1, TextTransparency = 0 }, 0.12)
				tw(st, { Transparency = 0.3 }, 0.12)
			elseif e.text ~= text then -- arguments changed (fly 80 > fly 120) or the accent colour did
				e.text, e.l.Text = text, text
			end
		end
	end
	local acc = 0
	conn(S.RunService.Heartbeat, function(dt)
		acc = acc + dt
		if acc < 0.2 then return end
		acc = 0
		pcall(ui.syncActive)
	end)
end

-- world icons: a small icon above your character while ;ghost or ;blink is on (on the copy you walk around in; only you see it). Drawn from plain frames, no image assets, so it never fails to load.
-- ghost = a ghost, blink = a running man with a slash (frozen / lagging for everyone else). White shape, dark outline, a small pop when it appears, a slow bob while it is on
do
	local D = 56 -- icon box, design pixels
	local OUT, FILL, EYE, RED = Color3.fromRGB(18, 18, 22), Color3.new(1, 1, 1), Color3.fromRGB(28, 28, 34), Color3.fromRGB(255, 99, 88)
	-- shapes: { "c", cx, cy, r } circle, { "r", x, y, w, h } rectangle, { "l", x1, y1, x2, y2, thickness } round ended line. pad grows each shape (that is how the outline under the fill is made)
	local GHOST = { { "c", 28, 22, 18 }, { "r", 10, 22, 36, 22 }, { "c", 16, 44, 6 }, { "c", 28, 44, 6 }, { "c", 40, 44, 6 } }
	local EYES = { { "c", 21, 26, 3 }, { "c", 35, 26, 3 } }
	local RUN = {
		{ "c", 33, 11, 6 },
		{ "l", 30, 20, 24, 35, 5 }, -- body
		{ "l", 30, 22, 39, 28, 4.5 }, { "l", 39, 28, 45, 21, 4.5 }, -- front arm
		{ "l", 30, 22, 21, 26, 4.5 }, { "l", 21, 26, 14, 32, 4.5 }, -- back arm
		{ "l", 24, 35, 35, 40, 5 }, { "l", 35, 40, 33, 51, 5 }, -- front leg
		{ "l", 24, 35, 17, 44, 5 }, { "l", 17, 44, 8, 42, 5 }, -- back leg
	}
	local SLASH = { { "l", 6, 6, 50, 50, 5 } }
	local function draw(parent, shapes, pad, color)
		for _, p in ipairs(shapes) do
			local f = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = color }, parent)
			if p[1] == "c" then
				local r = p[4] + pad
				f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(p[2], p[3]), UDim2.fromOffset(r * 2, r * 2)
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
			elseif p[1] == "r" then
				f.Position, f.Size = UDim2.fromOffset(p[2] - pad, p[3] - pad), UDim2.fromOffset(p[4] + pad * 2, p[5] + pad * 2)
			else
				local dx, dy = p[4] - p[2], p[5] - p[3]
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.Position = UDim2.fromOffset((p[2] + p[4]) / 2, (p[3] + p[5]) / 2)
				f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + p[6] + pad * 2, p[6] + pad * 2)
				f.Rotation = math.deg(math.atan2(dy, dx))
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
			end
		end
	end
	local function build(kind, fake, part)
		local gui = new("BillboardGui", { Name = "_klStatusIcon", Size = UDim2.fromOffset(64, 64), AlwaysOnTop = true, LightInfluence = 0,
			StudsOffset = Vector3.new(0, part.Name == "Head" and 2.4 or 4.4, 0), Adornee = part })
		local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(D, D), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
		local sc = new("UIScale", { Scale = 0 }, root)
		if kind == "ghost" then
			draw(root, GHOST, 2, OUT); draw(root, GHOST, 0, FILL); draw(root, EYES, 0, EYE)
		else
			draw(root, RUN, 2, OUT); draw(root, RUN, 0, FILL)
			draw(root, SLASH, 3.5, OUT); draw(root, SLASH, 0, RED) -- the dark edge cuts the slash cleanly out of the runner
		end
		gui.Parent = part
		tw(sc, { Scale = 1.15 }, 0.1)
		task.delay(dur(0.1), function() if sc.Parent then tw(sc, { Scale = 1 }, 0.1) end end)
		if cfg.anim ~= 0 then
			S.TweenService:Create(gui, TweenInfo.new(1.2 / cfg.anim, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = gui.StudsOffset + Vector3.new(0, 0.4, 0) }):Play()
		end
		return { kind = kind, fake = fake, gui = gui, sc = sc }
	end
	local function drop(c)
		pcall(function()
			if cfg.anim == 0 or not c.gui.Parent then c.gui:Destroy() return end
			tw(c.sc, { Scale = 0 }, 0.1)
			task.delay(dur(0.1) + 0.05, function() pcall(function() c.gui:Destroy() end) end)
		end)
	end
	local cur, acc, bad = nil, 0, nil
	conn(S.RunService.Heartbeat, function(dt)
		acc = acc + dt
		if acc < 0.1 then return end
		acc = 0
		local b = state.blink
		local kind = (b and b.fake and b.fake.Parent) and (b.ghost and "ghost" or "blink") or nil
		if cur and (kind ~= cur.kind or b.fake ~= cur.fake or not cur.gui.Parent) then drop(cur); cur = nil end
		if not kind then bad = nil end
		if kind and not cur and b.fake ~= bad then
			local part = b.fake:FindFirstChild("Head") or b.fake:FindFirstChild("HumanoidRootPart")
			if part then
				local ok, c = pcall(build, kind, b.fake, part) -- an icon problem never touches blink itself
				if ok then cur = c else bad = b.fake end
			end
		end
	end)
end

-- user notifier card (;notifyuser): themed like the toast, avatar + display name + username + status, accent ring pulse, 2 pings, stays 20 s, click closes. Shown even with Notifications off
do
	local holder = new("Frame", { Name = "UserAlert", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), BackgroundTransparency = 1,
		Size = UDim2.fromOffset(380, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 60 }, gui)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	local sc, n = new("UIScale", {}, holder), 0
	function ui.alertUser(uid, name, display)
		n = n + 1
		sc.Scale = cfg.scale
		local b = new("CanvasGroup", { LayoutOrder = n, Size = UDim2.fromOffset(380, 92), BackgroundTransparency = 0.05, BorderSizePixel = 0, GroupTransparency = 1, ZIndex = 60 }, holder)
		paint(b, "BackgroundColor3", "bar")
		new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, b)
		local st = new("UIStroke", { Thickness = NEWUI and 1 or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		paint(st, "Color", NEWUI and "edge" or "accent")
		local av = new("ImageLabel", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(60, 60), BorderSizePixel = 0, BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", uid, 150), ZIndex = 61 }, b)
		paint(av, "BackgroundColor3", "row")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		paint(new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, av), "Color", "accent")
		txt(b, "USER IN SERVER", 8, "accentText", 90, 8, 270, 14, { Font = FONT_B, ZIndex = 61 })
		txt(b, display, 14, "text", 90, 22, 276, 22, { Font = FONT_B, ZIndex = 61, TextTruncate = Enum.TextTruncate.AtEnd })
		txt(b, "@" .. name, 9, "sub", 90, 45, 276, 14, { ZIndex = 61, TextTruncate = Enum.TextTruncate.AtEnd })
		local dot = new("Frame", { Position = UDim2.fromOffset(91, 68), Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(60, 200, 90), ZIndex = 61 }, b)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		txt(b, "In this server", 9, "text2", 105, 64, 260, 16, { ZIndex = 61 })
		local prog = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 3), BorderSizePixel = 0, ZIndex = 62 }, b)
		paint(prog, "BackgroundColor3", "accent")
		local tws = {}
		if cfg.anim ~= 0 then
			tws[1] = S.TweenService:Create(prog, TweenInfo.new(20, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) })
			tws[2] = S.TweenService:Create(st, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.7 })
			for _, t in ipairs(tws) do t:Play() end
		end
		tw(b, { GroupTransparency = 0 }, 0.2)
		local closed = false
		local function close()
			if closed then return end
			closed = true
			for _, t in ipairs(tws) do pcall(function() t:Cancel() end) end
			tw(b, { GroupTransparency = 1 }, 0.2)
			task.delay(dur(0.2) + 0.05, function() pcall(function() b:Destroy() end) end)
		end
		new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 70 }, b).MouseButton1Click:Connect(close)
		task.delay(20, close)
		task.spawn(function()
			local s = new("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 2 }, gui)
			for _ = 1, 2 do pcall(s.Play, s); task.wait(0.5) end
			s:Destroy()
		end)
	end
end

-- startup popup: page 1 is always the same, page 2 is a random line. Each page stays 5 seconds (click to skip ahead).
do
	local p = new("TextButton", { Name = "Welcome", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Font = FONT, TextSize = fs(12),
		RichText = true, TextWrapped = true, Text = "", Visible = false, ZIndex = 60 }, gui)
	paint(p, "BackgroundColor3", "bar"); paint(p, "TextColor3", "text")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, p)
	local stroke = new("UIStroke", { Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	paint(stroke, "Color", NEWUI and "edge" or "accent")
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, p)
	new("UISizeConstraint", { MaxSize = Vector2.new(560, 300) }, p)
	ui.popScale = new("UIScale", {}, p)
	local seq, skipped = 0, false
	p.MouseButton1Click:Connect(function() skipped = true end)
	function ui.welcome()
		seq = seq + 1
		local my = seq
		local pages = {
			("rOSAD loaded. Panel: %s. Command bar: %s. Lost? Type ;cmds."):format(keyStr(cfg.panelKey), keyStr(cfg.barKey)),
			WELCOME[math.random(#WELCOME)],
		}
		local function show(i)
			p.Text = esc(pages[i]) .. '   <font color="' .. hex(col("dim")) .. '">' .. i .. "/2</font>"
		end
		local function hold(sec)
			local t = 0
			skipped = false
			while t < sec and my == seq and S.alive and not skipped do
				task.wait(0.1)
				t = t + 0.1
			end
			return my == seq and S.alive
		end
		task.spawn(function()
			show(1)
			p.Visible = true
			p.BackgroundTransparency, p.TextTransparency = 1, 1
			p.Position = UDim2.new(0.5, 0, 0.08, -14)
			tw(p, { BackgroundTransparency = 0.1, TextTransparency = 0 }, 0.25); tw(p, { Position = UDim2.fromScale(0.5, 0.08) }, 0.3); tw(stroke, { Transparency = 0 }, 0.25)
			if not hold(5) then return end
			show(2)
			if not hold(5) then return end
			tw(p, { BackgroundTransparency = 1, TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.08, -8) }, 0.16, "exit"); tw(stroke, { Transparency = 1 }, 0.16, "exit")
			task.wait(dur(0.16) + 0.05)
			if my == seq then p.Visible = false end
		end)
	end
end

-- FPS / ping overlay for ;showfps: alone it is the same compact pill as before. ;showpos fuses its block into that pill, so the pair is one panel, not two boxes
do
	local hud = new("TextLabel", { Name = "Hud", BackgroundTransparency = NEWUI and 0.28 or 0.35, BorderSizePixel = 0, Font = FONT, TextSize = fs(10), Text = "",
		RichText = true, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Visible = false, ZIndex = 45 }, gui)
	paint(hud, "BackgroundColor3", "bar"); paint(hud, "TextColor3", "text")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, hud)
	if NEWUI then
		paint(new("UIStroke", { Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hud), "Color", "edge")

	end
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and 12 or 10), PaddingRight = UDim.new(0, NEWUI and 12 or 10), PaddingTop = UDim.new(0, NEWUI and 7 or 5), PaddingBottom = UDim.new(0, NEWUI and 7 or 5) }, hud)
	ui.hudScale = new("UIScale", {}, hud)
	function ui.layoutHud()
		local c = cfg.mod.fpsCorner
		local right, bottom = c:sub(2, 2) == "R", c:sub(1, 1) == "B"
		hud.AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0)
		hud.Position = UDim2.new(right and 1 or 0, right and -12 or 12, bottom and 1 or 0, bottom and -12 or 12)
	end
	local W = math.ceil(fs(9) * 0.66 * 27) + 20 -- 27 monospace columns (the widest showpos line) plus padding; a fixed width is what keeps the fused panel still
	local onFps, onPos, fpsTxt, posTxt = false, false, "", ""
	local function refresh()
		hud.Text = (onPos and (onFps and (fpsTxt .. "\n") or "") .. '<font face="Code" size="' .. fs(9) .. '">' .. posTxt .. "</font>") or fpsTxt
		hud.AutomaticSize = onPos and Enum.AutomaticSize.Y or Enum.AutomaticSize.XY
		hud.Size = UDim2.fromOffset(onPos and W or 0, 0)
		hud.TextXAlignment = onPos and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center -- alone: the old centred pill
		hud.Visible = onPos or (onFps and not cfg.mod.islFps) -- Preferences: FPS / ping in the dynamic island moves them up there
	end
	ui.hudRefresh = refresh -- the preference switch redraws the pill at once
	function ui.showHud(on)
		onFps, fpsTxt = on, ""
		if not on then ui.fpsTxt = "" end
		ctx.disconnect("hud")
		if on then
			local acc, frames = 0, 0
			ctx.connect("hud", S.RunService.Heartbeat, function(dt)
				acc, frames = acc + dt, frames + 1
				if acc < 0.5 then return end
				local ok, ping = pcall(function() return S.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
				fpsTxt = ("%d FPS  |  %s ms"):format(math.floor(frames / acc + 0.5), ok and tostring(math.floor(ping)) or "-")
				ui.fpsTxt = fpsTxt -- the dynamic island reads the same numbers
				acc, frames = 0, 0
				refresh()
			end)
		end
		ui.layoutHud(); refresh()
	end
	local AIM_FAR, WIND, aim = 5000, { "N", "NW", "W", "SW", "S", "SE", "E", "NE" }, RaycastParams.new()
	aim.FilterType = Enum.RaycastFilterType.Exclude
	-- ;showpos: one line per idea in fixed monospace columns, so a changing digit never moves a column; it sits under the FPS line in the same pill
	function ui.showPos(on)
		onPos, posTxt = on, on and "..." or ""
		ctx.disconnect("showposHud")
		if on then
			local acc = 0
			ctx.connect("showposHud", S.RunService.RenderStepped, function(dt)
				acc = acc + dt
				if acc < 0.1 then return end
				acc = 0
				local r, h = ctx.root(), ctx.hum()

				-- every column is the same width and every number after the label starts on the same column, so a changing digit never shifts a line
				local body = "no character"
				if r and h then
					local v, p = r.AssemblyLinearVelocity, r.Position
					local rx, ry = r.CFrame:ToOrientation()
					body = ("POS %7.2f %7.2f %7.2f\nANG %7.2f %+7.2f\nVEL %7.2f %7.2f %+7.2f\n%s  %d HP"):format(
						p.X, p.Y, p.Z, math.deg(ry), math.deg(rx), v.Magnitude, Vector3.new(v.X, 0, v.Z).Magnitude, v.Y,
						(h:GetState()).Name, math.floor(h.Health + 0.5))
				end
				-- the camera: where it is, where it points (yaw, pitch, compass with -Z as north), field of view, zoom, and the first thing in the middle of the screen
				local cam = workspace.CurrentCamera
				local at, look = cam.CFrame.Position, cam.CFrame.LookVector
				local cx, cy = cam.CFrame:ToOrientation()
				aim.FilterDescendantsInstances = { ctx.lp.Character }
				local hit = workspace:Raycast(at, look * AIM_FAR, aim)
				local name, spot = "nothing", ""
				if hit then
					local m = hit.Instance:FindFirstAncestorOfClass("Model")
					local who = m and S.Players:GetPlayerFromCharacter(m)
					name = (who and "@" .. who.Name or hit.Instance.Name):gsub("[^%g ]+", "?"):sub(1, 14)
					spot = ("\nHIT %7.2f %7.2f %7.2f"):format(hit.Position.X, hit.Position.Y, hit.Position.Z)
				end
				posTxt = body .. ("\nCAM %7.2f %7.2f %7.2f\nDIR %7.2f %+7.2f  %s\nFOV %7.2f ZOOM %7.2f\nAIM %-14s "):format(
					at.X, at.Y, at.Z, math.deg(cy), math.deg(cx), WIND[math.floor(math.deg(cy) / 45 + 0.5) % 8 + 1],
					cam.FieldOfView, (at - cam.Focus.Position).Magnitude, name):gsub("[&<>]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" })
					.. (hit and ("%8.1f"):format(hit.Distance) or "") .. spot
				refresh()
			end)
		end
		ui.layoutHud(); refresh()
	end
end

-- ===== search: shared by the command bar and the Commands tab ============
-- one entry per command: canonical name first, then its aliases
function ui.entries()
	local by, out = {}, {}
	for alias, canon in pairs(ctx.Aliases) do
		local e = by[canon]
		if not e then
			local m = ctx.Meta[canon] or {}
			e = { canon = canon, names = { canon }, desc = m.desc or "", args = m.args or "", tags = m.tags or "", cat = ctx.catOf[canon] or "Other" }
			by[canon] = e
			out[#out + 1] = e
		end
		if alias ~= canon then e.names[#e.names + 1] = alias end
	end
	for _, e in ipairs(out) do
		table.sort(e.names, function(a, b)
			if a == b then return false end
			if a == e.canon then return true end
			if b == e.canon then return false end
			return a < b
		end)
	end
	table.sort(out, function(a, b) return a.canon < b.canon end)
	return out
end
-- matches names, aliases, descriptions and tags. Several words: every word has to match somewhere.
function ui.matches(q)
	local all = ui.entries()
	q = (q or ""):lower():match("^%s*(.-)%s*$")
	if q == "" then return all end
	local words = {}
	for w in q:gmatch("%S+") do words[#words + 1] = w end
	local hits = {}
	for _, e in ipairs(all) do
		local worst
		for _, w in ipairs(words) do
			local s = score(e, w)
			if not s then worst = nil; break end
			worst = math.max(worst or 0, s)
		end
		if worst then hits[#hits + 1] = { e = e, s = worst } end
	end
	table.sort(hits, function(a, b)
		if a.s ~= b.s then return a.s < b.s end
		return a.e.canon < b.e.canon
	end)
	local out = {}
	for _, h in ipairs(hits) do out[#out + 1] = h.e end
	return out
end

-- ===== mouse: a LAYER over the game, never a replacement ==============
-- While the panel, the bar or a profile is open the mouse is free: MouseBehavior is forced to Default and the cursor icon on, every frame, after the game has written them.
-- Nothing is saved and put back. A saved MouseBehavior goes stale (it came back as "holding right click" or "locked" after the game had changed its mind while the UI was open,
-- which is what made the camera spin by itself), so on close the layer simply lets go and the game's own camera script, which writes MouseBehavior every frame, is in charge again.
-- The one thing handed back is a hidden cursor icon, if the game hid it. S.mouseFree stays what the other commands (crosshair, hidecursor, lockmouse) read.
function ui.syncMouse()
	local UIS = S.UserInputService
	if ui.dimSync then ui.dimSync() end -- the bar and every window call this on open / close
	local need = S.panelOpen or S.barOpen or S.profOpen or S.logsOpen or (S.utilLive and S.utilLive())
	if need and not S.mouseFree then
		S.mouseFree = true
		local M = { icon = UIS.MouseIconEnabled } -- icon = whether the game wants the cursor shown, kept up to date by the step below
		S.mouseL = M
		pcall(function()
			S.RunService:BindToRenderStep("KLOSAD_Mouse", Enum.RenderPriority.Last.Value + 10, function()
				-- right click held = the game is turning the camera (a plain drag, or shift lock, which only locks the camera while it is held): that press is the game's,
				-- so MouseBehavior is left to the game until it is released, then the layer forces it free again
				if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and UIS.MouseBehavior ~= Enum.MouseBehavior.Default then UIS.MouseBehavior = Enum.MouseBehavior.Default end
				if not UIS.MouseIconEnabled then M.icon = false; UIS.MouseIconEnabled = true end -- anything off here was written by the game this frame (we set it on last frame)
			end)
		end)
	elseif not need and S.mouseFree then
		S.mouseFree = false
		pcall(function() S.RunService:UnbindFromRenderStep("KLOSAD_Mouse") end)
		local M = S.mouseL
		S.mouseL = nil
		if M and M.icon == false then UIS.MouseIconEnabled = false end
	end
end
-- ===== avatar value: what a player wears, priced through MarketplaceService (same method as the profile's Outfit tab) =====
-- One asset cache for the whole session (the same hat is looked up once), shared by the profile and Home. At most 3 lookups run at a time and every real call is followed by a short wait, so a full server stays under the throttle.
-- Counts worn accessories, shirt, pants, t-shirt and face. Limited / off sale items have no price in game: counted separately, not added. The server total only uses characters that are loaded; a player who streams in later is added then.
do
	 local AV = { asset = {}, failT = {}, pend = {}, user = {}, busy = {}, skip = {}, rapC = {}, rapF = {}, workers = 0 }
	 ctx.AV = AV
	 function AV.comma(n) local s = tostring(math.floor((tonumber(n) or 0) + 0.5)); return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
	 local function priceOf(info) -- price, or 0 + the reason it is not counted
		 local cd = info.CollectiblesItemDetails
		 if info.IsLimited or info.IsLimitedUnique or (type(cd) == "table" and cd.IsLimited) then return 0, "limited" end
		 local price = tonumber(info.PriceInRobux)
		 if info.IsForSale and price and price > 0 then return price end
		 if info.IsForSale then return 0 end
		 return 0, "off"
	 end
	 function AV.info(id) -- yields; nil = could not be looked up (retried after 30 s)
		 local c = AV.asset[id]
		 if c then return c end
		 if AV.failT[id] and os.clock() - AV.failT[id] < 30 then return nil end
		 if AV.pend[id] then -- another worker is already asking for this asset
			 local t = os.clock()
			 while AV.pend[id] and os.clock() - t < 15 do task.wait(0.05) end
			 return AV.asset[id]
		 end
		 AV.pend[id] = true
		 local ok, res = pcall(function() return S.MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset) end)
		 AV.pend[id] = nil
		 if ok and type(res) == "table" then AV.asset[id] = res; task.wait(0.15); return res end
		 AV.failT[id] = os.clock()
	 end
	 -- what a limited is worth: a new UGC limited reports its lowest resale price in the product info, a classic limited has a recent average price (RAP) on the economy API. Cached; a failed lookup is retried after 60 s
	 function AV.limitedPrice(id, info) -- yields; nil = unknown
		 if AV.rapC[id] then return AV.rapC[id] end
		 if AV.rapF[id] and os.clock() - AV.rapF[id] < 60 then return nil end
		 local cd = type(info) == "table" and info.CollectiblesItemDetails
		 local v = type(cd) == "table" and tonumber(cd.CollectibleLowestResalePrice) or nil
		 if not (v and v > 0) then
			 local body = ctx.fetch("https://economy.roblox.com/v1/assets/" .. id .. "/resale-data")
			 local ok, d = pcall(function() return S.HttpService:JSONDecode(body) end)
			 v = ok and type(d) == "table" and tonumber(d.recentAveragePrice) or nil
			 task.wait(0.25)
		 end
		 if v and v > 0 then AV.rapC[id] = v; return v end
		 AV.rapF[id] = os.clock()
	 end
	 local function wornIds(p, web) -- web = also ask Roblox when the character is not loaded (profile only, the server scan skips those)
		 local ids, seen = {}, {}
		 local function add(id) id = tonumber(id); if id and id > 0 and not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
		 local ok, desc = pcall(function()
			 local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			 if h then return h:GetAppliedDescription() end
			 if web then return S.Players:GetHumanoidDescriptionFromUserId(p.UserId) end
		 end)
		 if ok and desc then
			 pcall(function() for _, a in ipairs(desc:GetAccessories(true)) do add(a.AssetId) end end)
			 for _, k in ipairs({ "Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do pcall(function() add(desc[k]) end) end
		 end
		 return ids
	 end
	 function AV.fresh(uid) local r = AV.user[uid]; return r ~= nil and os.clock() - r.t < (r.miss > 0 and 30 or 300) end -- a value with failed lookups is retried after 30 s, a complete one lasts 5 min
	 function AV.value(p, web) -- yields; { total, priced, n, other, miss } or nil when the outfit is not available
		 local uid = p.UserId
		 if AV.fresh(uid) then return AV.user[uid] end
		 if AV.busy[uid] then
			 local t = os.clock()
			 while AV.busy[uid] and os.clock() - t < 30 do task.wait(0.1) end
			 return AV.user[uid]
		 end
		 AV.busy[uid] = true
		 local rec
		 pcall(function()
			 local ids = wornIds(p, web)
			 if #ids == 0 then return end
			 local r = { total = 0, priced = 0, n = #ids, other = 0, miss = 0, lim = 0 }
			 for _, id in ipairs(ids) do
				 local info = AV.info(id)
				 if not info then
					 r.miss = r.miss + 1
				 else
					 local price, why = priceOf(info)
					 local rap = (why == "limited") and AV.limitedPrice(id, info) or nil
					 if rap then r.total = r.total + rap; r.priced = r.priced + 1; r.lim = r.lim + 1
					 elseif why then r.other = r.other + 1
					 else r.total = r.total + price; r.priced = r.priced + 1 end
				 end
			 end
			 r.t = os.clock()
			 AV.user[uid] = r
			 rec = r
		 end)
		 AV.busy[uid] = nil
		 return rec
	 end
	 function AV.srvTotal() -- value of everyone in the server who has been counted: total, counted, players
		 local total, done, of = 0, 0, 0
		 for _, p in ipairs(S.Players:GetPlayers()) do
			 of = of + 1
			 local r = AV.user[p.UserId]
			 if r then done = done + 1; total = total + r.total end
		 end
		 return total, done, of
	 end
	 function AV.srvStep() -- Home calls this once a second while it is open: 3 workers take the players that have no fresh value yet
		 if AV.workers > 0 then return end
		 local q, now = {}, os.clock()
		 for _, p in ipairs(S.Players:GetPlayers()) do
			 local uid = p.UserId
			 if p.Character and not AV.fresh(uid) and not (AV.skip[uid] and now - AV.skip[uid] < 20) then q[#q + 1] = p end
		 end
		 for _ = 1, math.min(3, #q) do
			 AV.workers = AV.workers + 1
			 task.spawn(function()
				 while S.alive do
					 local p = table.remove(q)
					 if not p then break end
					 local ok, r = pcall(AV.value, p)
					 if not (ok and r) then AV.skip[p.UserId] = os.clock() end -- no outfit yet: not asked again for 20 s
				 end
				 AV.workers = AV.workers - 1
			 end)
		 end
	 end
end
-- [/UI_SHARED]

-- [UI_BAR]
rest("UI_SHARED")
-- ===== UI: command bar (slides 2-3: 647x51 pill at 318, list 593 wide right under it) ==============
do
	-- full screen CanvasGroup: fades the bar, list and popup as one (the list hangs outside the bar, so the bar itself can't be the group)
	local barFade = new("CanvasGroup", { Name = "BarFade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 21 }, gui)
local bar = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(647, 51), BackgroundTransparency = 1 }, barFade)
	ui.barScale = new("UIScale", {}, bar)
	local pill = fr(bar, 0, 0, 647, 51, "bar", NEWUI and 0.06 or 0, NEWUI and 18 or 25, NEWUI and "edge" or "accent", NEWUI and 1 or 2, NEWUI and 0.15 or 0.35)
	-- the same soft drifting circle glows as behind the panel (UI_PANEL): stacked circles at tiny alpha in a CanvasGroup that clips to the corners, each drifting to a random spot over 14 to 28 s.
	-- shortcut: the panel keeps its own copy of this recipe (bigger circles, 4 glows); merge both into one builder if the look ever changes. k = strength against the panel's (the list is fainter)
	S.glowFields = {}
	local function glowField(parent, w, h, radius, k)
		local clip = new("CanvasGroup", { Name = "Glows", Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false }, parent)
		new("UICorner", { CornerRadius = UDim.new(0, radius) }, clip)
		local holds, tws, live, gen, N = {}, {}, false, 0, 12
		for _, g in ipairs(NEWUI and { { true, 0.62, 0.12 }, { true, 0.5, 0.08 }, { false, 0.4, 0.05 } } or { { true, 0.62, 0.3 }, { true, 0.5, 0.22 }, { false, 0.4, 0.12 } }) do -- accent?, diameter / width, alpha in the middle
			local d = w * g[2]
			local hold = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random(0, w), math.random(0, h)), Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = math.random(0, 12) / 100 }, clip)
			hold:SetAttribute("peak", g[3])
			holds[#holds + 1] = hold
			if not g[1] then S.deco(hold) end -- the white glow is dark mode only
			for i = 1, N do
				local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(d * i / N, d * i / N), BorderSizePixel = 0, BackgroundTransparency = 1 }, hold)
				if g[1] then paint(c, "BackgroundColor3", "accent") else c.BackgroundColor3 = Color3.new(1, 1, 1) end
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
			end
		end
		local F = {}
		function F.set(K) -- K = Look and feel > Glow Opacity: 75% = 50% opacity, 100% = a third more glow than that (0 to 0.667), called by ui.setGlow
			K = K * k
			clip.Visible = K > 0
			for _, hd in ipairs(holds) do
				local a = 1 - (1 - hd:GetAttribute("peak") * K) ^ (1 / N)
				for _, c in ipairs(hd:GetChildren()) do c.BackgroundTransparency = 1 - a end
			end
		end
		local function go(hd, my)
			if not live or my ~= gen or not S.alive then return end
			local secs = math.random(140, 280) / 10
			local t = S.TweenService:Create(hd, TweenInfo.new(secs, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.fromOffset(math.random(0, math.floor(clip.Size.X.Offset)), math.random(0, math.floor(clip.Size.Y.Offset))) })
			local ta = S.TweenService:Create(hd, TweenInfo.new(secs * 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { GroupTransparency = math.random(0, 12) / 100 })
			tws[hd] = { t, ta }
			t.Completed:Connect(function() go(hd, my) end)
			t:Play(); ta:Play()
		end
		function F.play() if live or cfg.anim == 0 then return end live, gen = true, gen + 1 for _, hd in ipairs(holds) do go(hd, gen) end end -- only while the bar is open
		function F.stop() live, gen = false, gen + 1 for _, p in pairs(tws) do for _, t in ipairs(p) do t:Cancel() end end tws = {} end
		F.clip = clip
		F.set(math.clamp((tonumber(cfg.glow) or 80) / 100, 0, 1) / 1.5)
		S.glowFields[#S.glowFields + 1] = F
		return F
	end
	glowField(pill, 647, 51, NEWUI and 18 or 25, 1) -- under the text: the labels below are created after this
	pill.Active = true -- a click on the bar never reaches the game
	-- cursor light: a small, faint white circle that follows the mouse over a surface (like Windows 10's reveal highlight). Dark mode only. ENTRY moves it every frame (S.spots)
	S.spots = {}
	function S.spot(parent, w, h, radius, z, area, live)
		local clip = new("CanvasGroup", { Name = "Spot", Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false, ZIndex = z }, parent)
		new("UICorner", { CornerRadius = UDim.new(0, radius) }, clip)
		S.deco(clip)
		local D, N = 120, 10
		local hold = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(D, D), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Interactable = false }, clip)
		local a = 1 - (1 - 0.1) ^ (1 / N) -- 10 % white in the middle, fading to nothing
		for i = 1, N do
			local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(D * i / N, D * i / N), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 - a, Interactable = false }, hold)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
		end
		S.spots[#S.spots + 1] = { area = area, live = live, hold = hold }
		return clip
	end
	S.spot(pill, 647, 51, NEWUI and 18 or 25, 2, pill, function() return S.barOpen end)

	-- typed text and the completion are separate labels so no glyph is drawn twice
	local base = { BackgroundTransparency = 1, Position = UDim2.fromOffset(19, 0), Size = UDim2.fromOffset(610, 51),
		Font = FONT, TextSize = fs(16), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center }
	local ghost = new("TextLabel", mix(base, { Text = "" }), bar)
	paint(ghost, "TextColor3", "dim")
	local box = new("TextBox", mix(base, { ClearTextOnFocus = false, Text = "", PlaceholderText = "" }), bar)
	paint(box, "TextColor3", "text"); paint(box, "PlaceholderColor3", "hint")
	ui.box = box

	local listF = new("Frame", { Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 51), Size = UDim2.fromOffset(593, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, Active = true }, bar)
	paint(listF, "BackgroundColor3", "bar")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, listF)
	paint(new("UIStroke", { Thickness = NEWUI and 1 or 2, Transparency = NEWUI and 0.3 or 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, listF), "Color", NEWUI and "edge" or "accent")
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and 8 or 15), PaddingRight = UDim.new(0, NEWUI and 8 or 15), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, NEWUI and 8 or 10) }, listF)
	local function inset(o, top) -- New UI: a row's highlight is a rounded pill and its text starts inside it
		if not NEWUI then return end
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, o)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, top or 0), PaddingBottom = UDim.new(0, top or 0) }, o)
	end
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, listF)
	-- the list's glows: a zero size first item of the layout (so it takes no room and is drawn under every row) holds the field, which is sized to the whole list; 60 % of the bar's strength
	do
		local holder = new("Frame", { Name = "GlowHolder", LayoutOrder = 0, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Interactable = false }, listF)
		local clip = glowField(holder, 593, 8, ST.rCtrl, 0.6).clip
		local sclip = S.spot(holder, 593, 8, ST.rCtrl, 2, listF, function() return S.barOpen and listF.Visible end)
		clip.Position, sclip.Position = UDim2.fromOffset(NEWUI and -8 or -15, -8), UDim2.fromOffset(NEWUI and -8 or -15, -8)
		local function size() clip.Size = UDim2.fromOffset(listF.AbsoluteSize.X / ui.barScale.Scale, listF.AbsoluteSize.Y / ui.barScale.Scale); sclip.Size = clip.Size end
		listF:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
		size()
	end
	local rows = {}
	for i = 1, 20 do
		local r = new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, BackgroundTransparency = 1,
			Font = FONT, TextSize = fs(14), RichText = true, TextWrapped = true, Text = "", Visible = false, LayoutOrder = i,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, listF)
		paint(r, "TextColor3", "text"); paint(r, "BackgroundColor3", "text")
		inset(r, 2)
		rows[i] = r
	end

	-- suggestions for an empty bar: 4 recent commands, a line, 4 commands from the full list.
	-- Scrolling over one of them hides the other and shows that one in full.
	local ROW = 24
	local function section(order)
		local sf = new("ScrollingFrame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = col("dim"), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			ElasticBehavior = Enum.ElasticBehavior.Never, Visible = false }, listF)
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, sf)
		return sf
	end
	local recentF, allF = section(101), section(103)
	local divF = new("Frame", { LayoutOrder = 102, Size = UDim2.new(1, 0, 0, 9), BackgroundTransparency = 1, Visible = false }, listF)
	local divLine = new("Frame", { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, BackgroundTransparency = 0.5 }, divF)
	paint(divLine, "BackgroundColor3", "dim")
	local hover -- which section the mouse is over
	for name, sf in pairs({ recent = recentF, all = allF }) do
		sf.MouseEnter:Connect(function() hover = name end)
		sf.MouseLeave:Connect(function() if hover == name then hover = nil end end)
	end

	-- full line popup for a highlighted suggestion that the row width cuts off
local tip = new("TextLabel", { Name = "Tip", Visible = false, ZIndex = 20, Size = UDim2.fromOffset(360, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 0.05, BorderSizePixel = 0, Font = FONT, TextSize = fs(13), RichText = true, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, bar)
paint(tip, "BackgroundColor3", "bar"); paint(tip, "TextColor3", "text")
new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, tip)
local tipSt = new("UIStroke", { Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tip)
paint(tipSt, "Color", NEWUI and "edge" or "accent")
new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, tip)
local tipId = 0
local function hideTip() tipId = tipId + 1; tip.Visible = false end
local function showTip(it)
	hideTip()
	if not it or not it.lbl then return end
	local id = tipId
	local plain = it.rich:gsub("<[^>]+>", ""):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
	local ok, sz = pcall(function() return S.TextService:GetTextSize(plain, fs(14), FONT, Vector2.new(10000, ROW)) end)
	if not ok then return end
	task.spawn(function()
		S.RunService.RenderStepped:Wait(); S.RunService.RenderStepped:Wait() -- AbsoluteSize/Position are only valid after layout
		if id ~= tipId or not it.lbl.Parent then return end
		local s = ui.barScale.Scale
		if sz.X <= it.lbl.AbsoluteSize.X / s - (NEWUI and 20 or 4) then return end -- fits, no popup
		local rel, bottom, w = (it.lbl.AbsolutePosition - bar.AbsolutePosition) / s, cfg.pos == "Bottom", listF.Size.X.Offset
		tip.AnchorPoint = Vector2.new(0, bottom and 1 or 0)
		tip.Position = UDim2.fromOffset(math.clamp(rel.X, 647 / 2 - w / 2, 647 / 2 + w / 2 - 360), bottom and -listF.AbsoluteSize.Y / s - 6 or 53 + listF.AbsoluteSize.Y / s + 6) -- outside the list: it used to cover the next rows
		tip.Text = it.rich
		tip.BackgroundTransparency, tip.TextTransparency, tipSt.Transparency, tip.Visible = 1, 1, 1, true
		tw(tip, { BackgroundTransparency = 0.05, TextTransparency = 0 }, 0.1)
		tw(tipSt, { Transparency = 0.4 }, 0.1)
	end)
end
conn(S.UserInputService.InputChanged, function(i)
	if i.UserInputType == Enum.UserInputType.MouseWheel then hideTip() end -- rows move under a scroll
end)

-- position as screen fractions: UIScale can't skew those. Center = the reference's y of 318/1080.
	function ui.layoutBar()
		local p = cfg.pos
		bar.Position = UDim2.fromScale(0.5, p == "Top" and 0.06 or p == "Bottom" and 0.86 or 318 / 1080)
		listF.AnchorPoint = Vector2.new(0.5, p == "Bottom" and 1 or 0)
		listF.Position = p == "Bottom" and UDim2.new(0.5, 0, 0, 0) or UDim2.new(0.5, 0, 0, 53) -- 53 = 51 + 2px nudge
	end

	-- "name / alias <args> - description": names white with the match in accent, the rest in the reference's dim grey
	local function rowText(e, q)
		local names = {}
		for _, n in ipairs(e.names) do names[#names + 1] = hl(n, q) end
		local dim = '<font color="' .. hex(col("dim")) .. '">'
		local s = table.concat(names, " / ")
		if e.args ~= "" then s = s .. " " .. dim .. esc(e.args) .. "</font>" end
		if e.desc ~= "" then s = s .. " " .. dim .. "- " .. esc(e.desc) .. "</font>" end
		return s
	end

	local function hideSug()
		recentF.Visible, allF.Visible, divF.Visible = false, false, false
		hideTip()
	end
	local function sugHighlight(still) -- still = hover: no scrolling, so rows don't slide under the mouse
		for i, it in ipairs(S.sugItems or {}) do
			local on = i == S.sugSel
			if it.lit ~= on then -- only the two rows that change
				it.lit = on
				tw(it.lbl, { BackgroundTransparency = on and 0.85 or 1 }, 0.06) -- a neutral wash, not the accent
			end
			if on and not still then -- keep the selected row inside its scroll window
				local sf, y = it.sf or it.lbl.Parent, it.rowY or (it.lbl.LayoutOrder - 1) * ROW
				local view = sf.Size.Y.Offset
				if y < sf.CanvasPosition.Y then sf.CanvasPosition = Vector2.new(0, y)
				elseif y + ROW > sf.CanvasPosition.Y + view then sf.CanvasPosition = Vector2.new(0, y + ROW - view) end
			end
		end
		showTip((S.sugItems or {})[S.sugSel])
	end
	-- cols > 1 spreads the rows over side by side columns (filled top to bottom, a new column starts at a section header when possible)
	local function addRows(sf, items, cols)
		for _, c in ipairs(sf:GetChildren()) do
			if c:IsA("GuiButton") or c:IsA("GuiLabel") or c.Name == "Cols" then c:Destroy() end
		end
		cols = cols or 1
		local hosts = {}
		if cols > 1 then
			local wrap = new("Frame", { Name = "Cols", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, sf)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
			for c = 1, cols do
				local f = new("Frame", { Size = UDim2.new(1 / cols, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = c }, wrap)
				new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, f)
				hosts[c] = f
			end
		else
			hosts[1] = sf
		end
		local per = math.ceil(#items / cols)
		local col, nrow = 1, 0
		for _, it in ipairs(items) do
			if col < cols and nrow >= per and (it.header or nrow >= per + 6) then col, nrow = col + 1, 0 end
			nrow = nrow + 1
			if it.header then
				local h = new("TextLabel", { Size = UDim2.new(1, -6, 0, ROW), LayoutOrder = nrow, BackgroundTransparency = 1, BorderSizePixel = 0,
					Font = FONT_B, TextSize = fs(12), RichText = true, Text = it.rich, TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Bottom }, hosts[col])
				paint(h, "TextColor3", "accentText")
				inset(h)
			else
				local b = new("TextButton", { Size = UDim2.new(1, -6, 0, ROW), LayoutOrder = nrow, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
					Font = FONT, TextSize = fs(14), RichText = true, Text = it.rich, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, hosts[col])
				paint(b, "TextColor3", "text"); paint(b, "BackgroundColor3", "text")
				inset(b)
				it.lbl, it.sf, it.rowY, it.col, it.row, it.lit = b, sf, (nrow - 1) * ROW, col, nrow, false
				b.MouseButton1Click:Connect(function() ui.pickSug(it) end)
				b.MouseEnter:Connect(function()
					for i, o in ipairs(S.sugItems or {}) do
						if o == it then
							if S.sugSel ~= i then S.sugSel = i; sugHighlight(true) end
							break
						end
					end
				end)
			end
		end
	end
	function ui.sugRender()
		local mode = S.sugMode or "both"
		local recent, full = {}, {}
		for _, line in ipairs(cfg.hist) do recent[#recent + 1] = { text = line, rich = esc(line) } end
		for _, e in ipairs(ui.entries()) do full[#full + 1] = { text = e.canon, rich = rowText(e, "") } end
		local function cut(t, n)
			local o = {}
			for i = 1, math.min(#t, n) do o[i] = t[i] end
			return o
		end
		local cols, grouped = 1, nil
		if mode == "all" then
			-- sections (ctx.CAT_ORDER), each one alphabetical; a header row is not selectable
			local by = {}
			for _, e in ipairs(ui.entries()) do
				by[e.cat] = by[e.cat] or {}
				by[e.cat][#by[e.cat] + 1] = { text = e.canon, rich = rowText(e, "") }
			end
			grouped = {}
			for _, c in ipairs(ctx.CAT_ORDER) do
				if by[c] then
					grouped[#grouped + 1] = { header = true, rich = esc(c) .. ' <font color="' .. hex(col("dim")) .. '">' .. #by[c] .. "</font>" }
					for _, it in ipairs(by[c]) do grouped[#grouped + 1] = it end
				end
			end
			if cfg.sugCols then -- as many 400px columns as the screen holds, up to 3
				local vp = workspace.CurrentCamera.ViewportSize.X / ui.curScale()
				cols = math.clamp(math.floor((vp - 80) / 400), 1, 3)
			end
		end
		local rItems = mode == "all" and {} or (mode == "recent" and recent or cut(recent, 4))
		local aItems = mode == "recent" and {} or (mode == "all" and grouped or cut(full, 4))
		if mode ~= "all" and #rItems == 0 then
			rItems = { { text = "", empty = true, rich = '<font color="' .. hex(col("dim")) .. '">No recent commands yet</font>' } }
		end
		local function height(items, expanded, c)
			if not expanded then return math.min(#items, 4) * ROW end
			local fit = c > 1 and math.floor(workspace.CurrentCamera.ViewportSize.Y / ui.curScale() * 0.55 / ROW) or 0
			return math.min(math.ceil(#items / c), math.max(cfg.lines, 4, fit)) * ROW
		end
		listF.Size = UDim2.fromOffset(cols > 1 and cols * 400 + 30 or 593, 0)
		recentF.Size = UDim2.new(1, 0, 0, height(rItems, mode == "recent", 1))
		allF.Size = UDim2.new(1, 0, 0, height(aItems, mode == "all", cols))
		recentF.Visible, allF.Visible, divF.Visible = mode ~= "all", mode ~= "recent", mode == "both"
		addRows(recentF, rItems, 1); addRows(allF, aItems, cols)
		S.sugItems = {}
		for _, it in ipairs(rItems) do
			if not it.empty then S.sugItems[#S.sugItems + 1] = it end
		end
		for _, it in ipairs(aItems) do
			if not it.header then S.sugItems[#S.sugItems + 1] = it end
		end
		S.sugSel = math.min(S.sugSel or 1, math.max(#S.sugItems, 1))
		listF.Visible = true
		sugHighlight()
	end
	function ui.pickSug(it)
		if it.empty or not S.barOpen then return end -- rows stay clickable while the bar fades out
		box.Text = it.text
		box:CaptureFocus()
		box.CursorPosition = #box.Text + 1
	end
	conn(S.UserInputService.InputChanged, function(i)
		if i.UserInputType == Enum.UserInputType.MouseWheel and S.barOpen and S.sugOn and (S.sugMode or "both") == "both" and hover then
			S.sugMode, S.sugSel = hover, 1
			ui.sugRender()
		end
	end)
	function ui.pushHistory(line)
		line = (line:gsub("^%s*;", "")):match("^%s*(.-)%s*$")
		if line == "" then return end
		for i = #cfg.hist, 1, -1 do
			if cfg.hist[i] == line then table.remove(cfg.hist, i) end
		end
		table.insert(cfg.hist, 1, line)
		while #cfg.hist > 30 do table.remove(cfg.hist) end
		save()
	end

	function ui.render()
		if not S.sugOn then listF.Size = UDim2.fromOffset(593, 0) end -- the wide multi column list is only for browsing
		local n = math.min(#S.cur, cfg.lines)
		for i = 1, 20 do
			local r, e = rows[i], S.cur[i]
			if i <= n and e then
				r.Visible = true
				r.Text = rowText(e, S.q or "")
				paint(r, "BackgroundColor3", i == S.sel and "accent" or "text")
				r.BackgroundTransparency = (i == S.sel) and 0.85 or 1
			else
				r.Visible = false
			end
		end
		listF.Visible = n > 0 or S.sugOn == true
		if (S.ghost or "") ~= "" and S.ghostX then
			ghost.Text = S.ghost
			ghost.Position = UDim2.fromOffset(19 + S.ghostX, 0)
		else
			ghost.Text = ""
		end
	end

	-- argument suggestions for a command whose Meta has a complete(i, partial, prev) function (;report): fills S.cur with the matching choices for the argument being typed
	-- commands without their own complete(): the choices are read from the usage text, e.g. "[on|off]" or "<player|all>"
	function ui.autoArgs(spec)
		local groups = {}
		for g in tostring(spec):gmatch("[<%[]([^>%]]+)[>%]]") do groups[#groups + 1] = g end
		return function(i)
			local out, alts = {}, {}
			for a in (groups[i] or ""):gmatch("[^|/]+") do alts[#alts + 1] = a:match("^%s*(.-)%s*$") end
			for _, a in ipairs(alts) do
				local word = a:match("^%a+")
				if a == "player" or a == "username" then
					for _, pl in ipairs(S.Players:GetPlayers()) do
						out[#out + 1] = { text = pl.Name, desc = pl.DisplayName ~= pl.Name and pl.DisplayName or "" }
					end
				elseif #alts > 1 and word and not ({ number = true, city = true, seconds = true, name = true })[word] then
					out[#out + 1] = { text = word, desc = "" }
				end
			end
			return out
		end
	end

	function ui.argSuggest(meta, q, rest)
		local toks = {}
		for w in rest:gmatch("%S+") do toks[#toks + 1] = w end
		local partial = ""
		if not rest:match("%s$") then partial = table.remove(toks) or "" end
		local lq, list = partial:lower(), {}
		local base = (S.pre or "") .. q .. " " .. table.concat(toks, " ") .. (#toks > 0 and " " or "")
		for _, it in ipairs(meta.complete(#toks + 1, lq, toks) or {}) do
			local t = it.text
			local d = (it.desc or ""):lower() -- a player is also found by display name
			if lq == "" or t:lower():find(lq, 1, true) or d:find(lq, 1, true) then
				list[#list + 1] = { names = { t }, args = "", desc = it.desc or "", canon = t, fill = base .. (t:find("%s") and ('"' .. t .. '"') or t) .. " ", pre = t:lower():sub(1, #lq) == lq }
			end
		end
		table.sort(list, function(x, z)
			if x.pre ~= z.pre then return x.pre end
			return x.names[1]:lower() < z.names[1]:lower()
		end)
		for i = 1, math.min(#list, 10) do S.cur[#S.cur + 1] = list[i] end
		if #S.cur > 1 then S.sel, S.q = 2, partial end
	end

	function ui.search()
		local line = box.Text:gsub("^%s*;", "")
		local q, rest = line:match("^%s*(%S*)(.*)$")
		q = (q or ""):lower()
		S.pre, S.tail = "", rest
		do -- ;alt / ;all: suggest for the command typed after them ("alt fly 5", "alt @name goto Bob"), the part before it is kept when you pick one
			local c0 = ctx.Aliases[q]
			if rest ~= "" and (c0 == "alt" or c0 == "all") then
				local after = rest:gsub("^%s+", "")
				local alt = after:match("^@%S*")
				local ok = true
				if alt then
					local tail = after:sub(#alt + 1)
					if tail:match("^%s") then after = tail:gsub("^%s+", "") else ok = false end -- still typing the @name
				end
				if ok then -- also when nothing is typed after "alt " / "alt @name " yet: the whole command list shows, as on an empty bar
					S.pre = line:sub(1, #line - #after)
					line = after
					q, rest = line:match("^%s*(%S*)(.*)$")
					q = (q or ""):lower()
					S.tail = rest
				end
			end
		end
		S.q, S.sel, S.cur, S.ghost, S.ghostX, S.sugOn = q, 1, {}, "", nil, false
		if rest ~= "" and ctx.Aliases[q] then
			-- typing arguments: show just that command's usage
			for _, e in ipairs(ui.entries()) do
				if e.canon == ctx.Aliases[q] then S.cur = { e } end
			end
			-- suggest values for the argument being typed (Tab fills it)
			local cm = S.cur[1] and ctx.Meta[S.cur[1].canon]
			if S.cur[1] then ui.argSuggest((cm and cm.complete) and cm or { complete = ui.autoArgs(S.cur[1].args) }, q, rest) end
		elseif rest ~= "" then
			-- more than one word that isn't a command: search by what commands do
			S.cur = ui.matches(line)
			S.q = ""
		elseif q == "" then
			if S.showAll or S.pre ~= "" then S.cur = ui.entries() else S.sugOn = true end
		else
			S.cur = ui.matches(q)
			for _, nm in ipairs(S.cur[1] and S.cur[1].names or {}) do
				if nm:sub(1, #q) == q and #nm > #q then
					-- measure what is typed, then place the grey remainder right after it
					local ok, sz = pcall(function() return S.TextService:GetTextSize(box.Text, fs(16), FONT, Vector2.new(10000, 51)) end)
					if ok then S.ghost, S.ghostX = nm:sub(#q + 1), sz.X end
					break
				end
			end
		end
		if S.sugOn then ui.sugRender() else hideSug() end
		ui.render()
	end

	function ui.move(d)
		if S.sugOn then
			local n = #(S.sugItems or {})
			if n == 0 then return end
			S.sugSel = (S.sugSel - 1 + d) % n + 1
			return sugHighlight()
		end
		if #S.cur == 0 then return end
		local n = math.min(#S.cur, cfg.lines)
		S.sel = (S.sel - 1 + d) % n + 1
		ui.render()
	end

	-- Left/Right: same row (or nearest) in the neighbouring column of the same section
function ui.moveH(d)
	local cur = (S.sugItems or {})[S.sugSel]
	if not (S.sugOn and cur and cur.col) then return end
	local best, gap
	for _, o in ipairs(S.sugItems) do
		if o.sf == cur.sf and o.col == cur.col + d and (not gap or math.abs(o.row - cur.row) < gap) then best, gap = o, math.abs(o.row - cur.row) end
	end
	for i, o in ipairs(S.sugItems) do
		if o == best then S.sugSel = i; sugHighlight() end
	end
end

-- key repeat: step once, then keep stepping while the key stays down
local holdId = 0
function ui.hold(kc, f)
	f()
	holdId = holdId + 1
	local id = holdId
	task.spawn(function()
		task.wait(0.3)
		while id == holdId and S.barOpen and S.UserInputService:IsKeyDown(kc) do f(); task.wait(0.04) end
	end)
end

-- Tab only completes the name; no trailing space
	function ui.complete()
		if S.sugOn then
			local it = (S.sugItems or {})[S.sugSel]
			if it then ui.pickSug(it) end
			return
		end
		local e = S.cur[S.sel]
		if not e then return end
		if e.fill then -- a suggested player: fill the whole line
			box.Text = e.fill
			box.CursorPosition = #box.Text + 1
			return
		end
		local q, name = S.q or "", e.canon
		for _, nm in ipairs(e.names) do
			if nm:sub(1, #q) == q then name = nm; break end
		end
		box.Text = (S.pre or "") .. name .. (S.tail or "") -- keeps the arguments already typed ("speed 50" + Tab stays "speed 50") and the "alt @name " in front
		box.CursorPosition = #box.Text + 1
	end

	function ui.openBar(prefill, showAll)
		if S.barOpen then return end
		S.barOpen, S.showAll = true, showAll
		S.sugMode, S.sugSel = "both", 1
		ui.layoutBar()
		box.Text = prefill or ""

		env.KLWM.raise(ui.wmGui)
		S.pop(barFade, true, 0, cfg.pos == "Top" and -16 or 16) -- from the edge it hangs from
		local s = ui.curScale()
		ui.barScale.Scale = s
		tw(ui.blur, { Size = 18 * cfg.blur }, 0.2)
		ui.dimSync()
		ui.syncMouse()
		for _, f in ipairs(S.glowFields) do f.play() end
		S.RunService.RenderStepped:Wait() -- lets the key press that opened the bar finish, so ";" isn't typed into the box
		box:CaptureFocus()
		box.Text = prefill or ""
		box.CursorPosition = #box.Text + 1
		ui.search()
	end

	function ui.closeBar()
		if not S.barOpen then return end
		S.barOpen, S.sugOn = false, false
		for _, f in ipairs(S.glowFields) do f.stop() end
		box:ReleaseFocus()
		S.pop(barFade, false, 0, cfg.pos == "Top" and -16 or 16, function() box.Text = "" end)
		ui.dimSync()
		tw(ui.blur, { Size = 0 }, 0.2)
		ui.syncMouse()
	end

	-- clicking a suggestion takes focus from the box; that must not close the bar
	local function mouseInList()
		if not listF.Visible then return false end
		local m, p, s = S.UserInputService:GetMouseLocation(), listF.AbsolutePosition, listF.AbsoluteSize
		return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
	end
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if box.Text:find("\t") then -- Tab types a tab character right after ui.complete ran: drop it
			box.Text = box.Text:gsub("\t", "")
			box.CursorPosition = #box.Text + 1
			return -- setting the text fires this again, which searches
		end
		if S.barOpen then ui.search() end
	end)
	local refocusAt = 0
	box.FocusLost:Connect(function(enter)
		if not S.barOpen then return end
		if not enter and mouseInList() then
			if os.clock() - refocusAt > 0.1 then -- lost again at once: Roblox is not the window in front, asking again would loop
				refocusAt = os.clock()
				task.defer(function() if S.barOpen then box:CaptureFocus() end end)
			end
			return
		end
		local line = box.Text
		ui.closeBar()
		if enter and line:match("%S") then
			ui.pushHistory(line)
			ctx.Run(line)
		end
	end)
end
-- [/UI_BAR]

-- [AUTOFILL]
-- ===== S.sink + autofill. S.sink(frame): a button under everything in a window, so a click that lands on the window stops there (it used to reach the window below, or the game)
-- ui.autofill(box, list, opt): a suggestion list under a text box. list(text) -> array of "text" or { text, hint }. opt.apply(typed, pick) -> new text (default: the pick), opt.max (6), opt.up (always open above the box: for a box at the bottom of a window, so the list never covers it).
-- Tab takes the highlighted (or first) suggestion, Up / Down walk the list and fill the box as they go, Esc closes it, a click takes it. Enter is never touched, so a box that submits on Enter still does.
function S.sink(f)
	new("TextButton", { Name = "Sink", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, f)
end
-- prefix matches first, then anywhere in the word; the pool keeps its order inside each group
function ui.rank(q, pool)
	q = (q or ""):lower()
	local a, b = {}, {}
	for _, it in ipairs(pool) do
		local l = (type(it) == "table" and it.text or it):lower()
		local h = type(it) == "table" and it.hint and it.hint:lower() or ""
		if q == "" or l:sub(1, #q) == q then a[#a + 1] = it elseif l:find(q, 1, true) or h:find(q, 1, true) then b[#b + 1] = it end
	end
	for _, it in ipairs(b) do a[#a + 1] = it end
	return a
end
do
	local host = new("CanvasGroup", { Name = "Autofill", Visible = false, GroupTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(200, 0), BackgroundTransparency = 0.03,
		BorderSizePixel = 0, ZIndex = 800, Active = true }, gui)
	paint(host, "BackgroundColor3", "panel")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, host)
	paint(new("UIStroke", { Thickness = 1, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, host), "Color", "edge")
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, host)
	local cur -- the state of the box whose list is showing
	local drop = -6 -- it unrolls away from its box: down when it opens under it, up when above
	local function hide() S.pop(host, false, 0, drop); cur = nil end
	local function scaleOf(o) -- the UIScale of the window the box sits in
		local k, p = 1, o
		while p and p ~= gui do
			local u = p:FindFirstChildOfClass("UIScale")
			if u then k = k * u.Scale end
			p = p.Parent
		end
		return k
	end
	local function mark(st) for i, r in ipairs(st.rows) do tw(r, { BackgroundTransparency = i == st.sel and 0.75 or 1 }, 0.06) end end
	function ui.autofill(box, list, opt)
		opt = opt or {}
		local st = { box = box, items = {}, rows = {}, sel = 0, max = opt.max or 6 }
		local anchor = opt.anchor or box.Parent
		local function put(t) st.setting = true; box.Text = t; box.CursorPosition = #t + 1; st.setting = false end
		local function make(pick) local typed = st.typed or box.Text; return opt.apply and opt.apply(typed, pick) or pick end
		function st.accept(i)
			local it = st.items[i or (st.sel > 0 and st.sel) or 1]
			if not it then return end
			local nt = make(it.text)
			hide()
			put(nt)
			st.typed, st.quiet = nil, true
			task.defer(function() if box.Parent then box:CaptureFocus(); box.CursorPosition = #box.Text + 1 end end) -- a click took the focus away
		end
		function st.move(d)
			if st.typed == nil then st.typed = box.Text end
			st.sel = (st.sel + d) % (#st.items + 1) -- 0 = what you typed
			put(st.sel == 0 and st.typed or make(st.items[st.sel].text))
			mark(st)
		end
		function st.refresh()
			if not box.Parent or not box:IsFocused() then if cur == st then hide() end return end
			local t = box.Text
			if t:find("\t") then t = t:gsub("\t", ""); put(t) end -- Tab can leave a tab character behind
			local ok, got = pcall(list, t)
			local out = {}
			for _, it in ipairs(ok and type(got) == "table" and got or {}) do
				if #out >= st.max then break end
				out[#out + 1] = type(it) == "table" and it or { text = tostring(it) }
			end
			if #out == 0 or (#out == 1 and out[1].text:lower() == t:lower()) then if cur == st then hide() end return end
			st.items, st.sel, st.typed, cur = out, 0, nil, st
			for _, c in ipairs(host:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
			st.rows = {}
			local k = scaleOf(anchor) -- sized in real pixels (the window's scale applied by hand): a UIScale on the list shifted where it opened
			local RH, PAD = math.floor(24 * k + 0.5), math.floor(8 * k + 0.5)
			for i, it in ipairs(out) do
				local row = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, RH), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 801 }, host)
				paint(row, "BackgroundColor3", "accent")
				local a = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(it.hint and 0.55 or 1, -PAD * 2, 1, 0), Text = it.text, Font = opt.font or FONT,
					TextSize = math.floor(fs(9) * k + 0.5), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 802 }, row)
				paint(a, "TextColor3", "text")
				if it.hint then
					local h = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.new(0.45, -PAD, 1, 0), Text = it.hint,
						Font = FONT, TextSize = math.floor(fs(8) * k + 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 802 }, row)
					paint(h, "TextColor3", "sub")
				end
				row.MouseButton1Down:Connect(function() st.accept(i) end)
				row.MouseEnter:Connect(function() st.sel = i; mark(st) end)
				st.rows[i] = row
			end
			local ap, az = anchor.AbsolutePosition - gui.AbsolutePosition, anchor.AbsoluteSize -- AbsolutePosition starts under the topbar, Position does not
			host.Size = UDim2.fromOffset(math.max(az.X, 180 * k), 0)
			local below = not opt.up and gui.AbsoluteSize.Y - (ap.Y + az.Y) >= #out * RH + 8 -- no room under the box (or opt.up): the list opens above it
			host.AnchorPoint = Vector2.new(0, below and 0 or 1)
			local at = UDim2.fromOffset(ap.X, below and ap.Y + az.Y + 3 or ap.Y - 3)
			drop = below and -6 or 6
			if S.popped(host) then host.Position = at; S.pops[host].home = at else host.Visible = false; host.Position = at end -- typing on only refreshes the rows, it does not open again
			S.pop(host, true, 0, drop)
		end
		box:GetPropertyChangedSignal("Text"):Connect(function() if not st.setting then st.refresh() end end)
		box.Focused:Connect(function() if st.quiet then st.quiet = false else st.refresh() end end)
		box.FocusLost:Connect(function() task.delay(0.2, function() if cur == st and not box:IsFocused() then hide() end end) end)
		return st
	end
	conn(S.UserInputService.InputBegan, function(i)
		local st = cur
		if not st then return end
		if not st.box.Parent or not st.box:IsFocused() then return hide() end
		local k = i.KeyCode
		if k == Enum.KeyCode.Tab then st.accept() elseif k == Enum.KeyCode.Down then st.move(1) elseif k == Enum.KeyCode.Up then st.move(-1) elseif k == Enum.KeyCode.Escape then hide() end
	end)
	ui.afHide = hide
end
-- a command name at the start of the box (the ; and the arguments stay as typed)
function ui.cmdList(t)
	local w, rest = t:match("^%s*;?(%S*)(.*)$")
	if w == "" or rest ~= "" then return {} end
	local pool = {}
	for alias in pairs(ctx.Aliases) do pool[#pool + 1] = alias end
	table.sort(pool)
	local out = {}
	for _, a in ipairs(ui.rank(w, pool)) do
		local m = ctx.Meta[ctx.Aliases[a]] or {}
		out[#out + 1] = { text = a, hint = ((m.args or "") ~= "" and (m.args .. "  ") or "") .. (m.desc or "") }
	end
	return out
end
function ui.cmdApply(t, pick)
	local lead, rest = t:match("^(%s*;?)%S*(.*)$")
	return lead .. pick .. (rest ~= "" and rest or " ")
end
function ui.cmdFill(box) return ui.autofill(box, ui.cmdList, { apply = ui.cmdApply }) end
-- a fixed or changing pool (a function returning strings or { text, hint }), filtered as you type; showEmpty lists it before anything is typed
function ui.listFill(box, pool, showEmpty)
	return ui.autofill(box, function(t)
		if t == "" and not showEmpty then return {} end
		return ui.rank(t, type(pool) == "function" and pool() or pool)
	end)
end
-- the players in the server: user name and display name
function ui.nameFill(box)
	return ui.listFill(box, function()
		local out = {}
		for _, p in ipairs(S.Players:GetPlayers()) do
			out[#out + 1] = { text = p.Name, hint = p.DisplayName ~= p.Name and p.DisplayName or nil }
			if p.DisplayName ~= p.Name then out[#out + 1] = { text = p.DisplayName, hint = "@" .. p.Name } end
		end
		return out
	end)
end
-- [/AUTOFILL]
ui.wmGui = env.KLWM.reg(gui) -- the whole rOSAD gui, raised when the command bar opens

-- [UI_PANEL]
rest("UI_BAR")
-- ===== UI: panel frame (slide 4: 685x443, sidebar 141x36 tabs, inner 532x379 at 141,52) ===========
local pages, tabs, onShow = {}, {}, {}
local onHide, lazy, pending = {}, {}, {} -- onHide[tab]: frees the rows of a tab you left; lazy[tab]: builds a page the first time it opens; pending[tab]: it is building right now
-- layout table (design pixels). The panel is ~10% bigger than the old 685x443 and every page takes its size from here
local L = { PW = 760, PH = 488, SIDE = 152, TOP = 58, MARG = 12 }
L.IX = L.SIDE + 2 -- inner area x
L.IW = L.PW - L.IX - L.MARG -- inner width (594)
L.IH = L.PH - L.TOP - L.MARG -- inner height (418)
L.DX = L.IW - 532 -- extra width the pages got
L.DY = L.IH - 379 -- extra height the pages got
L.PAD = 16 -- New UI: the one gutter of every page
L.CW = L.IW - 2 * L.PAD -- content width between the gutters
L.LW = NEWUI and L.CW or L.IW - 21 -- card width of the list pages (Legacy: 9 in from the left, 12 plus the scrollbar from the right)
L.FW = NEWUI and L.CW or L.IW - 48 -- inner width of the flow pages
L.HY = NEWUI and 60 or 0 -- content starts here, under the page header
-- PAGE HEADER PRESET (New UI): the page's name, one line under it, and room for the page's controls (w wide) on the right. Returns the line under the name
function S.page(pg, title, sub, w)
	if not NEWUI then return end
	txt(pg, title, 14, "text", L.PAD, 10, 220, 24, { Font = FONT_B })
	fr(pg, L.PAD, L.HY - 7, L.CW, 1, "edge", 0.75)
	return txt(pg, sub or "", 8.5, "sub", L.PAD, 32, L.CW - (w or 0) - 10, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
end
S.opScope = true -- from here on fr() registers its fills for opacity scaling (the command bar above is not scaled)
do
	local panelFade = new("CanvasGroup", { Name = "PanelFade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false }, gui)
	local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(L.PW, L.PH), BorderSizePixel = 0, Active = true }, panelFade) -- Active: a click on the panel never reaches the game
	S.sink(panel)
	ui.wmPanel = env.KLWM.reg(gui, panelFade, panel)
	S.chrome(panel, 1, 0.45)
	-- soft glows drifting behind the content: big, faint, each picks a random spot and drifts there over 14 to 28 s (Sine in / out), and its strength wanders by a few percent. A glow is stacked circles at tiny alpha inside a CanvasGroup (UIGradient is linear only; the group lets GroupTransparency vary the whole glow). Dark mode only (S.deco)
	if NEWUI then
		-- a CanvasGroup clips to its UICorner (ClipsDescendants only clips to a rectangle, so the glows poked out of the rounded window corners)
		local clip = new("CanvasGroup", { Size = UDim2.fromOffset(L.PW, L.PH), BackgroundTransparency = 1, BorderSizePixel = 0 }, panel)
		new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, clip)

		local holds, tws, live, gen = {}, {}, false, 0
		-- accent?, diameter, alpha in the middle
		for _, g in ipairs({ { true, 900, 0.12 }, { true, 760, 0.08 }, { true, 1000, 0.06 }, { false, 700, 0.05 } }) do
			local d = g[2]
			local hold = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random(0, L.PW), math.random(0, L.PH)), Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = math.random(0, 12) / 100 }, clip)
			holds[#holds + 1] = hold
			if not g[1] then S.deco(hold) end -- the white glow is dark mode only; the accent glows show in both themes
			local n = 18
			hold:SetAttribute("peak", g[3])
			local a = 1 - (1 - g[3] * math.clamp((tonumber(cfg.glow) or 80) / 100, 0, 1) / 1.5) ^ (1 / n)
			for i = 1, n do
				local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(d * i / n, d * i / n), BorderSizePixel = 0, BackgroundTransparency = 1 - a }, hold)
				if g[1] then paint(c, "BackgroundColor3", "accent") else c.BackgroundColor3 = Color3.new(1, 1, 1) end
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
			end
		end
		-- glow strength follows Look and feel > Glow Opacity (cfg.glow 0 / 25 / 50 / 75 / 100; 75 = 50 % opacity, 100 = the strongest the glow gets)
		function ui.setGlow()
			local K = math.clamp((tonumber(cfg.glow) or 80) / 100, 0, 1) / 1.5
			for _, f in ipairs(S.glowFields) do f.set(K) end -- the command bar and its list
			clip.Visible = K > 0 -- glow 0 = nothing to draw: 72 frames and 4 big canvases less
			for _, h in ipairs(holds) do
				local a = 1 - (1 - h:GetAttribute("peak") * K) ^ (1 / 18)
				for _, c in ipairs(h:GetChildren()) do
					if c:IsA("Frame") then tw(c, { BackgroundTransparency = 1 - a }, 0.3) end
				end
			end
		end
		local function go(h, my)
			if not live or my ~= gen then return end
			local secs = math.random(140, 280) / 10
			local t = S.TweenService:Create(h, TweenInfo.new(secs, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.fromOffset(math.random(0, L.PW), math.random(0, L.PH)) })
			local ta = S.TweenService:Create(h, TweenInfo.new(secs * 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { GroupTransparency = math.random(0, 12) / 100 })
			tws[h] = { t, ta }
			t.Completed:Connect(function() go(h, my) end)
			t:Play(); ta:Play()
		end
		local function stop()
			live, gen = false, gen + 1
			for _, p in pairs(tws) do for _, t in ipairs(p) do t:Cancel() end end
			tws = {}
		end
		-- one handle: ui.apply / ui.unload call :Play() / :Pause() / :Cancel() on it
		ui.orbitTween = { Play = function() if live then return end live, gen = true, gen + 1 for _, h in ipairs(holds) do go(h, gen) end end, Pause = stop, Cancel = stop }
		if cfg.anim ~= 0 then ui.orbitTween:Play() end
	end

	ui.panel = panel
	ui.panelScale = new("UIScale", {}, panel)
	-- ZIndex 1 and created right after the drifting glows, before the sidebar / inner area / pages: it draws over the glows and under every tile, card and button
	S.spot(panel, L.PW, L.PH, 12, 1, panel, function() return S.panelOpen and not S.barOpen end)


	-- position is kept as a fraction of the screen so the zoom can never offset it
	function ui.placePanel(extraY, animate)
		local vp = workspace.CurrentCamera.ViewportSize
		local pos = UDim2.fromScale(ui.panelPos.X, ui.panelPos.Y + (extraY or 0) / vp.Y)
		if animate then tw(panel, { Position = pos }, 0.3) else panel.Position = pos end
	end
	function ui.centerPanel()
		ui.panelPos = Vector2.new(0.5, 0.5)
		ui.placePanel(0)
	end
	ui.centerPanel()

	ui.title = txt(panel, "", 14, "text", NEWUI and 22 or 22, NEWUI and 18 or 17, 150, 26, { Font = FONT_CODE, RichText = true, TextSize = 21 })
	S.deco(new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 178)) }, ui.title)) -- metallic title
	do -- header rule: New UI uses a quiet edge line; Legacy keeps the fading accent hairline
		if NEWUI then
			fr(panel, 14, L.TOP - 1, L.PW - 28, 1, "edge", 0.75)
		else
			local hd = fr(panel, 14, L.TOP - 1, L.PW - 28, 1, "accent", 0.8)
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, hd)
			S.deco(hd)
		end
	end
	txt(panel, "open-source admin/dev panel", 8, "hint", NEWUI and 188 or 172, NEWUI and 26 or 25, 220, 14, { Font = FONT_CODE, TextSize = 11 })

	btn(panel, "×", NEWUI and (L.PW - 44) or (L.PW - 46), NEWUI and 13 or 14, NEWUI and 30 or 34, NEWUI and 30 or 28, "ghost", nil, function() ui.setPanel(false) end, 13)

	-- relay indicator, always shown beside the close button: green = region-relay.py connected, orange = Roblox rate limited it, red = relay errors, connection lost or not running. PID beside it
	do
		local rel = { sys = {}, pid = "-", col = { ok = Color3.fromRGB(70, 200, 90), warn = Color3.fromRGB(255, 165, 40), bad = Color3.fromRGB(230, 60, 60) } }
		ui.rel = rel
		local pill = fr(panel, NEWUI and (L.PW - 284) or 0, NEWUI and 14 or 0, NEWUI and 228 or 1, NEWUI and 28 or 1, "ctrlOff", 0.6, ST.rCtrl, "edge", 1, 0.75)
		if not NEWUI then pill.BackgroundTransparency = 1; local ps = pill:FindFirstChildOfClass("UIStroke"); if ps then ps:Destroy() end end
		local rdot = new("Frame", { Position = UDim2.fromOffset(NEWUI and 11 or (L.PW - 66), NEWUI and 9 or 24), Size = UDim2.fromOffset(NEWUI and 8 or 10, NEWUI and 8 or 10), BorderSizePixel = 0, BackgroundColor3 = rel.col.bad }, pill)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, rdot)
		local rpid = txt(pill, "Relay off", 8, "sub", NEWUI and 26 or (L.PW - 262), NEWUI and 0 or 22, 190, NEWUI and 28 or 14, { TextXAlignment = NEWUI and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, TextYAlignment = NEWUI and Enum.TextYAlignment.Center or Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
		if NEWUI then -- the pill is as wide as what it says, its right edge stays beside the close button
			local function size() pill.Size = UDim2.fromOffset(math.ceil(rpid.TextBounds.X / ui.panelScale.Scale) + 38, 28) end
			pill.AnchorPoint, pill.Position = Vector2.new(1, 0), UDim2.fromOffset(L.PW - 54, 14)
			rpid:GetPropertyChangedSignal("TextBounds"):Connect(size)
			size()
		end
		local function poll()
			local ok, r = pcall(request, { Url = "http://127.0.0.1:47653/sys", Method = "GET" })
			local d
			if ok and type(r) == "table" and r.StatusCode == 200 then ok, d = pcall(S.HttpService.JSONDecode, S.HttpService, r.Body) end
			local up = type(d) == "table"
			if up then rel.sys, rel.s = d, d.err and "bad" or d.warn and "warn" or "ok"
			else rel.sys, rel.s = {}, "bad" end -- not running / silent: red
			local f = (getgenv and getgenv() or {}).getpid or (getgenv and getgenv() or {}).get_pid
			local pk, p = pcall(function() return f() end)
			local ps = rel.sys.pids
			-- this client's own PID: the relay matches the ping's source port to its owner in the Windows TCP table, so no executor
			-- support is needed (getpid is used first when the executor does have it). ps lists every Roblox client on this PC.
			rel.pid = (state.pid and tostring(state.pid)) or (pk and tonumber(p) and tostring(p)) or (ps and #ps > 0 and table.concat(ps, "/")) or "-"
			local mem = type(rel.sys.mem) == "table" and rel.sys.mem[rel.pid] or nil
			local cl = {}
			for _, p in ipairs(ps or {}) do
				local m = type(rel.sys.mem) == "table" and rel.sys.mem[p] or nil
				cl[#cl + 1] = p .. (m and (" " .. m .. "MB") or "") .. (p == rel.pid and " (this)" or "")
			end
			rel.clients = #cl > 1 and table.concat(cl, "  ·  ") or nil
			rdot.BackgroundColor3 = rel.col[rel.s]
			rpid.Text = up and (("PID %s%s"):format(rel.pid, mem and (" · " .. mem .. " MB") or "")) or "Relay off"
		end
		task.spawn(function()
			while S.alive do
				if S.panelOpen or not rel.s then pcall(poll) end
				task.wait(3)
			end
		end)
	end



	-- drag by the title bar; moves in screen fractions
	local header = new("Frame", { Size = UDim2.fromOffset(L.PW - 50, L.TOP - 6), BackgroundTransparency = 1 }, panel)
	local drag, d0, p0
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, d0, p0 = true, i.Position, ui.panelPos
		end
	end)
	conn(S.UserInputService.InputChanged, function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local vp = workspace.CurrentCamera.ViewportSize
			local d = i.Position - d0
			ui.panelPos = Vector2.new(p0.X + d.X / vp.X, p0.Y + d.Y / vp.Y)
			ui.placePanel(0)
		end
	end)
	conn(S.UserInputService.InputEnded, function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			drag = false

		end
	end)

	local inner = fr(panel, L.IX, L.TOP, L.IW, L.IH, "glass", 0.75, 10, "edge", 1, 0.7) -- a darkening veil (pure black in dark mode, grey in light), no tinted fill, so it darkens without turning the glow muddy -- a faint white veil instead of a dark fill: it brightens whatever glows behind it, a dark fill turned the yellow glow muddy olive
	inner.ClipsDescendants = true
	ui.inner = inner

	-- ===== loading + page motion =====
	-- ONE loading state for the whole panel: a pill in the corner of the page area and a sweeping accent line along its top edge. Shown only while something of the tab you are ON is working
	do
		local act, shown = {}, false
		local pill = new("CanvasGroup", { Name = "Busy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(98, 24), BackgroundTransparency = 0.1,
			BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 30, Interactable = false }, inner)
		paint(pill, "BackgroundColor3", "bar")
		new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, pill)
		paint(new("UIStroke", { Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill), "Color", NEWUI and "edge" or "accent")
		if NEWUI then pill.AnchorPoint, pill.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12) end -- the top right corner belongs to the page header
		local lab = txt(pill, "Loading", 9, "text", 14, 0, 80, 24, { TextYAlignment = Enum.TextYAlignment.Center })
		local line = new("Frame", { Position = UDim2.fromOffset(-90, 0), Size = UDim2.fromOffset(90, 2), BorderSizePixel = 0, Visible = false, ZIndex = 30, Interactable = false }, inner)
		paint(line, "BackgroundColor3", "accent")
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, line)
		local sweep = S.TweenService:Create(line, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromOffset(L.IW, 0) })
		ui.busyTween = sweep
		local function want()
			local now = os.clock()
			for k, e in pairs(act) do
				if now - e.t > 20 then act[k] = nil -- a build that died never leaves the pill on
				elseif e.tab == nil or e.tab == ui.tab then return true end
			end
			return false
		end
		function ui.busySync()
			local w = want()
			if w == shown then return end
			shown, ui.busyOn = w, w
			if w then
				pill.Visible, line.Visible = true, true
				tw(pill, { GroupTransparency = 0 }, 0.16)
				if cfg.anim ~= 0 and S.panelOpen then sweep:Play() end
				task.spawn(function()
					local i = 0
					while shown and S.alive do
						i = i % 3 + 1
						lab.Text = "Loading" .. ("."):rep(i)
						task.wait(0.35)
					end
				end)
			else
				tw(pill, { GroupTransparency = 1 }, 0.16)
				task.delay(dur(0.16) + 0.05, function()
					if not shown then pill.Visible, line.Visible = false, false; sweep:Pause() end
				end)
			end
		end
		function ui.busy(key, on, tab) -- ui.busy("players", true, "Players") ... ui.busy("players", false)
			act[key] = on and { t = os.clock(), tab = tab } or nil
			ui.busySync()
		end
	end
	-- the ambient loops (drifting glows, border comet, loading sweep) only run while the panel is open and animations are on; the glow layer also stops at Glow Opacity 0
	function ui.ambient()
		local on = S.panelOpen and cfg.anim ~= 0
		for _, tn in ipairs({ "glowTween", "orbitTween", "busyTween" }) do
			local t = ui[tn]
			if t then
				pcall(function()
					local run = on and (tn ~= "orbitTween" or (tonumber(cfg.glow) or 0) > 0) and (tn ~= "busyTween" or ui.busyOn)
					if run then t:Play() else t:Pause() end
				end)
			end
		end
	end
	-- pages that are built the first time they open: ui.lazy(name, builder). The builder runs in its own thread and yields every few rows (ui.tick), so the panel never stalls
	function ui.lazy(name, fn) lazy[name] = fn end
	-- lazy loading off: build every page that is still waiting, one per frame, so the panel does not stall at once
	function ui.warm()
		if pending["*"] then return end
		pending["*"] = true
		local names = {}
		for n in pairs(lazy) do names[#names + 1] = n end
		for _, n in ipairs(names) do
			local mk = lazy[n]
			if mk then
				lazy[n], pending[n] = nil, true
				local ok, err = pcall(mk)
				pending[n] = nil
				if not ok then ctx.notify(n .. " page failed: " .. tostring(err), 6) end
				if ui.tab == n and onShow[n] then pcall(onShow[n]) end
				task.wait()
			end
		end
		pending["*"] = nil
	end
	ui.building = {}
	function ui.tick()
		local th = coroutine.running()
		if not ui.building[th] then return end
		ui.nTick = (ui.nTick or 0) + 1
		if ui.nTick % 6 == 0 then task.wait() end
	end
	function ui.pageIn(p) S.slide(p, 0, (ui.pageDir or 1) * 14) end -- pages follow the sidebar: a tab further down comes in from below, one further up from above
	function ui.showPage(name, animate)
		local p, mk = pages[name], lazy[name]
		if pending[name] then return end
		if not mk then
			if animate then ui.pageIn(p) end
			if onShow[name] then onShow[name]() end
			return
		end
		lazy[name], pending[name] = nil, true
		p.GroupTransparency = 1
		ui.busy("page:" .. name, true, name)
		task.spawn(function()
			local th = coroutine.running()
			ui.building[th] = true
			task.wait() -- the tab highlight and the loading pill paint first
			local ok, err = pcall(mk)
			ui.building[th], pending[name] = nil, nil
			ui.busy("page:" .. name, false)
			if not ok then ctx.notify(name .. " page failed: " .. tostring(err), 6) end
			if ui.tab == name then
				ui.pageIn(p)
				if onShow[name] then onShow[name]() end
			else
				p.GroupTransparency = 0
			end
		end)
	end



	-- sidebar: the everyday tabs on top, then what you build with (TOOLS), then how the panel behaves (SETTINGS). 32 px tabs on a 36 px pitch, a small label over each group
	local TABS, GL, TH, ry = {}, {}, 32, 0
	for _, g in ipairs({ { nil, { "Home", "Players", "Servers" } }, { "TOOLS", { "Commands", "Keybinds", "Autostart", "Load scripts", "Utilities" } }, { "SETTINGS", { "Module Cfg", "Preferences" } } }) do
		if g[1] then GL[#GL + 1] = { g[1], ry + 5 }; ry = ry + 22 end
		for _, n in ipairs(g[2]) do TABS[#TABS + 1] = { n, ry }; ry = ry + 36 end
	end
	local ty = L.TOP + math.max(8, math.floor((L.IH - ry) / 2)) -- the whole column sits in the middle of the sidebar, measured from the top
	for _, t in ipairs(TABS) do t[2] = t[2] + ty end
	for _, g in ipairs(GL) do g[2] = g[2] + ty end
	ui.side = fr(panel, 0, L.TOP, L.SIDE, L.IH, "glass", 0.75, 10, "edge", 1, 0.7)
	for _, g in ipairs(GL) do txt(panel, g[1], 7, "hint", NEWUI and 10 or 6, g[2], L.SIDE - 32, 14, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Right }) end


	-- the selected tab: one accent pill with a bar that travels to the tab you pick. Under the tabs, so their text stays on top
	ui.tabPill = fr(panel, NEWUI and 8 or 6, TABS[1][2], NEWUI and (L.SIDE - 16) or (L.SIDE - 12), TH, "accent", 0.82, ST.rCtrl)
	ui.tabPill.Interactable = false
	do
		local g = fr(ui.tabPill, 0, 0, 0, 0, "accent", 0, ST.rCtrl)
		g.Size = UDim2.fromScale(1, 1)
		new("UIGradient", { Transparency = NumberSequence.new(1, 0.75) }, g)
		S.deco(g)
		fr(ui.tabPill, NEWUI and 2 or 6, NEWUI and 9 or 8, 3, NEWUI and 14 or 16, "accent", 0, 2)
	end
	for _, t in ipairs(TABS) do
		local name = t[1]
		-- hover: the same look at hover strength (glow strongest on the text side, and a faint bar)
		local fx = { glow = fr(panel, NEWUI and 8 or 6, t[2], NEWUI and (L.SIDE - 16) or (L.SIDE - 12), TH, nil) }
		paint(fx.glow, "BackgroundColor3", "accent")
		fx.glow.BackgroundTransparency = 1
		S.deco(fx.glow)
		new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, fx.glow)
		new("UIGradient", { Transparency = NumberSequence.new(1, 0.75) }, fx.glow)
		ui.tabFx = ui.tabFx or {}
		ui.tabFx[name] = fx
		local b = new("TextButton", { Position = UDim2.fromOffset(NEWUI and 8 or 6, t[2]), Size = UDim2.fromOffset(NEWUI and (L.SIDE - 16) or (L.SIDE - 12), TH), AutoButtonColor = false, BorderSizePixel = 0,
			Text = name, Font = FONT, TextSize = fs(10.5), TextXAlignment = Enum.TextXAlignment.Right }, panel)
		new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, b)
		new("UIPadding", { PaddingRight = UDim.new(0, 14) }, b)
		paint(b, "TextColor3", "text")
		b.BackgroundTransparency = 1
		tabs[name] = b
		fx.bar = fr(panel, NEWUI and 10 or 12, t[2] + (NEWUI and 9 or 8), 3, NEWUI and 14 or 16, "accent", 1, 2)

		S.hover(b, function(v)
			if ui.tab ~= name then
				tw(fx.glow, { BackgroundTransparency = v and ST.glow.hover or 1 }, 0.1)
				tw(fx.bar, { BackgroundTransparency = v and 0.7 or 1 }, 0.1)
			end
		end)
		b.MouseButton1Click:Connect(function() ui.selectTab(name) end)
		pages[name] = new("CanvasGroup", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, inner) -- a CanvasGroup so the whole page fades as one
	end


	function ui.selectTab(name)
		local first, prev = ui.tab == nil, ui.tab
		ui.tab = name
		for n, p in pairs(pages) do p.Visible = (n == name) end
		if prev and prev ~= name and onHide[prev] then pcall(onHide[prev]) end -- culling: the tab you left frees its rows
		if ui.busySync then ui.busySync() end
		for n, b in pairs(tabs) do
			local on = n == name
			if on or n == prev then
				local c = b.TextColor3
				paint(b, "TextColor3", on and "accentText" or "text")
				local to = b.TextColor3
				b.TextColor3 = c
				tw(b, { TextColor3 = to }, 0.16)
				tw(ui.tabFx[n].glow, { BackgroundTransparency = 1 }, 0.1)
				tw(ui.tabFx[n].bar, { BackgroundTransparency = 1 }, 0.1)
			end
		end
		local at = tabs[name] and tabs[name].Position or ui.tabPill.Position
		ui.pageDir = at.Y.Offset < ui.tabPill.Position.Y.Offset and -1 or 1
		if first then ui.tabPill.Position = at else tw(ui.tabPill, { Position = at }, 0.3) end
		ui.showPage(name, first or prev ~= name)
	end

	-- dark layer over a window while the command bar is open: one per window, not one over the screen (that also
	-- dimmed the game and every other script's UI). ZIndex 50 sits above each window's own content.
	ui.dims = {}
	function ui.dim(parent, open)
		local d = fr(parent, 0, 0, 0, 0, "tabOff", 0.45, ST.rPane)
		d.Name, d.Size, d.ZIndex, d.Active, d.Visible = "BarDim", UDim2.fromScale(1, 1), 50, true, false
		ui.dims[#ui.dims + 1] = { d = d, open = open }
	end
	-- run by ui.syncMouse, which the bar and every window call when they open or close
	function ui.dimSync()
		for _, e in ipairs(ui.dims) do
			local v = S.barOpen == true and e.open() == true
			if e.d.Visible ~= v then e.d.Visible = v end
		end
	end
	ui.dim(panel, function() return S.panelOpen end)

	function ui.setPanel(open)
		if open and S.panelOpen then return end -- already open: openTab / ;ui / a profile used to re-play the open slide and the old tab's onShow
		S.panelOpen = open
		ui.ambient()
		if open then
			ui.panelScale.Scale = ui.curScale(panel) -- no scale pop: text re-rasterises at every scale step and snaps into size; the slide below + fade is smooth
			ui.placePanel(0)
			env.KLWM.raise(ui.wmPanel)
			S.pop(panelFade, true, 0, 18) -- every window opens like this: rises into place while it fades in

			ui.dimSync()
			if onShow[ui.tab] then onShow[ui.tab]() end
		else
			S.pop(panelFade, false, 0, 18)
		end
		ui.syncMouse()
	end
end
-- [/UI_PANEL]

-- [PG_HOME]
-- ===== page: Home (slide 4, positions = deck coords minus the inner origin 657,340) ===================
do
	local h = pages["Home"]
	-- some places call themselves "Ugc": keep the experience's real name per universe (so a teleport inside the experience
	-- keeps it), and only ask Roblox when nothing better is known
	local function goodName(n) return type(n) == "string" and n ~= "" and n ~= "Ugc" and n ~= "Game" and not n:match("^Place%d*$") end
	local gid = tostring(game.GameId)
	-- teleported here from an experience we already know, and this place only calls itself "Ugc": keep the previous name and icon
	local carry = cfg.carry
	if not goodName(game.Name) and not cfg.exp[gid] and carry and carry.name and os.time() - (carry.t or 0) < 300 then
		cfg.exp[gid], cfg.expIcon[gid] = carry.name, carry.gid
		save()
	end
	local expName = cfg.exp[gid] or (goodName(game.Name) and game.Name or nil)
	if goodName(game.Name) and not cfg.exp[gid] then cfg.exp[gid] = game.Name; save() end
	if expName then ctx.curExp = { gid = cfg.expIcon[gid] or game.GameId, name = expName } end
	ctx.connect("expTp", lp.OnTeleport, function() -- remembered for the next place, which may only call itself "Ugc"
		if ctx.curExp then cfg.carry = { gid = ctx.curExp.gid, name = ctx.curExp.name, t = os.time() }; save() end
	end)

	-- ===== hero: the experience's own screenshots (Roblox media API) cross-fade and drift slowly behind its icon, name and server =====
	local rise = {} -- { object, x, y }: slides up when Home opens
	local LW, GAP = math.floor(L.IW * (NEWUI and 0.39 or 0.4)), 12 -- left column (you) width and the gap
	local RX = 18 + LW + GAP -- right column (server) x
	local HW = L.IW - RX - 18 -- right column width
	local hero = new("CanvasGroup", { Position = UDim2.fromOffset(RX, 16), Size = UDim2.fromOffset(HW, 132), BorderSizePixel = 0, BackgroundTransparency = 0.1 }, h)
	paint(hero, "BackgroundColor3", "row")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, hero)
	paint(new("UIStroke", { Thickness = 1, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hero), "Color", "accent")
	local heroName, heroSub, heroVal, layers, dotBox
	do
		local fb = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 0.55, ZIndex = 1 }, hero) -- shown until a screenshot loads (or when there is none)
		paint(fb, "BackgroundColor3", "accent")
		new("UIGradient", { Rotation = 35, Transparency = NumberSequence.new(0.35, 0.85) }, fb)
		layers = {}
		for i = 1, 2 do
			local im = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
				BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, ZIndex = 2 }, hero)
			layers[i] = { im = im, sc = new("UIScale", {}, im) }
		end
		local scrim = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 4 }, hero)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.45, 0.85), NumberSequenceKeypoint.new(1, 0.1) }) }, scrim)
		local function white(str, pt, x, y, w, hh, font)
			return new("TextLabel", { BackgroundTransparency = 1, Text = str, TextSize = fs(pt), Font = font or FONT, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.88, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, hh), ZIndex = 6 }, hero)
		end
		local icon = new("ImageLabel", { Position = UDim2.fromOffset(14, 50), Size = UDim2.fromOffset(64, 64), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = Color3.new(0.1, 0.1, 0.12), ZIndex = 6,
			Image = thumb("GameIcon", cfg.expIcon[gid] or game.GameId, 150) }, hero)
		new("UICorner", { CornerRadius = UDim.new(0, 15) }, icon)
		new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, icon)
		heroName = white(expName or "...", 15, 90, 52, HW - 104, 26, FONT_B)
		heroSub = white("", 9, 90, 80, HW - 104, 18)
		heroSub.TextTransparency = 0.15
		 heroVal = white("", 9, 90, 98, HW - 104, 16)
		 heroVal.TextTransparency = 0.15
		-- server chip (top left): click copies the job id
		local jid = game.JobId ~= "" and game.JobId or "local"
		local chip = new("TextButton", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
			BorderSizePixel = 0, AutoButtonColor = false, Text = "●  " .. jid:sub(1, 8), TextSize = fs(8.5), Font = FONT_B, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6 }, hero)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, chip)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, chip)
		S.hover(chip, function(v) tw(chip, { BackgroundTransparency = v and 0.25 or 0.5 }, 0.1) end)
		chip.MouseButton1Click:Connect(function()
			if setclipboard and game.JobId ~= "" then pcall(setclipboard, game.JobId); ui.toast("Server ID copied", 1.5) end
		end)
		-- page dots (top right, built once the screenshots are known)
		dotBox = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(HW - 12, 13), -- level with the server chip: at the bottom it covered the end of the avatar value line
			Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false, ZIndex = 6 }, hero)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, dotBox)
		new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, dotBox)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, dotBox)
	end

	-- screenshots: ids cached a day per experience; the second layer cross-fades in over the first, each one zooms slowly (Linear)
	local B = { ids = {}, cur = 0, front = 1, dots = {} }
	local function bannerShow(i)
		local to = B.front == 1 and 2 or 1
		local L, O = layers[to], layers[B.front]
		B.cur = i
		L.im.Image = ("rbxthumb://type=Asset&id=%d&w=768&h=432"):format(B.ids[i])
		local t0 = os.clock()
		while not L.im.IsLoaded and os.clock() - t0 < 5 and S.alive do task.wait(0.1) end
		if not S.alive then return end
		L.im.ZIndex, O.im.ZIndex = 3, 2
		L.sc.Scale = 1
		tw(L.im, { ImageTransparency = 0 }, 0.5)
		if cfg.anim ~= 0 then S.TweenService:Create(L.sc, TweenInfo.new(7 / cfg.anim, Enum.EasingStyle.Linear), { Scale = 1.12 }):Play() end -- tw() snaps every duration to a motion token (7 s became 0.6 s)
		task.delay(dur(0.5) + 0.05, function() if B.front == to then O.im.ImageTransparency = 1 end end) -- B.front is set right below, so ~= was always false and only the first change faded
		B.front = to
		for k, d in ipairs(B.dots) do tw(d, { Size = UDim2.fromOffset(k == i and 16 or 6, 6), BackgroundTransparency = k == i and 0 or 0.55 }, 0.2) end
	end
	task.spawn(function()
		local c = cfg.banner[gid]
		local ids = c and type(c.ids) == "table" and #c.ids > 0 and os.time() - (c.t or 0) < 86400 and c.ids or nil
		if not ids then
			local body = ctx.fetch("https://games.roblox.com/v2/games/" .. game.GameId .. "/media")
			local ok, data = pcall(function() return S.HttpService:JSONDecode(body).data end)
			ids = {}
			if ok and type(data) == "table" then
				for _, m in ipairs(data) do
					if m.assetType == "Image" and tonumber(m.imageId) then ids[#ids + 1] = tonumber(m.imageId) end
					if #ids >= 6 then break end
				end
			end
			if #ids > 0 then cfg.banner[gid] = { ids = ids, t = os.time() }; save() end
		end
		if #ids == 0 then -- no screenshots (or no network): the icon, large and soft, behind the accent
			layers[1].im.Image = thumb("GameIcon", cfg.expIcon[gid] or game.GameId, 420)
			tw(layers[1].im, { ImageTransparency = 0.55 }, 0.5)
			return
		end
		B.ids = ids
		if #ids > 1 then
			dotBox.Visible = true
			for k = 1, #ids do B.dots[k] = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, dotBox); new("UICorner", { CornerRadius = UDim.new(1, 0) }, B.dots[k]) end
		end
		bannerShow(1)
		while S.alive and #ids > 1 do
			local t0 = os.clock()
			repeat task.wait(0.5) until not S.alive or (os.clock() - t0 > 8 and S.panelOpen and ui.tab == "Home")
			if S.alive then bannerShow(B.cur % #ids + 1) end
		end
	end)
	if not expName then
		task.spawn(function()
			-- the games API returns the experience's name (the place name is what says "Ugc")
			local body = ctx.fetch("https://games.roblox.com/v1/games?universeIds=" .. game.GameId)
			local ok, data = pcall(function() return S.HttpService:JSONDecode(body).data[1].name end)
			local n = ok and goodName(data) and data or nil
			if not n then
				local ok2, info = pcall(function() return S.MarketplaceService:GetProductInfo(game.PlaceId) end)
				n = ok2 and info and goodName(info.Name) and info.Name or nil
			end
			if n then cfg.exp[gid] = n; ctx.curExp = { gid = game.GameId, name = n }; save() end
			heroName.Text = n or game.Name
		end)
	end

	-- ===== stat tiles: Players (with a fill bar), Region, Latency (green / orange / red), Uptime =====
	local vals, bar, region = {}, nil, "..."
	local rg = ctx.SRV.region(game.JobId) -- cached by an earlier scan or lookup: shown at once
	if rg then region = rg.label end
	local TY, TG = 158, 8 -- first tile row y and the gap
	local TW = math.floor((HW - TG) / 2)
	for i, name in ipairs({ "Players", "Region", "Latency", "Uptime" }) do
		local x, y = RX + ((i - 1) % 2) * (TW + TG), TY + math.floor((i - 1) / 2) * (62 + TG)
		local t = fr(h, x, y, TW, 62, NEWUI and "ctrlOff" or "row", NEWUI and 0.55 or 0.6, NEWUI and ST.rCtrl or 12, "edge", 1, NEWUI and 0.8 or 0.6)
		S.lit(t)
		rise[#rise + 1] = { t, x, y }
		txt(t, name:upper(), 7.5, NEWUI and "dim" or "sub", 14, 10, TW - 40, 12, { Font = FONT_B })
		vals[name] = txt(t, "-", NEWUI and 14 or 13, "text", 14, NEWUI and 26 or 24, TW - 28, 22, { Font = FONT_B, TextYAlignment = Enum.TextYAlignment.Center, TextScaled = name == "Region" })
		if name == "Region" then new("UITextSizeConstraint", { MaxTextSize = fs(13) }, vals[name]) end -- a long city shrinks to fit instead of being cut
		if name == "Players" then
			local track = fr(t, 14, 51, TW - 28, 3, "edge", 0.5, 2)
			bar = fr(track, 0, 0, 0, 3, "accent", 0, 2)
		end
	end

	-- ===== profile card + bio / tip card =====
	local PWD = LW
	local function pchFor(msg) -- profile card height: the welcome message sits under the name block (y 92) and may wrap to any number of lines
		local ok, sz = pcall(function() return S.TextService:GetTextSize(msg, fs(9.5), FONT, Vector2.new(PWD - 32, 1000)) end)
		local mn = NEWUI and 132 or 126
		return ok and math.max(mn, 92 + math.ceil(sz.Y) + 14) or mn
	end
	local msg0 = HOME_MSGS[math.random(#HOME_MSGS)]
	local PCH = pchFor(msg0)
	local pc = fr(h, 18, 16, PWD, PCH, "row", NEWUI and 0.55 or 0.6, ST.rPane, "edge", 1, NEWUI and 0.75 or 0.6)
	S.lit(pc)
	rise[#rise + 1] = { pc, 18, 16 }
	local av = new("ImageLabel", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(62, 62), BorderSizePixel = 0, BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", lp.UserId, 150) }, pc)
	paint(av, "BackgroundColor3", "row")
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
	paint(new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, av), "Color", "accent")
	txt(pc, "Good day,", 8.5, "sub", 92, 19, PWD - 104, 13)
	txt(pc, lp.DisplayName, 13, "text", 92, 33, PWD - 104, 20, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
	txt(pc, "@" .. lp.Name, 8.5, "sub", 92, 55, PWD - 104, 13, { TextTruncate = Enum.TextTruncate.AtEnd })
	local welcomeTxt = txt(pc, msg0, 9.5, "sub", 16, 92, PWD - 32, PCH - 100, { TextWrapped = true })

	local BX0, BWD, BY = 18, LW, 16 + PCH + 10
	local CH = L.IH - BY - 18
	local bc = fr(h, BX0, BY, BWD, CH, "row", NEWUI and 0.55 or 0.6, ST.rPane, "edge", 1, NEWUI and 0.75 or 0.6)
	local bcRise = { bc, BX0, BY }
	S.lit(bc)
	rise[#rise + 1] = bcRise
	if cfg.bio ~= "" then cfg.bios[tostring(lp.UserId)] = cfg.bios[tostring(lp.UserId)] or cfg.bio; cfg.bio = ""; save() end -- old single bio -> this account
	if NEWUI then
		txt(bc, "BIO", 7.5, "dim", 14, 10, 80, 12, { Font = FONT_B })
	end
	local bio = new("TextBox", { Position = UDim2.fromOffset(14, NEWUI and 30 or 14), Size = UDim2.fromOffset(BWD - 28, CH - (NEWUI and 112 or 80)), BorderSizePixel = 0, BackgroundTransparency = 0.8,
		Font = FONT, TextSize = fs(9.5), MultiLine = true, TextWrapped = true, ClearTextOnFocus = false, Text = cfg.bios[tostring(lp.UserId)] or "", PlaceholderText = "customizable bio",
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, bc)
	paint(bio, "BackgroundColor3", "tabOff"); paint(bio, "TextColor3", "text"); paint(bio, "PlaceholderColor3", "dim")
	new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, bio)
	local bst = new("UIStroke", { Thickness = 1, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bio)
	paint(bst, "Color", "tabOff")
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, bio)
	bio.Focused:Connect(function() tw(bst, { Color = S.accent, Transparency = 0.2 }, 0.1) end)
	bio.FocusLost:Connect(function()
		tw(bst, { Color = col("tabOff"), Transparency = 0.8 }, 0.12)
		cfg.bios[tostring(lp.UserId)] = bio.Text ~= "" and bio.Text or nil; save()
	end)
	local tipCard = NEWUI and fr(h, BX0, 0, BWD, 60, "row", 0.55, ST.rPane, "edge", 1, 0.75) or nil
	local tipRise = { tipCard, BX0, 0 }
	if tipCard then
		S.lit(tipCard)
		rise[#rise + 1] = tipRise
		bio.BackgroundTransparency = 1 -- the card itself is the field: no box inside the box
	end
	local tpar = tipCard or bc
	local tipBar = fr(tpar, NEWUI and 10 or 14, NEWUI and 12 or (CH - 56), 3, 36, "accent", 0, 2)
	local tipLbl = txt(tpar, "TIP", 7.5, "accentText", NEWUI and 22 or 24, NEWUI and 7 or (CH - 58), 100, 12, { Font = FONT_B })
	local tip = txt(tpar, TIPS[1], 9, NEWUI and "sub" or "dim", NEWUI and 22 or 24, NEWUI and 20 or (CH - 43), NEWUI and (BWD - 60) or (BWD - 40), NEWUI and 36 or 30, { TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
	-- a new welcome message: the profile card resizes to it and the bio / tip card takes the rest
	local function fit(msg)
		PCH = pchFor(msg)
		local TH = 0 -- tip card height: the whole tip is shown, however many lines it takes
		if tipCard then
			local ok, sz = pcall(function() return S.TextService:GetTextSize(tip.Text, fs(9), FONT, Vector2.new(BWD - 42, 1000)) end)
			TH = 26 + math.max(ok and math.ceil(sz.Y) or 28, 14) + 10
		end
		BY = 16 + PCH + 10; CH = L.IH - BY - 18 - (TH > 0 and TH + 10 or 0)
		welcomeTxt.Text = msg
		pc.Size, welcomeTxt.Size = UDim2.fromOffset(PWD, PCH), UDim2.fromOffset(PWD - 32, PCH - 100)
		bcRise[3] = BY
		bc.Position, bc.Size = UDim2.fromOffset(BX0, BY), UDim2.fromOffset(BWD, CH)
		if tipCard then
			bio.Position, bio.Size = UDim2.fromOffset(6, 26), UDim2.fromOffset(BWD - 12, CH - 34)
			tipRise[3] = BY + CH + 10
			tipCard.Position, tipCard.Size = UDim2.fromOffset(BX0, tipRise[3]), UDim2.fromOffset(BWD, TH)
			tipBar.Position, tipBar.Size = UDim2.fromOffset(12, 12), UDim2.fromOffset(3, TH - 24)
			tipLbl.Position, tip.Position, tip.Size = UDim2.fromOffset(26, 10), UDim2.fromOffset(26, 26), UDim2.fromOffset(BWD - 40, TH - 30)
		else
			bio.Size = UDim2.fromOffset(BWD - 28, CH - 80)
			tipBar.Position, tipLbl.Position, tip.Position = UDim2.fromOffset(14, CH - 56), UDim2.fromOffset(24, CH - 58), UDim2.fromOffset(24, CH - 43)
		end
	end
	if tipCard then fit(msg0) end

	-- ===== server actions (right column, anchored to the bottom); Rejoin / Server hop need a second click so a stray click can't throw you out =====
	local AW = math.floor((HW - 8) / 2)
	local function quick(label, x, y, w, cb)
		local b = btn(h, label, x, y, w, NEWUI and 30 or 28, nil, nil, cb)
		rise[#rise + 1] = { b, x, y }
		return b
	end
	local function confirmBtn(label, x, y, cmd)
		local armed, b = false, nil
		b = quick(label, x, y, AW, function()
			if armed then armed = false; b.Text = label; setFill(b); return ctx.Run(cmd) end
			armed, b.Text = true, "Click again"
			setFill(b, "danger") -- armed: the next click throws you out of this server
			task.delay(3, function() if armed and b.Parent then armed = false; b.Text = label; setFill(b) end end)
		end)
	end
	local AY = L.IH - 18 - (NEWUI and 30 or 28) -- bottom row
	local R2, R3 = NEWUI and 36 or 34, NEWUI and 72 or 68
	quick("Open server browser", RX, AY, HW, function() ctx.openTab("Servers") end)
	confirmBtn("Rejoin", RX, AY - R2, "rejoin")
	confirmBtn("Server hop", RX + AW + 8, AY - R2, "serverhop")
	quick("Copy Job ID", RX, AY - R3, AW, function() ctx.Run("jobid") end)
	quick("Copy Place ID", RX + AW + 8, AY - R3, AW, function() ctx.Run("placeid") end)

	-- opening: the hero fades in, the tiles and cards rise one after another
	onShow["Home"] = function()
		if cfg.anim == 0 then return end
		hero.GroupTransparency = 1
		tw(hero, { GroupTransparency = 0 }, 0.3)
		for i, r in ipairs(rise) do
			r[1].Position = UDim2.fromOffset(r[2], r[3] + 10)
			task.delay(i * 0.03, function() tw(r[1], { Position = UDim2.fromOffset(r[2], r[3]) }, 0.3) end)
		end
	end

	-- this server's region: cached, or looked up once (ctx.SRV.here); a failure retries every 30 s while Home is open
	local rTry, rBusy, rDone = 0, false, rg ~= nil
	local function regionStep()
		if rDone or rBusy or os.clock() - rTry < 30 then return end
		rBusy, rTry = true, os.clock()
		task.spawn(function()
			local ok, label = pcall(ctx.SRV.here)
			rBusy = false
			if ok and label then region, rDone = label, true
			else region = ctx.SRV.relay == false and "Relay inactive" or "unavailable" end
		end)
	end
	-- live stats + a new tip every 5 minutes
	task.spawn(function()
		local last = os.clock()
		while S.alive do
			if S.panelOpen and ui.tab == "Home" then
				regionStep()
				pcall(function()
					local n, max = #S.Players:GetPlayers(), S.Players.MaxPlayers
					vals["Players"].Text = n .. " / " .. max
					tw(bar, { Size = UDim2.new(math.clamp(n / math.max(max, 1), 0, 1), 0, 1, 0) }, 0.3)
					vals["Region"].Text = region
					local ok, ping = pcall(function() return S.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
					vals["Latency"].Text = ok and (math.floor(ping) .. " ms") or "-"
					vals["Latency"].TextColor3 = not ok and col("text") or ping < 80 and Color3.fromRGB(52, 199, 89) or ping < 160 and Color3.fromRGB(255, 159, 10) or Color3.fromRGB(255, 69, 58)
					local t = math.floor(workspace.DistributedGameTime)
					vals["Uptime"].Text = ("%02d:%02d:%02d"):format(math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
					heroSub.Text = region .. "   ·   " .. n .. " players"
					 ctx.AV.srvStep()
					 local avT, avD, avN = ctx.AV.srvTotal()
					 heroVal.Text = ("Avatars  R$ %s  ·  %d/%d counted"):format(ctx.AV.comma(avT), avD, avN)
				end)
			end
			if os.clock() - last > 300 then
				last = os.clock()
				tip.Text = TIPS[math.random(#TIPS)]
				fit(HOME_MSGS[math.random(#HOME_MSGS)])
			end
			task.wait(1)
		end
	end)
end
-- [/PG_HOME]

-- [PG_PLAYERS]
rest("UI_PANEL+HOME")
-- ===== page: Players: search 299x32 at 9,10 + status text; cards 511 wide (80 tall, 64 for you) in a list with 6px gaps; group headers 20 tall =====
do
	local pg = pages["Players"]
	local stat = S.page(pg, "Players", "", 324)
	local sbox = input(pg, "Search for player…", NEWUI and (L.IW - L.PAD - 314) or 9, NEWUI and 12 or 10, NEWUI and 190 or 230, 32, NEWUI and 10 or 11)
	ui.nameFill(sbox)
	stat = stat or txt(pg, "", 9, "sub", L.IW - 176, 10, 167, 32, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
	local PLY = NEWUI and L.HY or 56
	local plist = scroller(pg, 0, PLY, L.IW, L.IH - PLY)
	plist.AutomaticCanvasSize = Enum.AutomaticSize.None -- the height is known exactly, so the scroll position survives a rebuild
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, plist)
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and L.PAD or 9), PaddingRight = UDim.new(0, NEWUI and L.PAD or 12), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, plist)
	local friends = {} -- userId -> bool, filled in the background
	local rows = {} -- userId -> { ring, bars, lvl, fb, fr = card, grp = group } of the cards on screen
	local render
	local hdr, pollT = {}, 0 -- group -> LayoutOrder of its header (its cards follow at +1, +2...), seconds since the last re-sort

	-- sort A-Z / Z-A by display name, Nearest / Farthest by distance from you (unknown distance always last)
	local SORTS = { "A-Z", "Z-A", "Nearest", "Farthest" }
	local function sortList(list)
		local mode = cfg.plSort
		local byDist, d = mode == "Nearest" or mode == "Farthest", {}
		if byDist then
			local me = ctx.root()
			for _, p in ipairs(list) do
				local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				d[p] = (me and pr) and (me.Position - pr.Position).Magnitude or math.huge
				if mode == "Farthest" and d[p] ~= math.huge then d[p] = -d[p] end
			end
		end
		table.sort(list, function(a, b)
			local an, bn = a.DisplayName:lower(), b.DisplayName:lower()
			if byDist and d[a] ~= d[b] then return d[a] < d[b] end
			if mode == "Z-A" then return an > bn end
			return an < bn
		end)
	end
	-- Nearest / Farthest: move the cards that are already on screen instead of rebuilding them
	local function resort()
		local by = {}
		for uid, rw in pairs(rows) do
			local p = rw.grp and rw.fr and S.Players:GetPlayerByUserId(uid)
			if p then by[rw.grp] = by[rw.grp] or {}; table.insert(by[rw.grp], p) end
		end
		for key, list in pairs(by) do
			sortList(list)
			for i, p in ipairs(list) do rows[p.UserId].fr.LayoutOrder = (hdr[key] or 0) + i end
		end
	end
	local sortMenu
	local sortBtn = btn(pg, "Sort: " .. tostring(cfg.plSort), NEWUI and (L.IW - L.PAD - 116) or 246, NEWUI and 12 or 10, NEWUI and 116 or 104, 32, nil, nil, function() S.pop(sortMenu, not S.popped(sortMenu), 0, -8) end)
	sortMenu = fr(pg, NEWUI and (L.IW - L.PAD - 116) or 246, NEWUI and 48 or 44, NEWUI and 116 or 104, #SORTS * 28 + 4, "ctrlOff", 0, NEWUI and ST.rCtrl or 5, "edge", 1, 0.3, "CanvasGroup")
	sortMenu.ZIndex, sortMenu.Visible = 20, false
	for i, v in ipairs(SORTS) do
		btn(sortMenu, v, 2, 2 + (i - 1) * 28, NEWUI and 112 or 100, 26, nil, nil, function()
			cfg.plSort = v; S.pop(sortMenu, false, 0, -8)
			sortBtn.Text = "Sort: " .. v
			save(); render()
		end)
	end

	-- a name you can double click: copies it, or (no clipboard) selects it so you can copy it by hand
	local clicks = {}
	local function copyable(parent, plain, rich, x, y, w, h, pt, key, props, single)
		local l = txt(parent, rich, pt, key, x, y, w, h, mix({ RichText = true, TextTruncate = Enum.TextTruncate.AtEnd }, props))
		local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Position = l.Position, Size = l.Size }, parent)
		local tb
		hit.MouseButton1Click:Connect(function()
			local now = os.clock()
			if clicks[hit] and now - clicks[hit] < 0.3 then
				clicks[hit] = nil
				if setclipboard then
					pcall(setclipboard, plain)
					ctx.notify("Copied " .. plain)
				else
					if not tb then
						tb = new("TextBox", { Text = plain, TextEditable = false, ClearTextOnFocus = false, BackgroundTransparency = 1, BorderSizePixel = 0,
							Font = FONT, TextSize = fs(pt), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
							Position = l.Position, Size = l.Size, Visible = false }, parent)
						paint(tb, "TextColor3", key)
						tb.FocusLost:Connect(function() tb.Visible = false; l.Visible = true end)
					end
					l.Visible, tb.Visible = false, true
					tb:CaptureFocus()
					tb.SelectionStart, tb.CursorPosition = 1, #plain + 1
				end
			else
				clicks[hit] = now
				if single then task.delay(0.3, function() if clicks[hit] == now then clicks[hit] = nil; single() end end) end -- one click = single(), a double click = copy
			end
		end)
		return l
	end
	local function greyOut(b, isFriend)
		if not (b and b.Parent) then return end
		b.Active = not isFriend
		b.Text = isFriend and "Friends" or "Add Friend"
		setFill(b) -- b.Active = false dims it (st())
	end

	-- friend status: fetched in the background, a card only moves when someone turns out to be (or stops being) a friend
	local fetching, sched = {}, false
	local function visible() return S.panelOpen and ui.tab == "Players" end
	local function later() -- one refresh for a burst of changes
		if sched then return end
		sched = true
		task.delay(0.15, function()
			sched = false
			if visible() then render() end
		end)
	end
	local function fetchFriends(force)
		for _, p in ipairs(S.Players:GetPlayers()) do
			local uid = p.UserId
			if p ~= lp and not fetching[uid] and (force or friends[uid] == nil) then
				fetching[uid] = true
				task.spawn(function()
					local ok, res = pcall(function() return lp:IsFriendsWith(uid) end)
					fetching[uid] = nil
					if not ok then return end -- throttled / failed: keep the last known answer (a friend used to drop out of Friends)
					local v = res == true
					local was = friends[uid] or false
					friends[uid] = v
					local row = rows[uid]
					if row and row.fb then greyOut(row.fb, v) end
					if was ~= v then later() end
				end)
			end
		end
	end
	local function blockedSet()
		local set = {}
		pcall(function()
			for _, id in ipairs(ctx.StarterGui:GetCore("GetBlockedUserIds")) do set[id] = true end
		end)
		return set
	end

	-- volume slider: 0 to 200 % in 5 % steps, snaps to 100 %, right click resets. One shared drag handler for every slider.
	local drag
	conn(S.UserInputService.InputChanged, function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then drag(i.Position.X) end
	end)
	conn(S.UserInputService.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = nil
			if S.dragEnd then pcall(S.dragEnd); S.dragEnd = nil end -- the volume slider's knob settles back when you let go
		end
	end)
	local function slider(parent, x, y, w, uid)
		local P = S.sliderParts(parent, x - 10, y - 3, w + 20, 10) -- the shared slider look; its track starts at x
		local pct = txt(parent, "", 9, "sub", x + w + 14, y, 38, 18, { TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		local lastC = 0 -- double click = back to 100 %
		local function show(v)
			P.place(v / 2)
			pct.Text = math.floor(v * 100 + 0.5) .. "%"
		end
		local function set(px)
			local f = math.clamp((px - P.track.AbsolutePosition.X) / math.max(P.track.AbsoluteSize.X, 1), 0, 1)
			local v = math.floor(f * 40 + 0.5) / 20
			if math.abs(v - 1) < 0.04 then v = 1 end
			show(v)
			ctx.setVoiceVol(uid, v)
		end
		P.hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				local now = os.clock()
				if now - lastC < 0.35 then lastC = 0; drag = nil; show(1); ctx.setVoiceVol(uid, 1); return end
				lastC = now
				drag = set
				S.dragEnd = function() P.held(false) end
				P.held(true)
				set(i.Position.X)
			end
		end)
		P.hit.MouseButton2Click:Connect(function() show(1); ctx.setVoiceVol(uid, 1) end)
		show(state.vcVol and state.vcVol[uid] or 1)
	end

	local CW, BW, BH, BG = L.LW, 80, 26, 6 -- card width, button size and gap
	local BX = CW - 12 - (3 * BW + 2 * BG) -- left edge of the 3 x 2 button grid
	local TITLE = { accounts = "Accounts", listening = "Listening", friends = "Friends", players = "Players", hidden = "Blocked / Hidden" }
	local HH = NEWUI and 24 or 20
	local function header(key, count, order)
		local h = new("Frame", { Size = UDim2.new(1, 0, 0, HH), BackgroundTransparency = 1, LayoutOrder = order }, plist)
		if not NEWUI then fr(h, 2, 5, 3, 11, "accent", 0, 2) end
		txt(h, (TITLE[key]):upper() .. "  ·  " .. count, 8, NEWUI and "dim" or "sub", NEWUI and 2 or 12, 0, 400, HH, { Font = FONT_B, TextYAlignment = Enum.TextYAlignment.Center })
	end

	local function card(p, order, key, blocked, q)
		local uid, me = p.UserId, p == lp
		local h = me and 64 or 80
		local listening = state.listen[uid] ~= nil
		local r = fr(plist, 0, 0, CW, h, "row", NEWUI and 0.82 or 0.85, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.7 or 0.55)
		r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, h), order
		if listening then paint(r:FindFirstChildOfClass("UIStroke"), "Color", "accent"); r:FindFirstChildOfClass("UIStroke").Transparency = 0.4 end
		S.lit(r)
		-- avatar; the ring around it is the voice activity indicator
		local a = new("ImageButton", { AutoButtonColor = false, Position = UDim2.fromOffset(12, (h - 52) / 2), Size = UDim2.fromOffset(52, 52), BorderSizePixel = 0, BackgroundTransparency = 0.9,
			Image = thumb("AvatarHeadShot", uid, 150), ImageTransparency = key == "hidden" and 0.5 or 0 }, r)
		paint(a, "BackgroundColor3", "row")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, a)
		local function open() ui.openProfile(p) end
		local as = new("UIScale", {}, a)
		S.hover(a, function(v) tw(as, { Scale = v and 1.06 or 1 }, 0.1) end)
		a.MouseButton1Click:Connect(open) -- the avatar (or one click on the name) opens the profile
		local ring = new("UIStroke", { Thickness = 1.5, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, a)
		paint(ring, "Color", "accent")
		local ny = me and 14 or 12
		local tag = key == "hidden" and (blocked[uid] and "  ·  blocked" or "  ·  hidden") or (key == "accounts" and "  ·  alt" or "")
		copyable(r, p.DisplayName, hl(p.DisplayName, q) .. (me and " (you)" or ""), 76, ny, BX - 120, 16, 10, "text2", { Font = FONT_B }, open)
		copyable(r, p.Name, hl("@" .. p.Name, q) .. tag, 76, ny + 18, BX - 120, 13, 8, "sub", nil, open)
		-- level bars, bottom aligned next to the name
		local bars = {}
		for i = 1, 4 do
			local b = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(BX - 30 + (i - 1) * 5, ny + 15), Size = UDim2.fromOffset(3, 3),
				BorderSizePixel = 0, BackgroundTransparency = 1 }, r) -- nothing to see while nobody talks (four red dots looked like a stuck loader)
			paint(b, "BackgroundColor3", "accent")
			new("UICorner", { CornerRadius = UDim.new(0, 1) }, b)
			bars[i] = b
		end
		rows[uid] = { ring = ring, bars = bars, lvl = 0, fr = r, grp = key }
		if me then
			btn(r, "Respawn", BX + 2 * (BW + BG), (h - BH) / 2, BW, BH, "btnFill", BTN_OFF, function() ctx.Run("reset") end)
			return
		end
		local function cell(label, c, rw, on, cb)
			return btn(r, label, BX + c * (BW + BG), rw == 1 and 12 or 44, BW, BH, on and "ctrlOn" or nil, on and BTN_ON or nil, cb)
		end
		local viewing, muted, hidden = state.viewing == p, state.muted[uid] ~= nil, ctx.isHidden(uid)
		cell(viewing and "Unview" or "View", 0, 1, viewing, function()
			ctx.Run(viewing and "unview" or ("view " .. p.Name))
			render()
		end)
		cell("Go to", 1, 1, false, function() ctx.Run("goto " .. p.Name) end)
		local fb = cell("Add Friend", 2, 1, false, function() ctx.Run("friend " .. p.Name) end)
		rows[uid].fb = fb
		greyOut(fb, friends[uid])
		cell(muted and "Unmute" or "Mute", 0, 2, muted, function()
			ctx.setMuted(uid, not state.muted[uid])
			render()
		end)
		cell(listening and "Unlisten" or "Listen", 1, 2, listening, function()
			local on = not state.listen[uid]
			local wasMuted = on and state.muted[uid] ~= nil
			if wasMuted then ctx.setMuted(uid, false) end -- muted voice cannot be routed, so unmute first
			local ok, why = ctx.setListen(uid, on)
			if on and not ok then
				if wasMuted then ctx.setMuted(uid, true) end -- it failed: they stay muted, as the card still says
				return ctx.notify(why, 5)
			end
			render(on) -- listening pins the card to the top, so scroll up to it
		end)
		cell(hidden and "Unhide" or "Hide", 2, 2, hidden, function()
			ctx.Run((ctx.isHidden(uid) and "unhide " or "hide ") .. p.Name)
			render()
		end)
		slider(r, 76, 53, 160, uid)
	end



	-- an alt that is in another server: avatar, name, Join
	local function altRow(a, order)
		local r = fr(plist, 0, 0, CW, 56, "row", NEWUI and 0.82 or 0.85, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.7 or 0.55)
		r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, 56), order
		S.lit(r)
		local av = new("ImageLabel", { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(44, 44), BorderSizePixel = 0, BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", a.userId, 150) }, r)
		paint(av, "BackgroundColor3", "row")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		txt(r, (a.displayName and a.displayName ~= "") and a.displayName or a.name, 10, "text2", 68, 10, 220, 16, { Font = FONT_B })
		txt(r, "@" .. a.name .. "  ·  " .. (a.pid and ("PID " .. a.pid .. "  ·  ") or "") .. "other server", 8, "sub", 68, 30, 240, 13)
		btn(r, "Join", BX + 2 * (BW + BG), 12, BW, BH, "primary", nil, function()
			pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(a.placeId, a.jobId, lp) end)
		end)
	end

	function render(toTop)
		S.plGen = (S.plGen or 0) + 1 -- a newer render cancels the cards an older one has not built yet
		local my, jobs = S.plGen, {}
		local keep = plist.CanvasPosition
		clear(plist)
		rows = {}
		local q = sbox.Text:lower()
		local blocked = blockedSet()
		local groups = { accounts = {}, listening = {}, friends = {}, players = {}, hidden = {} }
		local me
		for _, p in ipairs(S.Players:GetPlayers()) do
			if q == "" or p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then
				if p == lp then
					me = p
				else
					local uid = p.UserId
					local g = (state.alts and state.alts[uid]) and "accounts" or state.listen[uid] and "listening" or ((blocked[uid] or ctx.isHidden(uid)) and "hidden") or (friends[uid] and "friends") or "players"
					table.insert(groups[g], p)
				end
			end
		end
		for _, list in pairs(groups) do
			sortList(list)
		end

		local off = {} -- alts that are not in this server
		do
			local here = {}
			for _, p in ipairs(S.Players:GetPlayers()) do here[p.UserId] = true end
			for uid, a in pairs(state.alts or {}) do
				if not here[uid] and (q == "" or a.name:lower():find(q, 1, true) or (a.displayName or ""):lower():find(q, 1, true)) then off[#off + 1] = a end
			end
			table.sort(off, function(x, z) return x.name:lower() < z.name:lower() end)
		end
		local order, y, count = 0, 0, 0
		local function add(hh) y = y + (count > 0 and 6 or 0) + hh; count = count + 1 end
		if me then order = order + 1; add(64); local o = order; jobs[#jobs + 1] = function() card(me, o, nil, blocked, q) end end
		for _, key in ipairs({ "accounts", "listening", "friends", "players", "hidden" }) do
			local list = groups[key]
			local extra = key == "accounts" and off or {}
			if #list + #extra > 0 then
				order = order + 1; add(HH); header(key, #list + #extra, order); hdr[key] = order
				for _, p in ipairs(list) do
					order = order + 1; add(80); local o = order; jobs[#jobs + 1] = function() card(p, o, key, blocked, q) end
				end
				for _, a in ipairs(extra) do
					order = order + 1; add(56); local o = order; jobs[#jobs + 1] = function() altRow(a, o) end
				end
			end
		end
		if count == 0 then
			empty(plist, "No players match.")
			y = 56
		end
		plist.CanvasSize = UDim2.fromOffset(0, y + 10)
		plist.CanvasPosition = toTop == true and Vector2.zero or keep
		ui.busy("players", false)
		if #jobs > 0 then -- the cards are built 3 per frame (a full server used to freeze the panel); a big list shows the loading pill meanwhile
			ui.busy("players", #jobs > 8, "Players")
			task.spawn(function()
				for i, job in ipairs(jobs) do
					if my ~= S.plGen or not S.alive then return end
					pcall(job)
					if i % 3 == 0 then task.wait() end
				end
				if my == S.plGen then ui.busy("players", false) end
			end)
		end
		local nl = 0
		for _ in pairs(state.listen) do nl = nl + 1 end
		local np = #S.Players:GetPlayers()
		stat.Text = ("%d %s  ·  %d listening"):format(np, np == 1 and "player" or "players", nl)
	end

	-- voice activity: the ring grows and the bars dance with the player's level (smoothed, fast attack, slow release)
	local EQ, wasVisible, altRev = { 0.75, 1, 0.9, 0.6 }, false, 0
	conn(ctx.RunService.Heartbeat, function(dt)
		if not visible() then
			if wasVisible then wasVisible = false; ctx.vcClear() end
			return
		end
		wasVisible = true
		if (state.altsRev or 0) ~= altRev then altRev = state.altsRev or 0; render() end -- the accounts list changed

		pollT = pollT + dt
		if (cfg.plSort == "Nearest" or cfg.plSort == "Farthest") and pollT >= (tonumber(cfg.plPoll) or 1) then
			pollT = 0
			resort()
		end
		local t = os.clock()
		for uid, rw in pairs(rows) do
			local m = ctx.vcMeter(uid)
			local target = 0
			if m then
				local ok, pk = pcall(function() return m.an.PeakLevel end)
				if ok and pk then target = math.clamp(math.sqrt(math.max(pk, 0)) * 1.8, 0, 1) end
			end
			if target < 0.08 then target = 0 end
			rw.lvl = target > rw.lvl and target or math.max(target, rw.lvl - dt * 2.2)
			rw.ring.Thickness = 1.5 + rw.lvl * 3.5
			rw.ring.Transparency = 0.55 - rw.lvl * 0.55
			for i, b in ipairs(rw.bars) do
				local f = math.clamp(rw.lvl * EQ[i] * (1 + 0.25 * math.sin(t * 14 + i * 1.7)), 0, 1)
				b.Size = UDim2.fromOffset(3, math.floor(3 + 11 * f))
				b.BackgroundTransparency = 1 - math.clamp(rw.lvl * 3, 0, 1)
			end
		end
	end)

	ui.plRender = function() if visible() then render() end end -- the profile refreshes the cards under it after an action
	ui.plSearch = function(q) sbox.Text = q or "" end -- ;player with several matches filters the list
	sbox:GetPropertyChangedSignal("Text"):Connect(function() render() end)
	onShow["Players"] = function() sortMenu.Visible = false; fetchFriends(true); render(true) end
	onHide["Players"] = function() S.plGen = (S.plGen or 0) + 1; ui.busy("players", false); clear(plist); rows = {}; ctx.vcClear() end
	conn(S.Players.PlayerAdded, function() if visible() then fetchFriends(); render() end end)
	conn(S.Players.PlayerRemoving, function(p)
		if state.viewing == p then ctx.Run("unview") end -- the camera comes back to you (it used to stay on the leaving player's body)
		task.defer(function() if visible() then render() end end)
	end)
end
-- ===== page: Servers: region filter + Scan regions + Join match, one 46px card per public server =====
do
	local pg = pages["Servers"]
	local SR = ctx.SRV
	-- New UI: what fills the list sits in the header, what filters and sorts it in the row under it
	local RB = L.CW - 88 - 108 - 96 - 24 -- width of the region box in that row
	local stat = S.page(pg, "Servers", "", 190)
	local box = input(pg, "Region (city, state, country or code)…", NEWUI and L.PAD or 9, NEWUI and L.HY or 10, NEWUI and RB or 299, NEWUI and 30 or 32, NEWUI and 10 or 11)
	box.Text = cfg.srvRegion or ""
	ui.listFill(box, { { text = "US", hint = "United States" }, { text = "EU", hint = "Europe" }, { text = "AS", hint = "Asia" }, { text = "Singapore" }, { text = "Tokyo" }, { text = "Frankfurt" }, { text = "London" }, { text = "Amsterdam" }, { text = "Paris" }, { text = "Sydney" }, { text = "Mumbai" }, { text = "Ashburn" }, { text = "Dallas" }, { text = "Los Angeles" }, { text = "Seattle" }, { text = "Miami" } }, true)
	
	stat = stat or txt(pg, "", 9, "sub", L.IW - 216, 46, 197, 26, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
	local SRY = NEWUI and L.HY + 38 or 80
	local list = scroller(pg, 0, SRY, L.IW, L.IH - SRY)
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and L.PAD or 9), PaddingRight = UDim.new(0, NEWUI and L.PAD or 12), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)
	local function ago(t) local m = math.floor((os.time() - t) / 60); return m < 1 and "just now" or m < 60 and (m .. " min ago") or (math.floor(m / 60) .. " h ago") end
	local servers, listErr, sched, scanBtn, menu = {}, nil, false, nil, nil
	local listBusy, known, ticking, rescanBtn, setStat, tick = false, 0, false, nil, nil, nil -- known = servers with a region; listBusy = the server list is being fetched
	local render
	local function visible() return S.panelOpen and ui.tab == "Servers" end
	local function later()
		if sched then return end
		sched = true
		task.delay(0.2, function() sched = false; if visible() then render() end end)
	end
	function render()
		clear(list)
		local q = box.Text:lower():match("^%s*(.-)%s*$")
		local rows = {}
		known = 0
		for _, s in ipairs(servers) do
			local r = SR.region(s.id)
			if r then known = known + 1 end
			if q == "" or (r and SR.match(s.id, q)) then rows[#rows + 1] = { s = s, r = r } end
		end
		local key, desc, now = cfg.srvSort, cfg.srvDesc, os.time()
		local function val(x) -- nil (unknown) always sorts last, whatever the direction
			if key == "Players" then return x.s.playing or 0 end
			if key == "Region" then return x.r and x.r.label end
			if key == "Age" then local e = SR.byId[x.s.id]; return e and e.t and now - e.t end
			return x.s.ping
		end
		table.sort(rows, function(a, b)
			local va, vb = val(a), val(b)
			if (va == nil) ~= (vb == nil) then return va ~= nil end
			if va ~= vb then if desc then return va > vb else return va < vb end end
			local pa, pb = a.s.ping or 9e9, b.s.ping or 9e9
			if pa ~= pb then return pa < pb end
			return a.s.id < b.s.id
		end)
		for i, row in ipairs(rows) do
			local s, r = row.s, row.r
			local c = fr(list, 0, 0, L.LW, 50, "row", NEWUI and 0.82 or 0.85, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.7 or 0.55)
			c.Size, c.LayoutOrder = UDim2.new(1, 0, 0, 50), i
			S.lit(c)
			local e = SR.byId[s.id]
			txt(c, r and (r.label .. (e and e.t and ("  ·  scanned " .. ago(e.t)) or "")) or "Not scanned yet", 10, r and "text2" or "sub", 14, 7, 330, 16, { Font = FONT_B })
			txt(c, ("%d/%d players  ·  %s  ·  %s"):format(s.playing or 0, s.maxPlayers or 0, s.ping and ("~" .. math.floor(s.ping * (cfg.mod.srvPingMult or 2) + 0.5) .. " ms") or "ping ?", s.fps and (math.floor(s.fps + 0.5) .. " fps") or "fps ?"),
				8, "sub", 14, 26, 330, 13)
			local cur = s.id == game.JobId
			local joining = SR.joining ~= nil and SR.joining.id == s.id
			local b = btn(c, cur and "Current" or (joining and "Cancel" or "Join"), L.LW - 12 - 82, 12, 82, 26, (not cur) and (joining and "danger" or "primary") or nil, nil, function()
				if SR.joining and SR.joining.id == s.id then SR.cancelJoin() else SR.join(game.PlaceId, s.id) end
			end)
			if cur then b.Active = false; b.TextTransparency = 0.55 end
		end
		if #rows == 0 then
			empty(list, listErr and ("Server list failed: " .. listErr) or (#servers == 0 and (listBusy and "Loading servers..." or "No public servers found.") or "No scanned server matches. Press Scan regions."))
		end
		list.CanvasSize = UDim2.fromOffset(0, math.max(#rows, 1) * 54 + 10)
		setStat()
		if SR.running() then tick() end -- a scan started by ;scanregions shows up too
	end
	-- status line: "refreshing list..." (Rescan) and/or "scanning regions N..." (Scan regions) in front of the counts while either one works
	function setStat()
		local busy = {}
		if listBusy then busy[#busy + 1] = "refreshing list" end
		if SR.running() then busy[#busy + 1] = "scanning regions " .. ((SR.okN or 0) + (SR.failN or 0)) end
		local head = #busy > 0 and (table.concat(busy, " + ") .. ("."):rep(math.floor(os.clock() * 2) % 3 + 1) .. "  ·  ") or ""
		local pl = 0
		for _, s in ipairs(servers) do pl = pl + (s.playing or 0) end
		stat.Text = head .. ("%d servers (%d players)  ·  %d regions"):format(#servers, pl, known) -- players listed: compare with the game's own count to see what is missing
		if rescanBtn then rescanBtn.TextTransparency = listBusy and 0.55 or 0 end
	end
	function tick() -- animates the dots until both are done
		if ticking then return end
		ticking = true
		task.spawn(function()
			ui.busy("servers", true, "Servers")
			while (listBusy or SR.running()) and S.alive do ui.busy("servers", true, "Servers"); setStat(); task.wait(0.4) end -- refreshed: the pill drops entries older than 20 s
			ui.busy("servers", false)
			ticking = false
			setStat()
		end)
	end
	-- the server list only: no join request, no IP lookup. Regions are Scan regions' job
	local function refresh(announce)
		if listBusy then return end
		listBusy = true; tick()
		task.spawn(function()
			local old = {}
			for _, s in ipairs(servers) do old[s.id] = true end
			local ok, l, err = pcall(SR.list, game.PlaceId, 1)
			if not ok then l, err = {}, tostring(l) end
			listBusy = false
			if #l > 0 then
				servers, listErr = l, nil
				if announce then
					local n = 0
					for _, s in ipairs(l) do if not old[s.id] then n = n + 1 end end
					ctx.notify(("Rescan: %d new server%s (%d total)"):format(n, n == 1 and "" or "s", #l), 4)
				end
			else
				listErr = err
				if announce then ctx.notify("Server list failed: " .. tostring(err), 5) end
			end
			if visible() then render() end
		end)
	end
	local function startScan()
		if #servers == 0 then return ctx.notify("No servers to scan yet") end
		scanBtn.Text = "Stop"
		local started = SR.scan(game.PlaceId, servers, function(chunk)
			if chunk then later() else
				scanBtn.Text = "Scan regions"
				if SR.err then ctx.notify(SR.err, 10) end
				later()
			end
		end)
		if started then tick() else scanBtn.Text = "Scan regions" end
	end
	scanBtn = btn(pg, "Scan regions", NEWUI and (L.IW - L.PAD - 104) or (L.IW - 216), 13, NEWUI and 104 or 100, NEWUI and 30 or 26, nil, nil, function()
		if SR.running() then SR.stop = true; return end
		startScan()
	end)
	rescanBtn = btn(pg, "Rescan", NEWUI and (L.IW - L.PAD - 104 - 80) or 241, NEWUI and 13 or 46, NEWUI and 72 or 68, NEWUI and 30 or 26, nil, nil, function() refresh(true) end) -- new servers only: shown as "Not scanned yet" until Scan regions
	btn(pg, "Join match", NEWUI and (L.PAD + RB + 8) or (L.IW - 110), NEWUI and L.HY or 13, NEWUI and 88 or 100, NEWUI and 30 or 26, "primary", nil, function()
		local q = box.Text:lower():match("^%s*(.-)%s*$")
		if q == "" then return ctx.notify("Type a region first (city, country or code)") end
		ctx.Run("region " .. q)
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function() render() end)
	local SORTS = { "Ping", "Players", "Region", "Age" } -- Age = time since the region was scanned
	local sortBtn
	menu = fr(pg, NEWUI and (L.PAD + RB + 104) or 9, NEWUI and L.HY + 34 or 74, NEWUI and 108 or 120, #SORTS * 28 + 4, "ctrlOff", 0, NEWUI and ST.rCtrl or 5, "edge", 1, 0.3, "CanvasGroup")
	menu.ZIndex, menu.Visible = 20, false
	for i, v in ipairs(SORTS) do
		btn(menu, v, 2, 2 + (i - 1) * 28, NEWUI and 104 or 116, 26, nil, nil, function()
			cfg.srvSort = v; S.pop(menu, false, 0, -8)
			sortBtn.Text = "Sort: " .. v .. (NEWUI and "" or "  v")
			save(); render()
		end)
	end
	sortBtn = btn(pg, "Sort: " .. tostring(cfg.srvSort) .. (NEWUI and "" or "  v"), NEWUI and (L.PAD + RB + 104) or 9, NEWUI and L.HY or 46, NEWUI and 108 or 120, NEWUI and 30 or 26, nil, nil, function() S.pop(menu, not S.popped(menu), 0, -8) end)
	btn(pg, cfg.srvDesc and "Descending" or "Ascending", NEWUI and (L.IW - L.PAD - 96) or 135, NEWUI and L.HY or 46, NEWUI and 96 or 100, NEWUI and 30 or 26, nil, nil, function(b)
		cfg.srvDesc = not cfg.srvDesc
		b.Text = cfg.srvDesc and "Descending" or "Ascending"
		save(); render()
	end)
	box.FocusLost:Connect(function() cfg.srvRegion = box.Text; save() end)
	SR.onJoin = later -- Join <-> Cancel redraws the rows
	onHide["Servers"] = function() clear(list) end
	onShow["Servers"] = function()
		menu.Visible = false
		if not SR.shown then SR.shown = true; ctx.notify("Region cache: " .. (SR.loaded or 0) .. " servers loaded from KLOSAD/servers.json", 4) end
		refresh(); render() -- refresh first (it only starts the fetch), so the empty list says Loading
	end
end
-- [/PG_PLAYERS]
-- [PROFILE]
rest("PLAYERS+SERVERS")
-- ===== player profile: ONE window over the page area, reused (never two). Opens from a Players card (avatar, or one click on the name), a friend tile or ;player <name>.
-- Every open bumps P.gen: late answers (friends with you, friends list, outfit prices) for an older profile are dropped and its live refresh stops. Leaving Players closes it =====
do
	local W, H = L.IW, L.IH
	local LX, LW, RX, TOPY = 16, 180, 212, NEWUI and 16 or 44 -- left column (avatar + actions), the right column's x, top of the content
	local RW = W - RX - 16
	local P = { gen = 0, open = false, friend = {}, price = ctx.AV.asset } -- the same cache Home's server total fills
	ui.prof = P
	local joined = {} -- userId -> os.time() they joined (players already here when rOSAD started are unknown)
	conn(S.Players.PlayerAdded, function(p) joined[p.UserId] = os.time() end)
	local function prop(o, k) local ok, v = pcall(function() return o[k] end); return ok and v or nil end
	local function comma(n) local s = tostring(math.floor((tonumber(n) or 0) + 0.5)); return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
	local function date(f, t) local ok, s = pcall(os.date, f, t); return ok and type(s) == "string" and s or "?" end -- an executor with a cut down os.date never breaks the profile
	local function blockedIds()
		local ok, ids = pcall(function() return ctx.StarterGui:GetCore("GetBlockedUserIds") end)
		return ok and type(ids) == "table" and ids or {}
	end
	local function copy(text, what)
		if not setclipboard then return ctx.notify("This executor cannot copy: " .. text, 6) end
		pcall(setclipboard, text)
		ctx.notify("Copied " .. what)
	end
	local function chip(parent, text, key, order)
		local c = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), BorderSizePixel = 0, BackgroundTransparency = 0.82,
			Text = text, Font = FONT_B, TextSize = fs(8), LayoutOrder = order }, parent)
		paint(c, "BackgroundColor3", key)
		paint(c, "TextColor3", key == "accent" and "accentText" or key == "sub" and "text2" or key)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, c)
	end

	-- the profile is its own window: `win` is a full screen fade group (like the panel's), `frame` is the window in the main panel's style, dragged by its header
	local WW, WH, HD = W + 24, H + 56, 44
	local win = new("CanvasGroup", { Name = "Profile", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 5 }, gui)
	local frame = new("Frame", { Name = "ProfileWindow", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(WW, WH), BorderSizePixel = 0, Active = true }, win)
	S.sink(frame)
	ui.wmProf = env.KLWM.reg(gui, win, frame)
	S.chrome(frame, 1, 0.45)
	ui.profScale = new("UIScale", { Scale = cfg.scale }, frame)
	S.spot(frame, WW, WH, 12, 1, frame, function() return P.open and not S.barOpen end) -- cursor light, under everything else in the window
	if not NEWUI then fr(frame, 14, 0, WW - 28, 2, "accent", 0.7) end
	local ttl = txt(frame, "", 14, "text", 22, 9, 200, 26, { Font = FONT_CODE, RichText = true, TextSize = 21 })
	S.deco(new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 178)) }, ttl))
	function P.retitle() ttl.Text = '<font color="' .. hex(S.accent) .. '">&gt;</font>PROFILE' end
	P.retitle()
	if NEWUI then fr(frame, 14, HD - 1, WW - 28, 1, "edge", 0.75) else -- hairline under the header, fading out at both ends
		local hd = fr(frame, 14, HD - 1, WW - 28, 1, "accent", 0.8)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, hd)
		S.deco(hd)
	end
	btn(frame, "×", WW - 46, 8, 34, 28, "ghost", nil, function() ui.closeProfile() end, 13)
	-- position is kept as a fraction of the screen, like the panel's
	P.pos = Vector2.new(0.5, 0.5)
	function P.place(extraY, animate)
		local vp = workspace.CurrentCamera.ViewportSize
		local pos = UDim2.fromScale(P.pos.X, P.pos.Y + (extraY or 0) / vp.Y)
		if animate then tw(frame, { Position = pos }, 0.3) else frame.Position = pos end
	end
	do
		local header = new("Frame", { Size = UDim2.fromOffset(WW - 50, HD - 6), BackgroundTransparency = 1 }, frame)
		local drag, d0, p0
		header.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag, d0, p0 = true, i.Position, P.pos end
		end)
		conn(S.UserInputService.InputChanged, function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local vp = workspace.CurrentCamera.ViewportSize
				local d = i.Position - d0
				P.pos = Vector2.new(p0.X + d.X / vp.X, p0.Y + d.Y / vp.Y)
				P.place(0)
			end
		end)
		conn(S.UserInputService.InputEnded, function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then drag = false end
		end)
	end
	-- content area: the same dark veil as the panel's inner area; everything build() makes goes in here
	P.inner = fr(frame, 12, HD, W, H, "glass", NEWUI and 1 or 0.75, 10, "edge", not NEWUI and 1 or nil, 0.7)
	P.inner.ClipsDescendants = true
	-- dark layer over the window while the command bar is open (same as the panel)
	ui.dim(frame, function() return P.open == true end)
	function P.show() -- a fresh open: slides up while it fades in
		P.retitle()
		if not P.placed then
			P.placed = true
			P.pos = Vector2.new(math.clamp(ui.panelPos.X + 0.04, 0.2, 0.8), math.clamp(ui.panelPos.Y + 0.03, 0.2, 0.8))
		end
		ui.profScale.Scale = ui.curScale(ui.profScale.Parent)
		S.profOpen = true
		env.KLWM.raise(ui.wmProf)
		P.place(0)
		S.pop(win, true, 0, 18)

		ui.syncMouse()
	end
	function P.hideHook()
		S.profOpen = false

		ui.syncMouse()
	end
	-- (the window's own fill is on `frame`)
	-- (see frame)
	-- (corners are on frame)
	local body = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, P.inner) -- its own group so switching profiles cross-fades it
	-- (the title is in the window header)
	-- (the close button is in the window header)

	local function build(p, my)
		clear(body)
		local uid, me = p.UserId, p == lp
		local function live() return my == P.gen and P.open and S.alive end
		local function here() return p.Parent ~= nil end
		local loaders = {}

		-- left: the full avatar (the actions go under it)
		local AH = LW + (NEWUI and 28 or 0) -- avatar height
		local at = fr(body, LX, TOPY, LW, AH, "row", NEWUI and 0.6 or 0.85, ST.rPane, NEWUI and "edge" or nil, NEWUI and 1 or nil, NEWUI and 0.8 or nil)
		new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = thumb("Avatar", uid, 420), ScaleType = Enum.ScaleType.Fit }, at)

		-- right: headshot, names, state chips, section switcher, the section
		local hs = new("ImageLabel", { Position = UDim2.fromOffset(RX, TOPY), Size = UDim2.fromOffset(52, 52), BorderSizePixel = 0, BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", uid, 150) }, body)
		paint(hs, "BackgroundColor3", "row")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, hs)
		paint(new("UIStroke", { Thickness = 1.5, Transparency = 0.4 }, hs), "Color", "accent")
		txt(body, p.DisplayName, 15, "text", RX + 66, TOPY + 2, RW - 66, 24, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
		txt(body, "@" .. p.Name, 10, "sub", RX + 66, TOPY + 28, RW - 66, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
		local chips = new("Frame", { Position = UDim2.fromOffset(RX, TOPY + 62), Size = UDim2.fromOffset(RW, 20), BackgroundTransparency = 1 }, body)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, chips)
		local PY = TOPY + 126
		local PH = H - PY - 14
		local panes, sw = {}, {}
		local function showPane(name)
			for n, f in pairs(panes) do f.Visible = n == name end
			for n, b in pairs(sw) do setFill(b, n == name and "ctrlOn" or "ctrlOff", BTN_OFF) end
			local f = loaders[name]
			if f then loaders[name] = nil; task.spawn(f) end -- a section loads the first time you open it
		end
		for i, n in ipairs({ "Overview", "Outfit", "Friends" }) do
			sw[n] = btn(body, n, RX + (i - 1) * 96, TOPY + 92, 90, 26, "ctrlOff", BTN_OFF, function() showPane(n) end)
			panes[n] = new("Frame", { Position = UDim2.fromOffset(RX, PY), Size = UDim2.fromOffset(RW, PH), BackgroundTransparency = 1, Visible = false }, body)
		end

		-- Overview: label / value rows
		local val, nrow = {}, 0
		local function kv(k, v)
			local RH = NEWUI and 24 or 21
			local y = nrow * RH
			if NEWUI and nrow > 0 then fr(panes.Overview, 0, y, RW, 1, "edge", 0.85) end
			nrow = nrow + 1
			txt(panes.Overview, k, 9.5, "sub", 0, y, 128, RH, { TextYAlignment = Enum.TextYAlignment.Center })
			val[k] = txt(panes.Overview, v, 9.5, "text", 128, y, RW - 128, RH, { TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local age = tonumber(prop(p, "AccountAge")) or 0
		local fid = tonumber(prop(p, "FollowUserId")) or 0
		local fpl = fid ~= 0 and S.Players:GetPlayerByUserId(fid)
		local jt = joined[uid]
		kv("User ID", tostring(uid))
		kv("Account age", ("%s days  ·  on Roblox since %s"):format(comma(age), date("%b %Y", os.time() - age * 86400)))
		kv("Membership", prop(p, "MembershipType") == Enum.MembershipType.Premium and "Premium" or "Standard")
		kv("Verified badge", prop(p, "HasVerifiedBadge") and "Yes" or "No")
		 kv("Avatar value", "checking...")
		kv("Friends with you", me and "-" or "checking...")
		kv("Team", "None")
		kv("Distance", "-")
		kv("In this server", me and "you" or jt and ("since " .. date("%H:%M", jt)) or "since before rOSAD started")
		kv("Followed someone in", fid == 0 and "No" or fpl and ("@" .. fpl.Name) or ("user " .. fid))
		 task.spawn(function() -- worn items priced (shared cache with the Outfit tab and Home's server total)
			 local ok, r = pcall(ctx.AV.value, p, true)
			 if not live() then return end
			 if not (ok and r) then val["Avatar value"].Text = "unavailable (outfit not loaded)"; return end
			 val["Avatar value"].Text = ("R$ %s  ·  %d of %d priced%s%s"):format(ctx.AV.comma(r.total), r.priced, r.n, (r.lim > 0 and ("  ·  %d limited at RAP"):format(r.lim) or "") .. (r.other > 0 and ("  ·  %d off sale / no price"):format(r.other) or ""), r.miss > 0 and ("  ·  %d unknown"):format(r.miss) or "")
		 end)
		if not me then
			task.spawn(function()
				local ok, v = pcall(function() return lp:IsFriendsWith(uid) end)
				if ok then P.friend[uid] = v == true end
				if live() then val["Friends with you"].Text = ok and (v and "Yes" or "No") or "unknown (Roblox did not answer)" end
			end)
		end

		-- Outfit: what they wear, with catalog prices (MarketplaceService, cached per asset for the session)
		local osum = txt(panes.Outfit, "Loading the outfit...", 9.5, "sub", 0, 0, RW, 20, { TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
		local olist = scroller(panes.Outfit, 0, 24, RW, PH - 24)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, olist)
		new("UIPadding", { PaddingRight = UDim.new(0, 8) }, olist)
		loaders.Outfit = function()
			local ids, seen = {}, {}
			local function addId(id) id = tonumber(id); if id and id > 0 and not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
			local ok, desc = pcall(function()
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if h then return h:GetAppliedDescription() end -- what they wear in this server
				return S.Players:GetHumanoidDescriptionFromUserId(uid)
			end)
			if ok and desc then
				pcall(function() for _, a in ipairs(desc:GetAccessories(true)) do addId(a.AssetId) end end)
				for _, k in ipairs({ "Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do pcall(function() addId(desc[k]) end) end
			end
			if #ids == 0 and request then -- no description: the avatar API's "currently wearing" list (their saved avatar, may differ from this game)
				pcall(function()
					local r = request({ Url = ("https://avatar.roblox.com/v1/users/%d/currently-wearing"):format(uid), Method = "GET" })
					for _, id in ipairs(S.HttpService:JSONDecode(r.Body).assetIds or {}) do addId(id) end
				end)
			end
			if not live() then return end
			if #ids == 0 then osum.Text = "Outfit unavailable: Roblox returned no worn items"; return end
			local total, priced, other = 0, 0, 0
			local function sum()
				osum.Text = ("Est. value R$ %s  ·  %d of %d items priced%s"):format(comma(total), priced, #ids, other > 0 and ("  ·  %d off sale / limited"):format(other) or "")
			end
			for i, id in ipairs(ids) do
				local row = fr(olist, 0, 0, RW - 8, 40, "row", 0.85, ST.rCtrl)
				row.Size, row.LayoutOrder = UDim2.new(1, 0, 0, 40), i
				new("ImageLabel", { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Image = thumb("Asset", id, 150) }, row)
				local nm = txt(row, "Item " .. id, 9.5, "text", 46, 4, RW - 160, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
				local by = txt(row, "", 8, "sub", 46, 21, RW - 160, 14, { TextTruncate = Enum.TextTruncate.AtEnd })
				local pr = txt(row, "...", 9.5, "text2", RW - 110, 0, 94, 40, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
				task.spawn(function()
					local info = P.price[id]
					if not info then
						local okI, res = pcall(function() return S.MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset) end)
						if okI and type(res) == "table" then info = res; P.price[id] = res end
					end
					if not live() then return end
					if not info then pr.Text = "unavailable"; other = other + 1; sum(); return end
					nm.Text = tostring(info.Name or ("Item " .. id))
					by.Text = (type(info.Creator) == "table" and info.Creator.Name) and ("by " .. tostring(info.Creator.Name)) or ""
					local cd = info.CollectiblesItemDetails
					local limited = info.IsLimited or info.IsLimitedUnique or (type(cd) == "table" and cd.IsLimited)
					local price = tonumber(info.PriceInRobux)
					if limited then
						local v = ctx.AV.limitedPrice(id, info) -- RAP / lowest resale price
						if v then pr.Text = "R$ " .. comma(v) .. " (RAP)"; total = total + v; priced = priced + 1
						else pr.Text = "Limited"; other = other + 1 end
					elseif info.IsForSale and price and price > 0 then pr.Text = "R$ " .. comma(price); total = total + price; priced = priced + 1
					elseif info.IsForSale then pr.Text = "Free"; priced = priced + 1
					else pr.Text = "Off sale"; other = other + 1 end
					sum()
				end)
			end
			sum()
		end

		-- Friends: the first page of their friends list (Players:GetFriendsAsync), the ones in this server first, then online
		local fsum = txt(panes.Friends, "Loading friends...", 9.5, "sub", 0, 0, RW, 20, { TextYAlignment = Enum.TextYAlignment.Center })
		local fl = scroller(panes.Friends, 0, 24, RW, PH - 24)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(66, 80), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, fl)
		loaders.Friends = function()
			local ok, items, more = pcall(function()
				local pg = S.Players:GetFriendsAsync(uid)
				return pg:GetCurrentPage(), not pg.IsFinished
			end)
			if not live() then return end
			if not ok or type(items) ~= "table" then fsum.Text = "Friends list unavailable (Roblox refused or it is private)"; return end
			local function inS(f) return S.Players:GetPlayerByUserId(f.Id) ~= nil end
			table.sort(items, function(a, b)
				if inS(a) ~= inS(b) then return inS(a) end
				if (a.IsOnline == true) ~= (b.IsOnline == true) then return a.IsOnline == true end
				return tostring(a.Username):lower() < tostring(b.Username):lower()
			end)
			local nHere = 0
			for i, f in ipairs(items) do
				local hereF = inS(f)
				if hereF then nHere = nHere + 1 end
				local t = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = i }, fl)
				local av = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(46, 46), BorderSizePixel = 0,
					BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", f.Id, 150), Interactable = false }, t)
				paint(av, "BackgroundColor3", "row")
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
				paint(new("UIStroke", { Thickness = hereF and 2 or 1, Transparency = hereF and 0 or 0.7 }, av), "Color", hereF and "accent" or "edge")
				local dn = (f.DisplayName and f.DisplayName ~= "") and f.DisplayName or f.Username
				txt(t, tostring(dn), 8, hereF and "accentText" or "text2", 0, 54, 66, 13, { TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Interactable = false })
				txt(t, hereF and "here" or (f.IsOnline and "online" or ""), 7, "hint", 0, 67, 66, 11, { TextXAlignment = Enum.TextXAlignment.Center, Interactable = false })
				local as = new("UIScale", {}, av)
				S.hover(t, function(v) tw(as, { Scale = v and 1.08 or 1 }, 0.1) end)
				t.MouseButton1Click:Connect(function()
					local pl = S.Players:GetPlayerByUserId(f.Id)
					if pl then return ui.openProfile(pl) end
					copy("https://www.roblox.com/users/" .. f.Id .. "/profile", "@" .. tostring(f.Username) .. "'s profile link (not in this server)")
				end)
			end
			fsum.Text = ("%d%s friends  ·  %d in this server"):format(#items, more and "+" or "", nHere)
		end

		-- actions, two columns under the avatar. on() = selected look, en() = extra condition; any = also works for you / a player who left
		local function run(cmd) ctx.Run(cmd .. " " .. p.Name) end
		local A = {
			{ label = function() return state.viewing == p and "Unview" or "View" end, on = function() return state.viewing == p end,
				run = function() if state.viewing == p then ctx.Run("unview") else run("view") end end },
			{ label = function() return state.listen[uid] and "Unlisten" or "Listen" end, on = function() return state.listen[uid] ~= nil end,
				run = function()
					local on = not state.listen[uid]
					local wasMuted = on and state.muted[uid] ~= nil
					if wasMuted then ctx.setMuted(uid, false) end
					local ok, why = ctx.setListen(uid, on)
					if on and not ok then
						if wasMuted then ctx.setMuted(uid, true) end
						ctx.notify(why, 5)
					end
				end },
			
			{ label = function() return "Go to" end, run = function() run("goto") end },
			{ label = function() return P.friend[uid] and "Friends" or "Add friend" end, en = function() return not P.friend[uid] end, run = function() run("friend") end },
			{ label = function() return state.muted[uid] and "Unmute" or "Mute" end, on = function() return state.muted[uid] ~= nil end,
				run = function() ctx.setMuted(uid, not state.muted[uid]) end },
			{ label = function() return ctx.isHidden(uid) and "Unhide" or "Hide" end, on = function() return ctx.isHidden(uid) end,
				run = function() run(ctx.isHidden(uid) and "unhide" or "hide") end },
			{ label = function() return table.find(blockedIds(), uid) and "Unblock" or "Block" end, key = "danger",
				run = function() run(table.find(blockedIds(), uid) and "unblock" or "block") end },
			{ label = function() return "Inspect" end, any = true,
				run = function() if not pcall(function() S.GuiService:InspectPlayerFromUserId(uid) end) then ctx.notify("This experience has the avatar inspect menu turned off") end end },
			{ label = function() return "Copy ID" end, any = true, run = function() copy(tostring(uid), "the user ID") end },
			{ label = function() return "Copy link" end, any = true, run = function() copy("https://www.roblox.com/users/" .. uid .. "/profile", "the profile link") end },
		}
		for i, a in ipairs(A) do
			a.k = a.key
			a.b = btn(body, a.label(), LX + ((i - 1) % 2) * 93, TOPY + AH + 12 + math.floor((i - 1) / 2) * 32, 87, 26, a.key, nil, function()
				a.run()
				task.delay(0.1, function()
					if live() then P.refresh() end
					if ui.plRender then ui.plRender() end
				end)
			end)
		end

		-- live state: buttons, chips, distance, team (every 0.5 s while this profile is open)
		local sig
		function P.refresh()
			if not live() then return end
			local can = here() and not me
			for _, a in ipairs(A) do
				a.b.Text = a.label()
				local k = (a.on and a.on()) and "ctrlOn" or a.key
				if k ~= a.k then a.k = k; setFill(a.b, k) end
				local en = (a.any or can) and (not a.en or a.en())
				if a.b.Active ~= en then a.b.Active = en end
			end
			local list = {}
			local function add(t, k) list[#list + 1] = { t, k } end
			if me then add("You", "accent") end
			if state.alts and state.alts[uid] then add(state.alts[uid].pid and ("Your alt · PID " .. state.alts[uid].pid) or "Your alt", "accent") end

			if P.friend[uid] then add("Friend", "accent") end
			if prop(p, "HasVerifiedBadge") then add("Verified", "info") end
			if prop(p, "MembershipType") == Enum.MembershipType.Premium then add("Premium", "sub") end
			if state.viewing == p then add("Viewing", "accent") end
			if state.listen[uid] then add("Listening", "accent") end
			if state.muted[uid] then add("Muted", "danger") end
			if ctx.isHidden(uid) then add("Hidden", "danger") end
			if table.find(blockedIds(), uid) then add("Blocked", "danger") end
			if not here() then add("Left the server", "danger") end
			local s = ""
			for _, c in ipairs(list) do s = s .. c[1] .. "|" end
			if s ~= sig then
				sig = s
				clear(chips)
				for i, c in ipairs(list) do chip(chips, c[1], c[2], i) end
			end
			local mine, r = ctx.root(), p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			val.Distance.Text = me and "-" or not here() and "left the server" or (mine and r) and (comma((mine.Position - r.Position).Magnitude) .. " studs") or "not loaded (outside your streaming range)"
			val.Team.Text = p.Team and p.Team.Name or "None"
		end
		showPane("Overview")
		P.refresh()
		task.spawn(function()
			while live() do
				task.wait(0.5)
				P.refresh()
			end
		end)
	end

	function ui.openProfile(p)
		if typeof(p) ~= "Instance" or not p.Parent then return ctx.notify("That player is not in this server") end
		-- the profile is its own window: it no longer switches tab or opens the panel
		if P.open and P.p == p then return end -- already showing them
		local switching = P.open
		P.gen, P.p, P.open = P.gen + 1, p, true
		build(p, P.gen)
		if switching then
			body.GroupTransparency = 1
			tw(body, { GroupTransparency = 0 }, 0.16)
		else
			body.GroupTransparency = 0
			P.show()
		end
	end
	function ui.closeProfile(instant)
		if not P.open then return end
		P.open, P.gen = false, P.gen + 1; P.hideHook()
		if instant then win.Visible = false return end
		S.pop(win, false, 0, 18)
	end
	-- leaving Players closes the profile at once; clicking Players again while it is open goes back to the list
	local select0 = ui.selectTab
	function ui.selectTab(name)
		-- the profile window stays open while you change tab
		S.syncSwitches() -- switches show the real value when you come back to a page
		return select0(name)
	end
end
-- [/PROFILE]

-- [LOGS]
-- ===== logs: a CS 1.6 / Valve style console window. It only DISPLAYS what the persistent logger (LOGCORE, env.KLOSAD_LOG) has collected, so closing it, ;unload or a relaunch lose nothing =====
-- Five tabs, each its own scroll list (1000 to 10 000 lines, scroll up freely; new lines follow only while you are at the bottom, "Latest" jumps back). The filter box works on every tab.
-- Chat sends what you type, Players lists JOIN / LEFT with badges, Scripts runs Lua and collects print / warn / executor output, Console mirrors the F9 console, Effects logs changes only (fly on / off, attach to someone...), never positions or speeds.
-- Ctrl+F opens a find bar (match case, whole word, wrap around; Enter / Shift+Enter or F3 step through the matches).
-- Scripts tab: plain text is just logged as a message, "exec <lua>" runs it. Text is selectable: drag or double click a name / id and press Ctrl+C.
-- Drag the right edge, the bottom edge or the corner to resize (never smaller than 380 wide x 384 tall; the buttons, tabs and filter rearrange when it gets narrow). Copy / Clear / Save to File act on the tab you are looking at (Copy and Save follow the filter).
-- The same lines are written to KLOSAD/logs/auto by themselves (one file per server session) and old files are deleted after the age set in Preferences > Logs.
do
	local LG = env.KLOSAD_LOG
	local TABS = { "Chat", "Players", "Scripts", "Effects", "Console" }
	local MINW, MINH = 380, 384
	local LO = cfg.logsOpt -- the options set in Preferences > Logs (font, size, line gap, time format, tags, name colours, tint, follow newest, start tab, effects logging)
	-- pm = the player the Chat tab is isolated to (nil = everyone), sent = whispers you sent (their echo is dropped), ok = per userId whisper permission
	local L = { tab = "Chat", visible = false, filter = "", w = 760, h = 480, sent = {}, ok = {} }
	ui.logs = L
	LG.hist = LG.hist or { Scripts = {}, Filter = {} }
		LG.hist.Whisper = LG.hist.Whisper or {} -- the people you whispered, newest first: they lead the list
	local TAGCOL = { ERROR = "#FF5C5C", ["CONSOLE ERR"] = "#FF5C5C", WARN = "#FFB84D", ["CONSOLE WARN"] = "#FFB84D", INFO = "#5CC8FF", OUTPUT = "#9AA4B2", PRINT = "#7FDBA2", CONSOLE = "#7FDBA2",
		EXEC = "#C792FF", MSG = "#C8D0DC", ON = "#5CE08A", OFF = "#FF7A7A", CHANGE = "#FFB84D", CHAT = "#8FB8FF", TEAM = "#6FE3A5", WHISPER = "#FF9AE0", SYSTEM = "#FFD866", JOIN = "#5CE08A", LEFT = "#FF7A7A", HERE = "#9AA4B2" }
	local BADGECOL = { YOU = "#FFD866", FRIEND = "#5CE0D8", BLOCKED = "#FF5C5C", ALT = "#FF9AE0", PLAYER = "#9AA4B2" }
	local function datef(fmt) -- some executors ship a cut down os.date; a line still gets a time
		local ok, s = pcall(os.date, fmt)
		return ok and type(s) == "string" and s or "unknown"
	end
	-- ALT is rOSAD's own knowledge; the logger asks for it while this run is alive
	local function tagger(p) return state.alts and state.alts[p.UserId] and "ALT" or nil end
	LG.tagger = tagger

	-- one record -> a list of { text, colour } pieces. rich() draws them coloured, vis() is the same text without them: the selectable layer over each line holds exactly the characters you see
	local function segs(r)
		local out, dim, tx = {}, hex(col("dim")), hex(col("text"))
		local function add(t, c) out[#out + 1] = { t, c } end
		if LO.time ~= "off" then add(LO.time == "sec" and r.ts:sub(1, 8) or r.ts, dim); add(" ", dim) end
		if LO.tags then add("[" .. r.tag .. "]", TAGCOL[r.tag] or hex(col("accentText"))); add(" ", dim) end
		if r.badge then add("[" .. r.badge .. "]", BADGECOL[r.badge] or dim); add(" ", dim) end
		if r.who then add(r.who, LO.nameCol and r.wcol or tx); add(": ", tx) end
		local c = tx
		if LO.tint then
			if r.tag == "ERROR" or r.tag == "CONSOLE ERR" then c = "#FF8A8A" elseif r.tag == "WARN" or r.tag == "CONSOLE WARN" then c = "#FFD08A" end
		end
		add(r.text, c)
		return out
	end
	local function rich(r)
		local o = {}
		for _, q in ipairs(segs(r)) do o[#o + 1] = ('<font color="%s">%s</font>'):format(q[2], esc(q[1])) end
		return table.concat(o)
	end
	local function vis(r) -- the same characters as segs(), straight: find and the row heights ask for every line of a tab
		return (LO.time == "off" and "" or (LO.time == "sec" and r.ts:sub(1, 8) or r.ts) .. " ") .. (LO.tags and "[" .. r.tag .. "] " or "")
			.. (r.badge and "[" .. r.badge .. "] " or "") .. (r.who and r.who .. ": " or "") .. r.text
	end
	local function rfont() -- the font chosen in Preferences (falls back to Code)
		local ok, f = pcall(function() return Enum.Font[LO.font] end)
		return ok and f or FONT_CODE
	end
	-- the whisper view: your own sends, lines that name the player (a whisper's prefix holds the name, not the sender field), and the whispers that name them
	-- who a chat line is from (or was whispered to / from), when that player is in the server
	local function rowPerson(r)
		local w = r.who or ""
		local n = w:match("^%[From (.-)%]$") or w:match("^%[To (.-)%]$") or w:match("^to (.+)$") or w
		local p = game:GetService("Players"):FindFirstChild(n)
		return p and p ~= ctx.lp and p.Name or nil
	end
	local function hasName(s, low) -- the whole name: "bob" is not found inside "bobby" or "bob_2"
		local i = 1
		while true do
			local a, b = s:find(low, i, true)
			if not a then return false end
			if not s:sub(a - 1, a - 1):find("[%w_]") and not s:sub(b + 1, b + 1):find("[%w_]") then return true end
			i = a + 1
		end
	end
	local function pmHit(r, name)
		local low = name:lower()
		if r.pm == name or (r.who and hasName(r.who:lower(), low)) then return true end
		return r.tag == "WHISPER" and r.text ~= nil and hasName(r.text:lower(), low)
	end
	local function passes(r) -- the filter: every word has to appear somewhere in the line
		if L.pm and r.tab == "Chat" and not pmHit(r, L.pm) then return false end -- the whisper view is the Chat tab's only
		local sq = L.sent[r.text] -- the row count when you sent it: only the lines right after it can be its echo, not an older or much later whisper with the same words
		if r.tag == "WHISPER" and not r.pm and sq and r.n > sq and r.n <= sq + 60 then return false end -- the chat echoes a whisper you sent, and yours is already in the list
		if L.filter == "" then return true end
		if L.flSrc ~= L.filter then L.flSrc, L.fl = L.filter, L.filter:lower() end -- lowered once per filter, not once per line
		local p = r.lp or LG.plain(r):lower() -- and each line is lowered once in its life
		r.lp = p
		for w in L.fl:gmatch("%S+") do if not p:find(w, 1, true) then return false end end
		return true
	end
	local function remember(kind, s)
		local h = LG.hist[kind]
		for i = #h, 1, -1 do if h[i] == s then table.remove(h, i) end end
		table.insert(h, 1, s)
		while #h > 30 do table.remove(h) end
	end

	-- Effects: not a live readout, a log of CHANGES. A poll compares what is on now with a moment ago and writes ON / OFF / CHANGE lines (fly on, attach to someone...). It runs
	-- whether or not the window is open, for as long as this rOSAD run lives. Position, velocity and the like are never logged
	local prevFx = {}
	local function fxNow()
		local s = {}
		for k in pairs(state.active) do
			local who, val = state.who and state.who[k], state.val and state.val[k]
			local d = ((who or "") .. (val and (" (" .. val .. ")") or "")):gsub("%s+$", "")
			s[k] = d
		end
		if state.attach then s.attach = tostring(state.attach) .. ((state.who and state.who.attach) and (" on " .. state.who.attach) or "") end
		return s
	end
	local function fxLine(k, d) return k .. ((d ~= "" and d ~= "on") and ("  " .. d) or "") end
	local function fxPoll()
		local now = fxNow()
		if not LO.fx then prevFx = now; return end -- switched off in Preferences: nothing is written, and turning it back on does not dump what is already running
		for k, d in pairs(now) do
			if prevFx[k] == nil then LG.add("Effects", "ON", fxLine(k, d))
			elseif prevFx[k] ~= d then LG.add("Effects", "CHANGE", fxLine(k, d)) end
		end
		for k, d in pairs(prevFx) do if now[k] == nil then LG.add("Effects", "OFF", fxLine(k, "")) end end
		prevFx = now
	end
	local function plainText(tab) -- what Copy and Save write: the lines of the tab that pass the filter
		local out = {}
		for _, r in ipairs(LG.tabs[tab] or {}) do if passes(r) then out[#out + 1] = LG.plain(r) end end
		return table.concat(out, "\n")
	end
	local function ensureDir(path) -- makefolder is not recursive on every executor: one level at a time
		local cur = ""
		for part in path:gmatch("[^/]+") do
			cur = cur == "" and part or (cur .. "/" .. part)
			if not isfolder(cur) then pcall(makefolder, cur) end
		end
	end
	local function fileName() -- shortcut: a Windows filename cannot hold ':', so the clock uses dots, when to upgrade: if the executor allows ':'
		return datef("%Y-%m-%d %H.%M") .. " - " .. L.tab .. ".txt"
	end
	local function saveTab()
		if not (writefile and makefolder and isfolder) then return ctx.notify("This executor cannot write files") end
		local dir = DIR .. "/logs/saved"
		pcall(ensureDir, dir)
		local path = dir .. "/" .. fileName()
		local body = "KL rOSAD " .. VERSION .. " -- " .. L.tab .. " logs" .. (L.filter ~= "" and (" (filter: " .. L.filter .. ")") or "") .. "\nSaved " .. datef("%Y-%m-%d %H:%M:%S") .. "\n\n" .. plainText(L.tab) .. "\n"
		local ok, err = pcall(writefile, path, body)
		if ok then ctx.notify("Saved " .. path, 6) else ctx.notify("Could not save: " .. tostring(err), 6) end
	end

	-- ---- auto save: every tab, to KLOSAD/logs/auto, on its own timer. A fresh VM (rejoin, teleport, relaunch) finds no logger and starts a new file;
	-- a re-execute finds env.KLOSAD_LOG already there, so the same logger and the same file carry on and nothing is written twice from scratch.
	-- Only new lines are added to the file, so a long session costs no more than a short one. The whole file is written once at the start and after a Clear.
	local AS = { t = LG.auto and LG.auto.t, path = LG.auto and LG.auto.path, done = {}, full = true, dirty = true }
	if LG.auto then LG.auto.dirty = false end -- the loop of the run before this one has nothing left to write
	LG.auto = AS
	local AUTO_KEEP = { [86400] = true, [259200] = true, [604800] = true, [1209600] = true }
	local function autoDir() return DIR .. "/logs/auto" end
	local function autoJob()
		local j = tostring(game.JobId):gsub("[^%w%-]", "")
		return j ~= "" and j or "studio" -- an empty JobId is single player, not a session of its own
	end
	AS.t = AS.t or os.time()
	AS.path = AS.path or (autoDir() .. "/" .. ("%d - %d - %s.txt"):format(AS.t, game.PlaceId, autoJob()))
	local function autoSave()
		AS.dirty = false -- one failed write must not spin: the next line marks it again
		if LG.auto ~= AS or not (writefile and makefolder and isfolder) then return end
		local full = AS.full or not appendfile
		local o = {}
		for _, tab in ipairs(TABS) do
			local all = LG.tabs[tab] or {}
			local from = full and 1 or (AS.done[tab] or 0) + 1
			if full or #all >= from then
				o[#o + 1] = "== " .. tab .. " =="
				for i = from, #all do
					local r = all[i]
					o[#o + 1] = LG.plain(r)
					r.p = nil -- not kept: it would double the memory of a long session
				end
				o[#o + 1] = ""
			end
			AS.done[tab] = #all
		end
		if #o == 0 then return end
		AS.full = not pcall(function()
			ensureDir(autoDir())
			if full then writefile(AS.path, table.concat(o, "\n") .. "\n") else appendfile(AS.path, table.concat(o, "\n") .. "\n") end
		end)
	end
	local function autoPrune() -- the session start is in the name: listfiles gives no timestamps
		local keep = cfg.logsOpt.keep
		if not (delfile and listfiles and AUTO_KEEP[keep]) then return end
		local ok, files = pcall(listfiles, autoDir())
		if not (ok and type(files) == "table") then return end
		local now = os.time()
		for _, f in ipairs(files) do
			local t = tonumber(tostring(f):match("([%d]+) %- %d+ %- "))
			if t and now - t > keep then pcall(delfile, f) end
		end
	end
	if LG.autoSub then LG.unsub(LG.autoSub) end
	LG.autoSub = LG.sub(function(kind) AS.dirty = true; if kind == "clear" then AS.full = true end end)
	pcall(function() game:GetService("Players").LocalPlayer.OnTeleport:Connect(function() autoSave() end) end)
	task.spawn(function() -- outside the window, so a run that never opens Logs still saves
		autoPrune()
		local nextPrune = os.time() + 3600
		while env.KLOSAD_LOG == LG and LG.auto == AS do
			task.wait(10)
			if AS.dirty then autoSave() end
			if os.time() >= nextPrune then autoPrune(); nextPrune = os.time() + 3600 end
		end
	end)

	local win, frame, inner, entry, filt, status, jump, tb, fbar, pmb, pmlist, pmsc, layout -- built on the first ;logs, so a run that never opens it pays nothing
	-- A tab has no line limit: only the lines on screen are GuiObjects, and those are reused while you scroll. Lines are only ever added at the end, so a line keeps its number and its place
	local panes = {} -- tab -> { sc, q = lines that pass the filter, top = y of each, H = height of all of them, rows = line number -> its row on screen, free = rows to reuse, stick, token, filter, selFrom, selTo = line numbers }
	local PADX, PADR, PADY = NEWUI and 16 or 10, NEWUI and 16 or 12, NEWUI and 10 or 6
	-- more than one line: a click marks the line, a Shift + click takes every line between it and the mark, Copy / Ctrl+C take that range
	local function selRange()
		local p = panes[L.tab]
		if p and p.selFrom and p.selTo then return math.min(p.selFrom, p.selTo), math.max(p.selFrom, p.selTo) end
	end
	local function copySel()
		local out, a, b = {}, selRange()
		if a then for i = a, b do out[#out + 1] = vis(panes[L.tab].q[i]) end end
		local text = #out > 0 and table.concat(out, "\n") or plainText(L.tab)
		local ok = pcall(function() (setclipboard or toclipboard)(text) end)
		local n = select(2, text:gsub("\n", "\n")) + 1
		ctx.notify(ok and (#out > 0 and ("Copied " .. n .. " selected lines") or ("Copied " .. L.tab .. " logs (" .. n .. " lines)")) or "This executor cannot copy to the clipboard")
	end
	local function measure(p) -- the font and width the heights of this tab are for
		local f, sz = rfont(), fs(LO.size)
		p.font, p.size = f, sz
		p.w = p.sc.AbsoluteWindowSize.X / ui.logsScale.Scale - PADX - PADR
		p.lh = S.TextService:GetTextSize("A", sz, f, Vector2.new(1e4, 1e4)).Y
		local abc = "the quick brown fox jumps over the lazy dog 0123456789"
		p.cw = S.TextService:GetTextSize(abc, sz, f, Vector2.new(1e4, 1e4)).X / #abc
	end
	-- a good guess from the number of characters (asking Roblox for the size of 20,000 texts takes seconds). draw() puts it right when the line comes on screen
	local function height(p, r)
		local n = #r.text + (r.who and #r.who + 2 or 0) + (r.badge and #r.badge + 3 or 0) + (LO.tags and #r.tag + 3 or 0) + (LO.time == "off" and 0 or LO.time == "sec" and 9 or 13)
		if not r.text:find("\n", 1, true) then return math.max(math.ceil(n * p.cw / p.w), 1) * p.lh end
		local lines, pre = 0, n - #r.text
		for part in (r.text .. "\n"):gmatch("(.-)\n") do lines, pre = lines + math.max(math.ceil((#part + pre) * p.cw / p.w), 1), 0 end
		return lines * p.lh
	end
	local function place(p, o) o.l.Position, o.l.Size = UDim2.fromOffset(PADX, PADY + p.top[o.i]), UDim2.new(1, -PADX - PADR, 0, (p.top[o.i + 1] or p.H) - p.top[o.i] - LO.gap) end
	local function drop(p, o) -- a row goes back to the pool
		p.rows[o.i] = nil
		o.l.Visible = false
		p.free[#p.free + 1] = o
	end
	local function reset(p, q, top, H) -- swaps the lines of a tab
		for _, o in pairs(p.rows) do if o == p.selecting then o.b:ReleaseFocus() end drop(p, o) end
		p.q, p.top, p.H, p.selFrom, p.selTo, p.dirty = q, top, H, nil, nil, true
	end
	local function addRow(p, r)
		p.q[#p.q + 1], p.top[#p.top + 1] = r, p.H
		p.H = p.H + height(p, r) + LO.gap
		p.dirty = true
	end
	local function newRow(p)
		local l = new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, p.sc)
		-- selectable: a TextBox over the label with the same characters, same font and width, its own text invisible. Drag or double click selects (a name, an id), Ctrl+C copies it
		local b = new("TextBox", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, TextWrapped = true, MultiLine = true,
			TextEditable = false, ClearTextOnFocus = false, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, l)
		pcall(function() b.ShowNativeInput = false end)
		local o = { l = l, b = b } -- i, r = the line it shows
		-- while a line is being selected its own text is drawn (plain, same characters, same place) so the selection highlight shows; the coloured text is hidden meanwhile.
		-- And the list holds still: nothing follows the newest line until the selection is let go
		b.Focused:Connect(function() b.TextColor3, b.TextTransparency, l.TextTransparency, p.selecting = col("text"), 0, 1, o end)
		b.FocusLost:Connect(function()
			b.TextTransparency, l.TextTransparency, p.selecting, p.dirty = 1, 0, nil, true
		end)
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton2 then -- right-click a chat line: whisper whoever wrote it
				local who = o.r.tab == "Chat" and rowPerson(o.r)
				if who then L.setPm(who) end
				return
			end
			if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			local sh = S.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or S.UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
			if not (sh and p.selFrom) then p.selFrom = o.i end
			p.selTo = o.i
			L.fmark()
		end)
		return o
	end
	local function lineAt(p, y) -- the line at height y of the list
		local lo, hi = 1, #p.q
		while lo < hi do
			local m = math.ceil((lo + hi) / 2)
			if p.top[m] <= y then lo = m else hi = m - 1 end
		end
		return lo
	end
	local function draw(p) -- canvas, then a row for every line in view
		local sc, k = p.sc, ui.logsScale.Scale
		sc.CanvasSize = UDim2.fromOffset(0, p.H + 2 * PADY)
		if p.stick and LO.follow and not p.selecting then sc.CanvasPosition = Vector2.new(0, 1e7) end
		if #p.q == 0 then return end
		local y, view = sc.CanvasPosition.Y / k - PADY, sc.AbsoluteWindowSize.Y / k
		local first, shift = lineAt(p, y), 0
		local a, b = math.max(first - 2, 1), math.min(lineAt(p, y + view) + 2, #p.q)
		for i, o in pairs(p.rows) do if (i < a or i > b) and o ~= p.selecting then drop(p, o) end end
		for i = a, b do
			if not p.rows[i] then
				local r, o = p.q[i], table.remove(p.free) or newRow(p)
				o.i, o.r, p.rows[i] = i, r, o
				place(p, o)
				o.l.Font, o.l.TextSize, o.l.TextColor3, o.l.Text = p.font, p.size, col("text"), rich(r)
				o.b.Font, o.b.TextSize, o.b.Text = p.font, p.size, vis(r)
				o.l.Visible = true
				local off = math.ceil(o.l.TextBounds.Y / k - 0.5) - ((p.top[i + 1] or p.H) - p.top[i] - LO.gap)
				if math.abs(off) > p.lh / 2 then -- the guess was a line off: everything below moves, and what you are reading stays where it is
					for j = i + 1, #p.top do p.top[j] = p.top[j] + off end
					p.H, p.dirty = p.H + off, true
					for _, q in pairs(p.rows) do place(p, q) end
					if i < first and not p.stick then shift = shift + off end
				end
			end
		end
		if shift ~= 0 then
			sc.CanvasSize = UDim2.fromOffset(0, p.H + 2 * PADY)
			sc.CanvasPosition = sc.CanvasPosition + Vector2.new(0, shift * k)
		end
		L.fmark()
	end
	local function rebuild(p) -- fills a tab from the logger, a few ms per frame; the old lines stay up until the new ones are ready
		p.token = p.token + 1
		local tok, q, top, H, i, t0 = p.token, {}, {}, 0, 0, os.clock()
		p.filter, p.stale, p.building = L.filter, false, true
		measure(p)
		local all, gap = LG.tabs[p.tab] or {}, LO.gap
		while i < #all do -- lines that arrive meanwhile are at the end of all, so they are picked up too
			i = i + 1
			local r = all[i]
			if passes(r) then
				q[#q + 1], top[#top + 1] = r, H
				H = H + height(p, r) + gap
			end
			if i % 64 == 0 and os.clock() - t0 > 0.005 then
				task.wait()
				if p.token ~= tok or not p.sc.Parent then return end
				t0 = os.clock()
			end
		end
		p.building, p.stick = false, true
		reset(p, q, top, H)
	end
	local function newPane(tab)
		local sc = new("ScrollingFrame", { Name = tab, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, Visible = false,
			CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, inner)
		paint(sc, "ScrollBarImageColor3", NEWUI and "dim" or "accent")
		local p = { tab = tab, sc = sc, q = {}, top = {}, H = 0, rows = {}, free = {}, stick = true, token = 0 }
		-- follow the newest line only while you are at the bottom; scrolling up lets go, "Latest" (or scrolling back down) picks it up again
		sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			p.stick = sc.CanvasPosition.Y >= sc.AbsoluteCanvasSize.Y - sc.AbsoluteWindowSize.Y - 40
			if p == panes[L.tab] then jump.Visible = not p.stick end
			p.dirty = true
		end)
		sc:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
			if p.stick and LO.follow and not p.selecting then sc.CanvasPosition = Vector2.new(0, 1e7) end
		end)
		local v = 0
		sc:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function() -- resized: the lines wrap differently. Once it stops, and the line at the top stays there
			p.dirty = true
			v = v + 1
			local my = v
			task.delay(0.15, function()
				local k = ui.logsScale.Scale
				if my ~= v or not sc.Parent or p.w == sc.AbsoluteWindowSize.X / k - PADX - PADR then return end
				if p.building or #p.q == 0 then return rebuild(p) end
				local keep, stick = lineAt(p, sc.CanvasPosition.Y / k - PADY), p.stick
				measure(p)
				p.H = 0
				for i, r in ipairs(p.q) do p.top[i] = p.H; p.H = p.H + height(p, r) + LO.gap end
				for _, o in pairs(p.rows) do if o == p.selecting then place(p, o) else drop(p, o) end end
				sc.CanvasSize = UDim2.fromOffset(0, p.H + 2 * PADY)
				if not stick then sc.CanvasPosition = Vector2.new(0, (p.top[keep] + PADY) * k) end
				p.dirty = true
			end)
		end)
		return p
	end

	function L.status()
		if not status then return end
		local total, p = #(LG.tabs[L.tab] or {}), panes[L.tab]
		if L.filter ~= "" then status.Text = ("%d of %d lines"):format(p and #p.q or 0, total)
		else status.Text = total == 1 and "1 line" or ("%d lines"):format(total) end
		if L.none then L.none.Visible = (p and p.q and #p.q or 0) == 0; L.none.Text = L.filter ~= "" and "No line matches that filter." or "Nothing in " .. L.tab .. " yet. New lines appear here as they happen." end
	end
	function L.select(name)
		if not table.find(TABS, name) then name = "Chat" end
		L.tab = name
		if not frame then return end
		for i, t in ipairs(TABS) do setFill(tb[i], t == name and "ctrlOn" or NEWUI and "tab" or "ctrlOff") end
		local p = panes[name]
		if not p then
			p = newPane(name)
			panes[name] = p
			task.spawn(rebuild, p)
		elseif p.stale or p.filter ~= L.filter then task.spawn(rebuild, p) end
		p.dirty = true
		for t, q in pairs(panes) do q.sc.Visible = t == name end
		entry.PlaceholderText = name == "Chat" and (L.pm and ("whisper to " .. L.pm .. ", Enter sends it") or "type a message, Enter sends it")
			or name == "Scripts" and "type a message to log it, or  exec <lua>  to run code  (Ctrl+F finds)"
			or "rOSAD command, Enter runs it  (Tab fills)"
		if layout and pmb then layout() end -- the To: picker shares the entry row on Chat and leaves it alone elsewhere
		jump.Visible = not p.stick
		L.status()
	end
	local sub = LG.sub(function(kind, a) -- the logger tells the window about every new line (and a Clear)
		if kind == "add" then
			local p = panes[a.tab]
			-- closed window or a tab you are not on: no GuiObjects at all, the pane is just marked stale and rebuild() fills it from the logger on sight
			if p then
				if not (L.visible and a.tab == L.tab) then p.stale = true elseif not p.building and passes(a) then addRow(p, a) end
				p.dirty = true
			end

		elseif kind == "clear" then
			local p = panes[a]
			if p then
				p.token, p.building = p.token + 1, false
				reset(p, {}, {}, 0)
			end
			L.status()
		end
	end)
	local styleV = 0
	function L.restyle() -- font / size / colours / format changed (Preferences, or the theme): rebuild the tab you see once the changes stop
		styleV = styleV + 1
		local v = styleV
		task.delay(0.3, function()
			if v ~= styleV then return end
			for _, p in pairs(panes) do p.stale = true end
			if frame and L.visible and panes[L.tab] then task.spawn(rebuild, panes[L.tab]) end
		end)
	end
	local unLook = ctx.bus.on("look", function() L.restyle() end)
	ctx.bus.on("unload", function() -- the window goes with this run; the logger and its history stay
		LG.unsub(sub)
		if LG.tagger == tagger then LG.tagger = nil end
		if type(unLook) == "function" then pcall(unLook) end
		if env.KLWM and L.wm then L.wm.dead = true end
	end)

	function L.runCode(code)
		if not HAS_LOAD then return LG.add("Scripts", "ERROR", "loadstring is unavailable in this executor") end
		local fn, err = loadstring(code, "=logs")
		if not fn then return LG.add("Scripts", "ERROR", tostring(err)) end
		LG.add("Scripts", "EXEC", (code:gsub("%s+", " ")):sub(1, 200))
		task.spawn(function()
			local ok, e = pcall(fn)
			if not ok then LG.add("Scripts", "ERROR", tostring(e)) end
		end)
	end
	function L.submit(s)
		s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if s == "" then return end
		if L.tab == "Chat" then
			if L.pm then -- the chat's own /whisper command, so Roblox filters it and its privacy settings still apply
				if not game:GetService("Players"):FindFirstChild(L.pm) then return ctx.notify(L.pm .. " is not in this server") end
				local ok = pcall(function() ctx.TextChatService.TextChannels.RBXGeneral:SendAsync("/whisper @" .. L.pm .. " " .. s) end)
				if not ok then ok = pcall(function() game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer("/w " .. L.pm .. " " .. s, "All") end) end
				if not ok then return ctx.notify("Could not send that whisper") end
				L.sent[s] = LG.seq -- shown at once: the echo may not name them
				return LG.add("Chat", "WHISPER", s, { badge = "YOU", who = "to " .. L.pm, pm = L.pm })
			end
			-- your own line is logged like everyone else's, when the chat delivers it
			local ok = pcall(function() ctx.TextChatService.TextChannels.RBXGeneral:SendAsync(s) end)
			if not ok then ok = pcall(function() game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(s, "All") end) end
			if not ok then ctx.notify("Could not send that message") end
		elseif L.tab == "Scripts" then
			remember("Scripts", s)
			local code = s:match("^[Ee][Xx][Ee][Cc]%s+(.+)$") -- only "exec <lua>" runs code here; anything else is a message in the executor log
			if code then L.runCode(code) else LG.add("Scripts", "MSG", s) end
		else
			ctx.Run(s)
		end
	end

	local TEMPL = { { text = "exec ", hint = "run Lua" }, { text = "exec print(game.PlaceId, game.JobId)", hint = "template" }, { text = 'exec loadstring(game:HttpGet("https://', hint = "template" },
		{ text = "exec for _, p in ipairs(game.Players:GetPlayers()) do print(p.Name) end", hint = "template" } }
	local FILT = { "error", "warn", "info", "output", "print", "exec", "console", "friend", "blocked", "alt", "you", "join", "left", "here", "team", "whisper", "system" }
	local function scriptPool() -- script related autofill: what you ran before, the known script links, a few starters
		local out = {}
		for _, s in ipairs(LG.hist.Scripts) do out[#out + 1] = { text = s, hint = "recent" } end
		for _, g in ipairs(GITHUB) do out[#out + 1] = { text = ('exec loadstring(game:HttpGet("%s"))()'):format(g.url), hint = g.name } end
		for _, t in ipairs(TEMPL) do out[#out + 1] = t end
		return out
	end

	-- ===== Ctrl+F: find in the tab you are looking at. Options: match case, whole word, wrap around. Matches are tinted, the current one stronger, and the list scrolls to it =====
	local fbox, fcount, fcur -- fcur = number of the line of the current match
	local fopt = { case = false, word = false, wrap = true }
	local hits, seen, fq, want = {}, 0, nil, nil -- matching line numbers, how many lines of fq (the p.q they belong to) were looked at, the step to take once that is all of them
	local function hit(r)
		local q = fbox.Text
		if q == "" then return false end
		local h = vis(r)
		if not fopt.case then h, q = h:lower(), q:lower() end
		local i = 1
		while true do
			local a, b = h:find(q, i, true)
			if not a then return false end
			if not fopt.word or (not h:sub(a - 1, a - 1):match("[%w_]") and not h:sub(b + 1, b + 1):match("[%w_]")) then return true end
			i = a + 1
		end
	end
	function L.fmark() -- tints the rows on screen: matches, the current one, the lines you marked
		local p = panes[L.tab]
		if not (p and fbox) then return end
		local a, b = selRange()
		local on = fbox.Text ~= ""
		for i, o in pairs(p.rows) do
			o.l.BackgroundColor3 = col("accent")
			o.l.BackgroundTransparency = a and i >= a and i <= b and 0.55 or on and hit(o.r) and (i == fcur and 0.45 or 0.82) or 1
		end
		local ord = on and fcur and table.find(hits, fcur)
		fcount.Text = not on and "" or seen < #p.q and "..." or #hits == 0 and "no results" or ((ord and (ord .. " / ") or "") .. #hits)
	end
	local function fstep(dir) -- dir 1 = down to newer lines, -1 = up to older ones
		local p = panes[L.tab]
		if not (p and fbox) or fbox.Text == "" then return L.fmark() end
		if fq ~= p.q or seen < #p.q then want = dir; return end -- still looking: fwork() takes the step
		local found
		for n = dir > 0 and 1 or #hits, dir > 0 and #hits or 1, dir do
			if not fcur or (hits[n] - fcur) * dir > 0 then found = hits[n]; break end
		end
		if not found and fopt.wrap then found = hits[dir > 0 and 1 or #hits] end
		if found then
			fcur = found
			local sc, k = p.sc, ui.logsScale.Scale
			sc.CanvasPosition = Vector2.new(0, math.max(0, (p.top[found] + PADY) * k - sc.AbsoluteWindowSize.Y / 2))
			p.dirty = true
		end
		L.fmark()
		if not found and fcur and #hits > 0 then fcount.Text = fcount.Text .. "  (end)" end
	end
	local function fnew() -- other words or options: look at every line again
		hits, seen, fcur, want = {}, 0, nil, -1
		L.fmark()
	end
	local function fwork(p) -- every frame the find bar is open: a few ms of looking, so 20,000 lines never stop the game; new lines are looked at as they come
		if fq ~= p.q then fq = p.q; hits, seen, fcur = {}, 0, nil end
		if fbox.Text == "" or seen >= #p.q then return end
		local t0 = os.clock()
		repeat
			seen = seen + 1
			if hit(p.q[seen]) then hits[#hits + 1] = seen end
		until seen >= #p.q or (seen % 64 == 0 and os.clock() - t0 > 0.004)
		if seen < #p.q then return end
		local d = want
		want = nil
		if d then fstep(d) else L.fmark() end
	end
	local function fclose()
		if not fbar then return end
		fbar.Visible = false
		fbox.Text = ""
		fnew()
	end
	local function fopen()
		if not (fbar and L.visible) then return end
		fbar.Visible = true
		task.defer(function() fbox:CaptureFocus(); fbox.CursorPosition = #fbox.Text + 1; fbox.SelectionStart = 1 end)
	end
	conn(S.UserInputService.InputBegan, function(i)
		if i.KeyCode == Enum.KeyCode.C and L.visible then
			local UIS = S.UserInputService
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl) then
				local a, b = selRange()
				if a and b and a ~= b then copySel() elseif not UIS:GetFocusedTextBox() then copySel() end -- a box keeps its own Ctrl+C
			end
		end
	end)
	conn(S.UserInputService.InputBegan, function(i)
		if not (L.visible and fbar) then return end
		local UIS = S.UserInputService
		if i.KeyCode == Enum.KeyCode.F and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then fopen()
		elseif i.KeyCode == Enum.KeyCode.F3 and fbar.Visible then fstep(UIS:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1)
		elseif i.KeyCode == Enum.KeyCode.Escape and fbar.Visible and fbox:IsFocused() then fclose() end
	end)

	function L.open(name)
		if not win then
			local WW, WH, HD = L.w, L.h, 44
			local geo = type(cfg.logsGeo) == "table" and cfg.logsGeo or {}
			win = new("CanvasGroup", { Name = "Logs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 15 }, gui)
			frame = new("Frame", { Name = "LogsWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WW, WH), BorderSizePixel = 0, Active = true }, win)
			S.sink(frame)
			S.chrome(frame, NEWUI and 1 or 1.5, NEWUI and 0.4 or 0.15)
			ui.logsScale = new("UIScale", { Scale = cfg.scale }, frame)
			local clip = S.spot(frame, WW, WH, 12, 1, frame, function() return L.visible and not S.barOpen end) -- cursor light + the input block over this window
			clip.Size = UDim2.fromScale(1, 1)
			ui.dim(frame, function() return L.visible == true end) -- same dark layer as the panel while the command bar is open
			local function clampSize(w, h)
				local vp, k = workspace.CurrentCamera.ViewportSize, ui.logsScale.Scale
				return math.clamp(w, MINW, math.max(MINW, vp.X / k - 8)), math.clamp(h, MINH, math.max(MINH, vp.Y / k - 8))
			end
			L.w, L.h = clampSize(tonumber(geo.w) or WW, tonumber(geo.h) or WH)
			frame.Size = UDim2.fromOffset(L.w, L.h)
			if tonumber(geo.x) and tonumber(geo.y) then frame.Position = UDim2.fromScale(math.clamp(geo.x, 0.03, 0.97), math.clamp(geo.y, 0.03, 0.97)) end

			if not NEWUI then fr(frame, 14, 0, WW - 28, 2, "accent", 0.7).Size = UDim2.new(1, -28, 0, 2) end
			ui.logsTitle = txt(frame, '<font color="' .. hex(S.accent) .. '">&gt;</font>LOGS', 14, "text", 22, 9, 110, 26, { Font = FONT_CODE, RichText = true, TextSize = 21 })
			status = txt(frame, "", 9, "sub", 134, 9, 160, 26, { TextYAlignment = Enum.TextYAlignment.Center, Font = FONT_CODE })

			local bx = btn(frame, "×", 0, 8, 34, 28, "ghost", nil, function() L.close() end, 13)
			local bs = btn(frame, "Save to File", 0, 9, 104, 26, "btnFill", nil, function()
				ui.confirm("Save " .. L.tab .. " logs to file?", DIR .. "/logs/saved/" .. fileName(), saveTab, "Save")
			end, 9)
			local bc = btn(frame, "Clear", 0, 9, 56, 26, "btnFill", nil, function()
				ui.confirm("Clear " .. L.tab .. " logs?", "This empties the " .. L.tab .. " tab for good (the logger keeps collecting).", function() LG.clear(L.tab) end, "Clear")
			end, 9)
			local bp = btn(frame, "Copy", 0, 9, 52, 26, "btnFill", nil, copySel, 9)
			local header = new("Frame", { Size = UDim2.new(1, -300, 0, HD - 6), BackgroundTransparency = 1 }, frame)

			local tabBar = NEWUI and fr(frame, 12, HD, 100, 34, "tabOff", 0.5, ST.rCtrl, "edge", 1, 0.8) or nil -- the same tab strip as Preferences
			tb = {}
			for i, tname in ipairs(TABS) do
				tb[i] = btn(frame, tname, 16 + (i - 1) * 96, HD, 90, 27, "ctrlOff", BTN_OFF, function() L.select(tname) end, 9)
			end
			filt = input(frame, "filter this tab…", 0, HD, 210, 27, 9, "ctrlOff", BTN_OFF, { Font = FONT_CODE })
			filt.Parent.AnchorPoint, filt.Parent.Position, filt.Parent.Size = Vector2.new(1, 0), UDim2.new(1, -12, 0, HD), UDim2.new(0, 210, 0, 27)
			local TOP0 = NEWUI and (HD + 46) or (HD + 34)
			inner = fr(frame, 12, TOP0, WW - 24, WH - TOP0 - 54, "glass", 0.75, NEWUI and ST.rPane or 10, "edge", 1, 0.7)
			inner.Size = UDim2.new(1, -24, 1, -(TOP0 + 54))
			inner.ClipsDescendants = true
			if NEWUI then L.none = txt(inner, "", 10, "sub", 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }) end
			jump = btn(inner, "Latest ↓", 0, 0, 84, 24, "primary", nil, function()
				local p = panes[L.tab]
				if p then p.stick = true; p.sc.CanvasPosition = Vector2.new(0, 1e7) end
				jump.Visible = false
			end, 9)
			jump.AnchorPoint, jump.Position, jump.ZIndex, jump.Visible = Vector2.new(1, 1), UDim2.new(1, -16, 1, -10), 5, false

			-- find bar (Ctrl+F)
			fbar = new("Frame", { Name = "Find", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, HD + 40), Size = UDim2.fromOffset(448, 32), BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 25 }, frame)
			paint(fbar, "BackgroundColor3", "panel")
			new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, fbar)
			paint(new("UIStroke", { Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fbar), "Color", NEWUI and "edge" or "accent")
			fbox = input(fbar, "find in this tab…", 4, 3, 160, 26, 9, "ctrlOff", BTN_OFF, { Font = FONT_CODE })
			fcount = txt(fbar, "", 8, "sub", 170, 3, 74, 26, { TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
			local fparts = {}
			local function toggle(label, x, w, key)
				local b = btn(fbar, label, x, 3, w, 26, fopt[key] and "ctrlOn" or "ctrlOff", BTN_OFF, function(b)
					fopt[key] = not fopt[key]
					setFill(b, fopt[key] and "ctrlOn" or "ctrlOff", BTN_OFF)
					fnew()
				end, 9)
				fparts[#fparts + 1] = b
				return b
			end
			toggle("Aa", 246, 30, "case")
			toggle("W", 280, 28, "word")
			toggle("Wrap", 312, 44, "wrap")
			fparts[4] = btn(fbar, "▲", 360, 3, 26, 26, "btnFill", nil, function() fstep(-1) end, 9)
			fparts[5] = btn(fbar, "▼", 390, 3, 26, 26, "btnFill", nil, function() fstep(1) end, 9)
			fparts[6] = btn(fbar, "×", 420, 3, 24, 26, "ghost", nil, fclose, 13)
			fbox:GetPropertyChangedSignal("Text"):Connect(fnew) -- typing lands on the newest match
			fbox.FocusLost:Connect(function(enter)
				if not enter then return end
				fstep(S.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1)
				task.defer(function() fbox:CaptureFocus(); fbox.CursorPosition = #fbox.Text + 1 end)
			end)
			-- everything that depends on the window width: buttons shrink, tabs shrink, and under 740 wide the filter moves to its own row under the tabs
			function layout()
				local W = L.w
				local narrow = W < 560
				bs.Text = narrow and "Save" or "Save to File"
				local x = 12
				for _, e in ipairs({ { bx, 34 }, { bs, narrow and 46 or 104 }, { bc, narrow and 50 or 56 }, { bp, narrow and 46 or 52 } }) do
					e[1].AnchorPoint = Vector2.new(1, 0)
					e[1].Size = UDim2.fromOffset(e[2], e[1] == bx and 28 or 26)
					e[1].Position = UDim2.new(1, -x, 0, e[1] == bx and 8 or 9)
					x = x + e[2] + 8
				end

				header.Size = UDim2.new(1, -x, 0, HD - 6)
				status.Visible = W >= 600
				local tw = NEWUI and math.min(88, math.floor((W - 44 - 24) / 5)) or math.min(90, math.floor((W - 32 - 24) / 5))
				if tabBar then tabBar.Size = UDim2.fromOffset(tw * 5 + 32, 34) end
				for i, b in ipairs(tb) do
					if NEWUI then
						b.Size, b.Position = UDim2.fromOffset(tw, 26), UDim2.fromOffset(16 + (i - 1) * (tw + 6), HD + 4)
					else
						b.Size, b.Position = UDim2.fromOffset(tw, 27), UDim2.fromOffset(16 + (i - 1) * (tw + 6), HD)
					end
				end
				local top
				if W >= 740 then
					if NEWUI then
						local fx = 12 + tw * 5 + 32 + 8
						filt.Parent.AnchorPoint, filt.Parent.Position, filt.Parent.Size = Vector2.new(0, 0), UDim2.fromOffset(fx, HD + 4), UDim2.fromOffset(math.max(80, W - fx - 12), 26)
						top = HD + 46
					else
						filt.Parent.AnchorPoint, filt.Parent.Position, filt.Parent.Size = Vector2.new(1, 0), UDim2.new(1, -12, 0, HD), UDim2.fromOffset(210, 27)
						top = HD + 34
					end
				else
					if NEWUI then
						filt.Parent.AnchorPoint, filt.Parent.Position, filt.Parent.Size = Vector2.new(0, 0), UDim2.fromOffset(12, HD + 42), UDim2.new(1, -24, 0, 28)
						top = HD + 80
					else
						filt.Parent.AnchorPoint, filt.Parent.Position, filt.Parent.Size = Vector2.new(0, 0), UDim2.fromOffset(12, HD + 32), UDim2.new(1, -24, 0, 27)
						top = HD + 66
					end
				end
				inner.Position, inner.Size = UDim2.fromOffset(12, top), UDim2.new(1, -24, 1, -(top + (NEWUI and 60 or 54)))
				local BW = math.min(448, W - 24)
				local x0 = BW - 200
				fbar.Size, fbar.Position = UDim2.fromOffset(BW, 32), UDim2.new(1, -18, 0, top + 6)
				for i, off in ipairs({ 0, 34, 66, 114, 144, 174 }) do fparts[i].Position = UDim2.fromOffset(x0 + off, 3) end
				fcount.Position, fcount.Size = UDim2.fromOffset(x0 - 62, 3), UDim2.fromOffset(58, 26)
				fbox.Parent.Size = UDim2.fromOffset(math.max(60, x0 - 62 - 8), 26)
				pmb.Text = L.pm and ("To: " .. L.pm) or "To: Everyone"
				local chat, pw = L.tab == "Chat", narrow and 76 or 118
				pmb.Visible = chat
				if NEWUI then
					pmb.AnchorPoint, pmb.Position, pmb.Size = Vector2.new(1, 0), UDim2.new(1, -7, 0, 7), UDim2.fromOffset(pw, 28)
					entry.Parent.Size = UDim2.new(1, chat and -(21 + pw) or -14, 0, 28)
					entry.Parent.Position = UDim2.new(0, 7, 0, 7)
					pmlist.Position = UDim2.new(1, -12, 1, -58)
				else
					pmb.AnchorPoint, pmb.Position, pmb.Size = Vector2.new(1, 1), UDim2.new(1, -12, 1, -12), UDim2.fromOffset(pw, 28)
					entry.Parent.Size = UDim2.new(1, chat and -(32 + pw) or -24, 0, 28)
					pmlist.Position = UDim2.new(1, -12, 1, -46)
				end
			end
			-- whisper: a row per other player. Picking one isolates the Chat tab to that conversation, and the entry then whispers to them
local pmFill, pmRows, pmPeople, psearch, pmDraw, pmFirst = nil, {}, {}, nil, nil, nil
			local comp = NEWUI and new("Frame", { Name = "Composer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(1, -24, 0, 42), BorderSizePixel = 0, ZIndex = 2 }, frame) or nil
			if comp then
				paint(comp, "BackgroundColor3", "ctrlOff"); comp.BackgroundTransparency = 0.55
				new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, comp)
				paint(new("UIStroke", { Thickness = 1, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, comp), "Color", "edge")
			end
			pmb = btn(comp or frame, "To: Everyone", 0, 9, 118, 26, "btnFill", nil, function() if S.popped(pmlist) then S.pop(pmlist, false, 0, 8) else pmFill(); S.pop(pmlist, true, 0, 8); psearch:CaptureFocus() end end, 9)
			pmlist = new("CanvasGroup", { Name = "WhisperList", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -46), Size = UDim2.fromOffset(250, 240), BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 30 }, frame)
			paint(pmlist, "BackgroundColor3", "panel")
			new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, pmlist)
			paint(new("UIStroke", { Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pmlist), "Color", NEWUI and "edge" or "accent")
			pmsc = new("ScrollingFrame", { Position = UDim2.fromOffset(4, 38), Size = UDim2.new(1, -8, 1, -42), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
				AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never, ZIndex = 31 }, pmlist)
			paint(pmsc, "ScrollBarImageColor3", NEWUI and "dim" or "accent")
			new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, pmsc)
			-- search: type a username or a display name, the list narrows as you type, Enter takes the first match, Esc closes
			psearch = input(pmlist, "search players…", 6, 6, 258, 26, 9)
			psearch:GetPropertyChangedSignal("Text"):Connect(function() if pmDraw then pmDraw() end end)
			psearch.FocusLost:Connect(function(enter, i)
				if enter and pmFirst and psearch.Text ~= "" then L.setPm(pmFirst)
				elseif i and i.KeyCode == Enum.KeyCode.Escape then S.pop(pmlist, false, 0, 8) end
			end)
			inner.InputBegan:Connect(function(i) -- a click on a log line closes the list (hover must not: the list sits over this area)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then S.pop(pmlist, false, 0, 8) end
			end)
			-- (pmRows, pmPeople, psearch, pmDraw and pmFirst are declared with pmFill above)
			-- nil = this client may not ask (a server-only call in some places), so the row is left enabled
			local function canWhisper(p)
				local ok, r = pcall(function() return ctx.TextChatService:CanUsersDirectChatAsync(ctx.lp.UserId, { p.UserId }) end)
				if ok and type(r) == "table" then return #r > 0 end
				local ok2, v = pcall(function() return ctx.TextChatService:CanUsersChatAsync(ctx.lp.UserId, p.UserId) end)
				if ok2 and type(v) == "boolean" then return v end
			end
			local function pmDim(e) e.b.Active, e.b.Text = false, "   " .. e.p.Name .. "   no whisper" end -- greyed: their privacy settings refuse a whisper
			function pmDraw() -- Everyone first, then who matches the search (by username or display name); with nothing typed, the people you whispered lead
				clear(pmsc)
				pmRows, pmFirst = {}, nil
				local q = (psearch.Text or ""):lower():match("^%s*@?(.-)%s*$")
				local own = btn(pmsc, "   Everyone (all chat)", 0, 0, 1, 24, (L.pm == nil) and "ctrlOn" or "ctrlOff", BTN_OFF, function() L.setPm(nil) end, 9)
				own.Size, own.TextXAlignment, own.LayoutOrder = UDim2.new(1, -8, 0, 24), Enum.TextXAlignment.Left, 0
				local recent = {}
				for i, n in ipairs(LG.hist.Whisper) do recent[n] = i end
				local rows = {}
				for _, p in ipairs(pmPeople) do
					local nm, dn, rank = p.Name:lower(), p.DisplayName:lower(), nil
					if q == "" then rank = recent[p.Name] or 100
					elseif nm == q or dn == q then rank = 0
					elseif nm:sub(1, #q) == q or dn:sub(1, #q) == q then rank = 1
					elseif nm:find(q, 1, true) or dn:find(q, 1, true) then rank = 2 end
					if rank then rows[#rows + 1] = { p = p, rank = rank, k = nm } end
				end
				table.sort(rows, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.k < b.k end)
				local shown = math.min(#rows, 60)
				for i = 1, shown do
					local p = rows[i].p
					local label = p.DisplayName ~= p.Name and (p.DisplayName .. "  @" .. p.Name) or p.Name
					local b = btn(pmsc, "   " .. label, 0, 0, 1, 24, (L.pm == p.Name) and "ctrlOn" or "ctrlOff", BTN_OFF, function() L.setPm(p.Name) end, 9)
					b.Size, b.LayoutOrder, b.TextXAlignment, b.TextTruncate = UDim2.new(1, -8, 0, 24), i, Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
					local e = { b = b, p = p }
					pmRows[p.UserId] = e
					if L.ok[p.UserId] == false then pmDim(e) else pmFirst = pmFirst or p.Name end
				end
				if shown == 0 then
					local none = txt(pmsc, q == "" and "no one else is here" or "no one matches", 9, "dim", 10, 0, 200, 20)
					none.LayoutOrder = 1
				end
				pmlist.Size = UDim2.fromOffset(270, math.clamp(52 + (1 + math.max(shown, 1)) * 28, 120, math.min(300, L.h - 90)))
			end
			function pmFill()
				pmPeople = ctx.findPlayers("others")
				psearch.Text = ""
				pmDraw()
				-- one question for everyone not asked yet; the rows that cannot be whispered grey when the answer comes
				local ask, ids = {}, {}
				for _, p in ipairs(pmPeople) do
					if L.ok[p.UserId] == nil then ask[#ask + 1] = p; ids[#ids + 1] = p.UserId end
				end
				if #ids == 0 then return end
				task.spawn(function()
					local ok, r = pcall(function() return ctx.TextChatService:CanUsersDirectChatAsync(ctx.lp.UserId, ids) end)
					if ok and type(r) == "table" then
						local allowed = {}
						for _, id in ipairs(r) do allowed[id] = true end
						for _, p in ipairs(ask) do L.ok[p.UserId] = allowed[p.UserId] == true end
					else
						for _, p in ipairs(ask) do local v = canWhisper(p); if v ~= nil then L.ok[p.UserId] = v end end
					end
					if pmlist.Visible then pmDraw() end
				end)
			end
			function L.setPm(name) -- nil = back to the normal chat
L.pm = name
				if name then remember("Whisper", name) end
				S.pop(pmlist, false, 0, 8)
				for _, p in pairs(panes) do p.stale = true end
				layout()
				L.select("Chat")
			end
			entry = input(comp or frame, "", 12, 0, WW - 24, 28, 10, "ctrlOff", BTN_OFF, { Font = FONT_CODE })
			if NEWUI then
				entry.Parent.AnchorPoint, entry.Parent.Position, entry.Parent.Size = Vector2.new(0, 0), UDim2.fromOffset(12, 7), UDim2.new(1, -24, 0, 28)
			else
				entry.Parent.AnchorPoint, entry.Parent.Position, entry.Parent.Size = Vector2.new(0, 1), UDim2.new(0, 12, 1, -12), UDim2.new(1, -24, 0, 28)
			end
			entry.FocusLost:Connect(function(enter)
				if not enter then return end
				local s = entry.Text
				entry.Text = ""
				L.submit(s)
			end)
			filt:GetPropertyChangedSignal("Text"):Connect(function()
				L.filter = filt.Text:match("^%s*(.-)%s*$")
				L.fv = (L.fv or 0) + 1
				local v = L.fv
				task.delay(0.25, function() if v == L.fv and panes[L.tab] then task.spawn(rebuild, panes[L.tab]) end end)
			end)
			filt.FocusLost:Connect(function(enter) if enter and L.filter ~= "" then remember("Filter", L.filter) end end)
			-- autofill: commands on most tabs, your own scripts on Scripts, tags and past filters in the filter box
			ui.autofill(entry, function(t)
				if L.tab == "Scripts" then return ui.rank(t, scriptPool()) end
				if L.tab == "Chat" then return {} end
				return ui.cmdList(t)
			end, { font = FONT_CODE, up = true, apply = function(t, pick) if L.tab == "Scripts" then return pick end return ui.cmdApply(t, pick) end })
			ui.autofill(filt, function(t)
				local pool = {}
				for _, f in ipairs(LG.hist.Filter) do pool[#pool + 1] = { text = f, hint = "recent" } end
				for _, f in ipairs(FILT) do pool[#pool + 1] = f end
				return ui.rank(t:match("(%S*)$") or t, pool)
			end, { font = FONT_CODE, apply = function(t, pick) return (t:gsub("%S*$", pick)) end })

			-- resize: right edge, bottom edge and the corner. The window is centred, so the centre moves half of what the size changes: the top left stays put
			local function handle(x, y, size, ox, oy)
				return new("Frame", { AnchorPoint = Vector2.new(x, y), Position = UDim2.new(x, ox, y, oy), Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 20 }, frame)
			end
			local hE = handle(1, 0, UDim2.new(0, 8, 1, -34), 0, 22)
			local hS = handle(0, 1, UDim2.new(1, -34, 0, 8), 12, 0)
			local hC = handle(1, 1, UDim2.fromOffset(22, 22), 0, 0)
			txt(hC, "◢", 11, "dim", 0, 0, 22, 22, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 21 })
			local drag
			local function begin(kind)
				return function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
						drag = { kind = kind, d0 = i.Position, p0 = Vector2.new(frame.Position.X.Scale, frame.Position.Y.Scale), w0 = L.w, h0 = L.h }
					end
				end
			end
			header.InputBegan:Connect(begin("move"))
			hE.InputBegan:Connect(begin("e"))
			hS.InputBegan:Connect(begin("s"))
			hC.InputBegan:Connect(begin("c"))
			conn(S.UserInputService.InputChanged, function(i)
				if not drag then return end
				if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
				local vp, k = workspace.CurrentCamera.ViewportSize, ui.logsScale.Scale
				local d = i.Position - drag.d0
				if drag.kind == "move" then
					frame.Position = UDim2.fromScale(math.clamp(drag.p0.X + d.X / vp.X, 0.03, 0.97), math.clamp(drag.p0.Y + d.Y / vp.Y, 0.03, 0.97))
				else
					local w, h = clampSize(drag.kind ~= "s" and drag.w0 + d.X / k or drag.w0, drag.kind ~= "e" and drag.h0 + d.Y / k or drag.h0)
					L.w, L.h = w, h
					frame.Size = UDim2.fromOffset(w, h)
					layout()
					frame.Position = UDim2.fromScale(drag.p0.X + (w - drag.w0) * k / 2 / vp.X, drag.p0.Y + (h - drag.h0) * k / 2 / vp.Y)
				end
			end)
			conn(S.UserInputService.InputEnded, function(i)
				if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
					drag = nil
					cfg.logsGeo = { w = L.w, h = L.h, x = frame.Position.X.Scale, y = frame.Position.Y.Scale }
					save()
				end
			end)
			layout()
			if LO.tab ~= "Last" and table.find(TABS, LO.tab) then L.tab = LO.tab end
			L.wm = env.KLWM.reg(gui, win, frame) -- clicking the window raises it above the panel / profile (and other scripts' windows)
			L.win = win
		end
		S.pop(win, true, 0, 18)
		L.visible, S.logsOpen = true, true
		ui.logsScale.Scale = ui.curScale(ui.logsScale.Parent)
		L.select(name or L.tab)
		env.KLWM.raise(L.wm)
		ui.syncMouse()
	end
	function L.close()
		L.visible, S.logsOpen = false, false
		if pmlist then pmlist.Visible = false end
		if ui.afHide then ui.afHide() end
		if not win then return end
		S.pop(win, false, 0, 18)
		ui.syncMouse()
	end
	L.textOf, L.saveTab = plainText, saveTab
	local lastFx = 0
	conn(S.RunService.Heartbeat, function()
		if os.clock() - lastFx < 0.25 then return end
		lastFx = os.clock()
		pcall(fxPoll)
	end)
	conn(S.RunService.RenderStepped, function()
		local p = L.visible and panes[L.tab]
		if not p then return end
		if fbar.Visible then fwork(p) end
		if p.dirty then p.dirty = false; draw(p); L.status() end
	end)
	do -- ;selftest also checks the whisper view of the Chat tab
		local st0 = ctx.selftest
		function ctx.selftest()
			assert(pmHit({ tag = "WHISPER", text = "hey", who = "[From Bob]" }, "Bob"), "whisper view: a whisper naming them")
			assert(pmHit({ tag = "WHISPER", text = "yo", who = "to Bob", pm = "Bob" }, "Bob"), "whisper view: your own line")
			assert(not pmHit({ tag = "CHAT", text = "hello all", who = "Jim" }, "Bob"), "whisper view: someone else's chat")
			assert(pmHit({ tag = "CHAT", text = "join us", who = "Bob" }, "Bob"), "whisper view: their own chat")
			assert(not pmHit({ tag = "CHAT", text = "hi", who = "Bobby" }, "Bob"), "whisper view: a longer name that contains theirs")
			assert(pmHit({ tag = "WHISPER", text = "yo", who = "[To Bob]" }, "Bob"), "whisper view: a whisper you sent them")
			for _, rec in ipairs({ { ts = "12:00:00.123", tag = "CHAT", text = "hi", who = "Bob", badge = "ALT" }, { ts = "12:00:00.123", tag = "INFO", text = "a <b>" } }) do
				local t = {}
				for i, q in ipairs(segs(rec)) do t[i] = q[1] end
				assert(table.concat(t) == vis(rec), "logs: the selectable text is the drawn text")
			end
			st0()
		end
	end
	ctx.register(function()
		return {
			names = { "logs", "log", "clog" },
			desc = "Open the logs window: chat, players, scripts, active effects, console (resizable, Save to File)",
			args = "[chat/players/scripts/effects/console]",
			tags = "log console output chat history save",
			run = function(which)
				local want, w = nil, tostring(which or ""):lower()
				for _, n in ipairs(TABS) do if n:lower() == w then want = n end end
				if L.visible and not want then return L.close() end
				L.open(want)
			end,
		}
	end)
	ctx.register(function()
		return {
			names = { "exec" },
			desc = "Run Lua from the command bar (no arguments opens Kelsec)",
			args = "<lua>",
			tags = "execute script loadstring run lua",
			run = function(...)
				local code = table.concat({ ... }, " ")
				if code == "" then return ctx.Run("kelsec") end
				L.runCode(code)
			end,
		}
	end)
	ctx.catOf.logs, ctx.catOf.exec = "rOSAD"
end
-- [/LOGS]


-- [PG_SCRIPTS]
-- ===== page: Load scripts (slide 8: rows 76px flush, 11pt title, 8pt description, 94x23 button) ===========
ui.lazy("Load scripts", function() -- built on first open, not at execute
	local pg = pages["Load scripts"]
	S.page(pg, "Load scripts", "Built in, from GitHub, and your own files", 250)
	local sbox = input(pg, "Search scripts…", NEWUI and (L.IW - L.PAD - 240) or 9, NEWUI and 12 or 10, NEWUI and 240 or L.LW, 32, NEWUI and 10 or 11)
	ui.listFill(sbox, function()
		local out = {}
		for _, g in ipairs(GITHUB) do out[#out + 1] = { text = g.name, hint = g.desc } end
		for _, b in ipairs(BUILTIN) do out[#out + 1] = { text = b.name, hint = b.desc } end
		return out
	end)
	local LY = NEWUI and L.HY or 56
	local list = scroller(pg, 0, LY, L.IW, L.IH - LY)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and L.PAD or 9), PaddingRight = UDim.new(0, NEWUI and L.PAD or 12), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)

	local function ghInfo(url)
		local ru, rr = url:match("github%.com/([^/]+)/([^/]+)/releases/latest/")
		if ru then return ru .. "/" .. rr .. " @ latest release (unpinned)" end
		local tu, tr, tag = url:match("github%.com/([^/]+)/([^/]+)/releases/download/([^/]+)/")
		if tu then return tu .. "/" .. tr .. " @ " .. tag .. " (release)" end
		local user, repo, ref = url:match("raw%.githubusercontent%.com/([^/]+)/([^/]+)/([^/]+)/")
		if not user then return url end
		local pinned = #ref >= 40 and ref:match("^%x+$") ~= nil
		return user .. "/" .. repo .. " @ " .. (pinned and ref:sub(1, 7) or (ref .. " (unpinned)"))
	end
	-- first click launches, afterwards the button says Relaunch so a double click can't open two copies by accident
	local CW = L.LW
	local function item(name, desc, locked, label, key, action, src) -- src = where it comes from; New UI gives it a line of its own
		local two = NEWUI and src and desc ~= "" -- a description and a source line
		if src and not two then desc = desc ~= "" and (desc .. "  |  " .. src) or src end
		local H = NEWUI and (two and 68 or 54) or 72
		local r = fr(list, 0, 0, CW, H, "row", NEWUI and 0.82 or 0.9, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.72 or 0.55) -- one card per script
		r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, H), nx()
		S.lit(r)
		txt(r, (locked and "🔒 " or "") .. name, NEWUI and 11 or 12, "text2", 16, NEWUI and 9 or 12, CW - 136, 18, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
		if NEWUI then
			txt(r, desc, 9, "sub", 16, 29, CW - 144, 15, { TextTruncate = Enum.TextTruncate.AtEnd })
			if two then txt(r, src, 8, "dim", 16, 46, CW - 144, 14, { TextTruncate = Enum.TextTruncate.AtEnd }) end
		else
			txt(r, desc, 9, "sub", 16, 33, CW - 136, 26, { TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		return btn(r, S.launched[key] and "Relaunch" or label, CW - 112, NEWUI and (H - 28) / 2 or 23, NEWUI and 98 or 96, NEWUI and 28 or 25, "btnFill", BTN_OFF, function(b)
			if b.Text == "Loading..." then return end -- a double click used to fetch and run it twice
			b.Text = "Loading..."
			task.spawn(function()
				local ok, e = pcall(action)
				if not ok then ctx.notify(name .. ": " .. tostring(e), 6) end -- it used to stay on "Loading..." for good
				S.launched[key] = ok or S.launched[key]
				b.Text = S.launched[key] and "Relaunch" or label
			end)
		end)
	end

	local function render()
		clear(list)
		local q = sbox.Text:lower()
		local function show(name) return q == "" or name:lower():find(q, 1, true) end
		-- only slots that actually hold a script are listed
		for _, s in ipairs(BUILTIN) do
			local filled = (s.src:gsub("%-%-[^\n]*", "")):match("%S")
			if filled and show(s.name) then
				item(s.name, s.desc, true, "Execute", "b:" .. s.name, function()
					local k = ctx.toolKey[s.name]
					if k then ctx.openTool(k) else ctx.runSource(s.src, s.name) end
				end)
			end
		end
		if HAS_FS and HAS_LOAD then
			pcall(makefolder, DIR); pcall(makefolder, DIR .. "/scripts")
			local ok, files = pcall(listfiles, DIR .. "/scripts")
			local found = {}
			for _, f in ipairs(ok and files or {}) do
				local n = f:match("([^/\\]+)$")
				if n and (n:sub(-4) == ".lua" or n:sub(-4) == ".txt") then found[#found + 1] = { name = n, path = f } end
			end
			table.sort(found, function(a, b) return a.name:lower() < b.name:lower() end)
			for _, f in ipairs(found) do
				if show(f.name) then item(f.name, "Local file: " .. DIR .. "/scripts", false, "Execute", "l:" .. f.path, function() ctx.runSource(readfile(f.path), f.name) end) end
			end
		else
			empty(list, "File access isn't available in this executor.")
		end
		for _, g in ipairs(GITHUB) do
			if show(g.name) then
				item(g.name, g.desc or "", false, "Execute", "g:" .. g.url, function()
					local k = ctx.toolKey[g.name]
					if k then return ctx.openTool(k) end
					local body, err = ctx.fetch(g.url)
					if body then ctx.runSource(body, g.name) else ctx.notify(g.name .. ": download failed (" .. tostring(err) .. ")") end
				end, ghInfo(g.url))
			end
		end
	end
	sbox:GetPropertyChangedSignal("Text"):Connect(render)
	onShow["Load scripts"] = render
	onHide["Load scripts"] = function() clear(list) end
end)
-- [/PG_SCRIPTS]

-- [PG_CMDS]
-- ===== page: Commands (every command with its function, arguments and modifier) ======================
ui.lazy("Commands", function() -- built on first open, not at execute
	local pg = pages["Commands"]
	local stat = S.page(pg, "Commands", "", 290)
	local sbox = input(pg, "Search commands, or what they do…", NEWUI and (L.IW - L.PAD - 280) or 9, NEWUI and 12 or 10, NEWUI and 280 or L.LW, 32, NEWUI and 10 or 11)
	ui.autofill(sbox, function(t)
		local out = {}
		if t == "" then return out end
		for _, e in ipairs(ui.matches(t)) do
			out[#out + 1] = { text = e.canon, hint = e.desc }
			if #out >= 6 then break end
		end
		return out
	end)
	local CLY = NEWUI and L.HY or 56
	local list = scroller(pg, 0, CLY, L.IW, L.IH - CLY)
	local CW = L.LW
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and L.PAD or 9), PaddingRight = UDim.new(0, NEWUI and L.PAD or 12), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)
	local NOLOOP = { panel = 1, cmds = 1, ui = 1, exit = 1, reload = 1, bind = 1, unbind = 1, alias = 1, prefix = 1, selftest = 1, kill = 1, ["break"] = 1, loop = 1, unloop = 1 }
	local function render()
		clear(list)
		local hits = ui.matches(sbox.Text)
		local n = 0
		for _, e in ipairs(hits) do
			n = n + 1
			-- one card per command. New UI: name and arguments on one line, what it does and its loop modifier under it; a long description gets a second line
			local desc, long = e.desc ~= "" and e.desc or "-", false
			if NEWUI then
				local ok, sz = pcall(function() return S.TextService:GetTextSize(desc, fs(9), FONT, Vector2.new(10000, 100)) end)
				long = ok and sz.X > CW - 180
			end
			local H = NEWUI and (long and 68 or 54) or 72
			local r = fr(list, 0, 0, CW, H, "row", NEWUI and 0.82 or 0.9, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.72 or 0.55)
			r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, H), n
			S.lit(r)
			local names = {}
			for _, nm in ipairs(e.names) do names[#names + 1] = nm end
			local head = table.concat(names, " / ")
			local chipW = e.args == "" and 0 or math.min(CW - 230, #e.args * 6.4 + 18)
			if NEWUI then
				txt(r, head, 11, "text2", 16, 9, CW - 46 - chipW, 20, { Font = FONT_CODE, TextTruncate = Enum.TextTruncate.AtEnd })
				if e.args ~= "" then
					local chip = fr(r, CW - 14 - chipW, 9, chipW, 20, "tabOff", 0.4, 8, "edge", 1, 0.8)
					txt(chip, e.args, 8, "accentText", 0, 3, chipW, 14, { TextXAlignment = Enum.TextXAlignment.Center, Font = FONT_CODE, TextTruncate = Enum.TextTruncate.AtEnd })
				end
			else
				txt(r, head, 12, "text2", 16, 9, CW - 130, 18, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
				if e.args ~= "" then txt(r, e.args, 9, "dim", 16, 9, CW - 32, 18, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center }) end
			end
			txt(r, desc, 9, "sub", 16, 31, CW - (NEWUI and 180 or 32), NEWUI and H - 36 or 22, { TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
			txt(r, NOLOOP[e.canon] and "modifier: none" or ("modifier: loop^" .. e.canon), 8, "dim", 16, NEWUI and 33 or 56, CW - (NEWUI and 30 or 32), 12, { TextXAlignment = NEWUI and Enum.TextXAlignment.Right or nil })
		end
		if stat then stat.Text = n .. (sbox.Text == "" and " commands. Type ; in game to open the command bar" or " found") end
		if n == 0 then empty(list, "No command matches that.") end
	end
	sbox:GetPropertyChangedSignal("Text"):Connect(render)
	onShow["Commands"] = render
	onHide["Commands"] = function() clear(list) end -- gen was an undefined global: the error stopped clear(list) from ever running
end)
-- [/PG_CMDS]

-- [PG_FLOW]
-- ===== pages without a slide (Keybinds, Module Cfg, Preferences): same tokens and sizes, flow layout ======
-- sub = the line under the page name, w = room the page's own header controls need, top = height of a fixed strip under the header
local function flow(name, sub, w, top)
	local y = L.HY + (top or 0)
	S.page(pages[name], name, sub, w)
	local sc = scroller(pages[name], 0, y, L.IW, L.IH - y)
	local px = NEWUI and L.PAD or 24
	new("UIListLayout", { Padding = UDim.new(0, NEWUI and 8 or 10), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	new("UIPadding", { PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px), PaddingTop = UDim.new(0, NEWUI and 2 or 16), PaddingBottom = UDim.new(0, 16) }, sc)
	return sc
end
local function fhdr(sc, str)
	ui.tick()
	if NEWUI then -- section heading: a title over the card that holds its rows
		local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = nx() }, sc)
		txt(wrap, str, 11, "text", 2, 6, L.FW - 4, 20, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
		return wrap
	end
	local h = txt(sc, str, 14, "text", 0, 0, 400, 23, { LayoutOrder = nx(), Font = FONT_B })
	fr(h, -10, 4, 3, 15, "accent", 0, 2) -- accent mark in the left margin
	return h
end
-- GROUP CARD (New UI): the settings of one section share one card, a hairline between them. Anything else added to the page ends the group
local function fgroup(sc)
	local k = sc:GetChildren()
	local g = k[#k]
	if g and g.Name == "Group" then return g end
	g = fr(sc, 0, 0, L.FW, 14, "row", 0.6, ST.rPane, "edge", 1, 0.8)
	g.Name, g.Size, g.AutomaticSize, g.LayoutOrder = "Group", UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y, nx()
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, g)
	return g
end
-- label on the left, a right-anchored group (width w) on the right
local function frow(sc, str, w)
	ui.tick()
	if NEWUI then
		local g = fgroup(sc)
		local first = not g:FindFirstChild("Row")
		local r = new("Frame", { Name = "Row", Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = nx() }, g)
		if not first then fr(r, 14, 0, 0, 1, "edge", 0.8).Size = UDim2.new(1, -28, 0, 1) end
		paint(r, "BackgroundColor3", "text")
		new("UICorner", { CornerRadius = UDim.new(0, ST.rPane) }, r)
		S.hover(r, function(v) tw(r, { BackgroundTransparency = v and 0.955 or 1 }, 0.1) end) -- a whisper of a wash: shows which label the control on the right belongs to
		local t = txt(r, str, 10.5, "text2", 14, 0, 0, 38, { TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Center })
		t.Size = UDim2.new(1, -(36 + w), 1, 0)
		return new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(w, 23), BackgroundTransparency = 1 }, r)
	end
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 23), BackgroundTransparency = 1, LayoutOrder = nx() }, sc)
	local t = txt(r, str, 12, "text", 12, 2, math.max(60, L.IW - 72 - w), 19, { TextTruncate = Enum.TextTruncate.AtEnd }) -- never runs under the control
	t.Size = UDim2.new(1, -(72 + w), 0, 19) -- the row is 48 px narrower than the page inside a flow scroller, so the label is measured on the row, not on L.IW
	return new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(w, 23), BackgroundTransparency = 1 }, r)
end
S.fhdr, S.frow = fhdr, frow -- for the floating windows: buildTime is close to the 60 upvalue limit
-- [/PG_FLOW]

-- [PG_LOOK]
-- ===== Preferences tab: Look and feel =====
-- ui.prefTab: PG_PREFS builds this tab. c = the tab container
ui.prefTab, ui.prefHide = ui.prefTab or {}, ui.prefHide or {}
ui.prefTab["Look and feel"] = function(c)
	local function cols(n, step) local t = {} for i = 1, n do t[i] = (i - 1) * step end return t end
	fhdr(c, "Theme")
	seg(frow(c, "Default theme", 224), 0, { 0, 116 }, 108, { { "Dark Mode", "Dark" }, { "Light Mode", "Light" } }, "theme")
	seg(frow(c, "UI Opacity", 232), 0, cols(4, 60), 52, { { "20%", 0.2 }, { "50%", 0.5 }, { "80%", 0.8 }, { "100%", 1 } }, "opacity")
	seg(frow(c, "Glow Opacity", 232), 0, cols(4, 60), 52, { { "0%", 0 }, { "25%", 25 }, { "50%", 50 }, { "75%", 75 }, { "100%", 100 } }, "glow")
	seg(frow(c, "Shadow Opacity", 232), 0, cols(4, 60), 52, { { "0%", 0 }, { "25%", 25 }, { "50%", 50 }, { "75%", 75 }, { "100%", 100 } }, "shadow")
	local pg = frow(c, "Accent Color", 146)
	local o = pg -- the picker hangs out of this row: the row and everything around it draws above the rows that follow
	while o ~= c do o.ZIndex = 10; o = o.Parent end
	local swatch = fr(pg, 0, 0, 34, 23, "accent", 0, 3, "edge", 1)
	local hexBox = input(pg, "#FF2356", 42, 0, 104, 23, 9, "ctrlOff", BTN_OFF, { Text = cfg.accent, TextXAlignment = Enum.TextXAlignment.Center })
	ui.listFill(hexBox, { { text = "#FF2356", hint = "rOSAD red" }, { text = "#FFFF00", hint = "yellow" }, { text = "#FF8A00", hint = "orange" }, { text = "#3DDC84", hint = "green" }, { text = "#00B7FF", hint = "sky" }, { text = "#7C5CFF", hint = "violet" }, { text = "#FF4DCC", hint = "pink" }, { text = "#FFFFFF", hint = "white" } }, true)
	local picker -- HSL picker, built on first click (see below)
	hexBox.FocusLost:Connect(function()
		local t = hexBox.Text:upper()
		if parseHex(t) then cfg.accent = t; save(); ui.apply() end
		hexBox.Text = cfg.accent
		if picker then picker.load() end
	end)
	-- HSL picker: click the swatch. Three sliders (hue 0-360, saturation, lightness 0-100) with live gradients; applies while you drag, saves on release
	local function toColor(h, sat, lig)
		local c = (1 - math.abs(2 * lig - 1)) * sat
		local x = c * (1 - math.abs((h / 60) % 2 - 1))
		local m, i = lig - c / 2, math.floor(h / 60) % 6
		local r, g, b = c, 0, x
		if i == 0 then r, g, b = c, x, 0 elseif i == 1 then r, g, b = x, c, 0 elseif i == 2 then r, g, b = 0, c, x elseif i == 3 then r, g, b = 0, x, c elseif i == 4 then r, g, b = x, 0, c end
		return Color3.new(r + m, g + m, b + m)
	end
	local function toHsl(c)
		local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		local l, d = (mx + mn) / 2, mx - mn
		if d < 1e-6 then return 0, 0, l end
		local sat = d / (1 - math.abs(2 * l - 1))
		local h = mx == c.R and ((c.G - c.B) / d) % 6 or mx == c.G and (c.B - c.R) / d + 2 or (c.R - c.G) / d + 4
		return h * 60, sat, l
	end
	swatch.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if picker then local v = not S.popped(picker.frame); if v then picker.load() end; S.pop(picker.frame, v, 0, -8) return end
		local H, Sa, Li = 0, 1, 0.5
		local f = fr(pg, -96, 30, 242, 124, "panel", 0, 10, "edge", 1, 0.3, "CanvasGroup") -- right edges line up
		f.ZIndex, f.Visible = 50, false
		S.sink(f) -- clicks inside the picker never reach the controls under it (Active alone let them through)
		picker = { frame = f }
		local tracks, last = {}, 0
		local function push(final)
			cfg.accent = hex(toColor(H, Sa, Li))
			hexBox.Text = cfg.accent
			if final then save(); ui.apply() elseif os.clock() - last > 0.06 then last = os.clock(); ui.apply() end
		end
		local function paintTracks()
			local hs = {}
			for k = 0, 6 do hs[#hs + 1] = ColorSequenceKeypoint.new(k / 6, toColor(k * 60, 1, 0.5)) end
			tracks[1].grad.Color = ColorSequence.new(hs)
			tracks[2].grad.Color = ColorSequence.new(toColor(H, 0, Li), toColor(H, 1, Li))
			tracks[3].grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, toColor(H, Sa, 0)), ColorSequenceKeypoint.new(0.5, toColor(H, Sa, 0.5)), ColorSequenceKeypoint.new(1, toColor(H, Sa, 1)) })
			tracks[1].set(H / 360); tracks[2].set(Sa); tracks[3].set(Li)
		end
		for k, def in ipairs({ { "H", 360 }, { "S", 100 }, { "L", 100 } }) do
			local y = 14 + (k - 1) * 36
			txt(f, def[1], 10, "sub", 14, y - 1, 14, 18, { Font = FONT_B })
			local val = txt(f, "", 9, "dim", 190, y - 1, 40, 18, { TextXAlignment = Enum.TextXAlignment.Right })
			local track = new("Frame", { Position = UDim2.fromOffset(34, y + 2), Size = UDim2.fromOffset(150, 12), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, f)
			new("UICorner", { CornerRadius = UDim.new(0, 6) }, track)
			local grad = new("UIGradient", {}, track)
			local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(6, 18), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, track)
			new("UICorner", { CornerRadius = UDim.new(0, 3) }, knob)
			new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.4 }, knob)
			local T = { grad = grad }
			function T.set(v) knob.Position = UDim2.new(v, 0, 0.5, 0); val.Text = k == 1 and (math.floor(v * 360 + 0.5) .. "°") or (math.floor(v * 100 + 0.5) .. "%") end
			local drag = false
			local function move(x)
				local v = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
				if k == 1 then H = v * 360 elseif k == 2 then Sa = v else Li = v end
				paintTracks(); push(false)
			end
			track.InputBegan:Connect(function(i2)
				if i2.UserInputType == Enum.UserInputType.MouseButton1 or i2.UserInputType == Enum.UserInputType.Touch then drag = true; move(i2.Position.X) end
			end)
			conn(S.UserInputService.InputChanged, function(i2)
				if drag and (i2.UserInputType == Enum.UserInputType.MouseMovement or i2.UserInputType == Enum.UserInputType.Touch) then move(i2.Position.X) end
			end)
			conn(S.UserInputService.InputEnded, function(i2)
				if drag and (i2.UserInputType == Enum.UserInputType.MouseButton1 or i2.UserInputType == Enum.UserInputType.Touch) then drag = false; push(true) end
			end)
			tracks[k] = T
		end
		function picker.load() H, Sa, Li = toHsl(parseHex(cfg.accent) or S.accent); paintTracks() end
		picker.load()
		S.pop(f, true, 0, -8)
		-- a click outside the picker (and not on the swatch) closes it
		conn(S.UserInputService.InputBegan, function(i2)
			if i2.UserInputType ~= Enum.UserInputType.MouseButton1 or not f.Visible then return end
			-- the shared hit test: GetMouseLocation counts the topbar inset, AbsolutePosition does not
			if not S.mouseIn(f) and not S.mouseIn(swatch) then S.pop(f, false, 0, -8) end
		end)
	end)
	ui.prefHide["Look and feel"] = function() if picker then picker.frame.Visible = false end end
	seg(frow(c, "Animation Speed", 232), 0, cols(4, 60), 52, { { "0.5x", 0.5 }, { "1.0x", 1 }, { "2.0x", 2 }, { "none", 0 } }, "anim")
	seg(frow(c, "UI Scaling", 232), 0, cols(4, 60), 52, { { "70%", 0.7 }, { "80%", 0.8 }, { "90%", 0.9 }, { "100%", 1 }, { "110%", 1.1 }, { "120%", 1.2 }, { "130%", 1.3 }, { "140%", 1.4 } }, "scale")
	fhdr(c, "Command Bar")
	seg(frow(c, "Max suggestion lines", 232), 0, cols(3, 80), 72, { { "6", 6 }, { "12", 12 }, { "20", 20 } }, "lines")
	seg(frow(c, "Blur Size", 232), 0, cols(4, 60), 52, { { "0x", 0 }, { "0.5x", 0.5 }, { "1.0x", 1 }, { "1.5x", 1.5 } }, "blur")
	seg(frow(c, "Position", 232), 0, cols(3, 80), 72, { { "Bottom", "Bottom" }, { "Center", "Center" }, { "Top", "Top" } }, "pos")
	fhdr(c, "Interface")
	seg(frow(c, "Interface style", 224), 0, { 0, 116 }, 108, { { "New UI", "new" }, { "Legacy UI", "legacy" } }, "uiMode", function(v)
		ctx.notify((v == "legacy" and "Legacy UI" or "New UI") .. " selected. Restart rOSAD (run the script again) to apply it.", 7)
	end)
	txt(c, "New UI is the dark glass redesign. Legacy UI is the original look. A change applies after rOSAD is run again.", 8, "sub", 0, 0, L.FW, 16, { LayoutOrder = nx(), TextTruncate = Enum.TextTruncate.AtEnd })
end
-- [/PG_LOOK]


-- [PG_AUTOSTART]
-- Autostart: scripts that start when rOSAD runs (master switch) and, per script, again after every respawn
ui.lazy("Autostart", function() -- built on first open, not at execute
	local pg = flow("Autostart", "Commands and scripts that start with rOSAD, in order")
	if not NEWUI then fhdr(pg, "Autostart") end -- New UI: the page header says it
	local CW = L.FW
	seg(frow(pg, "Start these when rOSAD runs", 102), 0, { 0, 55 }, 47, { { "On", true }, { "Off", false } }, "onExec", function() end, cfg.autostart)
	local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
	new("UIListLayout", { Padding = UDim.new(0, NEWUI and 6 or 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local KIND = { builtin = "Built-in", github = "GitHub", ["local"] = "Local file", url = "Link", cmd = "Command" }
	-- quick commands: { button text, command line }. "arvc on" and not "arvc", because a bare toggle would switch it OFF when it is already on.
	local QUICK = { { "Anti ear rape", "antiearrape" }, { "Auto rejoin on VC ban", "arvc on" }, { "Anti fling", "antifling" }, { "Anti sit", "antisit" },
		{ "Anti void", "antivoid" }, { "Anti AFK", "antiafk" }, { "Anti teleport", "antiteleport" }, { "Anti knockback", "antiknockback" },
		{ "Anti spam", "antispam" }, { "Anti freeze", "antifreeze" } }
	local render

	local function add(it)
		if it.kind == "cmd" and ctx.leaves(it.ref) then return ctx.notify("Leave / rejoin / hop commands can't be added to autostart") end
		cfg.autostart.items[#cfg.autostart.items + 1] = { name = it.name, kind = it.kind, ref = it.ref, respawn = false }
		save(); render()
	end
	local function has(kind, ref)
		for _, it in ipairs(cfg.autostart.items) do
			if it.kind == kind and it.ref == ref then return true end
		end
	end
	local function label(str) -- section heading
		if NEWUI then return fhdr(list, str) end
		ui.tick()

		txt(list, str, 11, "sub", 0, 0, 400, 20, { LayoutOrder = nx() })
	end
	local function card(h)
		local r = fr(list, 0, 0, 0, h, "row", NEWUI and 0.82 or 0.9, NEWUI and ST.rCtrl or 8, "edge", 1, NEWUI and 0.72 or 0.55) -- the same rounded row the other lists use
		r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, h), nx()
		S.lit(r)
		return r
	end
	local cbox
	local function addCmd()
		local line = ((cbox.Text:gsub("^%s*;", "")):match("^%s*(.-)%s*$"))
		local first = line:match("^(%S+)")
		local canon = first and ctx.Aliases[first:lower()]
		if not canon then return ctx.notify("Unknown command: " .. tostring(first or "")) end
		if canon == "arjvc" and line == first then line = line .. " on" end
		if has("cmd", line) then return ctx.notify("Already in the list") end
		add({ name = ";" .. line, kind = "cmd", ref = line })
	end

	render = function()
		clear(list)
		local items = cfg.autostart.items
		label("Your autostart list (" .. #items .. ")")
		if #items == 0 then
			if NEWUI then
				empty(list, "Nothing yet. Add a quick command, a command line or a script below; everything here starts with rOSAD.")
			else
				txt(list, "Nothing yet. Add a command or a script below.", 10, "dim", 0, 0, 400, 20, { LayoutOrder = nx() })
			end
		end
		for idx, it in ipairs(items) do
			local r = card(NEWUI and 54 or 48)
			if NEWUI then

				txt(r, it.name, 11, "text2", 16, 8, CW - 256, 18, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
				txt(r, (KIND[it.kind] or it.kind) .. ((it.kind == "url" or it.kind == "cmd") and (": " .. it.ref) or ""), 8.5, "sub", 16, 29, CW - 256, 14, { TextTruncate = Enum.TextTruncate.AtEnd })
				local rb = btn(r, it.respawn and "After reset: On" or "After reset: Off", CW - 12 - 76 - 8 - 112, 15, 112, 24, "ctrlOff", BTN_OFF, function(b)
					it.respawn = not it.respawn
					save()
					b.Text = it.respawn and "After reset: On" or "After reset: Off"
					setFill(b, it.respawn and "ctrlOn" or "ctrlOff", it.respawn and BTN_ON or BTN_OFF)
				end)
				if it.respawn then setFill(rb, "ctrlOn", BTN_ON) end
				btn(r, "Remove", CW - 12 - 76, 15, 76, 24, "danger", nil, function()
					ui.confirm("Remove this autostart entry?", "\"" .. tostring(it.name) .. "\" will not start with rOSAD any more.", function()
						local i = table.find(cfg.autostart.items, it) -- by identity: the list may have been redrawn while the popup was open
						if i then table.remove(cfg.autostart.items, i) end
						save(); render()
					end, "Remove")
				end)
			else
				txt(r, it.name, 11, "text2", 12, 6, 270, 18, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
				txt(r, (KIND[it.kind] or it.kind) .. ((it.kind == "url" or it.kind == "cmd") and (": " .. it.ref) or ""), 8, "sub", 12, 27, 270, 14, { TextTruncate = Enum.TextTruncate.AtEnd })
				local rb = btn(r, it.respawn and "After reset: On" or "After reset: Off", L.IW - 244, 12, 100, 23, "ctrlOff", BTN_OFF, function(b)
					it.respawn = not it.respawn
					save()
					b.Text = it.respawn and "After reset: On" or "After reset: Off"
					setFill(b, it.respawn and "ctrlOn" or "ctrlOff", it.respawn and BTN_ON or BTN_OFF)
				end)
				if it.respawn then setFill(rb, "ctrlOn", BTN_ON) end
				btn(r, "Remove", L.IW - 136, 12, 76, 23, "danger", nil, function()
					ui.confirm("Remove this autostart entry?", "\"" .. tostring(it.name) .. "\" will not start with rOSAD any more.", function()
						local i = table.find(cfg.autostart.items, it)
						if i then table.remove(cfg.autostart.items, i) end
						save(); render()
					end, "Remove")
				end)
			end
		end

		label("Add a command")
		local avail = {}
		for _, q in ipairs(QUICK) do if not has("cmd", q[2]) then avail[#avail + 1] = q end end
		if #avail == 0 then
			txt(list, "Every quick command is already in the list.", 9, "dim", 0, 0, 400, 20, { LayoutOrder = nx() })
		elseif NEWUI then
			local chips = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, list)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, chips)
			for i, q in ipairs(avail) do
				btn(chips, "+  " .. q[1], 0, 0, #q[1] * 6.6 + 34, 28, "btnFill", BTN_OFF, function() add({ name = q[1], kind = "cmd", ref = q[2] }) end).LayoutOrder = i
			end
		else
			local chips = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, list)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, chips)
			for _, q in ipairs(avail) do
				btn(chips, q[1], 0, 0, #q[1] * 7 + 22, 23, "btnFill", BTN_OFF, function() add({ name = q[1], kind = "cmd", ref = q[2] }) end).LayoutOrder = nx()
			end
		end
		do
			local crow = new("Frame", { Size = UDim2.new(1, 0, 0, NEWUI and 30 or 23), BackgroundTransparency = 1, LayoutOrder = nx() }, list)
			if NEWUI then
				cbox = input(crow, "any command, e.g. speed 30", 0, 0, CW - 118, 30, 10, "ctrlOff", BTN_OFF)
				ui.cmdFill(cbox)
				btn(crow, "Add command", CW - 110, 0, 110, 30, "primary", nil, addCmd)
			else
				cbox = input(crow, "any command, e.g. speed 30", 0, 0, 0, 23, 9, "ctrlOff", BTN_OFF)
				ui.cmdFill(cbox)
				cbox.Parent.Size = UDim2.new(1, -112, 0, 23)
				local cb = btn(crow, "Add command", 0, 0, 104, 23, "primary", nil, addCmd)
				cb.AnchorPoint = Vector2.new(1, 0); cb.Position = UDim2.new(1, 0, 0, 0)
			end
		end

		label("Add a script")
		local shown = 0
		local function scriptRow(name, addKind, onAdd)
			shown = shown + 1
			if NEWUI then
				btn(frow(list, name, 84), "Add", 0, -2, 84, 27, "btnFill", BTN_OFF, onAdd)
			else
				local r = card(34)
				txt(r, name, 10, "text2", 12, 8, 380, 18, { TextTruncate = Enum.TextTruncate.AtEnd })
				btn(r, "Add", L.IW - 138, 5, 82, 23, "btnFill", BTN_OFF, onAdd)
			end
		end
		for _, b in ipairs(BUILTIN) do
			local filled = (b.src:gsub("%-%-[^\n]*", "")):match("%S")
			if filled and not has("builtin", b.name) then scriptRow(b.name, "builtin", function() add({ name = b.name, kind = "builtin", ref = b.name }) end) end
		end
		if HAS_FS and HAS_LOAD then
			local ok, files = pcall(listfiles, DIR .. "/scripts")
			for _, f in ipairs(ok and files or {}) do
				local n = f:match("([^/\\]+)$")
				if n and (n:sub(-4) == ".lua" or n:sub(-4) == ".txt") and not has("local", f) then
					scriptRow(n .. "  (local file)", "local", function() add({ name = n, kind = "local", ref = f }) end)
				end
			end
		end
		for _, g in ipairs(GITHUB) do
			if not has("github", g.name) then scriptRow(g.name .. "  (GitHub)", "github", function() add({ name = g.name, kind = "github", ref = g.name }) end) end
		end
		if shown == 0 then txt(list, "Everything available is already added.", 10, "dim", 0, 0, 400, 20, { LayoutOrder = nx() }) end

		label("Or add by link")
		do
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, NEWUI and 30 or 23), BackgroundTransparency = 1, LayoutOrder = nx() }, list)
			local lx, ly, lw, lh, bx, by, bw, bh = 0, 0, NEWUI and (CW - 118) or 0, NEWUI and 30 or 23, NEWUI and (CW - 110) or 0, 0, NEWUI and 110 or 82, NEWUI and 30 or 23
			local link = input(row, "https://raw.githubusercontent.com/...", lx, ly, lw, lh, 9, "ctrlOff", BTN_OFF)
			ui.listFill(link, function()
				local out = {}
				for _, g in ipairs(GITHUB) do out[#out + 1] = { text = g.url, hint = g.name } end
				return out
			end, true)
			if not NEWUI then link.Parent.Size = UDim2.new(1, -90, 0, 23) end
			local ab = btn(row, "Add link", bx, by, bw, bh, "primary", nil, function()
				local u = link.Text:match("^%s*(.-)%s*$")
				if not u:match("^https?://") then return ctx.notify("That doesn't look like a link") end
				add({ name = u:match("([^/]+)$") or u, kind = "url", ref = u })
			end)
			if not NEWUI then ab.AnchorPoint = Vector2.new(1, 0); ab.Position = UDim2.new(1, 0, 0, 0) end
		end
	end
	onShow["Autostart"] = render
	onHide["Autostart"] = function() clear(list) end
end)
-- [/PG_AUTOSTART]

-- [UTIL]
-- FLOATING UTILITY WINDOWS: Time Tools (clock / timer / stopwatch) and Calculator.
-- Goal: two small apps of their own, built the first time you open one and then only shown and hidden, so reopening
-- never rebuilds, never doubles a connection and never loses a running timer or stopwatch.
-- Nothing here uses the relay, the account or the game: local time (os.date / os.clock) and plain arithmetic only, so
-- both windows open and keep working logged in or not, online or not.
do
	local U = {}
	ui.util = U
	U.icons = { function(p) -- a clock and an "=" on an accent tile: the window headers and the Utilities page
		fr(p, 12, 10, 16, 16, "accent", 0.15, 8)
		fr(p, 19, 13, 2, 6, "onAccent", 0)
		fr(p, 20, 18, 4, 2, "onAccent", 0)
	end, function(p)
		fr(p, 12, 10, 16, 16, "accent", 0.15, 4)
		fr(p, 16, 15, 8, 2, "onAccent", 0)
		fr(p, 16, 19, 8, 2, "onAccent", 0)
	end, function(p) -- a face
		fr(p, 12, 10, 16, 16, "accent", 0.15, 8)
		fr(p, 16, 15, 2, 2, "onAccent", 0)
		fr(p, 22, 15, 2, 2, "onAccent", 0)
		fr(p, 16, 20, 8, 2, "onAccent", 0)
	end }
	if type(cfg.util) ~= "table" then cfg.util = {} end
	local 	D = { h24 = true, secs = true, dateOn = true, weekOn = true, utcOn = true, wOff = true, wDate = false, analog = false, fmt = 1, handSec = true, sound = true, repeatT = false, deg = true, mem = 0 }
	for k, v in pairs(D) do if type(cfg.util[k]) ~= type(v) then cfg.util[k] = v end end
	local CF = cfg.util
	if type(CF.zones) ~= "table" then CF.zones = {} end
if type(CF.pos) ~= "table" then CF.pos = {} end
	if type(CF.presets) ~= "table" or #CF.presets == 0 then
		CF.presets = { { "30s", 30 }, { "1m", 60 }, { "3m", 180 }, { "5m", 300 }, { "10m", 600 }, { "15m", 900 }, { "25m", 1500 }, { "30m", 1800 }, { "45m", 2700 }, { "1h", 3600 } }
	end
	local wins, loopOn, step, TT, CV = {}, false, nil, nil, nil
	-- the cursor light in [ENTRY] only moves while one of these windows is on screen
	function S.utilLive()
		for _, w in pairs(wins) do if w.win.Visible then return true end end
		return false
	end
	function ui.utilRescale() for _, a in pairs(wins) do a.rescale() end end
-- one loop for the windows, the timer and the island; it starts at load, so a timer ends with every window closed
	local function startLoop()
		if loopOn then return end
		loopOn = true
		ctx.connect("utilLoop", S.RunService.Heartbeat, function(dt) if step then step(dt) end end)
	end
	-- the shared window shape: header (icon, title, drag, minimise, close), hairline, clipped body.
	-- The window is a CanvasGroup, so it fades as one piece: open scales from 0.96 while it fades in, close fades out.
	-- The rOSAD cursor light sits inside it (the same S.spot the panel and the bar use), under every control.
	local function mkWin(key, title, w, h, ox, oy, icon)
		if wins[key] then return wins[key] end
		local function fit() -- the rOSAD scale, shrunk when the window would not fit the screen
			local v = workspace.CurrentCamera.ViewportSize
			return math.min(cfg.scale or 1, (v.Y - 40) / h, (v.X - 40) / w)
		end
		-- the position is kept as a fraction of the screen and saved (cfg.util.pos), like the profile and the logs window
local function clampPos(fx, fy) -- the whole window stays on screen, at the scale it is drawn at
			local v, k = workspace.CurrentCamera.ViewportSize, fit()
local hx, hy = math.min(0.5, w * k / 2 / v.X), math.min(0.5, h * k / 2 / v.Y)
			local top = math.min((h * k / 2 + (NEWUI and 56 or 40)) / v.Y, 1 - hy) -- the top stays free for the dynamic island
			return math.clamp(fx, hx, 1 - hx), math.clamp(fy, top, 1 - hy)
		end
		local vp, sp = workspace.CurrentCamera.ViewportSize, CF.pos[key]
		local saved = type(sp) == "table"
		local px, py = clampPos(saved and tonumber(sp.x) or 0.5 + ox * fit() / vp.X, saved and tonumber(sp.y) or 0.5 + oy * fit() / vp.Y) -- first-time offsets grow with the UI scale, so the two windows never start on top of each other
		-- fade = a full screen fade group, win = the window in it, the same shape as the panel, the profile and the logs: a window that is itself a CanvasGroup cuts off its own glow
		local fade = new("CanvasGroup", { Name = "Util_" .. key, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false }, gui)
		local win = new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, h), Position = UDim2.fromScale(px, py), BorderSizePixel = 0, Active = true }, fade)
		S.sink(win)
		S.chrome(win, 1, 0.4)

		local scale = new("UIScale", { Scale = fit() }, win)
		local spot = S.spot(win, w, h, ST.rPane, 1, win, function() return fade.Visible end)
		spot.Position = UDim2.fromOffset(0, 0)
		local head = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Active = true }, win)
		icon(head)
		txt(head, title, 11, "text", 34, 10, w - 118, 20, { Font = FONT_B })
		fr(win, 0, 38, w, 1, "edge", 0.75)
		local body = new("Frame", { Position = UDim2.fromOffset(0, 39), Size = UDim2.fromOffset(w, h - 39), BackgroundTransparency = 1, ClipsDescendants = true, Active = true }, win)
		local wm = env.KLWM.reg(gui, fade, win) -- a click raises it above the panel, the profile, the logs and other scripts' windows
		local function reclamp()
			local nx, ny = clampPos(win.Position.X.Scale, win.Position.Y.Scale)
			win.Position = UDim2.fromScale(nx, ny)
		end
		local api = { win = fade, frame = win, body = body, h = h }
		function api.show()
			if S.popped(fade) then return env.KLWM.raise(wm) end
			scale.Scale = fit()
			reclamp()
			env.KLWM.raise(wm)
			S.pop(fade, true, 0, 18)
			ui.syncMouse()
		end
		function api.close()
			S.pop(fade, false, 0, 18, ui.syncMouse)
		end
		function api.rescale() scale.Scale = fit(); reclamp() end
		btn(head, "×", w - 40, 8, 28, 22, "ghost", nil, function() api.close() end, 12)
		-- drag by a strip that stops before the close button (same as the profile); the move and release are watched on UserInputService
		local drag, moved, d0, p0 = false, false, nil, nil
		local grab = new("Frame", { Size = UDim2.fromOffset(w - 48, 38), BackgroundTransparency = 1 }, win)
		grab.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				drag, moved, d0, p0 = true, false, i.Position, Vector2.new(win.Position.X.Scale, win.Position.Y.Scale)
			end
		end)
		ctx.connect("utilDrag" .. key, S.UserInputService.InputChanged, function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local v, d = workspace.CurrentCamera.ViewportSize, i.Position - d0
				moved = true
				local nx, ny = clampPos(p0.X + d.X / v.X, p0.Y + d.Y / v.Y)
				win.Position = UDim2.fromScale(nx, ny)
			end
		end)
		ctx.connect("utilDragEnd" .. key, S.UserInputService.InputEnded, function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				drag = false
				if moved then CF.pos[key] = { x = win.Position.X.Scale, y = win.Position.Y.Scale }; save() end
			end
		end)
		wins[key] = api
		return api
	end
	U.mkWin = mkWin

local function fmtLeft(t)
		t = math.ceil(math.max(0, t) - 1e-9) -- a countdown shows 05:00 for its first second, not 04:59
		local h = math.floor(t / 3600)
		return h > 0 and ("%d:%02d:%02d"):format(h, math.floor(t % 3600 / 60), math.floor(t % 60)) or ("%02d:%02d"):format(math.floor(t / 60), math.floor(t % 60))
	end
	local function fmtSw(t)
		local c = math.floor(t * 100 + 1e-6) -- whole hundredths, so 59.996 cannot print as 60.00
		return ("%02d:%02d:%02d.%02d"):format(math.floor(c / 360000), math.floor(c / 6000) % 60, math.floor(c / 100) % 60, c % 100)
	end

	-- WORLD CLOCKS: os.date knows only the device zone, so a city is a standard offset in minutes plus an optional
	-- daylight rule. The rule is worked out for the current year, so no table of dates can go out of date.
	-- A rule: sm/em = start / end month, sN/eN = which weekday (sL/eL = the last one), wd = weekday of the start (1 = Sunday, the default), ewd = weekday of the end (default wd),
	-- sh/eh = the local standard hour of the change, utc = the change is at 01:00 UTC (Europe).
	local RULES = {
		us = { sm = 3, sN = 2, em = 11, eN = 1, sh = 2, eh = 1 }, -- 2nd Sunday March 02:00 to 1st Sunday November (01:00 standard)
		eu = { sm = 3, sL = true, em = 10, eL = true, utc = true }, -- last Sunday March / October, 01:00 UTC
		au = { sm = 10, sN = 1, em = 4, eN = 1, sh = 2, eh = 2 }, -- southern: 1st Sunday October to 1st Sunday April
		nz = { sm = 9, sL = true, em = 4, eN = 1, sh = 2, eh = 2 }, -- last Sunday September to 1st Sunday April
		il = { sm = 3, sL = true, em = 10, eL = true, wd = 6, ewd = 1, sh = 2, eh = 1 }, -- last Friday March to last Sunday October
		eg = { sm = 4, sL = true, em = 10, eL = true, wd = 6, ewd = 5, sh = 0, eh = 23 }, -- last Friday April to last Thursday October
		cl = { sm = 9, sN = 1, em = 4, eN = 1, sh = 0, eh = 0 },
	}
	local ZONES = {
		{ "Pago Pago", -660 }, { "Honolulu", -600 }, { "Anchorage", -540, "us" }, { "Los Angeles", -480, "us" },
		{ "Vancouver", -480, "us" }, { "Denver", -420, "us" }, { "Mexico City", -360 }, { "Chicago", -360, "us" },
		{ "New York", -300, "us" }, { "Toronto", -300, "us" }, { "Halifax", -240, "us" }, { "St. John's", -210, "us" },
		{ "Caracas", -240 }, { "La Paz", -240 }, { "Santiago", -240, "cl" }, { "Buenos Aires", -180 },
		{ "Montevideo", -180 }, { "São Paulo", -180 }, { "Rio de Janeiro", -180 }, { "Nuuk", -120, "eu" },
		{ "Reykjavík", 0 }, { "London", 0, "eu" }, { "Dublin", 0, "eu" }, { "Lisbon", 0, "eu" },
		{ "Casablanca", 60 }, { "Accra", 0 }, { "Lagos", 60 }, { "Algiers", 60 }, { "Tunis", 60 },
		{ "Cairo", 120, "eg" }, { "Johannesburg", 120 }, { "Nairobi", 180 }, { "Athens", 120, "eu" },
		{ "Helsinki", 120, "eu" }, { "Kyiv", 120, "eu" }, { "Bucharest", 120, "eu" }, { "Istanbul", 180 },
		{ "Moscow", 180 }, { "Riyadh", 180 }, { "Tehran", 210 }, { "Dubai", 240 }, { "Karachi", 300 },
		{ "Mumbai", 330 }, { "Delhi", 330 }, { "Kathmandu", 345 }, { "Dhaka", 360 }, { "Yangon", 390 },
		{ "Bangkok", 420 }, { "Jakarta", 420 }, { "Singapore", 480 }, { "Kuala Lumpur", 480 }, { "Manila", 480 },
		{ "Hong Kong", 480 }, { "Beijing", 480 }, { "Shanghai", 480 }, { "Taipei", 480 }, { "Perth", 480 },
		{ "Tokyo", 540 }, { "Seoul", 540 }, { "Brisbane", 600 }, { "Adelaide", 570, "au" }, { "Sydney", 600, "au" },
		{ "Melbourne", 600, "au" }, { "Auckland", 720, "nz" }, { "Suva", 720 }, { "Papeete", -600 },
	}
	-- days since 1970-01-01 by plain arithmetic: the daylight rules never touch os.time, so the device zone (and its own daylight saving) cannot skew them
local function dayNum(y, m, d)
		if m <= 2 then y = y - 1 end
		local era = math.floor(y / 400)
		local yoe = y - era * 400
		local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
		return era * 146097 + yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy - 719468
end
local function wdayOf(y, m, d) return (dayNum(y, m, d) + 4) % 7 + 1 end
	local function mlen(y, m)
		if m == 2 then return (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)) and 29 or 28 end
		return ({ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 })[m]
	end
	local function dayNth(y, m, n, wd)
		if n == -1 then
			local d = mlen(y, m)
			while wdayOf(y, m, d) ~= wd do d = d - 1 end
			return d
		end
		return 1 + (wd - wdayOf(y, m, 1)) % 7 + 7 * (n - 1)
	end
	local function utcAt(y, m, d, h) return dayNum(y, m, d) * 86400 + h * 3600 end
	local function zoneOff(z, utc)
		local std = z[2]
		local r = RULES[z[3]]
		if not r then return std end
		local y = os.date("!*t", utc).year
		local wd = r.wd or 1
		local a = utcAt(y, r.sm, dayNth(y, r.sm, r.sN or (r.sL and -1), wd), r.utc and 1 or (r.sh - std / 60))
		local b = utcAt(y, r.em, dayNth(y, r.em, r.eN or (r.eL and -1), r.ewd or wd), r.utc and 1 or (r.eh - std / 60))
		local on
		if a <= b then on = utc >= a and utc < b else on = utc >= a or utc < b end -- northern: one window; southern: the window crosses new year
		return std + (on and 60 or 0)
	end
	local function offStr(m)
		m = math.floor(m + 0.5)
		return ("UTC%s%02d:%02d"):format(m >= 0 and "+" or "-", math.floor(math.abs(m) / 60), math.abs(m) % 60)
	end
local function zoneText(z, utc, o) -- o = { h24, secs } when a caller has its own time format (the island does); the clock window uses its settings
		o = o or CF
		local off = zoneOff(z, utc)
		local d = os.date("!*t", utc + off * 60)
		local h, ap = d.hour, ""
		if not o.h24 then
			ap = h >= 12 and " PM" or " AM"
			h = h % 12
			if h == 0 then h = 12 end
		end
		local ds = CF.fmt == 2 and ("%02d/%02d"):format(d.month, d.day) or ("%02d/%02d"):format(d.day, d.month)
		return ((o.secs and "%02d:%02d:%02d" or "%02d:%02d"):format(h, d.min, d.sec)) .. ap, off, ds
	end

	-- ---------- TIME TOOLS ----------
	local tmr = { state = "idle", total = 0, left = 0, endAt = 0, name = "" }
	local sw = { run = false, base = 0, at = 0, prev = 0, laps = {} }
	local clk = {}
	-- country (and state / province) of every city in ZONES, by name: "Country" or "Country|State". shortcut: a city missing here just shows no country
	-- (kept on clk, not in new locals: buildTime is close to Luau's 60 upvalue limit)
	clk.INFO = {
		["Pago Pago"] = "Am. Samoa", ["Honolulu"] = "USA|HI", ["Anchorage"] = "USA|AK", ["Los Angeles"] = "USA|CA", ["Vancouver"] = "Canada|BC", ["Denver"] = "USA|CO",
		["Mexico City"] = "Mexico", ["Chicago"] = "USA|IL", ["New York"] = "USA|NY", ["Toronto"] = "Canada|ON", ["Halifax"] = "Canada|NS", ["St. John's"] = "Canada|NL",
		["Caracas"] = "Venezuela", ["La Paz"] = "Bolivia", ["Santiago"] = "Chile", ["Buenos Aires"] = "Argentina", ["Montevideo"] = "Uruguay", ["São Paulo"] = "Brazil|SP",
		["Rio de Janeiro"] = "Brazil|RJ", ["Nuuk"] = "Greenland", ["Reykjavík"] = "Iceland", ["London"] = "UK", ["Dublin"] = "Ireland", ["Lisbon"] = "Portugal",
		["Casablanca"] = "Morocco", ["Accra"] = "Ghana", ["Lagos"] = "Nigeria", ["Algiers"] = "Algeria", ["Tunis"] = "Tunisia", ["Cairo"] = "Egypt",
		["Johannesburg"] = "South Africa", ["Nairobi"] = "Kenya", ["Athens"] = "Greece", ["Helsinki"] = "Finland", ["Kyiv"] = "Ukraine", ["Bucharest"] = "Romania",
		["Istanbul"] = "Turkey", ["Moscow"] = "Russia", ["Riyadh"] = "Saudi Arabia", ["Tehran"] = "Iran", ["Dubai"] = "UAE", ["Karachi"] = "Pakistan", ["Mumbai"] = "India",
		["Delhi"] = "India", ["Kathmandu"] = "Nepal", ["Dhaka"] = "Bangladesh", ["Yangon"] = "Myanmar", ["Bangkok"] = "Thailand", ["Jakarta"] = "Indonesia",
		["Singapore"] = "Singapore", ["Kuala Lumpur"] = "Malaysia", ["Manila"] = "Philippines", ["Hong Kong"] = "Hong Kong", ["Beijing"] = "China", ["Shanghai"] = "China",
		["Taipei"] = "Taiwan", ["Perth"] = "Australia|WA", ["Tokyo"] = "Japan", ["Seoul"] = "South Korea", ["Brisbane"] = "Australia|QLD", ["Adelaide"] = "Australia|SA",
		["Sydney"] = "Australia|NSW", ["Melbourne"] = "Australia|VIC", ["Auckland"] = "New Zealand", ["Suva"] = "Fiji", ["Papeete"] = "Fr. Polynesia",
	}
	function clk.info(z) -- country, "City, State"
		local c, s = (clk.INFO[z[1]] or ""):match("^([^|]*)|?(.*)$")
		return c, z[1] .. (s ~= "" and ", " .. s or "")
	end
	function clk.offText(z, now) return offStr(zoneOff(z, now)) end
	local tabBtn, pageOf, selTab = {}, {}, nil
	local tmrUI, tmrTick, drawLaps, swUI, swText, clkTick, islandTick
	tmrUI = function() end -- a timer started from the command bar keeps working before its window exists
	-- the two clocks as plain numbers: the window, the effects list and the island all read them from here
	local function swNow() return sw.base + (sw.run and (os.clock() - sw.at) or 0) end
	local function tmrLeft() return tmr.state == "running" and math.max(0, tmr.endAt - os.clock()) or tmr.left end
	local function tmrSync() state.active.timer = (tmr.state == "running" or tmr.state == "paused") or nil end -- keeps the feed line true
	local function tmrStart(t, name)
		tmr.total, tmr.left, tmr.state, tmr.endAt = t, t, "running", os.clock() + t
		tmr.name = name or "" -- a new timer never inherits the last one's label
		tmrSync()
		tmrUI()
	end

	local function buildTime()
		TT = mkWin("time", "Time Tools", 392, NEWUI and 486 or 470, -215, -20, U.icons[1])
		local body = TT.body
		local content = new("Frame", { Position = UDim2.fromOffset(0, NEWUI and 50 or 42), Size = UDim2.fromOffset(392, NEWUI and 388 or 389), BackgroundTransparency = 1, ClipsDescendants = true }, body)
		selTab = function(n)
			local was = 0 -- x of the tab you leave: the page comes in from the side you moved towards
			for t, p in pairs(pageOf) do if p.Visible then was = tabBtn[t].Position.X.Offset; p.Visible = t == n end end
			local dx = tabBtn[n].Position.X.Offset - was
			if not pageOf[n].Visible or pageOf[n].GroupTransparency == 1 then pageOf[n].Visible = true; S.slide(pageOf[n], was == 0 and 0 or dx < 0 and -14 or 14, 0) end
			for t, b in pairs(tabBtn) do setFill(b, t == n and "ctrlOn" or NEWUI and "tab" or "ctrlOff", not NEWUI and (t == n and BTN_ON or BTN_OFF) or nil) end
			if n == "Stopwatch" then drawLaps() end
		end
		if NEWUI then fr(body, 10, 8, 372, 36, "tabOff", 0.5, ST.rCtrl, "edge", 1, 0.8) end -- the same tab strip as Preferences
for i, n in ipairs({ "Clock", "Timer", "Stopwatch", "Island" }) do
			tabBtn[n] = btn(body, n, NEWUI and (14 + (i - 1) * 92) or (11 + (i - 1) * 94), NEWUI and 12 or 8, 88, NEWUI and 28 or 26, NEWUI and "tab" or "ctrlOff", not NEWUI and BTN_OFF or nil, function() selTab(n) end)
			pageOf[n] = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Visible = false }, content)
		end


		-- ===== CLOCK =====
		-- One band for the clock (digital or face), then the world list. A drawer is a card over a scrim that covers the
		-- page body, so a click can never reach through it to the clock or the world rows.
		do
			local pg = pageOf.Clock
			if NEWUI then S.surf(pg, "card", 10, 0, 372, 188) end
			clk.big = txt(pg, "--:--:--", NEWUI and 38 or 30, "text", 0, NEWUI and 56 or 80, 392, NEWUI and 48 or 44, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
			clk.sub = txt(pg, "", 9, "sub", 8, 128, 376, 32, { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true })
			local face = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, NEWUI and 8 or 36), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 0.8, Visible = false }, pg)
			paint(face, "BackgroundColor3", "row")
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, face)
			paint(new("UIStroke", { Thickness = 1, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face), "Color", "edge")
			local C = 75
			for i = 0, 59 do
				local a = math.rad(i * 6)
				local big = i % 5 == 0
				local tk = fr(face, C + math.sin(a) * 66, C - math.cos(a) * 66, big and 3 or 2, big and 8 or 4, "text", big and 0.2 or 0.55, 1)
				tk.AnchorPoint = Vector2.new(0.5, 0.5)
				tk.Rotation = i * 6
			end
			local function hand(len, thick, key)
				local hd = fr(face, C, C, thick, len, key, 0, thick / 2)
				hd.AnchorPoint = Vector2.new(0.5, 0.5)
				return hd
			end
			clk.hour, clk.minH, clk.secH = hand(38, 4, "text"), hand(54, 3, "text"), hand(60, 1.5, "accent")
			fr(face, C - 3, C - 3, 6, 6, "accent", 0, 3)
			clk.face = face

			-- world clocks: the cities live in cfg.util.zones, and clkTick reads them every tick
			-- column header: the x of each label is the x of its cell below (rows start 8 px in)
			if NEWUI then
				txt(pg, "World clocks", 11, "text", 12, 200, 200, 20, { Font = FONT_B })
			end
			for _, h in ipairs({ { "COUNTRY", 30 }, { "CITY / STATE", 94 }, { "TIME", 196 }, { "TIME ZONE", 278 } }) do txt(pg, h[1], 8, "hint", h[2], NEWUI and 228 or 223, 90, 12, { Font = FONT_B }) end
			fr(pg, NEWUI and 12 or 10, NEWUI and 243 or 237, 368, 1, "edge", NEWUI and 0.75 or 0.55)
			local zlist = scroller(pg, NEWUI and 10 or 8, NEWUI and 248 or 241, 376, NEWUI and 138 or 136)
			new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, zlist)
			clk.zrows = {}
			local drawPick -- the Zones picker's redraw, set below, so a removal here updates it too
			local function drawZones()
				clear(zlist)
				clk.zrows, clk.pend = {}, nil
				if #CF.zones == 0 then
					if NEWUI then
						local e = fr(zlist, 0, 0, 366, 64, "row", 0.62, ST.rCtrl, "edge", 1, 0.8)
						e.LayoutOrder = 1
						txt(e, "No world clocks yet", 10, "text2", 0, 14, 366, 16, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
						txt(e, "Press Zones, then pick a city.", 9, "hint", 0, 34, 366, 14, { TextXAlignment = Enum.TextXAlignment.Center })
					else
						local e = new("Frame", { Size = UDim2.new(1, -8, 0, 52), BackgroundTransparency = 1, LayoutOrder = 1 }, zlist)
						txt(e, "No world clocks yet", 10, "sub", 0, 8, 366, 16, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
						txt(e, "Press Zones, then pick a city.", 9, "hint", 0, 26, 366, 14, { TextXAlignment = Enum.TextXAlignment.Center })
					end
					return
				end
				for i, idx in ipairs(CF.zones) do
					local z = ZONES[idx]
					if z then
						local country, city = clk.info(z)
						local r = fr(zlist, 0, 0, 366, 30, "row", 0.88, NEWUI and ST.rCtrl or 8, "edge", 1, 0.8)
						r.LayoutOrder, r.ClipsDescendants = i, true
						local dot = fr(r, 10, 12, 6, 6, "accent", 0, 3) -- lit by day (06-18 there), dim by night
						txt(r, country, 9, "sub", 22, 8, 62, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
						txt(r, city, 10, "text", 86, 7, 98, 16, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
						local ti = txt(r, "--:--", 11, "accentText", 188, NEWUI and 6 or 8, 80, 18, { Font = FONT_B })
						local dt = txt(r, "", 8, "hint", 188, 18, 80, 11)
						local of = txt(r, "", 8, "hint", 270, 10, 62, 13)
						clk.zrows[#clk.zrows + 1] = { z = z, t = ti, o = of, d = dt, n = dot }
						-- remove: the x opens a confirm strip that slides over this row (Cancel / Remove); it closes itself after 6 s
						local ov = new("Frame", { Position = UDim2.fromOffset(40, 0), Size = UDim2.fromOffset(366, 30), BorderSizePixel = 0, Visible = false, ZIndex = 6 }, r)
						paint(ov, "BackgroundColor3", "panel")
						new("UICorner", { CornerRadius = UDim.new(0, 8) }, ov)
						paint(new("UIStroke", { Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ov), "Color", "danger")
						txt(ov, "Remove " .. z[1] .. "?", 10, "text", 12, 7, 176, 16, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
						local function close()
							if clk.pend == close then clk.pend = nil end
							tw(ov, { Position = UDim2.fromOffset(40, 0) }, 0.12)
							task.delay(0.15, function() if ov.Parent and clk.pend ~= close then ov.Visible = false end end)
						end
						btn(ov, "Cancel", 196, 3, 78, 24, "btnFill", BTN_OFF, close)
						btn(ov, "Remove", 280, 3, 80, 24, "danger", nil, function()
							local j = table.find(CF.zones, idx)
							if j then table.remove(CF.zones, j) end
							save()
							drawZones()
							if drawPick then drawPick() end
						end)
						local x = btn(r, "×", 336, 3, 24, 24, "ghost", nil, function()
							if clk.pend then clk.pend() end
							ov.Position, ov.Visible = UDim2.fromOffset(40, 0), true
							tw(ov, { Position = UDim2.fromOffset(0, 0) }, 0.14)
							clk.pend = close
							task.delay(6, function() if clk.pend == close then close() end end)
						end, 14)
						x.TextTransparency = 0.45
						S.hover(r, function(on)
							tw(r, { BackgroundTransparency = S.opx(on and 0.76 or 0.88) }, 0.1)
							tw(x, { TextTransparency = on and 0 or 0.45 }, 0.1)
						end)
					end
				end
			end
			drawZones()

			local function sheet()
				local f = fr(pg, 8, NEWUI and 0 or 36, 376, NEWUI and 386 or 340, "bar", 0.05, NEWUI and ST.rPane or 8, NEWUI and "edge" or "accent", 1, NEWUI and 0.3 or 0.55, "CanvasGroup")
				f.Visible, f.ZIndex, f.Active = false, 31, true
				return f
			end
			local st, zpn = sheet(), sheet()
			local scrim = new("TextButton", { Position = UDim2.fromOffset(0, NEWUI and 0 or 34), Size = UDim2.fromOffset(392, NEWUI and 388 or 355), BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.55, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Active = true, Visible = false, ZIndex = 30 }, pg)
			local setB, zonB
			local function panel(which)
				local s, z = which == "set", which == "zone"
				S.pop(st, s, 0, 14); S.pop(zpn, z, 0, 14); S.pop(scrim, s or z, 0, 0)
				setFill(setB, s and "ctrlOn" or "btnFill", s and BTN_ON or BTN_OFF)
				setFill(zonB, z and "ctrlOn" or "btnFill", z and BTN_ON or BTN_OFF)
			end
			zonB = btn(pg, "Zones", NEWUI and 298 or 196, NEWUI and 196 or 6, NEWUI and 84 or 88, NEWUI and 26 or 24, "btnFill", BTN_OFF, function() panel(not S.popped(zpn) and "zone" or nil) end)
			setB = btn(pg, "Settings", NEWUI and 300 or 292, NEWUI and 10 or 6, NEWUI and 72 or 92, NEWUI and 26 or 24, "btnFill", BTN_OFF, function() panel(not S.popped(st) and "set" or nil) end)
			scrim.MouseButton1Click:Connect(function() panel(nil) end)
			local function refreshClock()
				if clkTick then clkTick() end
				if ui.islandRefresh then ui.islandRefresh() end
			end
			-- the Settings sheet: one switch per part of the clock, spaced 28 px, in a scroller so no row can overflow
			txt(st, "Clock settings", 10, "text", 12, 8, 200, 18, { Font = FONT_B })
			btn(st, "×", 344, 6, 24, 22, "ghost", nil, function() panel(nil) end, 12)
			local ssc = scroller(st, NEWUI and 8 or 10, 34, NEWUI and 360 or 352, NEWUI and 344 or 298)
			if NEWUI then new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, ssc) end
			local CROWS = {
				{ "24-hour clock", "h24" }, { "Show seconds", "secs" }, { "Show date", "dateOn" }, { "Show weekday", "weekOn" },
				{ "Show UTC time", "utcOn" }, { "World rows: offset", "wOff" }, { "World rows: date", "wDate" },
				{ "Analog face", "analog" }, { "Second hand", "handSec" },
			}
			for i, r in ipairs(CROWS) do
				if NEWUI then seg(S.frow(ssc, r[1], 102), 0, { 0, 55 }, 47, { { "On", true }, { "Off", false } }, r[2], refreshClock, CF) continue end
				txt(ssc, r[1], 9, "sub", 4, 5 + (i - 1) * 28, 168, 18)
				seg(ssc, 2 + (i - 1) * 28, { 176, 176 }, 160, { { "On", true }, { "Off", false } }, r[2], refreshClock, CF)
			end
			local fy = 5 + #CROWS * 28
			if NEWUI then seg(S.frow(ssc, "Date format", 148), 0, { 0, 76 }, 72, { { "D/M", 1 }, { "M/D", 2 } }, "fmt", refreshClock, CF) else
				txt(ssc, "Date format", 9, "sub", 4, fy, 140, 18)
				seg(ssc, fy - 2, { 156, 248 }, 88, { { "D/M", 1 }, { "M/D", 2 } }, "fmt", refreshClock, CF)
			end
			-- the Zones sheet: a search box above every city in the table, a tick marks the cities already on the clock
			txt(zpn, "World clocks", 10, "text", 12, 8, 200, 18, { Font = FONT_B })
			btn(zpn, "×", 344, 6, 24, 22, "ghost", nil, function() panel(nil) end, 12)
			local zsearch = input(zpn, "search city, state or country…", NEWUI and 8 or 12, 34, NEWUI and 360 or 228, NEWUI and 28 or 24, 10)
			local zs = scroller(zpn, 8, NEWUI and 68 or 66, NEWUI and 360 or 348, NEWUI and 310 or 266)
			new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, zs)
			local function drawZoneList() -- one row per city: country, city / state, UTC offset now, and an Add / Added chip; an added row asks before it removes
				clear(zs)
				local q, n, now = (zsearch.Text or ""):lower(), 0, os.time()
				for idx, z in ipairs(ZONES) do
					local country, city = clk.info(z)
					if q == "" or (city .. " " .. country):lower():find(q, 1, true) then
						n = n + 1
						local on = table.find(CF.zones, idx) ~= nil
						local b = new("TextButton", { Size = UDim2.fromOffset(NEWUI and 352 or 340, NEWUI and 30 or 26), BackgroundTransparency = S.opx(0.88), BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = n }, zs)
						paint(b, "BackgroundColor3", "row")
						new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
						local oy = NEWUI and 2 or 0
						txt(b, country, 9, "sub", 10, 5 + oy, 74, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
						txt(b, city, 10, on and "accentText" or "text", 88, 4 + oy, 112, 18, { TextTruncate = Enum.TextTruncate.AtEnd })
						txt(b, clk.offText(z, now), 8, "hint", 204, 7 + oy, 66, 13)
						local pill = fr(b, NEWUI and 288 or 276, 4 + oy, 56, 18, on and "accent" or "text", on and 0.78 or 0.88, 9)
						txt(pill, on and "✓ Added" or "+ Add", 8, on and "accentText" or "sub", 0, 3, 56, 12, { TextXAlignment = Enum.TextXAlignment.Center })
						S.hover(b, function(v)
							tw(b, { BackgroundTransparency = S.opx(v and 0.78 or 0.88) }, 0.1)
							tw(pill, { BackgroundTransparency = S.opx(on and (v and 0.65 or 0.78) or (v and 0.7 or 0.88)) }, 0.1)
						end)
						b.MouseButton1Click:Connect(function()
							if on then
								ui.confirm("Remove " .. z[1] .. "?", "It leaves your world clocks. You can add it again from this list.", function()
									local j = table.find(CF.zones, idx)
									if j then table.remove(CF.zones, j) end
									save(); drawZoneList(); drawZones()
								end, "Remove")
							else
								CF.zones[#CF.zones + 1] = idx
								save(); drawZoneList(); drawZones()
							end
						end)
					end
				end
			end
			drawPick = drawZoneList
			zsearch:GetPropertyChangedSignal("Text"):Connect(drawZoneList)
			drawZoneList()
		end

		-- ===== TIMER =====
		do
			local pg = pageOf.Timer
			local W2 = 392
			local X = NEWUI and 24 or 16 -- inner left edge of the cards
			local CW = W2 - 2 * X
			if NEWUI then
				S.surf(pg, "card", 10, 0, 372, 88)
				S.surf(pg, "card", 10, 96, 372, 290)
			end
			local big = txt(pg, "00:00", 30, "text", 0, NEWUI and 6 or 8, W2, 34, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
			local stl = txt(pg, "Ready", 9, "sub", 0, NEWUI and 46 or 44, W2, 16, { TextXAlignment = Enum.TextXAlignment.Center })
			local track = fr(pg, X, NEWUI and 70 or 66, CW, 4, "edge", 0.6, 2)
			local fill = fr(track, 0, 0, CW, 4, "accent", 0, 2)
			fill.Size = UDim2.new(0, 0, 1, 0)
			local setup = new("Frame", { Position = UDim2.fromOffset(0, NEWUI and 110 or 80), Size = UDim2.fromOffset(W2, 262), BackgroundTransparency = 1 }, pg)
			local run = new("Frame", { Position = UDim2.fromOffset(0, NEWUI and 110 or 80), Size = UDim2.fromOffset(W2, 262), BackgroundTransparency = 1, Visible = false }, pg)
			local val = {}
			local function bump(i, d)
				val[i].Text = tostring(math.clamp(math.floor(tonumber(val[i].Text) or 0) + d, 0, 9999))
			end
			local function hold(b, fn) -- a held button repeats: one step at once, then every 80 ms after a short wait
				local on = false
				b.InputBegan:Connect(function(i)
					if on or (i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch) then return end
					on = true
					fn()
					task.spawn(function()
						task.wait(0.35)
						while on and TT.win.Visible do fn(); task.wait(0.08) end
				on = false -- a window closed mid-hold never sees the release, so it must not stay stuck on
					end)
				end)
				b.InputEnded:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then on = false end
				end)
			end
			for i, u in ipairs({ "Hours", "Minutes", "Seconds" }) do
				local x, bw = NEWUI and X + (i - 1) * 118 or 19 + (i - 1) * 122, NEWUI and 108 or 110
				txt(setup, u, 8, "hint", x, 0, bw, 14, { TextXAlignment = Enum.TextXAlignment.Center })
				local box = input(setup, "00", x, 16, bw, 34, 16)
				box.TextXAlignment, box.Text = Enum.TextXAlignment.Center, "0"
				val[i] = box
				hold(btn(setup, "−", x, NEWUI and 56 or 52, bw / 2 - 3, NEWUI and 26 or 24, "btnFill", BTN_OFF, function() end), function() bump(i, -1) end)
				hold(btn(setup, "+", x + bw / 2 + 3, NEWUI and 56 or 52, bw / 2 - 3, NEWUI and 26 or 24, "btnFill", BTN_OFF, function() end), function() bump(i, 1) end)
			end
			local function total()
				local t = 0
				for i = 1, 3 do
					local n = math.clamp(math.floor(tonumber(val[i].Text) or 0), 0, 9999)
					val[i].Text = tostring(n)
					t = t + n * (i == 1 and 3600 or i == 2 and 60 or 1)
				end
				return t
			end
			local function fillBoxes(t)
				t = math.max(0, math.floor(t))
				val[1].Text = tostring(math.floor(t / 3600))
				val[2].Text = tostring(math.floor(t % 3600 / 60))
				val[3].Text = tostring(math.floor(t % 60))
			end
			btn(setup, NEWUI and "Start timer" or "START TIMER", X, NEWUI and 92 or 84, CW, NEWUI and 32 or 28, "primary", nil, function()
				local t = total()
				if t <= 0 then return ctx.notify("Timer: pick a duration first") end
				tmrStart(t)
			end)
			txt(setup, "Presets", 9, "sub", X, NEWUI and 132 or 118, 120, 16)
			txt(setup, "right-click a preset to delete it", 8, "hint", 150, NEWUI and 132 or 118, W2 - 150 - X, 16, { TextXAlignment = Enum.TextXAlignment.Right })
			local psc = scroller(setup, NEWUI and X or 12, NEWUI and 152 or 136, NEWUI and CW + 6 or W2 - 24, 84)
			new("UIGridLayout", { CellSize = UDim2.fromOffset(NEWUI and 83 or 82, 24), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, psc)
			local nameIn = input(setup, "preset name (optional)", X, NEWUI and 240 or 226, 200, NEWUI and 28 or 24, 10)
			local function drawPresets()
				for _, c in ipairs(psc:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
				for i, p in ipairs(CF.presets) do
					local b = btn(psc, p[1], 0, 0, 82, 24, "ctrlOff", BTN_OFF, function() fillBoxes(p[2]) end)
					b.LayoutOrder = i
					b.InputBegan:Connect(function(inp)
						if inp.UserInputType == Enum.UserInputType.MouseButton2 then
							ui.confirm("Delete preset", "Remove the preset \"" .. p[1] .. "\"?", function()
								table.remove(CF.presets, i)
								save()
								drawPresets()
							end)
						end
					end)
				end
			end
			btn(setup, "Save current", NEWUI and X + 208 or 226, NEWUI and 240 or 226, NEWUI and CW - 208 or W2 - 242, NEWUI and 28 or 24, "btnFill", BTN_OFF, function()
				local t = total()
				if t <= 0 then return ctx.notify("Timer: pick a duration first") end
				local nm = (nameIn.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
				if nm == "" then nm = t .. "s" end
				CF.presets[#CF.presets + 1] = { nm, t }
				nameIn.Text = ""
				save()
				drawPresets()
			end)
			drawPresets()

			local function qadd(s)
				if tmr.state == "running" then
					tmr.endAt = tmr.endAt + s
					tmr.total = tmr.total + s
				elseif tmr.state == "paused" or tmr.state == "done" then
					tmr.left, tmr.total = tmr.left + s, math.max(tmr.total, tmr.left + s)
					if tmr.state == "done" then tmr.state = "paused" end
				else return end
				tmrUI()
			end
			for i, q in ipairs({ { "+10s", 10 }, { "+30s", 30 }, { "+1m", 60 }, { "+5m", 300 } }) do
				btn(run, q[1], X + (i - 1) * (NEWUI and 87 or 92), 0, NEWUI and 83 or 84, NEWUI and 28 or 26, "btnFill", BTN_OFF, function() qadd(q[2]) end)
			end
			local mainB = btn(run, "Pause", X, NEWUI and 38 or 32, NEWUI and 104 or 100, NEWUI and 30 or 28, "primary", nil, function()
				if tmr.state == "running" then
					tmr.left = math.max(0, tmr.endAt - os.clock())
					tmr.state = "paused"
				elseif tmr.state == "paused" then
					tmr.endAt, tmr.state = os.clock() + tmr.left, "running"
				elseif tmr.state == "done" then
					tmr.endAt, tmr.left, tmr.state = os.clock() + tmr.total, tmr.total, "running"
				end
				tmrUI()
			end)
			local resetB = btn(run, "Reset", NEWUI and 134 or 122, NEWUI and 38 or 32, NEWUI and 74 or 78, NEWUI and 30 or 28, "btnFill", BTN_OFF, function()
				tmr.state, tmr.left = "idle", 0
				tmrUI()
			end)
			local restartB = btn(run, "Restart", NEWUI and 214 or 206, NEWUI and 38 or 32, NEWUI and 74 or 82, NEWUI and 30 or 28, "btnFill", BTN_OFF, function()
				tmr.endAt, tmr.left, tmr.state = os.clock() + tmr.total, tmr.total, "running"
				tmrUI()
			end)
			local cancelB = btn(run, "Cancel", 294, NEWUI and 38 or 32, NEWUI and 74 or 82, NEWUI and 30 or 28, "danger", nil, function()
				tmr.state, tmr.left = "idle", 0
				tmrUI()
			end)
			local labelIn = input(run, "timer label (optional)", X, NEWUI and 80 or 66, NEWUI and CW or 216, NEWUI and 30 or 24, 10)
			labelIn:GetPropertyChangedSignal("Text"):Connect(function() tmr.name = labelIn.Text end)
			txt(run, "Repeat when it ends", NEWUI and 10 or 9, NEWUI and "text2" or "sub", X, NEWUI and 126 or 100, 170, 20)
			seg(run, NEWUI and 124 or 96, { W2 - X - 180, W2 - X - 180 }, 180, { { "On", true }, { "Off", false } }, "repeatT", nil, CF)
			txt(run, "Sound at zero", NEWUI and 10 or 9, NEWUI and "text2" or "sub", X, NEWUI and 162 or 130, 170, 20)
			if NEWUI then fr(run, X, 154, CW, 1, "edge", 0.8) end
			seg(run, NEWUI and 160 or 126, { W2 - X - 180, W2 - X - 180 }, 180, { { "On", true }, { "Off", false } }, "sound", nil, CF)
			local doneT = txt(run, "", 9, "accentText", X, NEWUI and 198 or 156, CW, 18, { Font = FONT_B })
			local snd = new("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.6 }, gui)
			tmrUI = function()
				local s = tmr.state
				setup.Visible = (s == "idle")
				run.Visible = (s ~= "idle")
				mainB.Text = s == "running" and "Pause" or s == "paused" and "Resume" or "Start again"
				resetB.Visible = (s == "running" or s == "paused")
				restartB.Visible = (s == "paused")
				cancelB.Text = s == "done" and "Dismiss" or "Cancel"
				if labelIn.Text ~= tmr.name then labelIn.Text = tmr.name end
				doneT.Text = s == "done" and (tmr.name ~= "" and (tmr.name .. " finished") or "Timer finished") or ""
				tmrSync()
			end
			tmrTick = function()
				local s, left = tmr.state, tmr.left
				if s == "running" then
					left = tmr.endAt - os.clock()
					if left <= 0 then
						left = 0
						if CF.sound then pcall(function() snd:Play() end) end
						ctx.notify(tmr.name ~= "" and (tmr.name .. " finished") or "Timer: finished")
						if CF.repeatT then
							tmr.endAt, tmr.left = os.clock() + tmr.total, tmr.total
						else
							tmr.left, tmr.state = 0, "done"
							tmrUI()
						end
					end
				end
				big.Text = fmtLeft(left)
				if NEWUI then
					local live = tmr.state == "running"
					big.TextColor3, fill.BackgroundColor3 = live and ST.timer or col("text"), live and ST.timer or col("accent")
				end
				fill.Size = UDim2.new(tmr.total > 0 and math.clamp(left / tmr.total, 0, 1) or 0, 0, 1, 0)
				stl.Text = (tmr.state == "running" and "Running" or tmr.state == "paused" and "Paused" or tmr.state == "done" and "Finished" or "Ready") .. (tmr.name ~= "" and ("  ·  " .. tmr.name) or "")
			end
		end

		-- ===== STOPWATCH =====
		do
			local pg = pageOf.Stopwatch
			local W2 = 392
			if NEWUI then
				S.surf(pg, "card", 10, 0, 372, 88)
				S.surf(pg, "card", 10, 96, 372, 290)
			end
			local big = txt(pg, "00:00:00.00", 30, "text", 0, NEWUI and 6 or 8, W2, 40, { Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
			local lsc = scroller(pg, NEWUI and 16 or 12, NEWUI and 104 or 86, W2 - (NEWUI and 32 or 24), NEWUI and 274 or 286)
			new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, lsc)
			local mainB, lapB, resetB
			swText = fmtSw
			swUI = function()
				mainB.Text = sw.run and "Pause" or ((sw.base > 0 or #sw.laps > 0) and "Resume" or "Start")
				lapB.Visible = sw.run
				resetB.Visible = not sw.run
			end
			mainB = btn(pg, "Start", NEWUI and 24 or 16, 50, NEWUI and 168 or 112, 28, "primary", nil, function()
				if sw.run then sw.base, sw.run = swNow(), false else sw.at, sw.run = os.clock(), true end
				swUI()
			end)
			lapB = btn(pg, "Lap", NEWUI and 200 or 140, 50, NEWUI and 168 or 112, 28, "btnFill", BTN_OFF, function()
				local t = swNow()
				sw.laps[#sw.laps + 1] = { n = #sw.laps + 1, split = t - sw.prev, total = t }
				sw.prev = t
				drawLaps()
			end)
			resetB = btn(pg, "Reset", NEWUI and 200 or 264, 50, NEWUI and 168 or 112, 28, "btnFill", BTN_OFF, function()
				sw.run, sw.base, sw.prev, sw.laps, sw.at = false, 0, 0, {}, 0
				big.Text = "00:00:00.00"
				drawLaps()
				swUI()
			end)
			drawLaps = function()
				for _, c in ipairs(lsc:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
				local best, worst
				if #sw.laps > 1 then
					for _, L in ipairs(sw.laps) do
						if not best or L.split < best.split then best = L end
						if not worst or L.split > worst.split then worst = L end
					end
				end
				for i, L in ipairs(sw.laps) do
					local r = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 0.82, BorderSizePixel = 0, LayoutOrder = i }, lsc)
					paint(r, "BackgroundColor3", "row")
					new("UICorner", { CornerRadius = UDim.new(0, NEWUI and ST.rCtrl or 6) }, r)
					local bold = L == best or L == worst
					txt(r, "Lap " .. L.n, 9, bold and "text" or "sub", 8, 3, 56, 16)
					txt(r, fmtSw(L.split), 9, L == best and "accentText" or L == worst and "danger" or "text", 70, 3, 96, 16, { Font = bold and FONT_B or FONT })
					txt(r, fmtSw(L.total), 9, "sub", 172, 3, 100, 16)
					txt(r, i > 1 and ("%+.2f"):format(L.split - sw.laps[i - 1].split) or "-", 9, "sub", 276, 3, 80, 16, { TextXAlignment = Enum.TextXAlignment.Right })
				end
				if #sw.laps == 0 and NEWUI then empty(lsc, "No laps yet. Start the stopwatch, then press Lap.") end
				if #sw.laps == 0 and not NEWUI then
					local e = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 1 }, lsc)
					txt(e, "No laps yet. Start the stopwatch, then press Lap.", 9, "hint", 8, 8, 320, 20, { TextWrapped = true })
				end
			end
			drawLaps()
			swUI()
			sw.big = big
		end

		-- ===== ISLAND =====
		-- What the dynamic island shows and how. Every value is cfg.mod.isl*: each key has a default that is filled in only when it is missing,
		-- and nothing in the script ever clears or resets them, so the choices survive a reload and an update
		do
			local pg, M = pageOf.Island, cfg.mod
			if not NEWUI then txt(pg, "Changes show on the island at once.", 8, "hint", 12, 4, 368, 14) end
			local sc = scroller(pg, NEWUI and 10 or 8, NEWUI and 0 or 22, NEWUI and 378 or 376, NEWUI and 386 or 354)
			if NEWUI then
				new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
				new("UIPadding", { PaddingRight = UDim.new(0, 6) }, sc)
			end
			local function refresh() if ui.islandRefresh then ui.islandRefresh() end end
			local function fpsRefresh() refresh(); if ui.hudRefresh then ui.hudRefresh() end end -- the on-screen FPS hides itself while the island carries it
			local OO = { { "On", true }, { "Off", false } }
			local y = 4
			local function head(t)
				if NEWUI then return S.fhdr(sc, t:sub(1, 1) .. t:sub(2):lower()) end
				txt(sc, t, 8, "hint", 6, y + 4, 200, 14, { Font = FONT_B })
				y = y + 24
			end
			local function row(label, key, opts, after)
				if NEWUI then
					local w = opts == OO and 102 or opts.notch and 190 or 140
					return seg(S.frow(sc, label, w), 0, { 0, opts == OO and 55 or w - 68 }, opts == OO and 47 or 68, opts, key, after or refresh, M)
				end
				txt(sc, label, 9, "sub", 6, y + 5, 160, 18)
				if opts == OO then seg(sc, y, { 190, 190 }, 160, opts, key, after or refresh, M)
				elseif opts.notch then seg(sc, y, { 170, 300 }, 50, opts, key, after or refresh, M)
				else seg(sc, y, opts.xs, opts.w, opts, key, after or refresh, M) end
				y = y + 28
			end
			head("SHOW")
			row("Show the island", "islOn", OO)
			row("Clock", "islClock", OO)
			row("Weekday", "islWeek", OO)
			row("Date", "islDate", OO)
			row("UTC time", "islUtc", OO)
			row("World clocks", "islZone", OO)
			row("How many cities", "islZoneN", { { "1", 1 }, { "2", 2 }, { "3", 3 }, notch = true })
			row("Timer (when running)", "islTimer", OO)
			row("Stopwatch (when running)", "islSw", OO)
			row("FPS / ping", "islFps", OO, fpsRefresh)
			head("LOOK")
			row("24-hour clock", "isl24", OO)
			row("Seconds", "islSecs", OO)
			row("Time in bold", "islBold", OO)
			row("Weekday name", "islWeekLong", { { "Short", false }, { "Long", true }, xs = { 210, 282 }, w = 68 })
			row("Date format", "islDateFmt", { { "D/M", 1 }, { "M/D", 2 }, xs = { 210, 282 }, w = 68 })
			if not NEWUI then row("Separator", "islSep", { { "·", "·" }, { "|", "|" }, { "•", "•" }, { "—", "—" }, xs = { 178, 222, 266, 310 }, w = 40 }) end -- the segmented island draws divider lines instead
			row("Text size", "islSize", { { "S", 9 }, { "M", 10 }, { "L", 12 }, { "XL", 14 }, notch = true })
			row("Background", "islAlpha", { { "Solid", 0.04 }, { "Soft", 0.12 }, { "Glass", 0.4 }, { "None", 1 }, notch = true })
			if not NEWUI then new("Frame", { Position = UDim2.fromOffset(0, y + 4), Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, sc) end -- keeps the last row clear of the bottom edge
		end

		selTab("Clock")
	end

	-- ---------- CALCULATOR ----------
	local hist = {}
	local drawHist
	-- safe evaluator: a small recursive descent parser. No loadstring and no globals, so a typed character can never
	-- run code: numbers, + - * / % ^ brackets, ! and the named functions below only.
	local function evalExpr(src, deg)
		local s = tostring(src):gsub("%s+", ""):gsub("×", "*"):gsub("÷", "/"):gsub("−", "-"):gsub("–", "-")
		local pos, n = 1, #s
		local function eat(t)
			if s:sub(pos, pos + #t - 1) == t then pos = pos + #t; return true end
			return false
		end
		local function fact(v)
			if v < 0 or v ~= math.floor(v) or v > 170 then error("factorial needs 0 to 170") end
			local r = 1
			for i = 2, v do r = r * i end
			return r
		end
local expr, post -- post is used by prim (unary minus), so it is declared first
		local function prim()
			if eat("(") then
				local v = expr()
				if not eat(")") then error("brackets do not match") end
				return v
			end
			if eat("-") then return -post() end -- so -2^2 is -4
			if eat("+") then return prim() end
			for _, f in ipairs({ { "sqrt", math.sqrt }, { "sin", function(v) return math.sin(deg and math.rad(v) or v) end },
				{ "cos", function(v) return math.cos(deg and math.rad(v) or v) end }, { "tan", function(v) return math.tan(deg and math.rad(v) or v) end },
				{ "log", math.log10 }, { "ln", math.log }, { "abs", math.abs } }) do
				if eat(f[1]) then return f[2](prim()) end
			end
			if eat("pi") then return math.pi end
			if eat("e") then return math.exp(1) end
			local v = s:match("^%d+%.?%d*", pos) or s:match("^%.%d+", pos) -- "5." and ".5" both read
			if not v or v == "" then error("not enough numbers") end
			pos = pos + #v
			return tonumber(v)
		end
		post = function()
			local v = prim()
			while true do
				if eat("!") then v = fact(v)
				elseif eat("%") then v = v / 100
				elseif eat("^") then v = v ^ post() -- right to left: 2^3^2 is 2^9
				else return v end
			end
		end
local function term() -- * and / bind tighter than + and -
			local v = post()
			while true do
				if eat("*") then v = v * post()
				elseif eat("/") then
					local d = post()
					if d == 0 then error("cannot divide by zero") end
					v = v / d
				else return v end
			end
		end
		expr = function()
			local v = term()
			while true do
				if eat("+") then v = v + term()
				elseif eat("-") then v = v - term()
				else return v end
			end
		end
		local v = expr()
		if pos <= n then error("not enough numbers") end
		if v ~= v or v == math.huge or v == -math.huge then error("result is too large") end
		return v
	end
	local function fmtNum(v)
		if v == math.floor(v) and math.abs(v) < 1e15 then return tostring(math.floor(v)) end
		return (("%.10g"):format(v))
	end

	local function buildCalc()
		CV = mkWin("calc", "Calculator", 360, 500, 225, -10, U.icons[2])
		local body = CV.body
		local W2 = 360
		-- no TextTruncate here: Roblox has no AtStart, and the old value threw at build time, which left the window empty
		if NEWUI then -- the display is a recessed well, the mode switch the same tab strip the other windows use
			fr(body, 12, 8, W2 - 24, 70, "tabOff", 0.4, ST.rPane, "edge", 1, 0.8)
			fr(body, 12, 86, W2 - 24, 34, "tabOff", 0.5, ST.rCtrl, "edge", 1, 0.8)
		end
		local exprL = txt(body, "", 9, "sub", NEWUI and 24 or 14, NEWUI and 14 or 8, W2 - (NEWUI and 48 or 28), 18, { TextXAlignment = Enum.TextXAlignment.Right })
		local resL = txt(body, "0", 24, "text", NEWUI and 24 or 14, NEWUI and 32 or 26, W2 - (NEWUI and 48 or 28), 40, { TextXAlignment = Enum.TextXAlignment.Right, Font = FONT_B })
		local expr, sciOn, degB, fresh = "", false, nil, false
		local memL = txt(body, "", 8, "accentText", NEWUI and 24 or 14, NEWUI and 14 or 72, 80, 18)
		local OFF, TR, TRN = NEWUI and "tab" or "ctrlOff", not NEWUI and BTN_OFF or nil, not NEWUI and BTN_ON or nil
		local ty, th = NEWUI and 90 or 70, NEWUI and 26 or 24
		local stdB = btn(body, "Standard", NEWUI and 16 or 100, ty, NEWUI and 106 or 78, th, "ctrlOn", TRN, function() CV.setSci(false) end)
		local sciB = btn(body, "Scientific", NEWUI and 127 or 182, ty, NEWUI and 106 or 82, th, OFF, TR, function() CV.setSci(true) end)
		local hisB = btn(body, "History", NEWUI and 238 or 268, ty, NEWUI and 106 or 78, th, OFF, TR, function() end) -- the drawer assigns hisOpen below
		local KY = NEWUI and 130 or 102 -- top of the keys
		local sci = new("CanvasGroup", { Position = UDim2.fromOffset(0, KY), Size = UDim2.fromOffset(W2, NEWUI and 80 or 86), BackgroundTransparency = 1, Visible = false }, body)
		local pad = new("Frame", { Position = UDim2.fromOffset(0, KY), Size = UDim2.fromOffset(W2, NEWUI and 324 or 258), BackgroundTransparency = 1 }, body)
		local function draw()
			exprL.Text = expr
			memL.Text = CF.mem ~= 0 and ("M  " .. fmtNum(CF.mem)) or ""
		end
		function CV.setSci(v)
			sciOn = v
			S.pop(sci, v, 0, -10)
			tw(pad, { Position = UDim2.fromOffset(0, v and KY + sci.Size.Y.Offset or KY), Size = NEWUI and UDim2.fromOffset(W2, v and 244 or 324) or pad.Size }, 0.3) -- the keys make room, and always fill the window
			setFill(stdB, v and OFF or "ctrlOn", v and TR or TRN)
			setFill(sciB, v and "ctrlOn" or OFF, v and TRN or TR)
		end
		local function value()
			if expr == "" then error("not enough numbers") end
			return evalExpr(expr, CF.deg)
		end
		local function calc()
			if expr == "" then return end
			local ok, v = pcall(value)
			if not ok then
				local m = tostring(v)
				resL.Text = m:find("zero", 1, true) and "Cannot divide by zero" or m:find("bracket", 1, true) and "Brackets do not match"
					or m:find("factorial", 1, true) and "Factorial needs 0 to 170" or m:find("large", 1, true) and "Result is too large" or "Not a valid expression"
				return
			end
			local out = fmtNum(v)
			hist[#hist + 1] = { e = expr, r = out }
			if #hist > 40 then table.remove(hist, 1) end
			resL.Text = out
			resL.TextTransparency = 0.4 -- a short fade so the new result reads as new
			tw(resL, { TextTransparency = 0 }, 0.1)
			exprL.Text = expr -- the line above keeps the expression that was worked out
			expr, fresh = out, true
			memL.Text = CF.mem ~= 0 and ("M  " .. fmtNum(CF.mem)) or ""
			drawHist()
		end
-- the key after "=": a number or a function starts a new sum, an operator carries on with the result
		local NEWSUM = { ["."] = true, ["("] = true, ["π"] = true, e = true, ["√"] = true, sin = true, cos = true, tan = true, ln = true, log = true }
		for d = 0, 9 do NEWSUM[tostring(d)] = true end
		local function press(k)
			if fresh then
				fresh = false
				if NEWSUM[k] then expr = "" end
			end
			if k == "AC" then
				expr, resL.Text = "", "0"
			elseif k == "⌫" then
				expr = expr:gsub("[^\128-\191][\128-\191]*$", "") -- one character, not one byte: the operators are 2 and 3 bytes long
			elseif k == "=" then
				return calc()
			elseif k == "±" then
local pre, num = expr:match("^(.-)(%d*%.?%d+)$")
				if pre then -- a "-" in front of the number is its sign only at the start or after an operator; after a number it is a subtraction
					local p = pre:sub(1, -2)
					local q = (p:gsub("×", "*"):gsub("÷", "/"):gsub("−", "-"))
					if pre:sub(-1) == "-" and (q == "" or q:find("[%+%-%*/%^%(]$")) then expr = p .. num else expr = pre .. "-" .. num end
				end
			elseif k == "MC" then CF.mem = 0; save()
			elseif k == "MR" then expr = expr .. fmtNum(CF.mem)
			elseif k == "M+" or k == "M-" then
				local ok, v = pcall(value)
				if ok then CF.mem = CF.mem + (k == "M+" and v or -v); save() else resL.Text = "Not a valid expression" end
			elseif k == "MS" then
				local ok, v = pcall(value)
				if ok then CF.mem = v; save() else resL.Text = "Not a valid expression" end
			elseif k == "√" then expr = expr .. "sqrt("
			elseif k == "x²" then expr = expr .. "^2"
			elseif k == "1/x" then expr = "1/(" .. expr .. ")"
			elseif k == "x^y" then expr = expr .. "^"
			elseif k == "n!" then expr = expr .. "!"
			elseif k == "π" then expr = expr .. "pi"
			elseif k == "e" then expr = expr .. "e"
			elseif k == "sin" or k == "cos" or k == "tan" or k == "ln" or k == "log" then expr = expr .. k .. "("
			elseif k == "DEG" or k == "RAD" then
				CF.deg = not CF.deg
				save()
				if degB then degB.Text = CF.deg and "DEG" or "RAD" end
			elseif k == "." then
				local tail = expr:match("[%d%.]*$") or ""
				if tail:find("%.") then return end
				expr = expr .. (tail == "" and "0." or ".")
			else expr = expr .. k end
			draw()
		end
		local CW, CH, GAP, X0 = 63, 38, 5, 12 -- 5 columns centred in the 360 px window, so the last key is not clipped
		local function grid(parent, rows)
			for r, row in ipairs(rows) do
				for c, k in ipairs(row) do
					local b = btn(parent, k, X0 + (c - 1) * (CW + GAP), (r - 1) * (CH + GAP), CW, CH,
						k == "=" and "primary" or k == "AC" and "danger" or "btnFill", nil, function() press(k) end, 11)
					if k == "⌫" then b.Text = "Del" end -- the font has no backspace glyph, it drew an empty box
					b.Position, b.Size = UDim2.new(0, X0 + (c - 1) * (CW + GAP), (r - 1) / #rows, 0), UDim2.new(0, CW, 1 / #rows, -GAP)
					if k == "DEG" or k == "RAD" then degB = b end
				end
			end
		end
		grid(pad, {
			{ "MC", "MR", "M+", "M-", "MS" },
			{ "AC", "⌫", "(", ")", "%" },
			{ "7", "8", "9", "÷", "×" },
			{ "4", "5", "6", "−", "+" },
			{ "1", "2", "3", "±", "=" },
			{ "0", ".", "√", "x²", "1/x" },
		})
		grid(sci, {
			{ "sin", "cos", "tan", "ln", "log" },
			{ "π", "e", "x^y", "n!", CF.deg and "DEG" or "RAD" },
		})
		-- history drawer: a card over a scrim that covers the whole body, so no key below it can take a click
		local scrim = new("TextButton", { Position = UDim2.fromOffset(0, KY - 6), Size = UDim2.fromOffset(W2, 471 - KY), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.55, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Active = true, Visible = false, ZIndex = 30 }, body)
		local hisPanel = fr(body, 8, KY - 6, W2 - 16, NEWUI and 328 or 356, "bar", 0.05, NEWUI and ST.rPane or 8, NEWUI and "edge" or "accent", 1, NEWUI and 0.3 or 0.55, "CanvasGroup")
		hisPanel.Visible, hisPanel.ZIndex, hisPanel.Active = false, 31, true
		local function hisOpen(v)
			if v == nil then v = not S.popped(hisPanel) end
			S.pop(hisPanel, v, 0, 14); S.pop(scrim, v, 0, 0)
			setFill(hisB, v and "ctrlOn" or OFF, v and TRN or TR)
		end
		scrim.MouseButton1Click:Connect(function() hisOpen(false) end)
		txt(hisPanel, "History", 10, "text", 12, 8, 140, 18, { Font = FONT_B })
		btn(hisPanel, "×", 312, 6, 24, 22, "ghost", nil, function() hisOpen(false) end, 12)
		local hs = scroller(hisPanel, 8, 34, W2 - 32, NEWUI and 256 or 288)
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, hs)
		btn(hisPanel, "Clear history", 12, NEWUI and 296 or 328, 110, 24, "danger", nil, function() hist = {}; drawHist() end)
		drawHist = function()
			for _, c in ipairs(hs:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			for i = #hist, 1, -1 do
				local L = hist[i]
				local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 0.85, BorderSizePixel = 0, Text = "",
					AutoButtonColor = false, LayoutOrder = #hist - i, ZIndex = 21 }, hs)
				paint(b, "BackgroundColor3", "row")
				new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
				txt(b, L.e, 8, "sub", 8, 2, W2 - 90, 14, { TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 22 })
				txt(b, "= " .. L.r, 9, "text", 8, 14, W2 - 90, 14, { Font = FONT_B, ZIndex = 22 })
				S.hover(b, function(on) tw(b, { BackgroundTransparency = on and 0.7 or 0.85 }, 0.1) end)
				b.MouseButton1Click:Connect(function()
					expr, resL.Text = L.r, L.r
					draw()
					exprL.Text = L.e -- the line above keeps the sum that made the result
					resL.TextTransparency = 0.5
					tw(resL, { TextTransparency = 0 }, 0.1)
					hisOpen(false)
				end)
			end
			if #hist == 0 and NEWUI then empty(hs, "Nothing calculated yet.") end
			if #hist == 0 and not NEWUI then
				local e = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 1 }, hs)
				txt(e, "Nothing calculated yet.", 9, "hint", 8, 8, 200, 20)
			end
		end
		drawHist()
		hisB.MouseButton1Click:Connect(function() hisOpen() end)
		-- keyboard: only while this window is on screen and the mouse is over it, and never while a text box owns the
		-- keys, so a game action or a rOSAD shortcut keeps its key everywhere else
		local KMAP = {
			[Enum.KeyCode.Return] = "=", [Enum.KeyCode.KeypadEnter] = "=", [Enum.KeyCode.Backspace] = "⌫", [Enum.KeyCode.Escape] = "AC",
			[Enum.KeyCode.Period] = ".", [Enum.KeyCode.KeypadPeriod] = ".", [Enum.KeyCode.Slash] = "÷", [Enum.KeyCode.KeypadDivide] = "÷",
			[Enum.KeyCode.Asterisk] = "×", [Enum.KeyCode.KeypadMultiply] = "×", [Enum.KeyCode.Minus] = "−", [Enum.KeyCode.KeypadMinus] = "−",
			[Enum.KeyCode.Plus] = "+", [Enum.KeyCode.Equals] = "=", [Enum.KeyCode.KeypadPlus] = "+",
			[Enum.KeyCode.LeftParenthesis] = "(", [Enum.KeyCode.RightParenthesis] = ")",
		}
		for i, nm in ipairs({ "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }) do
			KMAP[Enum.KeyCode[nm]] = tostring(i - 1)
			KMAP[Enum.KeyCode["Keypad" .. nm]] = tostring(i - 1)
		end
		-- with Shift held the keyboard sends the digit's key, so ( ) x % ^ ! + have to be read from it
		local SHIFTED = { [Enum.KeyCode.Nine] = "(", [Enum.KeyCode.Zero] = ")", [Enum.KeyCode.Eight] = "×", [Enum.KeyCode.Five] = "%", [Enum.KeyCode.Six] = "x^y", [Enum.KeyCode.One] = "n!", [Enum.KeyCode.Equals] = "+" }
		ctx.connect("utilCalcKeys", S.UserInputService.InputBegan, function(i, typing)
			if typing or not CV.win.Visible or not S.mouseIn(CV.frame) then return end
			if S.UserInputService:GetFocusedTextBox() then return end
local UIS = S.UserInputService
			local shift = UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
			local k = shift and SHIFTED[i.KeyCode] or (not shift and KMAP[i.KeyCode])
			if k then press(k) end
		end)
		draw()
	end

	function U.openTime(tab)
		if not TT then
			local ok, e = pcall(buildTime)
			if not ok then return ctx.notify("Time Tools: " .. tostring(e)) end
		end
		TT.show()
		if tab then selTab(tab) end
	end
	function U.openCalc()
		if not CV then
			local ok, e = pcall(buildCalc)
			if not ok then return ctx.notify("Calculator: " .. tostring(e)) end
		end
		CV.show()
	end

	-- the effects list and the island: one hook for "is it on", one for the value next to its name
	function ui.utilOn(key)
		if key == "timer" then return tmr.state == "running" or tmr.state == "paused" end
		if key == "stopwatch" then return sw.run or sw.base > 0 end
		return false
	end
	function ui.utilLine(key)
		if key == "timer" then return fmtLeft(tmrLeft()) end
		if key == "stopwatch" then return fmtSw(swNow()) end
		return ""
	end
	ui.actClick = ui.actClick or {}
	ui.actClick.timer = function() U.openTime("Timer") end
	ui.actClick.stopwatch = function() U.openTime("Stopwatch") end

	-- dynamic island: one pill at the top centre. What it shows and how is chosen in Time Tools > Island (and Preferences). Each value is cfg.mod.isl*,
	-- which has a default for every key (filled in only when missing) and is never cleared, so the choices stay across reloads and updates.
	-- The timer and the stopwatch can be switched on in it; they always stay in Active effects too.
	local isl, islShown, islBg
	local ISO = {} -- the island's own time format for its city clocks
	local function bgOf() return math.clamp(tonumber(cfg.mod.islAlpha) or 0.12, 0, 1) end
	local function islShow(v)
		if islShown == v then return end
		islShown = v
		if v then
			isl.Visible = true
			tw(isl, { BackgroundTransparency = bgOf(), TextTransparency = 0 }, 0.16)
		else
			tw(isl, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.1)
			task.delay(0.25, function() if isl and not islShown then isl.Visible = false end end)
		end
	end
	-- SEGMENTED ISLAND (New UI): icon | main time | date + day | UTC | city, with divider lines. A running timer (green) or stopwatch (red) takes the main place.
	-- islSegs() = what to show, as plain data. The pill is rebuilt only when its shape changes (a segment, a text length, the size); every other tick only sets label texts.
	-- Too wide for the screen: segments leave from the right until it fits, down to the compact pill (icon + main time).
	local I = { H = 42, MARGIN = 170 } -- MARGIN: px kept free on each side for Roblox's own topbar buttons
	local function clockText(h, m, s, h24, secs) -- "10:24", "PM"
		local ap = ""
		if not h24 then ap, h = h >= 12 and "PM" or "AM", (h + 11) % 12 + 1 end
		return (secs and "%02d:%02d:%02d" or "%02d:%02d"):format(h, m, s), ap
	end
	local function islTool() -- which tool owns the main place: a running one first, then a paused one; the second result is the other active tool
		local M = cfg.mod
		local t = M.islTimer and ui.utilOn("timer") and tmr.state or nil
		local s = M.islSw and ui.utilOn("stopwatch") and (sw.run and "running" or "paused") or nil
		if t and (t == "running" or s ~= "running") then return "timer", s and "stopwatch", t end
		if s then return "stopwatch", t and "timer", s end
	end
	local function islSegs(now)
		local M, out, d = cfg.mod, {}, os.date("*t", now)
		local tool, other, st = islTool()
		if tool then
			out[1] = { main = true, icon = tool == "timer" and "clock" or "stopwatch", text = ui.utilLine(tool), tag = (tool == "timer" and "Timer" or "Stopwatch") .. (st == "paused" and " paused" or ""),
				tint = tool == "timer" and ST.timer or ST.stopw, lit = tool == "timer", live = st == "running", frac = tool == "timer" and tmr.total > 0 and math.clamp(tmrLeft() / tmr.total, 0, 1) or nil }
		elseif M.islClock then
			local t, ap = clockText(d.hour, d.min, d.sec, M.isl24, M.islSecs)
			out[1] = { main = true, icon = "clock", text = t, ap = ap }
		end
		if other then out[#out + 1] = { icon = other == "timer" and "clock" or "stopwatch", top = other == "timer" and "Timer" or "Stopwatch", text = ui.utilLine(other) } end
		if M.islDate or M.islWeek then
			local day = os.date(M.islWeekLong and "%A" or "%a", now)
			local date = M.islDateFmt == 2 and os.date("%b ", now) .. d.day .. ", " .. d.year or d.day .. os.date(" %b ", now) .. d.year
			out[#out + 1] = { icon = "calendar", text = M.islDate and date or day, sub = M.islDate and M.islWeek and day or nil }
		end
		if M.islUtc then
			local u = os.date("!*t", now)
			local t, ap = clockText(u.hour, u.min, u.sec, M.isl24, false)
			out[#out + 1] = { icon = "globe", top = "UTC", text = t .. (ap ~= "" and " " .. ap or "") }
		end
		if M.islZone then
			ISO.h24, ISO.secs = M.isl24, false
			local n = 0
			for i = 1, math.clamp(tonumber(M.islZoneN) or 1, 1, 3) do
				local z = ZONES[CF.zones[i] or 0] -- read from the saved list, so it shows before the clock window was ever opened
				if z then n = n + 1; out[#out + 1] = { icon = "pin", top = z[1], text = (zoneText(z, now, ISO)) } end
			end
			if n == 0 then out[#out + 1] = { icon = "pin", top = "Time zone", text = "Pick a city" } end -- a click opens Time Tools, where Zones adds one
		end
		if M.islFps and ui.fpsTxt and ui.fpsTxt ~= "" then out[#out + 1] = { icon = "bars", top = "FPS / ping", text = ui.fpsTxt } end
		return out
	end
	local function shape(x, y, w, h, r, p, key, line) -- icon part: a fill, or only an outline when line is its thickness
		local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, BackgroundTransparency = line and 1 or 0, Interactable = false }, p)
		if r then new("UICorner", { CornerRadius = UDim.new(0, r) }, f) end
		if line then paint(new("UIStroke", { Thickness = line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f), "Color", key) else paint(f, "BackgroundColor3", key) end
		return f
	end
	local function islIcon(kind, p, x, y, s, key) -- drawn from frames: no image asset to load or lose
		local b = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Interactable = false }, p)
		local c, t = s / 2, s >= 18 and 1.5 or 1.2
		if kind == "clock" or kind == "stopwatch" then
			local d = kind == "clock" and s - 3 or s - 5
			local cy = s - 1.5 - d / 2
			shape(c - d / 2, cy - d / 2, d, d, d, b, key, t)
			shape(c - t / 2, cy - d * 0.3, t, d * 0.3 + t / 2, nil, b, key)
			shape(c - t / 2, cy - t / 2, d * 0.26, t, nil, b, key)
			if kind == "stopwatch" then shape(c - 2.5, 0, 5, 1.5, nil, b, key) end
		elseif kind == "calendar" then
			shape(1.5, 3, s - 3, s - 4.5, 2, b, key, t)
			shape(1.5, s * 0.4, s - 3, t, nil, b, key)
			shape(s * 0.3, 0, t, 3, nil, b, key); shape(s * 0.7 - t, 0, t, 3, nil, b, key)
			for i = 0, 2 do for j = 0, 1 do shape(s * 0.27 + i * s * 0.19, s * 0.55 + j * s * 0.19, 1.5, 1.5, nil, b, key) end end
		elseif kind == "globe" then
			local d = s - 3
			shape(1.5, 1.5, d, d, d, b, key, t)
			shape(c - d * 0.21, 1.5, d * 0.42, d, d, b, key, 1)
			shape(1.5, c - 0.5, d, 1, nil, b, key)
		elseif kind == "pin" then
			local d = s * 0.6
			shape(c - d / 2, 1.5, d, d, d, b, key, t)
			shape(c - 1.5, d / 2, 3, 3, 2, b, key)
			for _, q in ipairs({ -1, 1 }) do -- the tip: two lines that meet under the ring
				local l = shape(c + q * s * 0.14, s * 0.74, t, s * 0.52, nil, b, key)
				l.AnchorPoint, l.Rotation = Vector2.new(0.5, 0.5), q * 31
			end
		else
			for i = 1, 3 do shape(s * 0.12 + (i - 1) * s * 0.3, s - 2 - i * s * 0.25, s * 0.17, i * s * 0.25, nil, b, key) end
		end
	end
	local function wide(str, size, font) -- digits measured as one width, so a ticking clock never resizes the pill
		return math.ceil(S.TextService:GetTextSize((str:gsub("%d", "0")), size, font, Vector2.new(2000, 100)).X) + 3
	end
	local function islBuild(segs, sig) -- draws the segments, returns the width
		clear(I.row)
		I.lab, I.sig = {}, sig
		local x, H, bold = 0, I.H, cfg.mod.islBold ~= false and FONT_B or FONT
		local function lab(str, size, font, key, lx, y, w, h)
			local l = new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Text = str, TextSize = size, Font = font, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(lx, y), Size = UDim2.fromOffset(w, h), Interactable = false }, I.row)
			if typeof(key) == "Color3" then l.TextColor3 = key else paint(l, "TextColor3", key) end -- a state colour is not a theme key: painting it would turn it white on the next theme change
			return l
		end
		local function divider()
			local v = shape(x, 10, 1, H - 20, nil, I.row, "edge")
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, v)
			x = x + 1
		end
		for i, s in ipairs(segs) do
			if i > 1 then divider() end
			if s.main then
				islIcon(s.icon, I.row, x + 16, H / 2 - 10, 20, "text")
				x = x + 48
				divider()
				x = x + 16
				local w = wide(s.text, 22, bold)
				I.lab[i] = lab(s.text, 22, bold, s.lit and s.tint or "text", x, 0, w, H)
				x = x + w
				if (s.ap or "") ~= "" then
					local aw = wide(s.ap, 12, FONT)
					lab(s.ap, 12, FONT, "sub", x + 4, 4, aw, H)
					x = x + 4 + aw
				end
				if s.tag then
					local tw_ = wide(s.tag, 11, FONT_B) + 16
					local p = new("Frame", { Position = UDim2.fromOffset(x + 10, H / 2 - 9), Size = UDim2.fromOffset(tw_, 18), BackgroundColor3 = s.tint, BackgroundTransparency = 0.88, BorderSizePixel = 0, Interactable = false }, I.row)
					new("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
					new("UIStroke", { Thickness = 1, Color = s.tint, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
					local l = lab(s.tag, 11, FONT_B, s.tint, x + 10, H / 2 - 9, tw_, 18)
					l.TextXAlignment = Enum.TextXAlignment.Center
					x = x + 10 + tw_
				end
				x = x + 16
			else
				islIcon(s.icon, I.row, x + 14, H / 2 - 8, 16, "sub")
				x = x + 40
				local w = wide(s.text, 14, FONT_B)
				local a = s.top or s.sub
				if a then w = math.max(w, wide(a, 11, FONT)) end
				if s.top then lab(s.top, 11, FONT, "sub", x, 6, w, 13) elseif s.sub then lab(s.sub, 11, FONT, "sub", x, 23, w, 13) end
				I.lab[i] = lab(s.text, 14, FONT_B, "text", x, not a and 0 or s.top and 19 or 6, w, a and 17 or H)
				x = x + w + 14
			end
		end
		return x
	end
	local function islMake()
		local b = new("TextButton", { Name = "UtilIsland", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -70), Size = UDim2.fromOffset(200, I.H), BackgroundTransparency = bgOf(),
			BorderSizePixel = 0, AutoButtonColor = false, Text = "", Visible = false, ZIndex = 46 }, gui)
		paint(b, "BackgroundColor3", "panel")
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
		S.glass(b)
		I.line = new("UIStroke", { Thickness = 1, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		paint(I.line, "Color", "edge")
		I.halo = S.halo(b, I.H / 2)
		I.halo.still = true -- on screen during play: nothing that keeps moving
		I.row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Interactable = false }, b)
		-- time left of the timer, along the flat part of the bottom edge
		I.track = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, I.H / 2, 1, 0), Size = UDim2.new(1, -I.H, 0, 2), BackgroundTransparency = 1, Visible = false, Interactable = false }, b)
		I.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Interactable = false }, I.track)
		I.scale = new("UIScale", {}, b)
		local function press(v) tw(I.scale, { Scale = I.k * v }, 0.06) end
		b.MouseButton1Down:Connect(function() press(0.97) end)
		b.MouseButton1Up:Connect(function() press(1) end)
		b.MouseLeave:Connect(function() press(1) end)
		S.hover(b, function(on) local a = bgOf(); tw(b, { BackgroundTransparency = on and math.max(0, a - 0.08) or a }, 0.1) end)
		b.MouseButton1Click:Connect(function() local t = islTool(); U.openTime(t == "timer" and "Timer" or t == "stopwatch" and "Stopwatch" or "Clock") end)
		I.b = b
	end
	local function islVisible(v) -- slides in from the top edge and back
		if I.shown == v then return end
		I.shown = v
		if v then I.b.Visible = true end
		tw(I.b, { Position = UDim2.new(0.5, 0, 0, v and 8 or -70) }, 0.3)
		if not v then task.delay(dur(0.3) + 0.05, function() if not I.shown then I.b.Visible = false end end) end
	end
	local function islNew(now)
		local segs = cfg.mod.islOn ~= false and islSegs(now) or {}
		if #segs == 0 then if I.b then islVisible(false) end return end
		if not I.b then islMake() end
		local k = math.clamp((tonumber(cfg.mod.islSize) or 10) / 10, 0.8, 1.6)
		if I.k ~= k then I.k = k; I.scale.Scale = k end
		local vx = workspace.CurrentCamera.ViewportSize.X
		local p = { k, vx, tostring(cfg.mod.islBold) }
		for _, s in ipairs(segs) do p[#p + 1] = s.icon .. (s.text:gsub("%d", "0")) .. (s.top or s.sub or "") .. (s.tag or "") .. (s.ap or "") end
		local sig = table.concat(p, "|")
		if sig ~= I.sig then
			local w = islBuild(segs, sig)
			while #segs > 1 and w * k > vx - 2 * I.MARGIN do table.remove(segs); w = islBuild(segs, sig) end
			local size = UDim2.fromOffset(w, I.H)
			if I.shown then tw(I.b, { Size = size }, 0.16) else I.b.Size = size end
		end
		for i, l in pairs(I.lab) do if l.Text ~= segs[i].text then l.Text = segs[i].text end end
		local m = segs[1]
		local tint, bg = m.tint, bgOf()
		local look = tostring(tint) .. tostring(m.live) .. bg
		if I.look ~= look then -- state change: idle / timer / stopwatch, running / paused
			I.look = look
			if tint then I.fill.BackgroundColor3 = tint end
			I.line.Enabled = bg < 1
			I.halo.color, I.halo.glow, I.halo.on = tint, m.live == true, bg < 1 -- idle and paused: only the shadow
			I.halo.sync()
			tw(I.b, { BackgroundTransparency = bg }, 0.1)
		end
		I.track.Visible = m.frac ~= nil
		if m.frac then I.fill.Size = UDim2.fromScale(m.frac, 1) end
		islVisible(true)
	end
	islandTick = function()
		local M = cfg.mod
		if NEWUI then return islNew(os.time()) end
		if M.islOn == false then if isl and islShown then islShow(false) end return end
		local now = os.time()
		local parts = {}
		if M.islClock ~= false then
			local d = os.date("*t", now)
			local h, ap = d.hour, ""
			if not M.isl24 then
				ap = h >= 12 and " PM" or " AM"
				h = h % 12
				if h == 0 then h = 12 end
			end
			local t = (M.islSecs and "%02d:%02d:%02d" or "%02d:%02d"):format(h, d.min, d.sec) .. ap
			parts[#parts + 1] = M.islBold ~= false and ("<b>" .. t .. "</b>") or t
		end
		if M.islWeek then parts[#parts + 1] = os.date(M.islWeekLong and "%A" or "%a", now) end
		if M.islDate then parts[#parts + 1] = os.date(M.islDateFmt == 2 and "%m/%d/%Y" or "%d/%m/%Y", now) end
		if M.islUtc then parts[#parts + 1] = "UTC " .. os.date("!%H:%M", now) end
		if M.islZone then
			ISO.h24, ISO.secs = M.isl24, M.islSecs
			for i = 1, math.clamp(tonumber(M.islZoneN) or 1, 1, 3) do
				local z = ZONES[CF.zones[i] or 0] -- read from the saved list, so it shows before the clock window was ever opened
				if z then parts[#parts + 1] = z[1] .. " " .. zoneText(z, now, ISO) end
			end
		end
		if M.islTimer and ui.utilOn("timer") then parts[#parts + 1] = "Timer " .. fmtLeft(tmrLeft()) end
		if M.islSw and ui.utilOn("stopwatch") then parts[#parts + 1] = "Stopwatch " .. fmtSw(swNow()) end
		if M.islFps and ui.fpsTxt and ui.fpsTxt ~= "" then parts[#parts + 1] = ui.fpsTxt end
		local s = #parts > 0 and table.concat(parts, "   " .. tostring(M.islSep or "·") .. "   ") or ""
		if s == "" then if isl and islShown then islShow(false) end return end
		if not isl then
			isl = new("TextButton", { Name = "UtilIsland", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
				AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
				AutoButtonColor = false, RichText = true, Font = FONT, TextSize = fs(10), Text = "", TextTransparency = 1,
				TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 46 }, gui)
			paint(isl, "BackgroundColor3", "bar"); paint(isl, "TextColor3", "text")
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, isl)

			new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, isl)
			S.hover(isl, function(on) local b = bgOf(); tw(isl, { BackgroundTransparency = on and math.max(0, b - 0.08) or b }, 0.1) end)
			isl.MouseButton1Click:Connect(function() U.openTime("Clock") end)
		end
		local sz = fs(tonumber(M.islSize) or 10)
		if isl.TextSize ~= sz then isl.TextSize = sz end
		local bg = bgOf()
		if islBg ~= bg then
			islBg = bg
			if islShown then tw(isl, { BackgroundTransparency = bg }, 0.1) end
		end
		if isl.Text ~= s then isl.Text = s end
		if not islShown then islShow(true) end
	end
	ui.islandRefresh = islandTick

	-- ;timer 500 / 5m / 5m30 / 50m30s / 1h30m30. A number takes the unit that follows it; a number with no unit is seconds,
	-- which is what makes "5m30" five minutes and thirty seconds (and "1h30m30" one hour, thirty minutes, thirty seconds).
	local function parseDur(s)
		s = tostring(s or ""):lower():gsub("%s+", "")
		if s == "" then return nil end
		local total, i = 0, 1
		while i <= #s do
			local num, nxt = s:match("^(%d+%.?%d*)()", i)
			if not num then return nil end
			i = nxt
			local u, mult = s:sub(i, i), 1
			if u == "h" then mult = 3600 elseif u == "m" then mult = 60 end
			if u == "h" or u == "m" or u == "s" then i = i + 1 end
			total = total + tonumber(num) * mult
		end
		return total > 0 and math.floor(total + 0.5) or nil
	end
	local function cmd(names, args, desc, tags, run)
		ctx.register(function() return { names = names, args = args, desc = desc, tags = tags, run = run } end)
	end
	cmd({ "timer" }, "[duration]", "Countdown: ;timer 500 (seconds), ;timer 5m, ;timer 5m30, ;timer 1h30m30. No time opens the window", "countdown clock alarm time minutes hours seconds", function(a)
		if not a then return U.openTime("Timer") end
		local t = parseDur(a)
		if not t then return ctx.notify("Timer: bad time, try 500, 5m, 5m30 or 1h30m30") end
		tmrStart(t)
		U.openTime("Timer")
	end)
	cmd({ "stoptimer" }, "", "Stop the countdown and clear it (right click its line in Active effects does the same)", "timer countdown stop cancel", function()
		tmr.state, tmr.left = "idle", 0
		tmrSync()
		tmrUI()
	end)
	cmd({ "sw", "stopwatch" }, "", "Open the stopwatch window (Start, Lap, Reset)", "stopwatch lap timer time", function() U.openTime("Stopwatch") end)
	cmd({ "stopstopwatch" }, "", "Stop the stopwatch and clear the laps", "stopwatch lap stop reset", function()
		sw.run, sw.base, sw.prev, sw.laps, sw.at = false, 0, 0, {}, 0
		if sw.big then sw.big.Text = "00:00:00.00" end
		if drawLaps then drawLaps() end
		if swUI then swUI() end
	end)
	cmd({ "clock" }, "", "Open the clock window", "time clock date", function() U.openTime("Clock") end)
	cmd({ "calc", "calculator" }, "", "Open the calculator window", "math arithmetic calculate sum", function() U.openCalc() end)

	-- one step for the window, the effects list and the island. The timer ticks always, so it still finishes and sounds with
	-- its window closed; the clock and the big stopwatch readout only while the window is on screen.
	local acc = 0
	step = function(dt)
		acc = acc + dt
		if acc >= 0.1 then
			acc = 0
			if clkTick then clkTick() end
		end
		if tmrTick then tmrTick() end
		if TT and TT.win.Visible and sw.big then
			sw.big.Text = fmtSw(swNow())
			if NEWUI then sw.big.TextColor3 = sw.run and ST.stopw or col("text") end
		end
		if islandTick then islandTick() end
	end
	startLoop() -- one loop from load: a timer must end even when nothing is on screen

	clkTick = function()
		if not clk.big then return end
		local now = os.time()
		local d = os.date("*t", now)
		local h, ap = d.hour, ""
		if not CF.h24 then
			ap = h >= 12 and " PM" or " AM"
			h = h % 12
			if h == 0 then h = 12 end
		end
		clk.big.Text = ((CF.secs and "%02d:%02d:%02d" or "%02d:%02d"):format(h, d.min, d.sec)) .. ap
		local p = {}
		if CF.weekOn then p[#p + 1] = os.date("%A", now) end
		if CF.dateOn then p[#p + 1] = os.date(CF.fmt == 2 and "%m/%d/%Y" or "%d/%m/%Y", now) end
		if CF.utcOn then p[#p + 1] = "UTC " .. os.date("!%H:%M", now) end
		local ok, zn = pcall(os.date, "%Z", now)
		if ok and type(zn) == "string" and zn ~= "" and zn ~= "UTC" then p[#p + 1] = zn end -- no name is better than a wrong one
		clk.face.Visible = CF.analog
		clk.big.Visible = not CF.analog
		clk.sub.Position = UDim2.fromOffset(8, NEWUI and (CF.analog and 157 or 104) or CF.analog and 188 or 128)
		clk.sub.Text = table.concat(p, "   ·   ")
		-- every added city: its own offset and daylight rule, worked out from UTC and the device offset
		if clk.zrows and #clk.zrows > 0 then
for _, row in ipairs(clk.zrows) do
				local tx, off, ds = zoneText(row.z, now)
				row.t.Text = tx
				row.o.Text = CF.wOff and offStr(off) or ""
				row.d.Text = CF.wDate and ds or ""
				local hr = os.date("!*t", now + off * 60).hour
				local day = hr >= 6 and hr < 18
				if row.day ~= day then row.day = day; row.n.BackgroundTransparency = day and 0 or 0.75 end -- night = dim dot
				if row.dd ~= CF.wDate then row.dd = CF.wDate; row.t.Position = UDim2.fromOffset(188, CF.wDate and 3 or 8) end -- the date takes the second line
			end
		end
		local function place(hand, ang, len)
			local a = math.rad(ang)
			hand.Rotation = ang
			hand.Position = UDim2.fromOffset(75 + math.sin(a) * len / 2, 75 - math.cos(a) * len / 2)
		end
		place(clk.hour, (d.hour % 12) * 30 + d.min * 0.5, 38)
		place(clk.minH, d.min * 6 + d.sec * 0.1, 54)
		clk.secH.Visible = CF.handSec
		place(clk.secH, d.sec * 6, 60)
	end
end
-- [/UTIL]

-- [EMOTES]
-- Any emote from Roblox's catalog, owned or not. How: the emote is added to your own HumanoidDescription (on this client only), then
-- Humanoid:PlayEmote plays it. Animations on your own character replicate, so other players see it too.
do
	local CF, U = cfg.util, ui.util
	if type(CF.emotes) ~= "table" then CF.emotes = {} end -- favorites: { { id = , name = }, ... }
	local cur, gen = nil, 0 -- the track that plays; a newer emote cancels an older one that still loads

	local function stop()
		gen = gen + 1
		local t = cur
		cur = nil
		state.active.emoting = nil
		if ctx.dropEmote then ctx.dropEmote() end
		if t then pcall(function() t:Stop(0.15) end) end
	end
	local function play(id, name)
		stop()
		local my, h = gen, ctx.hum()
		local an = h and h:FindFirstChildOfClass("Animator")
		if not an then return ctx.notify("Emote: your character is not ready yet") end
		if h.RigType ~= Enum.HumanoidRigType.R15 then return ctx.notify("Emotes need an R15 character, yours is R6") end
		local animate, key, got = h.Parent:FindFirstChild("Animate"), "KL" .. id, nil
		local c = an.AnimationPlayed:Connect(function(t) -- PlayEmote does not hand out its track. The game's own idle / walk animations sit inside Animate
			if not (animate and t.Animation and t.Animation:IsDescendantOf(animate)) then got = t end
		end)
		local ok, played = pcall(function()
			local d = h:FindFirstChildOfClass("HumanoidDescription") or new("HumanoidDescription", {}, h)
			if not d:GetEmotes()[key] then d:AddEmote(key, id) end
			return h:PlayEmote(key)
		end)
		c:Disconnect()
		if not (ok and played) then -- you are moving, or the game has its own animation script: play it without asking that script
			got = nil
			pcall(function()
				local a = game:GetObjects("rbxassetid://" .. id)[1]
				if not a:IsA("Animation") then a = a:FindFirstChildWhichIsA("Animation", true) end
				local t = an:LoadAnimation(a)
				if my ~= gen then return end
				t.Priority = Enum.AnimationPriority.Action
				t:Play(0.1)
				got = t
			end)
			if my == gen and not got then return ctx.notify("Could not play " .. (name or id) .. ". Stand still and try again") end
		end
		if my ~= gen then -- stopped, or another emote was picked, while this one loaded
			if got and got ~= cur then pcall(function() got:Stop(0) end) end
			return
		end
		if not got then return end
		cur = got
		state.active.emoting = true
		state.val = state.val or {}
		state.val.emoting = name or got.Name
		got.Stopped:Connect(function()
			task.wait(0.1) -- ;keepemotes plays it again at once when walking cut it off
			if cur == got and not got.IsPlaying then cur, state.active.emoting = nil, nil end
		end)
	end
	local function search(q)
		local p = CatalogSearchParams.new()
		p.SearchKeyword = q
		p.AssetTypes = { Enum.AvatarAssetType.EmoteAnimation }
		return S.AvatarEditorService:SearchCatalog(p)
	end
	local function favAt(id) for i, f in ipairs(CF.emotes) do if f.id == id then return i end end end

	local EW
	local function build()
		local W, H, tab, tok = 340, 460, "cat", 0
		EW = U.mkWin("emotes", "Emotes", W, H, 0, -15, U.icons[3])
		local body = EW.body
		local box = input(body, "search emotes…", 12, 10, W - 24, 28, 10)
		local refresh, catB, favB
		local function pick(t)
			tab = t
			setFill(catB, t == "cat" and "ctrlOn" or "btnFill", t == "cat" and BTN_ON or BTN_OFF)
			setFill(favB, t == "fav" and "ctrlOn" or "btnFill", t == "fav" and BTN_ON or BTN_OFF)
			refresh()
		end
		catB = btn(body, "Catalog", 12, 46, 100, 26, "btnFill", BTN_OFF, function() pick("cat") end)
		favB = btn(body, "Favorites", 120, 46, 100, 26, "btnFill", BTN_OFF, function() pick("fav") end)
		btn(body, "Stop", 228, 46, 100, 26, "danger", nil, stop)
		local list = scroller(body, 12, 80, W - 18, H - 39 - 90)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local function row(id, name, by)
			local b = new("TextButton", { Size = UDim2.new(1, -8, 0, 46), BackgroundTransparency = S.opx(0.88), BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = nx() }, list)
			paint(b, "BackgroundColor3", "row")
			new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
			new("ImageLabel", { Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Image = thumb("Asset", id, 150) }, b)
			txt(b, name, 10, "text", 54, by and 7 or 14, W - 120, 18, { TextTruncate = Enum.TextTruncate.AtEnd })
			if by then txt(b, by, 8, "hint", 54, 25, W - 120, 14, { TextTruncate = Enum.TextTruncate.AtEnd }) end
			btn(b, favAt(id) and "★" or "☆", W - 62, 10, 28, 26, "ghost", nil, function(s)
				local i = favAt(id)
				if i then table.remove(CF.emotes, i) else CF.emotes[#CF.emotes + 1] = { id = id, name = name } end
				save()
				if tab == "fav" then refresh() else s.Text = i and "☆" or "★" end
			end, 14)
			S.hover(b, function(v) tw(b, { BackgroundTransparency = S.opx(v and 0.78 or 0.88) }, 0.1) end)
			b.MouseButton1Click:Connect(function() play(id, name) end)
		end
		refresh = function()
			tok = tok + 1
			local my, q = tok, box.Text:match("^%s*(.-)%s*$")
			clear(list)
			list.CanvasPosition = Vector2.zero
			if tab == "fav" then
				for _, f in ipairs(CF.emotes) do if f.name:lower():find(q:lower(), 1, true) then row(f.id, f.name) end end
				if #list:GetChildren() == 1 then empty(list, #CF.emotes == 0 and "No favorites yet. Click the star next to an emote." or "No favorite with that name.") end
				return
			end
			empty(list, "Searching…")
			task.spawn(function()
				local ok, pages = pcall(search, q)
				if my ~= tok then return end
				clear(list)
				if not ok then return empty(list, "Roblox's catalog did not answer. Try again in a moment.") end
				local function draw()
					for _, e in ipairs(pages:GetCurrentPage()) do row(e.Id, e.Name, e.CreatorName) end
					if pages.IsFinished then return end
					local more
					more = btn(list, "Show more", 0, 0, W - 26, 28, "btnFill", BTN_OFF, function()
						more.Active = false
						local went = pcall(pages.AdvanceToNextPageAsync, pages)
						if my ~= tok then return end
						if not went then more.Active = true; return ctx.notify("Roblox's catalog did not answer. Try again in a moment") end
						more:Destroy()
						draw()
					end)
					more.LayoutOrder = nx()
				end
				draw()
				if #list:GetChildren() == 1 then empty(list, "No emote found.") end
			end)
		end
		box:GetPropertyChangedSignal("Text"):Connect(function() -- search once you stop typing
			tok = tok + 1
			local my = tok
			task.delay(0.4, function() if my == tok and S.alive then refresh() end end)
		end)
		function EW.home() box.Text = ""; pick("fav") end
	end
	function U.openEmotes()
		if not EW then
			local ok, e = pcall(build)
			if not ok then return ctx.notify("Emotes: " .. tostring(e)) end
		end
		EW.home() -- always opens on your favorites
		EW.show()
	end

	ctx.register(function() return { names = { "emote", "emotes" }, args = "[name | id]", tags = "dance animation catalog menu gesture free",
		desc = "Play any catalog emote, owned or not: your favorites first, then the first search result. No name opens the menu", run = function(...)
			local q = table.concat({ ... }, " ")
			if q == "" then return U.openEmotes() end
			local id = q:match("^%d%d%d%d%d%d%d+$") or q:match("catalog/(%d+)") -- shorter numbers are names ("67")
			if id then return task.spawn(play, tonumber(id)) end
			local l, hit, rank = q:lower(), nil, 4
			for _, f in ipairs(CF.emotes) do
				local n = f.name:lower()
				local r = n == l and 1 or n:sub(1, #l) == l and 2 or n:find(l, 1, true) and 3 or 4
				if r < rank then hit, rank = f, r end
			end
			if hit then return task.spawn(play, hit.id, hit.name) end
			stop()
			local my = gen
			task.spawn(function()
				local ok, pages = pcall(search, q)
				if my ~= gen then return end -- ;unemote or another emote while it searched
				local e = ok and pages:GetCurrentPage()[1]
				if not e then return ctx.notify(ok and "No emote found for " .. q or "Roblox's catalog did not answer. Try again in a moment") end
				ctx.notify("Emote: " .. e.Name)
				play(e.Id, e.Name)
			end)
		end } end)
	ctx.register(function() return { names = { "unemote", "stopemote" }, args = "", desc = "Stop the emote", tags = "dance animation stop", run = stop } end)
end
-- [/EMOTES]

-- [PG_UTIL]
-- Utilities: the launcher for the three floating windows above. Three cards, nothing else, so the page costs nothing.
-- Goal: one place to open Time Tools, the Calculator and Emotes. The windows keep their own state, so leaving this page never
-- stops a running timer or loses a lap.
ui.lazy("Utilities", function()
	local pg = flow("Utilities", "Floating tools that keep running while the panel is closed")
	if not NEWUI then fhdr(pg, "Utilities") end
	local W = L.FW
	local HELP = ";timer 5m, ;timer 1h30m30, ;stopwatch, ;clock, ;calc and ;emote open these from the command bar. The windows float over the game and over this panel, keep their own position and minimise state, and need no relay and no login: the clock reads your device time and the calculator only does arithmetic. A running timer or stopwatch also shows in Active effects and in the pill at the top of the screen."
	if NEWUI then
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 260), BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
		local TW = math.floor((W - 12) / 2)
		local function tile(title, sub, open, i)
			local c = fr(row, (i - 1) % 2 * (TW + 12), i > 2 and 136 or 0, TW, 124, "row", 0.6, ST.rPane, "edge", 1, 0.8)
			S.lit(c)
			local ic = new("Frame", { Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 }, c)
			ui.util.icons[i](ic) -- the same mark the window itself carries
			txt(c, title, 13, "text", 42, 13, TW - 60, 22, { Font = FONT_B })
			txt(c, sub, 9, "sub", 16, 44, TW - 32, 32, { TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
			btn(c, "Open", 16, 82, TW - 32, 30, "btnFill", BTN_OFF, open, 9)
		end
		tile("Time Tools", "Clock, countdown timer and stopwatch in one window.", function() local ok, e = pcall(ui.util.openTime); if not ok then ctx.notify("Time Tools: " .. tostring(e)) end end, 1)
		tile("Calculator", "Standard and scientific calculator with memory and history.", function() local ok, e = pcall(ui.util.openCalc); if not ok then ctx.notify("Calculator: " .. tostring(e)) end end, 2)
		tile("Emotes", "Play any emote from Roblox's catalog, with search and favorites.", ui.util.openEmotes, 3)
		local note = fr(pg, 0, 0, W, 76, "ctrlOff", 0.55, ST.rCtrl, "edge", 1, 0.8)
		note.Size, note.LayoutOrder = UDim2.new(1, 0, 0, 76), nx()
		txt(note, HELP, 9, "sub", 14, 10, W - 28, 56, { TextWrapped = true })
	else
		local function launch(title, sub, open)
			local c = fr(pg, 0, 0, W, 64, "row", 0.9, 8, "edge", 1, 0.55)
			c.Size, c.LayoutOrder = UDim2.new(1, 0, 0, 64), nx()
			txt(c, title, 12, "text", 16, 12, W - 130, 20, { Font = FONT_B })
			txt(c, sub, 9, "sub", 16, 34, W - 130, 18, { TextTruncate = Enum.TextTruncate.AtEnd })
			btn(c, "Open", W - 100, 18, 84, 28, "primary", nil, open)
		end
		launch("Time Tools", "Clock, countdown timer and stopwatch in one window.", function() local ok, e = pcall(ui.util.openTime); if not ok then ctx.notify("Time Tools: " .. tostring(e)) end end)
		launch("Calculator", "Standard and scientific calculator with memory and history.", function() local ok, e = pcall(ui.util.openCalc); if not ok then ctx.notify("Calculator: " .. tostring(e)) end end)
		launch("Emotes", "Play any emote from Roblox's catalog, with search and favorites.", ui.util.openEmotes)
		txt(pg, HELP, 9, "sub", 0, 0, W, 84, { TextWrapped = true, LayoutOrder = nx() })
	end
end)
-- [/PG_UTIL]

-- [PG_KEYS]
ui.lazy("Keybinds", function() -- built on first open, not at execute
	local pg = flow("Keybinds", "Click a key, then press the new one")
	-- two tiles side by side: caption + keycap (click the keycap, then press the new key)
	local function keyTile(row, x, cap, key)
		local TW, t = math.floor((L.IW - 56) / 2), nil
		if NEWUI then t = frow(pg, cap, 110) else -- New UI: a settings row like every other one
			t = fr(row, x, 0, TW, 54, "row", 0.9, 5, "edge", 1, 0.6)
			txt(t, cap, 9, "dim", 12, 8, 200, 12, { Font = FONT_B })
			txt(t, "click, then press a key", 9, "hint", 130, 28, 106, 14)
		end
		return btn(t, "", NEWUI and 0 or 12, NEWUI and -2 or 24, 110, NEWUI and 27 or 23, "ctrlOff", BTN_OFF, function(b)
			if S.capBtn and S.capBtn ~= b and S.capBtn.Parent then setFill(S.capBtn, "ctrlOff", BTN_OFF) end -- arming one keycap disarms the other
			S.capBtn = b
			b.Text = "press a key..."
			setFill(b, "ctrlOn", BTN_ON) -- colored only while it waits for a key
			S.capture = function(kc)
				setFill(b, "ctrlOff", BTN_OFF)
				if kc ~= Enum.KeyCode.Escape then cfg[key] = kc.Name; save() end
				ui.apply()
			end
		end, 10)
	end
	fhdr(pg, "Hotkeys")
	local hot = not NEWUI and new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
	local barBtn, panelBtn = keyTile(hot, 0, NEWUI and "Command bar" or "COMMAND BAR", "barKey"), keyTile(hot, math.floor((L.IW - 56) / 2) + 8, NEWUI and "Panel" or "PANEL", "panelKey")
	-- experience (universe) ID -> game name, cached in cfg.exp. cb(name) or cb(nil, networkFailed)
	local function expName(id, cb)
		local k = string.format("%d", id)
		if id == game.GameId then return cb(cfg.exp[k] or game.Name) end
		if cfg.exp[k] then return cb(cfg.exp[k]) end
		task.spawn(function()
			local body = ctx.fetch("https://games.roblox.com/v1/games?universeIds=" .. k)
			local ok, n = pcall(function() return S.HttpService:JSONDecode(body).data[1].name end)
			if ok and type(n) == "string" and n ~= "" then
				cfg.exp[k] = n; save(); cb(n)
			else
				cb(nil, body == nil)
			end
		end)
	end
	fhdr(pg, "Keybind tabs")
	local area = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, area)
	local newKey

	-- card = one box per bind; line = a 23px row inside it; rbtn = a button pinned to the row's right edge
	local function card(parent)
		local c = fr(parent, 0, 0, 0, 0, "row", NEWUI and 0.82 or 0.9, NEWUI and ST.rCtrl or 5, "edge", 1, NEWUI and 0.75 or 0.7)
		c.Size, c.AutomaticSize, c.LayoutOrder = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y, nx()
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, c)
		new("UIPadding", { PaddingLeft = UDim.new(0, NEWUI and 12 or 10), PaddingRight = UDim.new(0, NEWUI and 10 or 8), PaddingTop = UDim.new(0, NEWUI and 9 or 7), PaddingBottom = UDim.new(0, NEWUI and 9 or 7) }, c)
		return c
	end
	local function line(parent)
		return new("Frame", { Size = UDim2.new(1, 0, 0, 23), BackgroundTransparency = 1, LayoutOrder = nx() }, parent)
	end
	local function rbtn(parent, str, fromRight, w, cb)
		local b = btn(parent, str, 0, 0, w, 23, nil, nil, cb, 10)
		b.AnchorPoint, b.Position = Vector2.new(1, 0), UDim2.new(1, -fromRight, 0, 0)
		return b
	end
	local CENTER = Enum.TextYAlignment.Center
	-- "Tab name" box: Enter or click away renames (empty or unchanged reverts)
	local function renameRow(cur, set)
		local g = frow(area, "Tab name", 180)
		local nb = input(g, "tab name", 0, 0, 180, 23, 9, "ctrlOff", BTN_OFF, { Text = cur, TextXAlignment = Enum.TextXAlignment.Center })
		nb.FocusLost:Connect(function()
			if not nb.Parent then return end -- page was rebuilt
			local v = nb.Text:match("^%s*(.-)%s*$"):sub(1, 20)
			if v ~= "" and v ~= cur then set(v); save(); ui.refreshKeys() else nb.Text = cur end
		end)
	end

	function ui.refreshKeys()
		barBtn.Text, panelBtn.Text = "[ " .. keyStr(cfg.barKey) .. " ]", "[ " .. keyStr(cfg.panelKey) .. " ]"
		clear(area)
		newKey = nil
		local t = ctx.kbTab()
		if cfg.kbActive ~= "none" and cfg.kbActive ~= "default" and not t then cfg.kbActive = "default" end
		-- tab strip: No Keybinds | Default | custom tabs | +
		local strip = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, area)
		if NEWUI then
			paint(strip, "BackgroundColor3", "ctrlOff"); strip.BackgroundTransparency = 0.55
			new("UICorner", { CornerRadius = UDim.new(0, ST.rCtrl) }, strip)
			paint(new("UIStroke", { Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, strip), "Color", "edge")
			new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, strip)
		end
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, strip)
		local function tabBtn(id, name)
			local on = cfg.kbActive == id
			local b = btn(strip, name, 0, 0, math.max(44, #name * 7 + 20), 23, on and "ctrlOn" or "ctrlOff", on and BTN_ON or BTN_OFF, function()
				cfg.kbActive = id; save(); ui.refreshKeys()
			end)
			b.LayoutOrder = nx()
		end
		tabBtn("none", "No Keybinds"); tabBtn("default", cfg.kbDefName)
		for _, x in ipairs(cfg.kbTabs) do tabBtn(x.id, x.name) end
		btn(strip, "+ New tab", 0, 0, 76, 23, nil, nil, function()
			local n = 1
			local function taken() for _, x in ipairs(cfg.kbTabs) do if x.name == "Tab " .. n then return true end end end
			while taken() do n = n + 1 end
			local nt = { id = S.HttpService:GenerateGUID(false), name = "Tab " .. n, binds = {}, es = false }
			cfg.kbTabs[#cfg.kbTabs + 1] = nt
			cfg.kbActive = nt.id; save(); ui.refreshKeys()
		end, 10).LayoutOrder = nx()

		if cfg.kbActive == "none" then
			txt(area, "Keybinds are off. Pick Default or a tab to use your binds.", 10, "sub", 0, 0, 440, 22, { LayoutOrder = nx() })
			return
		end
		if cfg.kbActive == "default" then
			renameRow(cfg.kbDefName, function(v) cfg.kbDefName = v end)
			txt(area, "Default tab: its binds work in every experience.", 9, "dim", 0, 0, 440, 14, { LayoutOrder = nx() })
		end
		if t then -- custom tab: rename, experience specific option + delete (No Keybinds and Default can't be deleted)
			renameRow(t.name, function(v) t.name = v end)
			seg(frow(area, "Experience specific", 102), 0, { 0, 55 }, 47, { { "On", true }, { "Off", false } }, "es", function() ui.refreshKeys() end, t)
			if t.es then
				local g = frow(area, "Experience ID", 250)
				local idb = input(g, "experience id", 0, 0, 140, 23, 9, "ctrlOff", BTN_OFF, { Text = t.exp and string.format("%d", t.exp) or "", TextXAlignment = Enum.TextXAlignment.Center })
				idb.FocusLost:Connect(function()
					if not idb.Parent then return end
					t.exp = tonumber(idb.Text); save(); ui.refreshKeys()
				end)
				btn(g, "Use current", 146, 0, 104, 23, "btnFill", BTN_OFF, function() t.exp = game.GameId; save(); ui.refreshKeys() end)
				local nm = txt(area, t.exp and "Looking up experience..." or "Type an experience ID to see which game it is.", 10, "sub", 0, 0, 440, 16, { LayoutOrder = nx(), TextTruncate = Enum.TextTruncate.AtEnd })
				if t.exp then
					expName(t.exp, function(n, netFail)
						if not nm.Parent then return end
						nm.Text = n and ("Experience: " .. n) or (netFail and "Couldn't look the experience up (no connection)" or "No experience found with that ID")
					end)
				end
				if t.exp ~= game.GameId then
					txt(area, (t.exp and "Inactive here: this tab only works in the experience above." or "Inactive here: no experience ID set."), 9, "dim", 0, 0, 440, 16, { LayoutOrder = nx() })
				end
			end
			btn(frow(area, "Delete this tab", 76), "Delete", 0, 0, 76, 23, "danger", nil, function()
				ui.confirm("Delete this keybind tab?", "\"" .. tostring(t.name) .. "\" and every bind in it are removed.", function()
					for i, x in ipairs(cfg.kbTabs) do
						if x == t then table.remove(cfg.kbTabs, i); break end
					end
					cfg.kbActive = "default"; save(); ui.refreshKeys()
				end)
			end)
		end

		local binds = ctx.bindTable()
		local names = {}
		for k in pairs(binds) do names[#names + 1] = k end
		table.sort(names)

		-- add a bind comes first so it never scrolls away: key box -> command -> Add (Ctrl/Shift/Alt + key works)
		local nb = card(area)
		local hd = line(nb)
		txt(hd, "Add a bind", 11, "text2", 0, 0, 80, 23, { Font = FONT_B, TextYAlignment = CENTER })
		txt(hd, "click the key box, press a key, type a command", 9, "dim", 86, 0, 360, 23, { TextYAlignment = CENTER })
		local a = line(nb)
		btn(a, "set key", 0, 0, 96, 23, "ctrlOff", BTN_OFF, function(b)
			b.Text = "press a key..."
			setFill(b, "ctrlOn", BTN_ON)
			local function cap(kc, name)
				if kc ~= Enum.KeyCode.Escape then
					if ctx.MODS[kc.Name] then S.capture = cap; return end -- modifier alone: keep waiting, so Ctrl+G works
					newKey = name
				end
				b.Text = newKey and keyStr(newKey) or "set key"
				setFill(b, newKey and "ctrlOn" or "ctrlOff", newKey and BTN_ON or BTN_OFF) -- a chosen key counts as selected
			end
			S.capture = cap
		end, 10)
		local cb = input(a, "command, e.g. fly 80", 102, 0, 0, 23, 9, "ctrlOff", BTN_OFF)
		ui.cmdFill(cb)
		cb.Parent.Size = UDim2.new(1, -160, 1, 0)
		local function go()
			if newKey and cb.Text:match("%S") then ctx.addBind(newKey, cb.Text)
			else ctx.notify("Pick a key and type a command first") end
		end
		cb.FocusLost:Connect(function(enter) if enter then go() end end)
		rbtn(a, "+ Add", 0, 50, go)

		fhdr(area, "Your binds (" .. #names .. ")")
		if #names == 0 and NEWUI then empty(area, "Nothing here yet. Set a key above, type a command, hit Add.") end
		if #names == 0 and not NEWUI then txt(area, "Nothing here yet. Set a key above, type a command, hit Add.", 10, "sub", 0, 0, 440, 22, { LayoutOrder = nx() }) end
		for _, k in ipairs(names) do -- one card per key: keycap + remove, one code pill per command (cycle order), add box
			local list = ctx.bindList(k)
			local multi = #list > 1 -- a single command needs no number or arrows; Remove in the header covers it
			local c = card(area)
			local h = line(c)
			local w = math.max(34, #keyStr(k) * 8 + 16)
			btn(h, keyStr(k), 0, 0, w, 23, "ctrlOff", BTN_OFF, function(b)
				setFill(b, "ctrlOn", BTN_ON) -- click, then press the new key (Ctrl/Shift/Alt combos work)
				b.Text = "..."
				local function cap(kc, name)
					if kc ~= Enum.KeyCode.Escape then
						if ctx.MODS[kc.Name] then S.capture = cap; return end
						local nk = ctx.normKey(name)
						if nk and nk ~= k then
							local merged = ctx.bindList(nk) -- keep what the target key already does, ours go after it
							for _, c in ipairs(ctx.bindList(k)) do merged[#merged + 1] = c end
							ctx.storeBinds(k, {})
							return ctx.storeBinds(nk, merged)
						end
					end
					b.Text = keyStr(k)
					setFill(b, "ctrlOff", BTN_OFF)
				end
				S.capture = cap
			end, 11)
			txt(h, (multi and #list .. " commands, one per press · " or "") .. "click to edit", 9, "dim", w + 8, 0, 300, 23, { TextYAlignment = CENTER })
			rbtn(h, "Remove", 0, 62, function() ctx.setBind(k, nil) end)
			for i, cmd in ipairs(list) do
				local r = line(c)
				if multi then txt(r, tostring(i), 9, "dim", 0, 0, 14, 23, { TextYAlignment = CENTER }) end
				local x = multi and 20 or 0
				local eb = input(r, "command", x, 0, 0, 23, 11, "inner", 0.35, { Font = FONT_CODE, Text = cmd })
				ui.cmdFill(eb)
				eb.Parent.Size = UDim2.new(1, -(x + (multi and 80 or 0)), 1, 0)
				eb.FocusLost:Connect(function()
					if not eb.Parent then return end -- page was rebuilt
					local v = eb.Text:match("^%s*(.-)%s*$")
					if v == "" or v == cmd then eb.Text = cmd; return end
					local l = ctx.bindList(k)
					l[i] = v
					ctx.storeBinds(k, l)
				end)
				if multi then
					rbtn(r, "×", 0, 22, function() ctx.editBind(k, i, 0) end)
					if i < #list then rbtn(r, "↓", 26, 22, function() ctx.editBind(k, i, 1) end) end
					if i > 1 then rbtn(r, "↑", 52, 22, function() ctx.editBind(k, i, -1) end) end
				end
			end
			local a2 = line(c)
			local cb2 = input(a2, multi and "+ add another command" or "+ add a 2nd command (they cycle on each press)", 0, 0, 0, 23, 9, "ctrlOff", BTN_OFF)
			ui.cmdFill(cb2)
			cb2.Parent.Size = UDim2.new(1, -58, 1, 0)
			local function go2() if cb2.Text:match("%S") then ctx.addBind(k, cb2.Text) end end
			cb2.FocusLost:Connect(function(enter) if enter then go2() end end)
			rbtn(a2, "+ Add", 0, 50, go2)
		end
	end
	onShow["Keybinds"] = ui.refreshKeys
	onHide["Keybinds"] = function() -- leaving disarms key capture (the next letter typed in chat became the hotkey)
		clear(area); newKey = nil
		S.capture = nil -- the keycap text resets on the next visit (onShow = ui.refreshKeys)
		setFill(barBtn, "ctrlOff", BTN_OFF); setFill(panelBtn, "ctrlOff", BTN_OFF)
	end
end)
-- [/PG_KEYS]

-- [PG_MODCFG]
-- Module Cfg: default values and multipliers for commands. Typing a number commits on Enter / click away.
ui.lazy("Module Cfg", function() -- built on first open, not at execute
	local pg = flow("Module Cfg", "Default values and multipliers of the commands", 250)
	-- search: every header / row made below is recorded per section, so a match keeps the WHOLE section (header + all its rows), never a single row
	local secs, cur = {}, nil
	local baseH, baseR = fhdr, frow
	local function fhdr(sc, str)
		local h = baseH(sc, str)
		cur = { key = str:lower(), objs = { h } }
		secs[#secs + 1] = cur
		return h
	end
	local function frow(sc, str, w)
		local g = baseR(sc, str, w)
		if cur then
			local r = g.Parent
			if r.Parent ~= sc then r = r.Parent end -- New UI: the card around the rows, so no empty card stays behind
			cur.objs[#cur.objs + 1] = r
			cur.key = cur.key .. " " .. str:lower()
		end
		return g
	end
	local srow = NEWUI and pages["Module Cfg"] or new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
	local sb = input(srow, "Search settings…", NEWUI and (L.IW - L.PAD - 240) or 0, NEWUI and 12 or 0, NEWUI and 240 or 0, NEWUI and 32 or 28, NEWUI and 10 or 11)
	ui.autofill(sb, function(t)
		local last, seen, pool = t:match("(%S*)$"), {}, {}
		if last == "" then return pool end
		for _, s in ipairs(secs) do for w in s.key:gmatch("%a%a+") do if not seen[w] then seen[w] = true; pool[#pool + 1] = w end end end
		table.sort(pool)
		return ui.rank(last, pool)
	end, { apply = function(t, pick) return (t:gsub("%S*$", pick)) end })
	if not NEWUI then sb.Parent.Size = UDim2.new(1, 0, 0, 28) end
	sb:GetPropertyChangedSignal("Text"):Connect(function()
		local words = {}
		for w in sb.Text:lower():gmatch("%S+") do words[#words + 1] = w end
		for _, s in ipairs(secs) do
			local show = true
			for _, w in ipairs(words) do
				if not s.key:find(w, 1, true) then show = false; break end -- every word must hit somewhere in the section
			end
			for _, o in ipairs(s.objs) do o.Visible = show end
		end
		pg.CanvasPosition = Vector2.zero
	end)
	local M = cfg.mod
	local function numRow(label, key)
		local g = frow(pg, label, 96)
		local o = input(g, "", 0, 0, 96, 23, 9, "ctrlOff", BTN_OFF, { Text = tostring(M[key]), TextXAlignment = Enum.TextXAlignment.Center })
		o.FocusLost:Connect(function()
			local v = tonumber(o.Text)
			if v then M[key] = v; save(); if ctx.onMod then ctx.onMod(key) end end
			o.Text = tostring(M[key])
		end)
	end
	local function strRow(label, key)
		local g = frow(pg, label, 180)
		local o = input(g, "", 0, 0, 180, 23, 9, "ctrlOff", BTN_OFF, { Text = tostring(M[key]), TextXAlignment = Enum.TextXAlignment.Center })
		o.FocusLost:Connect(function()
			if o.Text:match("%S") and o.Text ~= M[key] then M[key] = o.Text; save(); ctx.reloadSpoofer() end
			o.Text = tostring(M[key])
		end)
	end
	local function togRow(label, key)
		seg(frow(pg, label, 102), 0, { 0, 55 }, 47, { { "On", true }, { "Off", false } }, key, function() if ctx.onMod then ctx.onMod(key) end end, M)
	end
	local function optRow(label, key, opts, w)
		local xs = {}
		for i = 1, #opts do xs[i] = (i - 1) * (w + 8) end
		seg(frow(pg, label, #opts * (w + 8) - 8), 0, xs, w, opts, key, function() if ctx.onMod then ctx.onMod(key) end end, M)
	end

	local function hexRow(label, key)
		local g = frow(pg, label, 96)
		local o = input(g, "", 0, 0, 96, 23, 9, "ctrlOff", BTN_OFF, { Text = tostring(M[key]), TextXAlignment = Enum.TextXAlignment.Center })
		o.FocusLost:Connect(function()
			local t = o.Text:match("^%s*(.-)%s*$")
			if not t:match("^#") then t = "#" .. t end
			if parseHex(t) then M[key] = t:upper(); save(); if ctx.onMod then ctx.onMod(key) end end
			o.Text = tostring(M[key])
		end)
	end

	fhdr(pg, "Speed and fly")
	numRow("Fly: default speed", "flyDef"); numRow("Fly: multiplier", "flyMult")
	numRow("Speed: default", "speedDef"); numRow("Speed: multiplier", "speedMult")
	numRow("Jump power: default", "jpDef"); numRow("Jump power: multiplier", "jpMult")
	numRow("Spin: default (rotations/s)", "spinDef"); numRow("Spin: multiplier", "spinMult")
	seg(frow(pg, "Float style (;floatstyle)", 248), 0, { 0, 128 }, 120, { { "Infinite Yield", "iy" }, { "rOSAD", "rosad" } }, "floatStyle", function() if ctx.floatRestart then ctx.floatRestart() end end, M)
	numRow("Float: step ignored (studs, rOSAD style)", "floatStep")
	numRow("Float: speed (studs/s, E / Q)", "floatSpeed")
	togRow("Float: show the base under your feet (debug)", "floatDebug")
	fhdr(pg, "Freecam (;freecam / ;fc)")
	numRow("Fly: default speed", "fcDef"); numRow("Look sensitivity (multiplier, 1 = normal)", "fcSens")
	fhdr(pg, "Spider (;spider)")
	
	numRow("Wall height (studs, hook only taller walls, 0 = any)", "spWall")
	fhdr(pg, "Tpwalk")
	optRow("Mode", "tpMode", { { "Multiplier", "Multiplier" }, { "Additive", "Additive" } }, 84)
	numRow("Default amount", "tpDef"); numRow("Maximum (cap)", "tpCap")
	fhdr(pg, "Follow, backpack, baby")
	numRow("Follow: default radius (studs)", "followRadius")
	togRow("Attach: match the target's speed", "attachVel")
	numRow("Attach: acceleration lead (seconds, 0 = off, try 0.05 to 0.15)", "attachLead")
	togRow("Attach: follow the target's root part (steadier when they speed up / stop)", "attachRoot")
	numRow("Backpack: distance", "bpDist"); numRow("Backpack: height", "bpHeight")
	numRow("Baby: distance", "babyDist"); numRow("Baby: height", "babyHeight"); numRow("Baby: rotation (degrees)", "babyRot"); numRow("Baby: lean back (degrees)", "babyLean")
	numRow("Left attach: distance", "leftDist"); numRow("Right attach: distance", "rightDist")
	fhdr(pg, "Head attach (;heada / ;headattach)")
	numRow("Distance (in front of the face)", "headDist"); numRow("Height above the head", "headHeight"); numRow("Side", "headSide")
	togRow("Sweep front / back", "headSweep"); numRow("Sweep amplitude (studs)", "headSweepAmp"); numRow("Sweep speed (radians/s)", "headSweepSpeed")
	fhdr(pg, "Back attach (;backa / ;backattach)")
	numRow("Distance (behind the back)", "backDist"); numRow("Height", "backHeight"); numRow("Side", "backSide")
	togRow("Sweep front / back", "backSweep"); numRow("Sweep amplitude (studs)", "backSweepAmp"); numRow("Sweep speed (radians/s)", "backSweepSpeed")
	fhdr(pg, "Offense prediction (backpack, baby, headsit, heada, backa)")
	togRow("Prediction (server sees you in sync)", "predOn")
	numRow("Prediction strength (1 = your ping)", "predMult")
	fhdr(pg, "Server position (;serverpos / ;unserverpos)")
	togRow("Show server position", "srvShow")
	numRow("Auto hide within (studs, 0 to 5)", "srvHide")
	fhdr(pg, "ESP (;esp)")
	togRow("Custom colour (off = team colour)", "espCustom")
	hexRow("Custom colour (hex)", "espColor")
	fhdr(pg, "Crosshair (;crosshair / ;removecrosshair)")
	optRow("Mode", "chStyle", { { "Cross", "Cross" }, { "T", "T" }, { "Dot", "Dot" } }, 84)
	numRow("Length", "chLen"); numRow("Gap", "chGap"); numRow("Thickness", "chThick")
	numRow("Outline thickness (0 = none)", "chOutline"); numRow("Outline opacity (0 to 1)", "chOutlineAlpha")
	hexRow("Colour (hex)", "chColor")
		togRow("Replace Roblox cursor (off = screen center)", "chCursor")
	fhdr(pg, "Ragdoll (;ragdoll)")
	togRow("Ragdoll blocks game reset", "ragdollBlock")
	fhdr(pg, "Locked parts (;lockguard)")
	togRow("Snap anchored chairs / seats back after a teleport", "lockGuard")
	fhdr(pg, "Streamer mode")
	strRow("Your name", "streamMe"); strRow("Other players (comma separated)", "streamOthers")
	fhdr(pg, "Jerk (;jerk)")
	numRow("Animation speed (1 = default)", "ph1Mult")
	fhdr(pg, "Server browser")
	numRow("Ping shown = list ping x this (the list underreports)", "srvPingMult")
	togRow("Scan server regions automatically on start", "autoScan")
	fhdr(pg, "Defense")
	togRow("Defense notifications", "defNotify")
	togRow("Anti manipulation (keep your position and facing while flying)", "antiManip", function() if ctx.antiManip then ctx.antiManip() end end)
	numRow("Anti fling: radius", "afRadius"); numRow("Anti fling: velocity threshold", "afThreshold"); numRow("Anti fling: restore time (s)", "afRestore")
	numRow("Anti teleport: min distance", "atpMin"); numRow("Anti knockback: max speed", "akMax")
	numRow("Anti void: height above destroy", "avHeight")
	numRow("Anti ear rape: threshold", "aeThreshold"); numRow("Anti ear rape: window (s)", "aeDuration")
	numRow("Anti afk: interval (s)", "afkInterval"); numRow("Anti spam: messages", "spamCount")

	fhdr(pg, "Dynamic island (top of the screen)")
	togRow("Show the dynamic island", "islOn")
	togRow("Clock in the island", "islClock")
togRow("Weekday in the island", "islWeek")
togRow("Date in the island", "islDate")
togRow("UTC in the island", "islUtc")
togRow("World clock in the island", "islZone")
togRow("Seconds in the island", "islSecs")
togRow("24-hour clock in the island", "isl24")
togRow("Timer in the island (while running)", "islTimer")
togRow("Stopwatch in the island (while running)", "islSw")
togRow("FPS / ping in the island", "islFps")
	if ui.layoutHud and state.active.showfps then ui.layoutHud() end
end)
-- [/PG_MODCFG]

-- [PG_PREFS]
ui.lazy("Preferences", function() -- built the first time the tab opens, a few rows per frame
	local pg = flow("Preferences", "How the panel looks and behaves", 0, NEWUI and 44 or 0)
	-- one flat row of tabs across the page width, one container per tab: the tabs you are not looking at stay hidden, so they cost no layout work
	local W, body, btns, mark = L.FW, {}, {}, {}
	local TABS = { "General", "Look and feel", "Performance", "Logs", "System" }
	local wrap = NEWUI and new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, pages["Preferences"]) or nil -- everything under the tabs, so it can change as one while the tabs stay
	if wrap then pg.Parent = wrap end
	local strip = NEWUI and fr(pages["Preferences"], L.PAD, L.HY, L.CW, 36, "tabOff", 0.5, ST.rCtrl, "edge", 1, 0.8) or new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = nx() }, pg)
	if not NEWUI then fr(strip, 0, 32, W, 1, "edge", 0.5) end -- hairline under the row
	local function preftab(n, quiet)
		if not quiet then pg.CanvasPosition = Vector2.zero end -- a tab opens at its top, not where the last one was scrolled to
		if ui.prefCur and ui.prefCur ~= n and ui.prefHide[ui.prefCur] then pcall(ui.prefHide[ui.prefCur]) end -- leaving a tab closes what it opened (the colour picker)
		if wrap and not quiet and ui.prefCur ~= n then S.slide(wrap, (table.find(TABS, n) or 1) < (table.find(TABS, ui.prefCur) or 1) and -14 or 14, 0) end
		ui.prefCur = n
		for k, c in pairs(body) do c.Visible = (k == n) end
		for k, b in pairs(btns) do -- New UI: the selected tab is a tinted pill with accent text; Legacy: plain labels with an underline
			local on = k == n
			if NEWUI then setFill(b, on and "ctrlOn" or "tab") else
				paint(b, "TextColor3", on and "accentText" or "sub")
				tw(b, { TextTransparency = on and 0 or 0.3 }, 0.14)
				tw(mark[k], { BackgroundTransparency = on and 0 or 1 }, 0.18)
			end
		end
		cfg.prefTab = n
		if not quiet then save() end
	end

	local cw = math.floor(W / #TABS) -- equal cells fill the row, so the labels read as one line of tabs
	for i, n in ipairs(TABS) do
		local x = (i - 1) * cw
		if NEWUI then btns[n] = btn(strip, n, x + 4, 4, cw - 8, 28, "tab", nil, function() preftab(n) end) else
			mark[n] = fr(strip, x + 20, 31, cw - 40, 2, "accent", 1, 1) -- only the tab you are on fills, and only with this underline
			local b = new("TextButton", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(cw, 32), AutoButtonColor = false, BorderSizePixel = 0,
				BackgroundTransparency = 1, Text = n, Font = FONT, TextSize = fs(10.5), TextXAlignment = Enum.TextXAlignment.Center }, strip)
			paint(b, "TextColor3", "sub")
			b.MouseEnter:Connect(function() if ui.prefCur ~= n then paint(b, "TextColor3", "text") end end)
			b.MouseLeave:Connect(function() if ui.prefCur ~= n then paint(b, "TextColor3", "sub") end end)
			b.MouseButton1Click:Connect(function() preftab(n) end)
			btns[n] = b
		end
		local c = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx(), Visible = false }, pg)
		new("UIListLayout", { Padding = UDim.new(0, NEWUI and 8 or 10), SortOrder = Enum.SortOrder.LayoutOrder }, c)
		body[n] = c
	end
	local gen, itf, perf, lgp, syt = body.General, body["Look and feel"], body.Performance, body.Logs, body.System
	local OO = { { "On", true }, { "Off", false } }
	fhdr(gen, "General")
	seg(frow(gen, "Notifications", 102), 0, { 0, 55 }, 47, OO, "toasts")
	seg(frow(gen, "Open command bar on start", 102), 0, { 0, 55 }, 47, OO, "startBar")
	seg(frow(gen, "Auto execute", 102), 0, { 0, 55 }, 47, OO, "autoExec", function(v) ctx.setAutoExec(v) end)
	seg(frow(gen, "Auto rejoin on VC ban", 102), 0, { 0, 55 }, 47, OO, "avc", function(v) ctx.setAvc(v) end)
	seg(frow(gen, "Start VC Bypass when it opens", 102), 0, { 0, 55 }, 47, OO, "vcbAuto", function() end) -- VC_Bypass.lua reads it
	seg(frow(gen, "Command list: up to 3 columns", 102), 0, { 0, 55 }, 47, OO, "sugCols")
	seg(frow(gen, "Settings backups (keep for)", 227), 0, { 0, 59, 118, 177 }, 50, { { "1 day", 86400 }, { "3 days", 259200 }, { "1 week", 604800 }, { "None", 0 } }, "bakKeep", function() backupCfg() end)
	fhdr(gen, "Server browser")
	seg(frow(gen, "Max servers to scan", 227), 0, { 0, 59, 118, 177 }, 50, { { "25", 25 }, { "50", 50 }, { "75", 75 }, { "100", 100 } }, "srvMax")
	fhdr(itf, "On-screen display")
	seg(frow(itf, "FPS / showpos corner", 227), 0, { 0, 59, 118, 177 }, 50, { { "TL", "TL" }, { "TR", "TR" }, { "BL", "BL" }, { "BR", "BR" } }, "fpsCorner", function() if ui.layoutHud then ui.layoutHud() end end, cfg.mod)
	seg(frow(itf, "Clock in the dynamic island", 102), 0, { 0, 55 }, 47, OO, "islClock", function() if ui.islandRefresh then ui.islandRefresh() end end, cfg.mod)
	seg(frow(itf, "FPS / ping in the dynamic island", 102), 0, { 0, 55 }, 47, OO, "islFps", function() if ui.hudRefresh then ui.hudRefresh() end end, cfg.mod)
	seg(frow(itf, "Active effects list", 102), 0, { 0, 55 }, 47, OO, "actOn", function() if ui.syncActive then ui.syncActive() end end, cfg.mod)
	seg(frow(itf, "Active effects corner", 227), 0, { 0, 59, 118, 177 }, 50, { { "TL", "TL" }, { "TR", "TR" }, { "BL", "BL" }, { "BR", "BR" } }, "actCorner", function() if ui.actLayout then ui.actLayout() end end, cfg.mod)
	fhdr(itf, "Voice")
	if cfg.listenPad == -3 then cfg.listenPad = -6 end -- old option, nearest new one
	seg(frow(itf, "Listen pad (attenuation)", 168), 0, { 0, 59, 118 }, 50, { { "0 dB", 0 }, { "-6 dB", -6 }, { "-12 dB", -12 } }, "listenPad", function() ctx.applyListenPad() end)
	fhdr(perf, "This window in the background")
	seg(frow(perf, "FPS when unfocused", 252), 0, { 0, 52, 104, 156, 208 }, 44, { { "Off", 0 }, { "5", 5 }, { "15", 15 }, { "30", 30 }, { "60", 60 } }, "fpsOff", function() ctx.perfApply() end)
	seg(frow(perf, "Disable rendering when unfocused", 102), 0, { 0, 55 }, 47, OO, "renderOff", function() ctx.perfApply() end)
	seg(frow(perf, "RAM hold while several clients run (trims memory, needs the relay)", 102), 0, { 0, 55 }, 47, OO, "ramHold", function() ctx.perfApply() end)
	fhdr(perf, "Panel")
	seg(frow(perf, "Lazy loading (build a page when you open it)", 102), 0, { 0, 55 }, 47, OO, "lazy", function(v) if not v and ui.warm then ui.warm() end end)
	fhdr(perf, "Players tab")
	seg(frow(perf, "Sort refresh, 0 = no delay", 286), 0, { 0, 59, 118, 177, 236 }, 50, { { "0", 0 }, { "1", 1 }, { "2", 2 }, { "3", 3 }, { "5", 5 } }, "plPoll", function() end)
	fhdr(lgp, "Logs")
	local LOP = cfg.logsOpt
	local function lrestyle() if ui.logs and ui.logs.restyle then ui.logs.restyle() end end
	btn(frow(lgp, "Open the logs window", 102), "Open logs", 0, 0, 102, 23, "primary", nil, function() ctx.Run("logs") end)
	seg(frow(lgp, "Font", 276), 0, { 0, 56, 112, 168, 224 }, 52, { { "Code", "Code" }, { "Roboto", "RobotoMono" }, { "Incons.", "Inconsolata" }, { "Source", "SourceSans" }, { "Arial", "Arial" } }, "font", lrestyle, LOP)
	seg(frow(lgp, "Text size", 304), 0, { 0, 52, 104, 156, 208, 260 }, 44, { { "7", 7 }, { "8", 8 }, { "9", 9 }, { "10", 10 }, { "12", 12 }, { "14", 14 } }, "size", lrestyle, LOP)
	seg(frow(lgp, "Space between lines", 252), 0, { 0, 52, 104, 156, 208 }, 44, { { "0", 0 }, { "1", 1 }, { "2", 2 }, { "4", 4 }, { "6", 6 } }, "gap", lrestyle, LOP)
	seg(frow(lgp, "Time on each line", 230), 0, { 0, 78, 156 }, 74, { { "Off", "off" }, { "HH:MM:SS", "sec" }, { "With ms", "ms" } }, "time", lrestyle, LOP)
	seg(frow(lgp, "Show [TAG] labels", 102), 0, { 0, 55 }, 47, OO, "tags", lrestyle, LOP)
	seg(frow(lgp, "Colour player names (chat / team colours)", 102), 0, { 0, 55 }, 47, OO, "nameCol", lrestyle, LOP)
	seg(frow(lgp, "Tint error and warning lines", 102), 0, { 0, 55 }, 47, OO, "tint", lrestyle, LOP)
	seg(frow(lgp, "Scroll to the newest line by itself", 102), 0, { 0, 55 }, 47, OO, "follow", function() end, LOP)

	seg(frow(lgp, "Delete auto-saved logs after", 252), 0, { 0, 59, 118, 177 }, 50, { { "1 day", 86400 }, { "3 days", 259200 }, { "1 week", 604800 }, { "2 weeks", 1209600 } }, "keep", function() end, LOP)
	seg(frow(lgp, "Log effects (fly on / off, attach...)", 102), 0, { 0, 55 }, 47, OO, "fx", function() end, LOP)
	seg(frow(lgp, "Tab the window opens on", 360), 0, { 0, 60, 120, 180, 240, 300 }, 56, { { "Last", "Last" }, { "Chat", "Chat" }, { "Players", "Players" }, { "Scripts", "Scripts" }, { "Effects", "Effects" }, { "Console", "Console" } }, "tab", function() end, LOP)
	fhdr(syt, "User notifier")
	seg(frow(syt, "Status refresh (seconds)", 227), 0, { 0, 59, 118, 177 }, 50, { { "30", 30 }, { "45", 45 }, { "60", 60 }, { "90", 90 } }, "nuPoll")
	local nr = new("Frame", { Size = UDim2.new(1, 0, 0, NEWUI and 30 or 23), BackgroundTransparency = 1, LayoutOrder = nx() }, syt)
	local nb = input(nr, "username to watch (also ;notifyuser)…", 0, 0, NEWUI and L.FW - 78 or 330, NEWUI and 30 or 23, NEWUI and 10 or 11)
	ui.nameFill(nb)
	local function addNu() ctx.nuAdd(nb.Text); nb.Text = "" end
	btn(nr, "Add", NEWUI and L.FW - 70 or 336, 0, NEWUI and 70 or 60, NEWUI and 30 or 23, "primary", nil, addNu)
	nb.FocusLost:Connect(function(enter) if enter then addNu() end end)
	local nl = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nx() }, syt)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, nl)
	function ui.refreshNu()
		for _, c in ipairs(nl:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		if #cfg.notifyUsers == 0 and NEWUI then empty(nl, "Nobody on the list. Add a username to hear when they come online or join a game.") end
		if #cfg.notifyUsers == 0 and not NEWUI then
			txt(new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1 }, nl), "none", 11, "sub", 12, 0, 300, 20)
		end
		for i, n in ipairs(cfg.notifyUsers) do
			local e = ctx.nuInfo[n] or {}
			local r = fr(nl, 0, 0, 0, 56, "row", 0.85, 8, "edge", 1, 0.55)
			r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, 56), i
			if e.id then
				local a = new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(40, 40), BorderSizePixel = 0, BackgroundTransparency = 0.9, Image = thumb("AvatarHeadShot", e.id, 150) }, r)
				paint(a, "BackgroundColor3", "row")
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, a)
			end
			local status, color = ctx.nuStatus(n)
			txt(r, e.display or e.user or n, 11, "text2", 58, 5, 330, 16, { Font = FONT_B, TextTruncate = Enum.TextTruncate.AtEnd })
			txt(r, "@" .. (e.user or n), 8, "sub", 58, 21, 330, 12, { TextTruncate = Enum.TextTruncate.AtEnd })
			local dot = new("Frame", { Position = UDim2.fromOffset(59, 40), Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0, BackgroundColor3 = color }, r)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			txt(r, status, 9, "text", 73, 36, 320, 16, { TextTruncate = Enum.TextTruncate.AtEnd })
			btn(r, "Remove", NEWUI and L.FW - 84 or L.IW - 134, NEWUI and 14 or 16, 70, NEWUI and 28 or 23, "danger", nil, function()
				ui.confirm("Stop notifying you about this player?", "\"" .. tostring(e.display or e.user or n) .. "\" comes off the notifier list.", function() ctx.nuRemove(n) end, "Remove")
			end)
		end
	end
	ui.refreshNu()
	fhdr(syt, "System")
	local function info(name) -- one live value: a settings row in the New UI, "name: value" in the Legacy UI
		local l = NEWUI and txt(frow(syt, name, 330), "", 10, "sub", 0, 0, 330, 23, { TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
			or txt(syt, "", 11, "text", 0, 0, 400, 16, { LayoutOrder = nx(), TextTruncate = Enum.TextTruncate.AtEnd })
		return function(v) l.Text = NEWUI and v or name .. ": " .. v end
	end
	local rr = NEWUI and frow(syt, "Relay", 330) or new("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = nx() }, syt)
	local rdot = new("Frame", { Position = UDim2.fromOffset(2, 3), Size = UDim2.fromOffset(10, 10), BorderSizePixel = 0 }, rr)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, rdot)
	local rtx = txt(rr, "", NEWUI and 10 or 11, NEWUI and "sub" or "text", NEWUI and 0 or 18, 0, NEWUI and 312 or 400, NEWUI and 23 or 16, { TextTruncate = Enum.TextTruncate.AtEnd })
	if NEWUI then rtx.TextXAlignment, rtx.TextYAlignment, rdot.Position = Enum.TextXAlignment.Right, Enum.TextYAlignment.Center, UDim2.fromOffset(320, 7) end
	local sysT = {}
	for _, k in ipairs({ { "clients", "Clients" }, { "cpu", "CPU" }, { "gpu", "GPU" }, { "ram", "RAM" }, { "mem", "Roblox memory" }, { "ft", "Frame time" }, { "ping", "Ping" } }) do sysT[k[1]] = info(k[2]) end
	local function refreshSys()
		local r = ui.rel
		local s = r.sys
		rdot.BackgroundColor3, rdot.Visible = r.col[r.s or "bad"], true
		rtx.Text = (NEWUI and "" or "Relay: ") .. (({ ok = "connected", warn = "connected, rate limited", bad = "errors / connection lost / not running" })[r.s or "bad"]) .. "   This client: PID " .. r.pid
		sysT.clients(r.clients or (r.pid ~= "-" and (r.pid .. " (this one)") or "needs relay"))
		sysT.cpu(s.cpu or "needs relay")
		sysT.gpu(s.gpu or "needs relay")
		sysT.ram(s.ram and (s.ram .. " GB, " .. s.load .. "% used") or "needs relay")
		local function v(f, u) local ok, x = pcall(f); return ok and tonumber(x) and (("%.1f"):format(x) .. u) or "-" end
		sysT.mem(v(function() return S.Stats:GetTotalMemoryUsageMb() end, " MB"))
		sysT.ft("CPU " .. v(function() return S.Stats.PerformanceStats.CPU:GetValue() end, " ms") .. ", GPU " .. v(function() return S.Stats.PerformanceStats.GPU:GetValue() end, " ms"))
		sysT.ping(v(function() return S.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end, " ms"))
	end
	task.spawn(function()
		while S.alive do
			if S.panelOpen and ui.tab == "Preferences" then pcall(refreshSys) end
			task.wait(2)
		end
	end)
	fhdr(syt, "Active effects")
	local actc = NEWUI and fr(syt, 0, 0, L.FW, 36, "row", 0.6, ST.rPane, "edge", 1, 0.8)
	if actc then
		actc.Size, actc.AutomaticSize, actc.LayoutOrder = UDim2.new(1, 0, 0, 36), Enum.AutomaticSize.Y, nx()
		new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, actc)
	end
	local active = txt(actc or syt, "none", NEWUI and 10 or 11, "sub", 0, 0, NEWUI and L.FW - 28 or 400, NEWUI and 18 or 20, { LayoutOrder = nx(), TextWrapped = true, AutomaticSize = NEWUI and Enum.AutomaticSize.Y or nil })
	local br = new("Frame", { Size = UDim2.new(1, 0, 0, NEWUI and 30 or 23), BackgroundTransparency = 1, LayoutOrder = nx() }, syt)
	local function refresh()
		local names = {}
		for k in pairs(state.active) do names[#names + 1] = (state.who and state.who[k]) and (k:sub(1, 1):upper() .. k:sub(2) .. ": " .. state.who[k]) or k end
		table.sort(names)
		active.Text = #names > 0 and table.concat(names, ", ") or "none"
	end
	btn(br, "Reset all effects", 0, 0, NEWUI and 130 or 120, NEWUI and 30 or 23, "danger", nil, function() ctx.resetAll(); refresh() end)
	btn(br, "Unload panel", NEWUI and 138 or 126, 0, NEWUI and 116 or 100, NEWUI and 30 or 23, "danger", nil, function() ui.unload() end)
	txt(syt, "KL rOSAD v" .. VERSION, 8, "dim", 0, 0, 300, 14, { LayoutOrder = nx() })
	-- the two tabs that were pages of their own build last, so the tab strip and the plain rows are on screen first
	for n, mk in pairs(ui.prefTab) do
		if body[n] then
			local ok, err = pcall(mk, body[n])
			if not ok then ctx.notify(n .. " tab failed: " .. tostring(err), 6) end
		end
	end
	preftab(body[cfg.prefTab] and cfg.prefTab or "General", true)
	onShow["Preferences"] = function() refresh(); ui.refreshNu(); pcall(refreshSys) end
end)
-- [/PG_PREFS]

-- [ENTRY]
rest("PROFILE+PAGES")
-- ===== apply settings, wire input, start ===================================
-- 1080p is the design size only: the UI keeps the same pixel size at every resolution, the UI Scaling setting is the only zoom.
function ui.curScale(win) -- win = a window that must fit the screen: UI Scaling, shrunk on a small screen
	if not win then return cfg.scale end
	local v = workspace.CurrentCamera.ViewportSize
	return math.min(cfg.scale, math.max((v.X - 16) / win.Size.X.Offset, 0.3), math.max((v.Y - 16) / win.Size.Y.Offset, 0.3))
end
function ui.rescale()
	local s = ui.curScale()
	ui.barScale.Scale, ui.toastScale.Scale, ui.hudScale.Scale, ui.popScale.Scale = s, s, s, s
	ui.panelScale.Scale = ui.curScale(ui.panel)
	ui.actScale.Scale = s
	if ui.profScale then ui.profScale.Scale = ui.curScale(ui.profScale.Parent) end
	if ui.logsScale then ui.logsScale.Scale = ui.curScale(ui.logsScale.Parent) end
		if ui.utilRescale then ui.utilRescale() end
end

-- Roblox's shift lock listens on both Shift keys. When one of them is the panel / bar key, a higher priority action eats it
-- for shift lock only (our own InputBegan still sees it). Use ;shiftlock to toggle shift lock instead.
function ui.syncShift()
	local CAS = S.ContextActionService
	pcall(function() CAS:UnbindAction("KLOSAD_Shift") end)
	local keys = {}
	for _, n in ipairs({ cfg.panelKey, cfg.barKey }) do
		if n == "RightShift" or n == "LeftShift" then keys[#keys + 1] = Enum.KeyCode[n] end
	end
	if #keys > 0 then
		pcall(function()
			CAS:BindActionAtPriority("KLOSAD_Shift", function() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.High.Value, table.unpack(keys))
		end)
	end
end

function ui.apply()
	ui.syncShift()
	S.accent = parseHex(cfg.accent) or S.accent
	S.accentText = legible(S.accent, panelBg())
	applyTheme()
	ui.rescale()
	-- everything in the windows follows UI Opacity relative to its 80 % design (tiles, cards, buttons, fields, washes)
	S.opK = math.clamp(tonumber(cfg.opacity) or 0.8, 0.2, 1) / 0.8
	local scope = {}
	for _, w in ipairs(S.wins) do -- every window made by S.chrome: the panel, the profile, the logs, Time Tools and the calculator
		w.BackgroundTransparency = S.winTr()
		for _, o in ipairs(w:GetDescendants()) do scope[#scope + 1] = o end
	end
	if ui.logsTitle then ui.logsTitle.Text = '<font color="' .. hex(S.accent) .. '">&gt;</font>LOGS' end
	if ui.prof and ui.prof.retitle then ui.prof.retitle() end
	for _, o in ipairs(scope) do
		local r = o:GetAttribute("raw")
		if r then
			local v = S.opx(r)
			o.BackgroundTransparency = v
			if o:GetAttribute("base") ~= nil then o:SetAttribute("base", v) end
		end
	end
	if ui.setGlow then ui.setGlow() end
	ui.ambient()
	ui.title.Text = '<font color="' .. hex(S.accent) .. '">&gt;</font>KL rOSAD'
	ui.box.PlaceholderText = "[ " .. keyStr(cfg.barKey) .. " ] enter or search a command…"
	ui.layoutBar()
	if ui.refreshKeys then ui.refreshKeys() end
	if S.barOpen then ui.search() end
	-- rich-text colors are baked in when a list is built, so rebuild the visible tab after a theme / accent change
	if S.panelOpen and onShow[ui.tab] then onShow[ui.tab]() end
	ctx.bus.fire("look", { theme = cfg.theme, accent = S.accent, accentText = S.accentText, opacity = cfg.opacity, glow = cfg.glow, scale = cfg.scale, anim = cfg.anim, uiMode = cfg.uiMode })
	S.haloSync() -- after the bus: a companion module has repainted its own border by now
end

conn(S.UserInputService.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local kc = input.KeyCode
	if S.capture then
		local f = S.capture
		S.capture = nil
		f(kc, ctx.keyName(kc))
		return
	end
	if S.barOpen then
		if kc == Enum.KeyCode.Escape then ui.closeBar()
		elseif kc == Enum.KeyCode.Tab then ui.complete()
		elseif kc == Enum.KeyCode.Space and (S.ghost or "") ~= "" then ui.complete() -- the space itself is typed right after, so "fl" + Space = "fly "
		elseif kc == Enum.KeyCode.Down then ui.hold(kc, function() ui.move(1) end)
		elseif kc == Enum.KeyCode.Up then ui.hold(kc, function() ui.move(-1) end)
		elseif kc == Enum.KeyCode.Right then ui.hold(kc, function() ui.moveH(1) end)
		elseif kc == Enum.KeyCode.Left then ui.hold(kc, function() ui.moveH(-1) end) end
		return
	end
	-- not "gameProcessed": Roblox's shift-lock grabs Shift first, which is why RightShift never opened the panel.
	-- A focused text box (chat, the panel's own inputs) is the only thing that should block hotkeys.
	if S.UserInputService:GetFocusedTextBox() then return end
	if kc.Name == cfg.barKey then
		ui.openBar()
	elseif kc.Name == cfg.panelKey then
		ui.setPanel(not S.panelOpen)
	else
		local bt = ctx.activeBinds()
		if bt then ctx.fireBind(bt, kc) end
	end
end)

conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
	ui.rescale()
	ui.layoutBar()
end)

-- while the mouse is over the panel / bar / list: move its cursor light and sink mouse + wheel input for the game's own ContextActionService handlers
-- (the Active surfaces already stop Roblox's camera and tools). shortcut: a game that reads clicks straight from UserInputService without checking gameProcessed still sees them; nothing client side can hide input from that
do
	local CAS, blocking, idle = S.ContextActionService, false, false
	-- GetMouseLocation includes the topbar inset; this gui's AbsolutePosition does not, so the light sat one inset (36-58 px) too low. Change to 0 if it ever lands too high
	S.spotDY = 0
	pcall(function() S.spotDY = S.GuiService:GetGuiInset().Y end)
	conn(S.RunService.RenderStepped, S.haloSpin)
	conn(S.RunService.RenderStepped, function()
		local m = (S.panelOpen or S.barOpen or S.profOpen or S.logsOpen or (S.utilLive and S.utilLive())) and S.UserInputService:GetMouseLocation() or nil
		if not m then if idle then return end; idle = true else idle = false end -- UI closed: one pass hides the lights, then no per-frame work
		local over = false
		for _, sp in ipairs(S.spots) do
			local inside = false
			if m and sp.live() and S.mouseIn(sp.area, m) then
				local p, z = sp.area.AbsolutePosition, sp.area.AbsoluteSize
				inside = true
				local sc = z.X / math.max(sp.area.Size.X.Offset, 1) -- the scale it is really drawn at (UIScale, open animation), like the button ripple does
				sp.hold.Position = UDim2.fromOffset((m.X - p.X) / sc, (m.Y - S.spotDY - p.Y) / sc)
			end
			if sp.hold.Visible ~= inside then sp.hold.Visible = inside end
			over = over or inside
		end
		if over ~= blocking then
			blocking = over
			if over then
				pcall(CAS.BindActionAtPriority, CAS, "KLOSAD_Block", function(_, state)
					-- only the START of a press (and wheel / move) over the UI is sunk. The END of a press always goes through: a right click that began on the game and was
					-- released over the panel used to have its release eaten, so the camera script never saw it and kept rotating the camera as if right click was held
					if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then return Enum.ContextActionResult.Pass end
					return Enum.ContextActionResult.Sink
				end, false, Enum.ContextActionPriority.High.Value,
					Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.MouseButton3, Enum.UserInputType.MouseWheel, Enum.UserInputType.Touch)
			else
				pcall(CAS.UnbindAction, CAS, "KLOSAD_Block")
			end
		end
	end)
end

function ui.unload()
	S.alive = false
	pcall(ctx.bus.fire, "unload")
	pcall(ctx.resetAll)
	pcall(function() -- ;nofog / ;time saved the original lighting too (resetAll only restores it for fullbright)
		for k, v in pairs(state.saved.light or {}) do ctx.Lighting[k] = v end
		state.saved.light = nil
	end)
	pcall(function() S.ContextActionService:UnbindAction("KLOSAD_Shift") end)
	pcall(function() S.ContextActionService:UnbindAction("KLOSAD_Block") end)
	for uid in pairs(state.listen) do pcall(ctx.setListen, uid, false) end
	for uid in pairs(state.vcVol or {}) do pcall(ctx.setVoiceVol, uid, 1) end
	pcall(ctx.vcClear)
	pcall(ctx.noStereo, false)
	pcall(ctx.crosshair, false)
	pcall(ctx.syncStop)
	pcall(ctx.voidStop)
	pcall(ctx.SRV.cancelJoin, true) -- gives Roblox's prompt gui back if a join was still retrying
	pcall(backupCfg) -- the session's last settings, before the window goes

	pcall(function() ui.glowTween:Cancel() end) -- endless tween: kept running after the gui was destroyed
	pcall(function() ui.orbitTween:Cancel() end)
	pcall(function() ui.busyTween:Cancel() end)
	for _, c in ipairs(S.cons) do pcall(function() c:Disconnect() end) end
	for k in pairs(state.conns) do ctx.disconnect(k) end
	for uid in pairs(state.muted) do pcall(ctx.setMuted, uid, false) end
	state.muted = {}
	if state.chat then state.chat.spam = false end
	pcall(function() -- hand the chat handler back to the game
		if S.chatPrev then S.TextChatService.OnIncomingMessage = S.chatPrev.fn end
	end)
	pcall(ctx.baseplate, false) -- the extra tiles are gone
	pcall(ui.closeProfile, true)
	S.panelOpen, S.barOpen, S.logsOpen = false, false, false
	ui.syncMouse()
	pcall(function() ui.blur:Destroy() end)
	pcall(function() gui:Destroy() end)
	if env.KLOSAD and env.KLOSAD.Unload == ui.unload then env.KLOSAD = nil end -- ;cleanup unloading an older run must not wipe this run's handle
	local i = env.KLOSAD_ALL and table.find(env.KLOSAD_ALL, ui.unload)
	if i then table.remove(env.KLOSAD_ALL, i) end
end

ui.apply()
do -- experience-specific keybind tabs: leave a tab that belongs to another experience, switch to the one made for this one
	local at = ctx.kbTab()
	if at and at.es and at.exp ~= game.GameId then cfg.kbActive = "default" end
	for _, x in ipairs(cfg.kbTabs) do
		if x.es and x.exp == game.GameId then cfg.kbActive = x.id; break end
	end
end
ui.selectTab("Home")
if not cfg.lazy then task.defer(ui.warm) end -- lazy loading is off in Preferences > Performance: build the other pages now
env.KLOSAD = { Unload = ui.unload, ctx = ctx, cfg = cfg, ui = ui, S = S, version = VERSION }
env.KLOSAD_BOOT = nil
env.KLOSAD_ALL = env.KLOSAD_ALL or {}
table.insert(env.KLOSAD_ALL, ui.unload)
if not (HAS_FS and HAS_LOAD) then ctx.notify("Limited mode: this executor has no file access or loadstring.", 5) end
ui.welcome()
if cfg.startBar then task.defer(function() ui.openBar() end) end
if cfg.autostart.onExec then task.delay(2, function() ctx.runAutostart("exec") end) end
-- region scan on start: same scan as the Servers tab button (Roblox join request per server -> its IP -> city), servers already cached cost no request, capped by Preferences > Max servers to scan.
-- If Roblox rate limits it the scan stops by itself and says so; the Scan regions button / ;scanregions works again a minute later.
if cfg.mod.autoScan and game.JobId ~= "" then
	task.delay(6, function()
		local SR = ctx.SRV
		if not S.alive or SR.running() then return end
		local okP, rp = pcall(request, { Url = "http://127.0.0.1:47653/sys", Method = "GET" })
		if not (okP and type(rp) == "table" and rp.StatusCode == 200) then return end -- relay not running (the red dot says so): nothing to scan with, stay quiet
		local list = SR.list(game.PlaceId)
		if #list == 0 then return end
		SR.scan(game.PlaceId, list, function(chunk)
			if chunk then return end
			if SR.err then ctx.notify("Region scan stopped: " .. SR.err, 8)
			elseif SR.okN > 0 then ctx.notify("Region scan done: " .. SR.okN .. " new servers", 4) end
		end)
	end)
end
-- Infinite Yield names for commands that already exist here, so IY muscle memory works. Only where the name is still free.
do
	for a, c in pairs({ ws = "speed", walkspeed = "speed", grav = "gravity", jp = "jumppower", jpower = "jumppower", invis = "invisible",
		fb = "fullbright", rj = "rejoin", shop = "serverhop", info = "serverinfo", hipheight = "hheight", hh = "hheight",
		fr = "freeze", unfr = "thaw", noesp = "unesp", noxray = "unxray", unequip = "unequiptools" }) do
		if ctx.Aliases[c] and not ctx.Aliases[a] then ctx.Aliases[a] = ctx.Aliases[c] end
	end
end
warn("[KLOSAD] load run-work: " .. table.concat(PROF.n, ", ") .. ", ENTRY " .. math.floor((os.clock() - PROF.last) * 1000) .. "ms | wall " .. math.floor((os.clock() - PROF.t0) * 1000) .. "ms")
-- [/ENTRY]
