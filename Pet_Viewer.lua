-- Pet viewer: shows the pets (Verity and the dragon) of people who run the full KL rOSAD. View only: there is no pet of your own in here, no command and nothing that sends the signal.
-- Whose pets are shown is decided by pets/allowed.txt: salted SHA-256 of the owner's UserId, one per line. The UserId comes from Roblox's server and cannot be faked, so
-- playing the same signal does nothing for someone who is not on the list. No list = no pets.
local ctx = ...
local Players, RS = game:GetService("Players"), game:GetService("RunService")
local lp = Players.LocalPlayer
local BASE = "https://raw.githubusercontent.com/waterpb/KL-rOSAD-Components/main/pets/"
local SALT = "KL pets 1:"
local cfg, state, S = { dragons = true }, {}, {}
local dragonsSeen, veritySeen
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local K = {}
do -- the first 32 bits of the fraction of the cube roots of the first 64 primes
	local n = 2
	while #K < 64 do
		local prime = true
		for i = 2, math.floor(math.sqrt(n)) do if n % i == 0 then prime = false; break end end
		if prime then K[#K + 1] = math.floor((n ^ (1 / 3)) % 1 * 2 ^ 32) end
		n += 1
	end
end
local function sha256(s)
	local H = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
	local rot, xor, band, shr = bit32.rrotate, bit32.bxor, bit32.band, bit32.rshift
	local len = #s
	s ..= "\128" .. ("\0"):rep((55 - len) % 64) .. string.pack(">I8", len * 8)
	for at = 1, #s, 64 do
		local w = { string.unpack(">" .. ("I4"):rep(16), s, at) }
		for i = 17, 64 do
			local a, b = w[i - 15], w[i - 2]
			w[i] = (w[i - 16] + xor(rot(a, 7), rot(a, 18), shr(a, 3)) + w[i - 7] + xor(rot(b, 17), rot(b, 19), shr(b, 10))) % 2 ^ 32
		end
		local a, b, c, d, e, f, g, h = unpack(H)
		for i = 1, 64 do
			local t = h + xor(rot(e, 6), rot(e, 11), rot(e, 25)) + xor(band(e, f), band(bit32.bnot(e), g)) + K[i] + w[i]
			local u = xor(rot(a, 2), rot(a, 13), rot(a, 22)) + xor(band(a, b), band(a, c), band(b, c))
			a, b, c, d, e, f, g, h = (t + u) % 2 ^ 32, a, b, c, (d + t) % 2 ^ 32, e, f, g
		end
		for i, v in ipairs({ a, b, c, d, e, f, g, h }) do H[i] = (H[i] + v) % 2 ^ 32 end
	end
	return (("%08x"):rep(8)):format(unpack(H))
end
assert(sha256("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "pets: sha256")
if not (getcustomasset and writefile and isfile and readfile and makefolder) then return end
local ok, list = pcall(game.HttpGet, game, BASE .. "allowed.txt")
local listed, known = {}, {}
for h in (ok and type(list) == "string" and list or ""):gmatch("[^\r\n]+") do
	h = h:match("^%s*(%x+)%s*$")
	if h and #h == 64 then listed[h:lower()] = true end
end
if not next(listed) then return end
local function allowed(p)
	if p == lp then return false end
	if known[p.UserId] == nil then known[p.UserId] = listed[sha256(SALT .. string.format("%d", p.UserId))] == true end
	return known[p.UserId]
end
-- the models, fetched once when the first pet shows up. Name -> size in bytes: a file that does not fit is fetched again
local FILES = { ["body.png"] = 245439, ["body1.mesh"] = 13641, ["body10.mesh"] = 16009, ["body11.mesh"] = 15417, ["body12.mesh"] = 12457, ["body13.mesh"] = 13641, ["body14.mesh"] = 15417, ["body15.mesh"] = 14825, ["body16.mesh"] = 14825, ["body17.mesh"] = 17193, ["body18.mesh"] = 13641, ["body19.mesh"] = 16009, ["body2.mesh"] = 15417, ["body20.mesh"] = 18377, ["body21.mesh"] = 16009, ["body22.mesh"] = 13641, ["body23.mesh"] = 16009, ["body24.mesh"] = 15417, ["body25.mesh"] = 11865, ["body26.mesh"] = 11865, ["body27.mesh"] = 14233, ["body28.mesh"] = 14233, ["body29.mesh"] = 14233, ["body3.mesh"] = 17193, ["body30.mesh"] = 13049, ["body31.mesh"] = 13049, ["body32.mesh"] = 16009, ["body33.mesh"] = 16009, ["body34.mesh"] = 13641, ["body35.mesh"] = 13641, ["body36.mesh"] = 14233, ["body37.mesh"] = 14825, ["body38.mesh"] = 15417, ["body39.mesh"] = 31401, ["body4.mesh"] = 14825, ["body40.mesh"] = 36137, ["body5.mesh"] = 14825, ["body6.mesh"] = 13641, ["body7.mesh"] = 14825, ["body8.mesh"] = 13049, ["body9.mesh"] = 15417, ["eye.mesh"] = 16105, ["hand.mesh"] = 46641, ["head.mesh"] = 323585, ["head.png"] = 431623, ["jaw.mesh"] = 133233, ["legl.mesh"] = 10305, ["legu.mesh"] = 12545, ["mane.mesh"] = 374425, ["verity2_blink.png"] = 724, ["verity2_dizzy.png"] = 1648, ["verity2_face.png"] = 930, ["verity2_happy.png"] = 1218, ["verity2_heart.png"] = 866, ["verity2_icon.png"] = 1027, ["verity2_love.png"] = 1204, ["verity2_sleep.png"] = 575, ["verity2_surprised.png"] = 840, ["verity_armL.mesh"] = 28905, ["verity_armR.mesh"] = 28905, ["verity_foreL.mesh"] = 83305, ["verity_foreR.mesh"] = 83305, ["verity_head.mesh"] = 349625, ["verity_neck.mesh"] = 28905, ["verity_shinL.mesh"] = 48105, ["verity_shinR.mesh"] = 48105, ["verity_skin.png"] = 6685, ["verity_thighL.mesh"] = 28905, ["verity_thighR.mesh"] = 28905, ["verity_torso.mesh"] = 166505, ["whiskerL.mesh"] = 9209, ["whiskerR.mesh"] = 9209 }
local got = nil -- nil = not asked for, false = busy or failed, true = there
local function files()
	if got ~= nil then return got end
	got = false
	task.spawn(function()
		pcall(makefolder, "KLOSAD_Pets")
		for n, size in pairs(FILES) do
			local at = "KLOSAD_Pets/" .. n
			if not (isfile(at) and #readfile(at) == size) then
				local fine, body = pcall(game.HttpGet, game, BASE .. n)
				if not (fine and type(body) == "string" and #body == size) then return warn("[KLOSAD] pets: could not download " .. n) end
				writefile(at, body)
			end
		end
		got = true
	end)
	return got
end
local pics
local function pictures()
	if not pics then
		pics = {}
		for n in pairs(FILES) do
			local k = n:match("^(verity2_%w+)%.png$")
			local fine, id = pcall(getcustomasset, "KLOSAD_Pets/" .. n)
			if k and fine then pics[k] = id end
		end
	end
	return pics
end
-- ;verity: the yellow smiley ball from the Minecraft mod, without the talking. It hops after you, does tricks, rides on heads and turns into a monster; the Verity tool in your backpack picks it up and puts it down.
-- One local part moved by plain math, no physics. The KL signal tells other people who run this script (ctx.verityCode), each of them draws your ball on their own screen.
do
	local SIZE, HOP = 2.2, 0.36 -- diameter in studs, seconds of one hop
	local RADII, MODES = { 3, 5, 10, 15, 25, 40, 70, 100 }, { "follow", "held", "placed" } -- what the signal can say
	local B -- your ball; while someone else's is moved, theirs (everything between the swap and the swap back runs without a pause)
	local others, warm = {}, false -- player -> their ball; the faces are loaded
	local TRICKS = { "spin", "flip", "dance", "roll", "sleep", "wave", "dizzy", "love", "big", "transform", "stalk", "hunt" } -- the number is sent to the others (the 12th as 0), so this is full
	local function trickOf(code) return TRICKS[(code - 1) % 12 + 1] end
	do assert(trickOf(0) == "hunt" and trickOf(36) == "hunt" and trickOf(1) == "spin" and trickOf(47) == "stalk", "verity: trickOf") end
	local MONSTER = { transform = true, stalk = true, hunt = true }
	local SECS = { spin = 2.2, flip = 1.1, dance = 6, roll = 6, sleep = math.huge, wave = 3, dizzy = 5, love = 5, big = 3.2, joy = 1, transform = math.huge, stalk = math.huge, hunt = math.huge }
	local WHIMS = { "flip", "spin", "dance", "wave", "roll", "big" } -- by itself
	-- a changed picture needs a new name: the executor keeps showing the old one under the old name until Roblox restarts
	local YELLOW = Color3.fromRGB(238, 222, 22)
	local function dress(p) -- the look, for the ball and for the one in your hand
		p.Size, p.Color, p.Material, p.CanCollide, p.CanTouch, p.Massless, p.CastShadow = Vector3.one * SIZE, YELLOW, Enum.Material.SmoothPlastic, false, false, true, true
		local m = new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
		return m, new("Decal", { Face = Enum.NormalId.Front, Texture = B.face }, p)
	end
	local function ray(at, way) -- players are neither floor nor wall
		local skip = { B.ball }
		for _, p in ipairs(Players:GetPlayers()) do skip[#skip + 1] = p.Character end
		if state.blink then skip[#skip + 1] = state.blink.fake end
		local q = RaycastParams.new()
		q.FilterType, q.FilterDescendantsInstances, q.RespectCanCollide = Enum.RaycastFilterType.Exclude, skip, true
		return workspace:Raycast(at, way, q)
	end
	local function ground(at) -- the floor under a spot
		local hit = ray(at + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0))
		return hit and hit.Position
	end
	-- a hop that would go through something: over it when it is low, else up to it. How far to go and how high
	local function clear(from, to, high)
		local way = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		local hit = way.Magnitude > 0.1 and ray(from + Vector3.new(0, 1.1, 0), way)
		if not hit then return to, high end
		if not ray(from + Vector3.new(0, 7, 0), way) then return to, math.max(high, 8.5) end
		return from + way.Unit * math.max(0, hit.Distance - SIZE / 2), high
	end
	-- the next hop toward a goal: longer when it is far behind, so it keeps up with any speed. Returns where it lands and how high it goes
	local function hop(from, goal)
		local d = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
		local len = math.min(d.Magnitude, 4 + d.Magnitude * 0.4)
		return from + (len > 0.01 and d.Unit * len or Vector3.zero), math.clamp(len * 0.35, 1.1, 5)
	end
	do local to, h = hop(Vector3.zero, Vector3.new(10, 3, 0)); assert(math.abs(to.X - 8) < 1e-3 and to.Y == 0 and math.abs(h - 2.8) < 1e-3, "verity: hop") end
	local function jump(to, h, secs) B.from, B.to, B.h, B.t, B.secs = B.pos, to, h, 0, secs or HOP end
	-- what it picks by itself comes from the server clock and its owner's id: the same on everyone's screen
	local function dice(slot, salt) return Random.new(math.floor(slot) * 131 + B.id % 100003 + salt) end
	local function near(home, r, slot) local d = dice(slot, 7); local a, l = d:NextNumber() * 2 * math.pi, r * (0.35 + 0.65 * d:NextNumber()) return home + Vector3.new(math.cos(a) * l, 0, math.sin(a) * l) end
	local function play(trick, auto)
		B.trick, B.tt, B.auto = trick, 0, auto
		if B.mon then B.mon.kill, B.mon.dead, B.mon.did, B.mon.from, B.mon.hungry, B.mon.hands, B.mon.rest, B.mon.round, B.mon.act, B.mon.frame, B.mon.late = nil end
		for _, k in ipairs({ "yaw", "pitch", "roll" }) do B[k] = (B[k] + math.pi) % (2 * math.pi) - math.pi end -- whole turns are done: the rest blends back to zero
	end
	-- the head it can sit on: only of someone alive. Read only, nothing of the other player is touched
	local function headOf(p)
		local c = p == lp and ctx.char() or p.Character
		local h, hum = c and c:FindFirstChild("Head"), c and c:FindFirstChildOfClass("Humanoid")
		return h and hum and hum.Health > 0 and p.Parent and h:IsDescendantOf(workspace) and h or nil, c
	end
	local function top(head, char, now) -- how far above the middle of the head the hat or the hair ends
		if B.topOf ~= head or now > B.topAt then
			B.topOf, B.topAt, B.top = head, now + 2, head.Size.Y / 2
			for _, a in ipairs(char:GetChildren()) do
				local p = a:IsA("Accessory") and a:FindFirstChild("Handle")
				if p and (p:FindFirstChild("HatAttachment") or p:FindFirstChild("HairAttachment")) then
					local r, s = head.CFrame:ToObjectSpace(p.CFrame), p.Size / 2
					B.top = math.max(B.top, math.min(r.Position.Y + (math.abs(r.RightVector.Y) * s.X + math.abs(r.UpVector.Y) * s.Y + math.abs(r.LookVector.Y) * s.Z) * 0.9, head.Size.Y * 2.5))
				end
			end
		end
		return B.top - 0.1
	end
	local function ride(p) -- nil = down again, back to its owner
		if B.on or B.leap then B.pos, B.t, B.down = B.at, nil, true end
		B.head, B.on, B.leap, B.asked = p, false, false, workspace:GetServerTimeNow()
	end
	local function face(name)
		if B.shown ~= name then B.shown = name; B.decal.Texture = B.ids["verity2_" .. name] or B.face end
	end
	-- its other shape: a tall thin monster with the same grin, our own model (repo/verity). Each part has its joint at its origin, drawn at 1 = one stud and scaled while it grows
	local NEAR, FAR = 100, 170 -- how far away it stays while it stalks
	local BONES, HIP, LEG, SHIN = { "torso", "neck", "head", "armR", "foreR", "armL", "foreL", "thighR", "shinR", "thighL", "shinL" }, 5.85, 3, 2.85
	local model -- file -> asset id; false = could not be loaded. The executor caches by file name alone, without the folder: no name here may exist in dragon/ too
	local function monster() -- its parts, into B
		if model == nil then
			model = {}
			for _, n in ipairs({ "skin.png", unpack(BONES) }) do
				local ok, id = pcall(getcustomasset, "KLOSAD_Pets/verity_" .. (n:find("%.") and n or n .. ".mesh"))
				if not (ok and type(id) == "string" and id ~= "") then model = false; break end
				model[n] = id
			end
		end
		if not model then return false end
		local m = { box = new("Folder", { Name = "Monster" }, B.ball), at = B.pos, y = B.pos.Y, speed = 0, step = 0, stuck = 0, dir = B.look, walk = false, floorAt = 0, twitch = 0, tilt = 0.4, yaw = 0, pitch = 0 }
		for _, n in ipairs(BONES) do
			local p = new("Part", { Name = n, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = true, Material = Enum.Material.SmoothPlastic, Size = Vector3.new(2, 4, 2) }, m.box)
			m[n], m[n .. "M"] = p, new("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = model[n], TextureId = model["skin.png"], Scale = Vector3.zero }, p)
		end
		B.mon = m
		return true
	end
	-- how far each leg swings and its knee bends; hips = how high they are then: the lower foot stands on the floor
	local function gait(step, amp)
		local a, b = amp * math.sin(step), amp * math.sin(step + math.pi)
		local ka, kb = amp * 1.5 * math.max(0, math.cos(step)) + 0.06, amp * 1.5 * math.max(0, math.cos(step + math.pi)) + 0.06
		return a, ka, b, kb
	end
	local function hips(a, ka, b, kb) return math.max(math.cos(a) * LEG + math.cos(a - ka) * SHIN, math.cos(b) * LEG + math.cos(b - kb) * SHIN) end
	do assert(math.abs(hips(gait(0, 0)) - HIP) < 0.02, "verity: gait") end
	local function flat(a, b) return Vector3.new(b.X - a.X, 0, b.Z - a.Z) end
	local function without() -- everything solid but the players and itself
		local skip, q = { B.ball }, OverlapParams.new()
		for _, p in ipairs(Players:GetPlayers()) do skip[#skip + 1] = p.Character end
		q.FilterType, q.FilterDescendantsInstances, q.RespectCanCollide = Enum.RaycastFilterType.Exclude, skip, true
		return q
	end
	local function inside(at, floor) return #workspace:GetPartBoundsInBox(CFrame.new(at.X, floor + 6.5, at.Z), Vector3.new(1.5, 2.5, 1.5), without()) > 0 end -- in a wall, not over something low
	local function solid(from, go) -- a step that stops at a wall and slides along it
		for _ = 1, 2 do
			local len = go.Magnitude
			local hit = len > 1e-4 and ray(from, go.Unit * (len + 1.2))
			if not hit then return go end
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
			if n.Magnitude < 0.1 then return go end -- a floor or a slope
			go -= n.Unit * math.min(0, go:Dot(n.Unit))
		end
		return ray(from, go.Magnitude > 1e-4 and go.Unit * (go.Magnitude + 1.2) or Vector3.yAxis * 0.01) and Vector3.zero or go
	end
	-- the next point on the way to a spot: around walls when the game knows a path
	local function route(goal, now)
		local m = B.mon
		local from = Vector3.new(m.at.X, m.y + 2.5, m.at.Z)
		if now > (m.seeAt or 0) then m.seeAt = now + 0.25; m.open = not ray(from, Vector3.new(goal.X, m.y + 2.5, goal.Z) - from) end
		if m.open or m.ghost or m.hungry and m.direct or flat(m.at, goal).Magnitude < 4 then m.path = nil; return goal end
		if not m.asking and now > (m.askAt or 0) and (not m.path or flat(m.pathTo, goal).Magnitude > 6) then
			m.asking, m.askAt = true, now + 1.5
			task.spawn(function()
				local ok, points = pcall(function()
					local p = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true })
					p:ComputeAsync(from, goal)
					return p.Status == Enum.PathStatus.Success and p:GetWaypoints() or nil
				end)
				m.asking, m.path, m.point, m.pathTo = false, ok and points or nil, 2, goal
			end)
		end
		if m.path then
			while m.path[m.point] and flat(m.at, m.path[m.point].Position).Magnitude < 2 do m.point += 1 end
			if m.path[m.point] then return m.path[m.point].Position end
			m.path = nil
		end
		return m.asking and now < m.askAt + 0.5 and m.at or goal -- no answer: straight on
	end
	local function move(dt, to, want, now) -- one step toward a spot, on the floor
		local m = B.mon
		local goal = want > 0 and route(to, now) or m.at
		local way = Vector3.new(goal.X - m.at.X, 0, goal.Z - m.at.Z)
		m.speed += ((B.form >= 1 and want or 0) - m.speed) * (1 - math.exp(-6 * dt))
		if way.Magnitude > 0.1 then
			m.dir = m.dir:Lerp(way.Unit, 1 - math.exp(-5 * dt))
			m.dir = m.dir.Magnitude > 0.05 and m.dir.Unit or way.Unit
			local go = way.Unit * math.min(m.speed * dt, way.Magnitude)
			if not m.ghost then go = solid(Vector3.new(m.at.X, m.y + 5.2, m.at.Z), go) end -- what is lower than that it climbs over
			-- no headway for a second, or ages on the same way: through it, until it is free again
			m.stuck = go.Magnitude < 0.3 * m.speed * dt and m.stuck + dt or math.max(0, m.stuck - dt)
			if not m.toWas or flat(m.toWas, to).Magnitude > 8 then m.toWas, m.toAt = to, now end
			if not m.ghost and (m.stuck > 1 or now - m.toAt > 20) then m.ghost, m.stuck, m.toAt = now + 0.8, 0, now end
			m.at += go
		end
		if m.ghost and now > m.ghost and not inside(m.at, m.y) then m.ghost = nil end
		if want <= 0 then m.toWas = nil		end
		if now > m.floorAt then
			m.floorAt = now + 0.1
			local f = ground(Vector3.new(m.at.X, m.hungry and m.y or math.clamp(m.y, to.Y - 12, to.Y + 12), m.at.Z)) -- on the hunt it may be up on a roof
			m.floor = f and f.Y or to.Y
		end
		m.y += ((m.floor or to.Y) - m.y) * (1 - math.exp(-10 * dt))
		B.pos = Vector3.new(m.at.X, m.y, m.at.Z)
	end
	local function walk(dt, home, R, now) -- after its owner, on foot instead of hopping
		local m = B.mon
		m.peek, m.crouch, m.spot = 0, 0, nil
		m.crawl = dice(now / 15, 23):NextNumber() < 0.3 and 1 or 0 -- now and then it follows on all fours
		if flat(m.at, home).Magnitude > 150 then m.at, m.y = home + Vector3.new(6, 0, 0), home.Y end -- you teleported
		local d = flat(m.at, home).Magnitude
		if d > math.max(7, R * 0.7) then m.walk = true elseif d < 5 then m.walk = false end
		if d > 80 then m.ghost = m.ghost or now + 0.5 end -- left far behind
		move(dt, m.walk and home or m.at, m.walk and math.max(5, (d - 5) * 2.5) or 0, now) -- faster the farther it is, so nobody outruns it
	end
	local TALL = { { 0, 10.6 }, { 0.5, 9 }, { 1, 5.4 }, { 2, 3.7 } } -- how low it gets (2 = flat on all fours) and how high it still is then
	local function room(spot, floor) -- not inside something; the floor there may be a bit lower or higher than the prey's
		local f = ground(Vector3.new(spot.X, floor, spot.Z))
		return f and math.abs(f.Y - floor) < 15 and #workspace:GetPartBoundsInBox(CFrame.new(spot.X, f.Y + 3, spot.Z), Vector3.new(1.5, 3, 1.5), without()) == 0 and f.Y or nil
	end
	-- the map around the prey, one eighth of the ring at a time: what is big enough to hide behind, as directions to look in. Plus one plain look, for walls the parts do not show (terrain)
	local function scan(eye, floor, a, ways)
		local q, l, at = without(), {}, Vector3.new(math.cos(a), 0, math.sin(a))
		q.MaxParts = 250
		for _, p in ipairs(workspace:GetPartBoundsInRadius(eye + at * (NEAR + 25), 48, q)) do
			local top2, wide, d = p.Position.Y + p.Size.Y / 2 - floor, math.max(p.Size.X, p.Size.Z), flat(eye, p.Position).Magnitude
			if p.Transparency < 0.5 and top2 > 3.7 and p.Position.Y - p.Size.Y / 2 < floor + 2 and wide > 2 and wide < 200 and d > NEAR - 10 then l[#l + 1] = { p, math.random() } end
		end
		table.sort(l, function(b, c) return b[2] < c[2] end)
		for i = 1, math.min(#l, 8) do local p = l[i][1]; ways[#ways + 1] = (Vector3.new(p.Position.X, math.clamp(p.Position.Y, floor + 1.5, eye.Y), p.Position.Z) - eye) * 1.3 end
		ways[#ways + 1] = at * FAR
	end
	-- a place to hide that way: behind what the prey sees there, next to where it ends. Returns where to stand, which way to lean out, how low to get, does leaning out show it
	local function cover(eye, floor, aim)
		local hit = ray(eye, aim)
		local dist = hit and flat(eye, hit.Position).Magnitude or 0
		if dist < NEAR - 5 or dist > FAR or hit.Position.Y < floor + 0.5 then return nil end
		local way = flat(eye, hit.Position).Unit
		local side = Vector3.new(-way.Z, 0, way.X)
		local reach = 1 + 7 / dist
		if hit.Position.Y < eye.Y - 0.1 then reach = math.min(reach, (eye.Y - floor - 0.3) / (eye.Y - hit.Position.Y)) end -- not into the floor
		local function past(d) return not ray(eye, (hit.Position + side * d - eye) * reach) end
		local function hidden(at, h) return ray(eye, Vector3.new(at.X, h, at.Z) - eye) ~= nil end
		for _, s in ipairs({ 1, -1 }) do
			for d = 1.5, 12, 1.5 do
				if past(s * d) then -- it ends here
					local a, b = d - 1.5, d
					for _ = 1, 3 do local c = (a + b) / 2; if past(s * c) then b = c else a = c end end
					for _, deep in ipairs({ 2.4, 5, 9 }) do -- however thick it is
						local at = eye + way * (dist + deep) + side * s * (a * (1 + deep / dist) - 1.6)
						local low2 = room(at, floor)
						if low2 then
							for _, t in ipairs(TALL) do
								if hidden(at, low2 + t[2]) and hidden(at - side * s * 1.1, low2 + t[2]) and hidden(at + side * s * 1.1, low2 + t[2]) then
									local out = not hidden(at + side * s * (t[1] == 0 and 2.3 or 1.3), low2 + math.max(2, t[2] - 1.2)) -- how far its head gets out
									if out or t[1] >= 0.5 then return Vector3.new(at.X, low2, at.Z), side * s, t[1], out end
									break
								end
							end
						end
					end
					break
				end
			end
		end
		return nil
	end
	local function watched(p, head, at) -- does that player look at it? Yours: the camera, others: where the head points
		local d = at - head.Position
		local see = p == lp and workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or head.CFrame.LookVector
		return d.Magnitude > 0.1 and see:Dot(d.Unit) > 0.96
	end
	local hunt -- the stalking, below: a chase rests with it
	-- ;verity hunt: how it ends. Only drawn here: the monster stays in front of whoever it caught, their own script moves them. The hands follow the real neck, see pose
	local HOLD, OVER = 3.3, 2.8 -- how far in front of it, seconds until the impact
	local function kill(dt, head)
		local m = B.mon
		m.kill += dt
		m.speed, m.crawl, m.crouch = 0, 0, 0
		local t = m.kill
		local function ease(a, b) local u = math.clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
		if head and not m.dead then
			local low = head.Size.Y * 0.6 -- from the middle of the head to the neck
			local neck = head.Position - head.CFrame.UpVector * low
			if not m.from then
				m.from, m.y = neck, math.clamp(m.y, neck.Y - 8.4, neck.Y - 1) -- up to someone who flies
			end
			m.at = m.at:Lerp(Vector3.new(neck.X, m.at.Y, neck.Z) - m.dir * HOLD, 1 - math.exp(-12 * dt))
			m.y = math.clamp(m.y, neck.Y - 9, neck.Y - 0.5)
			m.throat = neck
			if t > OVER + 5 then m.dead, m.failed = t, true end -- god mode, or a version without this
		elseif not m.dead then m.dead = t end -- on every screen the end comes with their death, not with the clock
		m.hands = (not m.dead or t < m.dead + 0.9) and not m.failed and m.throat or nil
		m.tilt, m.twitch = 0.8 * ease(1.1, 2.4), B.now + 1
		B.pos = Vector3.new(m.at.X, m.y, m.at.Z)
		if m.dead and t > m.dead + (m.failed and 0.3 or 1.8) then
			m.failed = nil
			play(nil)
		end
	end
	-- over things on the hunt: a leap over what is low, up the wall like a spider for the rest
	local function tilted(up, look) return CFrame.fromMatrix(Vector3.zero, look:Cross(up), up, -look) end
	local function leap(to, clear2, a, b) -- a jump to a spot; clear2 = how high it must be between a and b (0 to 1 of the way)
		local m = B.mon
		local from = Vector3.new(m.at.X, m.y, m.at.Z)
		local h = 1.5
		for _, u in ipairs(clear2 and { math.clamp(a, 0.15, 0.85), math.clamp(b, 0.15, 0.85) } or {}) do h = math.max(h, (clear2 - (from.Y + (to.Y - from.Y) * u)) / (4 * u * (1 - u))) end
		m.act = { t = 0, from = from, to = to, h = h, secs = math.clamp(0.35 + (to - from).Magnitude / 60 + h / 40, 0.45, 1.6), dir = flat(from, to).Magnitude > 0.5 and flat(from, to).Unit or m.dir }
	end
	local function obstacle(aim, far) -- what is right in front of it: starts the leap or the climb, true when it did
		local m = B.mon
		local at = Vector3.new(m.at.X, m.y, m.at.Z)
		local hit
		for _, y in ipairs({ 1.3, 2.8, 4.6 }) do
			local o = ray(at + Vector3.new(0, y, 0), aim * far)
			if o and math.abs(o.Normal.Y) < 0.5 and (not hit or o.Distance < hit.Distance) then hit = o end
		end
		if not hit then
			-- the edge of a roof: down in one leap
			local f = m.y - ((ground(at) or at).Y) < 1 and not ray(at + Vector3.new(0, 3, 0), aim * 7) and ray(at + aim * 3 + Vector3.new(0, 3, 0), Vector3.new(0, -200, 0))
			if f and m.y - f.Position.Y > 8 then
				local g = ray(at + aim * 8 + Vector3.new(0, 3, 0), Vector3.new(0, -200, 0)) or f
				leap(g.Position, m.y + 0.5, 0.15, 0.42) -- clear of the edge
				return true
			end
			return false
		end
		local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
		local inner = hit.Position - n * 0.4
		local function top2(h) -- its upper edge, looked for from that high above the feet; started inside of it the ray sees nothing or the floor
			local o = ray(Vector3.new(inner.X, m.y + h, inner.Z), Vector3.new(0, -h - 1, 0))
			return o and o.Position.Y > hit.Position.Y - 0.1 and o.Position.Y or nil
		end
		local low = top2(9.5)
		if low then
			if low - m.y < 1.2 or ray(at + Vector3.new(0, 1, 0), Vector3.new(0, low - m.y + 4, 0)) then return false end
			local land, wide = Vector3.new(inner.X, low, inner.Z) + aim * 1.5, 1.5
			if not ray(Vector3.new(hit.Position.X, low + 2, hit.Position.Z) - aim, aim * 16) then
				for s = 1, 12 do -- where it ends; wider than that: onto it
					local q = hit.Position + aim * (s + 1)
					local f = ray(Vector3.new(q.X, low + 2, q.Z), Vector3.new(0, -60, 0))
					if f and f.Position.Y < low - 1 then land, wide = f.Position + aim * 2, s; break end
				end
			end
			local len = math.max(flat(at, land).Magnitude, 0.1)
			leap(land, low + 0.8, flat(at, hit.Position).Magnitude / len, (flat(at, hit.Position).Magnitude + wide) / len)
			return true
		end
		local high = top2(200)
		local up = m.prey.Position.Y - m.y > 8 -- they are up there
		if not high or m.under2 or high - m.y > (up and 200 or 60) or ray(hit.Position + n * 1.5, Vector3.new(0, high - hit.Position.Y + 2, 0)) then -- they are inside, it is too high or something sticks out: around it
			m.around = B.now + 6
			return false
		end
		m.act = { t = 0, n = n, wall = hit.Position, from = at, y = m.y + 1, top = high, turn = m.dir }
		return true
	end
	local PULL = 2.6 -- seconds it takes to drag itself onto the roof
	local function acting(dt) -- one step of the leap or the climb
		local m = B.mon
		local a = m.act
		a.t += dt
		local function ease(x, y) local u = math.clamp((a.t - x) / (y - x), 0, 1) return u * u * (3 - 2 * u) end
		m.crawl, m.crouch, m.peek, m.hands, m.late = 1, 0, 0, nil, nil
		local pos
		if a.to then
			local u = math.min(a.t / a.secs, 1)
			pos = a.from:Lerp(a.to, u) + Vector3.new(0, 4 * a.h * u * (1 - u), 0)
			local rise = math.clamp((a.to.Y - a.from.Y + 4 * a.h * (1 - 2 * u)) / math.max(flat(a.from, a.to).Magnitude, 6), -1, 1) * 0.6 * math.min(1, 6 * u, 6 * (1 - u)) -- nose up, then down
			local r = math.atan(rise)
			m.dir, m.speed, m.stretch = a.dir, 1, math.sin(math.pi * u)
			m.frame = tilted(Vector3.yAxis * math.cos(r) - a.dir * math.sin(r), a.dir * math.cos(r) + Vector3.yAxis * math.sin(r))
			if u >= 1 then m.act = nil end
		else
			local n = a.n
			local edge = Vector3.new(a.wall.X, a.top, a.wall.Z)
			local turn = 1 -- 0 = flat on the wall, 1 = on the floor
			if not a.pull then
				turn = 1 - ease(0, 0.35)
				if turn < 0.3 then a.y = math.min(a.y + math.clamp(15 + (m.hungry or 0) * 0.4, 15, 30) * dt, a.top - 2.3) end
				m.speed = 9
				pos = a.from:Lerp(Vector3.new(a.wall.X, a.y, a.wall.Z), 1 - turn)
				if a.y >= a.top - 2.3 and turn <= 0 then a.pull, a.t = a.y, 0 end -- its head is over the edge
			else
				-- one hand over the edge, then the other, a look, two slow heaves
				local u = a.t / PULL
				local heave = 0.45 * ease(0.3 * PULL, 0.55 * PULL) + 0.55 * ease(0.65 * PULL, PULL)
				turn = math.clamp((heave - 0.3) / 0.7, 0, 1)
				local out = math.clamp((heave - 0.45) / 0.55, 0, 1)
				pos = Vector3.new(edge.X, a.pull + (a.top - a.pull) * math.min(heave / 0.45, 1), edge.Z) - n * 3.2 * out
				m.speed = heave > 0.45 and u < 1 and 2 or 0
				m.late = ease(0.1 * PULL, 0.22 * PULL)
				m.hands = heave < 0.7 and edge - n * 1.3 + Vector3.new(0, 0.1, 0) or nil
				if u >= 1 then m.act = nil end
			end
			local r = turn * math.pi / 2
			m.frame = tilted(n * math.cos(r) + Vector3.yAxis * math.sin(r), Vector3.yAxis * math.cos(r) - n * math.sin(r))
			m.dir = -n
		end
		m.at, m.y = Vector3.new(pos.X, m.at.Y, pos.Z), pos.Y
		if not m.act then m.frame, m.stretch, m.floor, m.floorAt, m.ghost, m.stuck = nil, 0, pos.Y, 0, nil, 0 end
		B.pos = Vector3.new(pos.X, m.y, pos.Z)
	end
	local HUNTS, RESTS = 30, 20 -- seconds of running after someone, then of hiding and staring, over and over; everyone's screen counts the same
	local function chase(dt, home, now) -- on all fours until it is close, faster the longer it takes
		local m, p = B.mon, B.prey
		if m.rest and p and headOf(p) then
			if now < m.rest then return hunt(dt, home, now) end
			m.rest, m.round = nil, (m.round or 0) + 1
		end
		B.now = now
		local head = p and headOf(p)
		if m.kill then return kill(dt, head) end
		if not head then
			if p then play(nil) end -- gone, or something else was faster
			return walk(dt, home, 10, now)
		end
		m.prey, m.spot, m.peek, m.crouch = head, nil, 0, 0
		local eye = head.Position
		if now > (m.underAt or 0) or m.underOf ~= p then m.underAt, m.underOf = now + 0.1, p; local f = ground(eye); m.under = f and f.Y or eye.Y - 4.5; m.under2 = eye.Y - m.y < 8 and ray(eye, Vector3.new(0, 60, 0)) ~= nil end
		if m.act then return acting(dt) end
		local floor = Vector3.new(eye.X, m.under, eye.Z)
		if flat(m.at, eye).Magnitude > FAR + 80 then m.at, m.y = floor - Vector3.new(head.CFrame.LookVector.X, 0, head.CFrame.LookVector.Z) * NEAR, floor.Y end
		if (m.hungry or 0) > HUNTS and math.abs(m.y - m.under) < 8 then -- not this time: back into hiding
			m.rest, m.hungry, m.hands, m.spot, m.ways, m.nextLook = now + RESTS, nil, nil, nil, nil, nil
			return hunt(dt, home, now)
		end
		local d = flat(m.at, eye).Magnitude
		if B.form >= 1 then m.hungry = (m.hungry or 0) + dt end
		m.crawl = d > 25 and 1 or 0
		m.hands = d < 25 and m.at + m.dir * 6 + Vector3.new(0, m.y - m.at.Y + 7.5, 0) or nil
		local high = eye.Y - m.y
		if B.form >= 1 and d < 4.5 and high < 14 and high > -4 then
			m.kill, m.dir = 0, d > 0.3 and flat(m.at, eye).Unit or m.dir
			return kill(dt, head)
		end
		m.direct = not m.under2 and now > (m.around or 0)
		m.above = high < -4 and d < 6 and (m.above or 0) + dt or 0 -- on the roof over them: after a second through it
		if m.above > 1 then m.y, m.floor, m.above = m.under, m.under, 0 end
		if B.form >= 1 and not m.ghost and d > 0.5 then
			if high >= 14 and d < 9 and not ray(Vector3.new(m.at.X, m.y + 5, m.at.Z), Vector3.new(0, high, 0)) then leap(eye - Vector3.new(0, 8, 0)) -- they fly
			else obstacle(flat(m.at, eye).Unit, math.min(d, 4 + m.speed * 0.08)) end
			if m.act then return acting(dt) end
		end
		move(dt, floor, math.clamp(22 + d * 0.5 + (m.hungry or 0) * 2.5 + (m.round or 0) * 8, 22, 160), now)
	end
	hunt = function(dt, home, now) -- hides behind walls around someone, leans out to stare and ducks when they look
		local m = B.mon
		local p = B.prey and headOf(B.prey) and B.prey or B.owner or lp
		local head = headOf(p)
		if not head then return walk(dt, home, 10, now) end
		m.prey = head
		local eye = head.Position
		if now > (m.underAt or 0) or m.underOf ~= p then m.underAt, m.underOf = now + 0.3, p; local f = ground(eye); m.under = f and f.Y or eye.Y - 4.5 end
		local floor = Vector3.new(eye.X, m.under, eye.Z)
		if flat(m.at, eye).Magnitude > FAR + 80 then m.at, m.y, m.spot = floor - Vector3.new(head.CFrame.LookVector.X, 0, head.CFrame.LookVector.Z) * (NEAR + 20), floor.Y, nil end
		-- the search: reads the map, then tries one direction each frame, all of them before it picks
		if not m.spot and now > (m.nextLook or 0) then
			if not m.ways then m.ways, m.look, m.ring, m.best = {}, 0, 0, nil end
			if m.ring < 8 then m.ring += 1; scan(eye, floor.Y, m.ring * math.pi / 4, m.ways)
			else m.look += 1 end
			if m.ring < 8 or m.look == 0 then m.look = 0
			elseif m.ways[m.look] then
				local spot, side, low, out = cover(eye, floor.Y, m.ways[m.look])
				if spot and not (m.old and flat(m.old, spot).Magnitude < 8) and flat(eye, spot).Magnitude >= NEAR then
					local score = math.abs(flat(eye, spot).Magnitude - NEAR - 10) * 0.5 + flat(m.at, spot).Magnitude * 0.15 + low * 3 + 20 * math.random() -- not too close, not too far, not always the same
					if not m.best or score < m.best then m.best, m.found = score, { spot, side, low, out } end
				end
			else
				m.ways, m.old = nil, nil
				if m.best then
					m.spot, m.side, m.low, m.out = unpack(m.found)
					m.state, m.till, m.seen, m.sneak = "go", 0, 0, (m.low == 2 or math.random() < 0.45) and 1 or 0 -- on foot or on all fours
				else m.nextLook = now + 1.5 end
			end
		end
		local away = flat(eye, m.at)
		if not m.spot then -- nothing to hide behind: it stands far off and stares
			m.peek, m.crouch = 0, 0
			m.crawl = dice(now / 11, 29):NextNumber() < 0.4 and 1 or 0
			local d = away.Magnitude
			local goal = floor + (d > 0.1 and away.Unit or Vector3.xAxis) * (NEAR + 15)
			m.walk = d > FAR or d < NEAR or m.walk and math.abs(d - NEAR - 15) > 3
			move(dt, m.walk and goal or m.at, m.walk and math.clamp(math.abs(d - NEAR - 15) * 1.5, 6, 45) or 0, now)
		else
			local d = flat(m.at, m.spot).Magnitude
			local dist = flat(eye, m.spot).Magnitude
			if now > (m.checkAt or 0) then -- still a hiding place?
				m.checkAt = now + 0.4
				local h = 10.6
				for _, t in ipairs(TALL) do if t[1] == m.low then h = t[2] end end
				if dist > FAR + 15 or dist < NEAR - 5 or not ray(eye, Vector3.new(m.spot.X, m.spot.Y + h, m.spot.Z) - eye) then m.old, m.spot = m.spot, nil; return end
			end
			move(dt, m.spot, d > 0.6 and math.clamp(d * 2, 9, 45) or 0, now)
			if d < 1 then
				m.dir = m.dir:Lerp(-away.Unit, 1 - math.exp(-8 * dt))
				m.dir = m.dir.Magnitude > 0.05 and m.dir.Unit or -away.Unit
				local up = m.state == "peek" and m.over -- over the top: just high enough to see
				m.crouch, m.crawl = up and (m.low == 2 and 0.8 or m.low - 0.5) or math.min(m.low, 1), m.low == 2 and not up and 1 or 0
				if m.state == "go" then m.state, m.till = "hide", now + 1 + 2 * math.random() end
				if m.state == "hide" then
					m.peek = 0
					if now > m.till then m.state, m.till, m.seen, m.over = "peek", now + 5 + 5 * math.random(), 0, m.low >= 0.5 and (not m.out or math.random() < 0.4) end
				elseif m.state == "peek" then
					m.peek = m.over and 0 or 1
					m.seen = watched(p, head, m.head.CFrame.Position) and m.seen + dt or math.max(0, m.seen - dt)
					if m.seen > 0.7 then m.state, m.till = "duck", now + 1.5 + 2 * math.random() elseif now > m.till then m.state, m.till = "duck", now + 1 end
				else -- ducked: a moment later it is somewhere else
					m.peek = 0
					if now > m.till then m.old, m.spot = m.spot, nil end
				end
			else
				m.peek, m.crouch, m.crawl = 0, 0, m.sneak
			end
		end
	end
	local function base0(dir) return CFrame.lookAt(Vector3.zero, dir) end
	-- two bones from a joint to a point: the direction of both, bent toward pole. Bones hang down their own -Y, look along -Z
	local function bone(a, b, front)
		local y = (a - b).Unit
		local z = -(front - y * front:Dot(y))
		z = z.Magnitude > 1e-3 and z.Unit or y:Cross(Vector3.xAxis).Unit
		return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
	end
	local function reach(from, to, l1, l2, pole, front)
		local d = to - from
		local len = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, l1 + l2 - 0.01)
		local dir = d.Unit
		local p = pole - dir * pole:Dot(dir)
		p = p.Magnitude > 1e-3 and p.Unit or dir:Cross(Vector3.xAxis).Unit
		local x = (l1 * l1 - l2 * l2 + len * len) / (2 * len)
		local knee = from + dir * x + p * math.sqrt(math.max(0, l1 * l1 - x * x))
		return bone(from, knee, front), bone(knee, from + dir * len, front)
	end
	do
		local up, low2 = reach(Vector3.new(0, 2, 0), Vector3.new(3, 0, 0), 3, 2.85, Vector3.yAxis, Vector3.new(0, 0, -1))
		local e = Vector3.new(0, 2, 0) + up * Vector3.new(0, -3, 0) + low2 * Vector3.new(0, -2.85, 0) - Vector3.new(3, 0, 0)
		assert(e.Magnitude < 1e-3, "verity: reach")
	end
	-- the jitter: joints jump to a new wrong angle 18 times a second. Always a little, wild in short bursts, worse the longer it stares at someone
	local LOOSE = { head = 1, neck = 0.6, torso = 0.18, armR = 0.7, armL = 0.7, foreR = 0.9, foreL = 0.9 } -- legs stay put, it has to stand
	local function crazy(m, dt, now)
		m.stare = (m.kill and not m.dead or m.peekNow > 0.8 or m.state == "peek" and m.spot and m.over) and math.min((m.stare or 0) + dt / 6, 1) or math.max((m.stare or 0) - dt * 2, 0)
		if now > (m.fitAt or 0) then m.fitTill = now + 0.25 + 0.7 * math.random(); m.fitAt = m.fitTill + (2 + 5 * math.random()) * (1 - 0.7 * m.stare) end
		if now > (m.jitAt or 0) then
			m.jitAt, m.jit = now + 1 / 18, m.jit or {}
			local much = math.max(0.025, now < m.fitTill and 0.32 or 0, 0.2 * m.stare)
			for n, k in pairs(LOOSE) do
				if n:find("^arm") or n:find("^fore") then k *= (1 - 0.7 * (m.crawlNow or 0)) * (1 - (m.gripNow or 0)) end -- it stands on those, or holds someone
				m.jit[n] = CFrame.Angles((math.random() - 0.5) * 2 * much * k, (math.random() - 0.5) * 2 * much * k, (math.random() - 0.5) * 2.4 * much * k)
			end
		end
	end
	local function pose(dt, now) -- every part of the monster, at B.pos
		local m, f = B.mon, B.form
		local k = f * f * (3 - 2 * f)
		local amp = math.clamp(m.speed / 22, 0, 1) * 0.55
		m.crawlNow = (m.crawlNow or 0) + ((m.crawl or 0) - (m.crawlNow or 0)) * (1 - math.exp(-5 * dt))
		local four = m.crawlNow * k
		if amp > 0.02 then m.step += m.speed * dt * 2 * math.pi / (4 * (LEG + SHIN) * math.sin(amp + 0.12) * (1 - four) + 4.4 * four) end -- short quick steps on all fours
		local a, ka, b, kb = gait(m.step, amp)
		m.crouchNow = (m.crouchNow or 0) + ((m.crouch or 0) - (m.crouchNow or 0)) * (1 - math.exp(-5 * dt))
		m.peekNow = (m.peekNow or 0) + ((m.peek or 0) - (m.peekNow or 0)) * (1 - math.exp(-((m.peek or 0) > 0 and 2.5 or 12) * dt)) -- slowly out, quickly back
		crazy(m, dt, now)
		m.gripNow = (m.gripNow or 0) + ((m.hands and (m.kill and 1 or 0.7) or 0) - (m.gripNow or 0)) * (1 - math.exp(-14 * dt))
		if m.kill then m.gripNow = math.max(m.gripNow, m.hands and math.min(m.kill / 0.3, 1) or 0) end
		if m.hands then m.handsAt = m.hands end
		local grab = m.handsAt and (CFrame.new(B.pos) * (m.frame or base0(m.dir))):PointToObjectSpace(m.handsAt) -- where its hands go
		local bow = m.kill and grab and math.clamp((7.6 - grab.Y) / 7, 0, 1) * m.gripNow or 0 -- down to someone lower
		local out = m.peekNow * (m.side and base0(m.dir):VectorToObjectSpace(m.side).X or 0) -- how far it leans to its right
		local low = math.max(1 - k, m.crouchNow, bow * 0.55) -- folded up at first, it unfolds while it grows
		a += low * 1.45; b += low * 1.35; ka += low * 2.7; kb += low * 2.6
		local hip = hips(a, ka, b, kb)
		if now > m.twitch then m.twitch = now + 1.5 + 4 * math.random(); m.tilt = (math.random() < 0.5 and -1 or 1) * (0.25 + 0.4 * math.random()) end -- the head snaps over to the other side
		m.tiltNow = (m.tiltNow or 0) + (m.tilt - (m.tiltNow or 0)) * (1 - math.exp(-14 * dt))
		local breath = math.sin(now * 1.6)
		local s = 0.08 + 0.92 * k
		local shake = f < 1 and CFrame.new(math.sin(now * 61) * 0.12, 0, math.cos(now * 53) * 0.12) or CFrame.new()
		local lean = 0.06 + amp * 0.35 + low * 0.9 + bow * 0.55
		local base = CFrame.new(B.pos) * shake * (m.frame or base0(m.dir))
		local function put(n, at) -- joints are moved by the scale too, so it stays in one piece
			if m.jit[n] then at = at * m.jit[n] end
			m[n].CFrame = base * CFrame.new(at.Position * s) * at.Rotation
			m[n .. "M"].Scale = Vector3.one * s
			return at
		end
		local go = math.min(m.speed / 4, 1)
		lean += (1.5 - lean) * four
		hip += (1.25 + 0.5 * go + 0.1 * math.sin(m.step * 2) * go - hip) * four
		local waist = CFrame.new(out * 0.5, hip, 1.8 * four)
		local torso = put("torso", waist * CFrame.Angles(0, 0, -0.62 * out) * CFrame.Angles(-lean, 0.12 * math.sin(m.step) * (amp + 0.5 * four * go), 0.02 * breath))
		-- it looks down at whoever is closest, else at its owner
		local eye = m.kill and { Position = m.throat + Vector3.new(0, 0.7, 0) } or (B.trick == "stalk" or B.trick == "hunt") and m.prey or B.eye and B.eye.Character and B.eye.Character:FindFirstChild("Head") or m.owner
		local yaw, pitch = 0, 0
		if eye and k > 0.9 then
			local d = base:PointToObjectSpace(eye.Position) - Vector3.new(0, hip + 4.2 * math.cos(lean), -4.2 * math.sin(lean) + 1.8 * four)
			yaw, pitch = math.clamp(math.atan2(-d.X, -d.Z), -1.1, 1.1), math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.7, 0.4)
		end
		m.yaw += (yaw - m.yaw) * (1 - math.exp(-6 * dt)); m.pitch += (pitch - m.pitch) * (1 - math.exp(-6 * dt))
		local neck = put("neck", torso * CFrame.new(0, 3.2, 0.04) * CFrame.Angles(lean * (0.6 - 0.25 * four) + m.pitch * 0.4, m.yaw * 0.4, m.tiltNow * 0.35))
		put("head", neck * CFrame.new(0, 1, 0) * CFrame.Angles(lean * (0.4 + 0.25 * four) + m.pitch * 0.6, m.yaw * 0.6, m.tiltNow * 0.75))
		for i, n in ipairs({ "R", "L" }) do
			local x, leg, knee = i == 1 and 1 or -1, i == 1 and a or b, i == 1 and ka or kb
			local swing = -math.sin(m.step + (i - 1) * math.pi) * amp * 0.8 + 0.05 * breath + lean * 0.7 + low * 0.8
			local grip = math.max(0, out * x) -- the hand on that side holds the edge of the wall
			local shoulder, socket = torso * CFrame.new(x * 1.12, 2.75, 0.06), waist * CFrame.new(x * 0.38, -0.05, 0)
			local aU, aF, lU, lF
			if four > 0.01 then -- hands and feet stay on the floor while the body moves over them, the other pair swings forward
				local function print2(at, off)
					local p = (m.step / (2 * math.pi) + off) % 1
					local z = p < 0.5 and 4 * p - 1 or 3 - 4 * p
					return at + Vector3.new(0, p >= 0.5 and 0.7 * math.sin((p - 0.5) * 2 * math.pi) * go or 0, 1.1 * z * go)
				end
				aU, aF = reach(shoulder.Position, print2(Vector3.new(x * 2.1, 0.12, -2.6 - 1.6 * (m.stretch or 0)), i * 0.5), 3.7, 4.1, Vector3.new(x * 1.3, 1, 0.5), Vector3.new(0, 0.3, -1))
				lU, lF = reach(socket.Position, print2(Vector3.new(x * 1.7, 0.1, 1.9 + 2 * (m.stretch or 0)), i * 0.5 + 0.5), LEG, SHIN, Vector3.new(x * 1.2, 1, -0.4), Vector3.new(x * 0.5, 0, -1))
			end
			local gU, gF
			local tight = m.gripNow * (i == 2 and m.late or 1)
			if grab and tight > 0.01 then gU, gF = reach(shoulder.Position, grab + Vector3.new(x * (m.act and 1.5 or 0.4), 0, 0), 3.7, 4.1, Vector3.new(x, -0.7, 0.3), Vector3.new(-x, 0.2, -0.3)) end -- elbows out
			local function turn(at, cf, to, hold)
				local r = to and cf.Rotation:Lerp(to, four) or cf.Rotation
				return CFrame.new(at) * (hold and r:Lerp(hold, tight) or r)
			end
			local arm = shoulder * CFrame.Angles(swing + 0.7 * grip, 0, x * (0.1 + 0.02 * breath + 0.25 * grip))
			arm = put("arm" .. n, turn(arm.Position, arm, aU, gU))
			local fore = arm * CFrame.new(0, -3.7, 0) * CFrame.Angles(0.2 + amp * 0.5 + low * 1.2 + 1.5 * grip, 0, 0)
			put("fore" .. n, turn(fore.Position, fore, aF, gF))
			local thigh = socket * CFrame.Angles(leg, 0, x * 0.04)
			thigh = put("thigh" .. n, turn(thigh.Position, thigh, lU))
			local shin = thigh * CFrame.new(0, -LEG, 0) * CFrame.Angles(-knee, 0, 0)
			put("shin" .. n, turn(shin.Position, shin, lF))
		end
	end
	local function step(dt)
		local hue = not B.owner and cfg.verityTint and S.accent or nil -- Preferences > My Verity in my accent colour
		if B.hue ~= hue or B.hueMon ~= B.mon or B.hueTool ~= B.tool then
			B.hue, B.hueMon, B.hueTool = hue, B.mon, B.tool
			local tone = hue and ctx.petTones(hue)
			B.ball.Color = tone or YELLOW
			local h = B.tool and B.tool:FindFirstChild("Handle")
			if h then h.Color = tone or YELLOW end
			for _, n in ipairs(B.mon and BONES or {}) do
				local o = B.mon[n .. "M"]
				o.TextureId = tone and model["gray.png"] or model["skin.png"]
				o.VertexColor = tone and Vector3.new(tone.R, tone.G, tone.B) * 1.1 + Vector3.one * 0.06 or Vector3.one
			end
		end
		local char = B.owner and B.owner.Character
		if B.owner then
			local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
			B.ball.Parent = char and char:FindFirstChild("HumanoidRootPart") and workspace or nil
			if not B.ball.Parent then B.gone = true; return end
			if B.mode == "held" and hand then B.ball.CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0.3 - SIZE / 2) end
		end
		if B.mode == "held" then
			ride(nil); B.trick, B.down = nil, nil
			if B.mon then B.mon.box:Destroy(); B.mon, B.form = nil, 0 end
			B.mesh.Scale, B.hand.Transparency, B.zzz.Enabled, B.hearts.Enabled = Vector3.one, 1, false, false
			face("face")
			return
		end
		local now = workspace:GetServerTimeNow()
		local r = not B.owner and ctx.root() or char and char:FindFirstChild("HumanoidRootPart")
		local h = not B.owner and ctx.hum() or char and char:FindFirstChildOfClass("Humanoid")
		local feet = r and r.Position - Vector3.new(0, r.Size.Y / 2 + (h and h.RigType == Enum.HumanoidRigType.R15 and h.HipHeight or 2), 0)
		if not feet then B.gone = true end
		local home, R = B.mode == "placed" and B.home or feet, B.mode == "placed" and math.min(B.radius, 5) or B.radius
		home = home or B.mon and B.pos -- hunted yourself: it goes on while you respawn
		if not home then return end
		dt = math.clamp(dt, 1e-3, 0.1)
		if B.gone and feet then B.gone = nil; if not MONSTER[B.trick] then play("joy", true) end end -- you are back
		-- the other shape: the ball shakes for a moment, then the monster grows out of it. It shrinks back into the ball
		local turned = MONSTER[B.trick]
		if turned and B.head then local p = B.head; ride(nil); if B.trick == "stalk" then B.prey = p elseif B.trick == "hunt" then B.prey = B.prey or p end end -- the signal says "head" for whom it stalks too; a hunt keeps the first one
		if turned and B.tt > 1.6 and not B.mon then monster() end
		if B.mon then
			B.form = math.clamp(B.form + (turned and dt / 1.3 or -dt / 0.7), 0, 1)
			if B.form <= 0 and not turned then B.mon.box:Destroy(); B.mon = nil; B.squash = 1
			else B.mon.owner = char and char:FindFirstChild("Head") or not B.owner and headOf(lp) or nil; if B.trick == "stalk" then hunt(dt, home, now) elseif B.trick == "hunt" then chase(dt, home, now) else walk(dt, home, R, now) end; pose(dt, now) end
		end
		if turned or B.mon then B.t, B.leap, B.on, B.rest, B.missed, B.down = nil, false, false, 1, nil, nil end -- no hops

		-- whose head
		local head, hc
		if B.head then
			head, hc = headOf(B.head)
			if not (head and r and (head.Position - r.Position).Magnitude < 150) then ride(nil); head = nil end
		end
		local spot
		if head then
			spot = head.Position + head.CFrame.UpVector * top(head, hc, now)
			if not B.on then home, R = head.Position - Vector3.new(0, 4.5, 0), 3 end
		end
		if not B.on and not B.leap and (home - B.pos).Magnitude > 150 and not B.mon then B.pos, B.t, B.leap = ground(near(home, 5, now)) or home, nil, false; if not B.head and not turned then play("joy", true) end end -- you teleported
		local rolling = B.trick == "roll"
		if B.leap then B.to = spot end -- the head moved since it took off
		if B.t then
			B.t += dt / B.secs
			if B.t >= 1 then
				B.pos, B.t, B.squash, B.rest = B.to, nil, rolling and 0 or 1, 0.8 + 2.4 * dice(now / 2, 3):NextNumber()
				if B.leap then B.leap, B.on, B.lag, B.spot = false, true, Vector3.zero, spot end
			end
		else
			B.rest -= dt
		end
		if B.on then B.pos = spot
		elseif not B.t and not (turned or B.mon) then
			local off = Vector3.new(home.X - B.pos.X, 0, home.Z - B.pos.Z).Magnitude
			local late = off > R * 0.8 or math.abs(home.Y - B.pos.Y) > 12
			if not head then
				if off > R * 3 then B.missed = true elseif B.missed and off < R then B.missed = nil; if not B.trick then play("joy", true) end end
			end
			if late and B.trick == "sleep" then play(nil) end
			if head and (off < 30 or now - B.asked > 3) then -- someone fast is never close: leap anyway, it lands where the head is by then
				local d = (spot - B.pos).Magnitude
				jump(spot, math.max(2.5, d * 0.25), math.clamp(0.4 + d / 60, 0.45, 1))
				B.leap = true
			elseif late or B.down or rolling or B.rest <= 0 and B.trick ~= "sleep" then
				local goal = near(home, late and R * 0.45 or R * 0.7, now / 2)
				local to, high = hop(B.pos, goal)
				if off < R * 3 then to, high = clear(B.pos, to, high) end -- shut in and far behind: straight through, or it would never catch up
				to = ground(Vector3.new(to.X, math.max(home.Y, math.min(B.pos.Y, home.Y + 10)) + 2, to.Z)) or Vector3.new(to.X, home.Y, to.Z)
				B.down = nil
				if rolling and high < 8 and math.abs(to.Y - B.pos.Y) < 3 then jump(to, 0, math.max(0.3, (to - B.pos).Magnitude / 13))
				else jump(to, high + math.max(0, to.Y - B.pos.Y) * 0.5) end
			end
		end
		local was, at, look = B.at, B.pos, r and r.Position - B.pos or Vector3.zAxis
		if B.t then
			at = B.from:Lerp(B.to, B.t) + Vector3.new(0, 4 * B.h * B.t * (1 - B.t), 0)
			if (B.to - B.from).Magnitude > 1 then look = B.to - B.from end
		elseif B.on then look = head.CFrame.LookVector end
		B.at = at
		-- someone comes close: it looks at them
		if now > B.eyeAt then
			B.eyeAt = now + 0.3
			local best, who = 12, nil
			for _, p in ipairs(Players:GetPlayers()) do
				local q = p ~= (B.owner or lp) and p ~= B.head and p.Character and p.Character:FindFirstChild("Head")
				local d = q and (q.Position - at).Magnitude or math.huge
				if d < best then best, who = d, p end
			end
			if who and who ~= B.eye then B.hello = now + 1.5 end
			B.eye = who
		end
		local eye = not B.t and B.eye and B.eye.Character and B.eye.Character:FindFirstChild("Head")
		if eye then look = eye.Position - at end
		look = Vector3.new(look.X, 0, look.Z)
		if look.Magnitude > 0.1 then
			B.look = B.look:Lerp(look.Unit, 1 - math.exp(-9 * dt)) -- turns, never snaps
			if B.look.Magnitude < 0.05 then B.look = look.Unit end
		end
		-- on a head: leans behind the movement, squashed on the way up, stretched on the way down
		local lean, bend = Vector3.zero, 0
		if B.on then
			local vel = (spot - B.spot) / dt
			if vel.Magnitude > 300 then vel = B.lag end -- a teleport, not a move
			B.spot = spot
			local d = B.lag - vel
			lean, bend = Vector3.new(d.X, 0, d.Z) * 0.035 - Vector3.new(vel.X, 0, vel.Z) * 0.008, math.clamp(d.Y * 0.008, -0.25, 0.25)
			lean += Vector3.new(math.sin(now * 2.1), 0, math.cos(now * 1.7)) * 0.04
			if lean.Magnitude > 0.5 then lean = lean.Unit * 0.5 end
			B.lag = B.lag:Lerp(vel, 1 - math.exp(-5 * dt))
		end
		B.lean = B.lean:Lerp(lean, 1 - math.exp(-9 * dt)); B.bend += (bend - B.bend) * (1 - math.exp(-14 * dt))
		-- the trick
		local slot = math.floor(now / 14 + B.id % 97)
		if B.slot ~= slot then
			local d = dice(slot, 0)
			if B.slot and not B.trick and not B.leap and not B.missed and d:NextNumber() < 0.55 then play(WHIMS[d:NextInteger(1, #WHIMS)], true) end
			B.slot = slot
		end
		B.tt += dt
		local trick, t, len = B.trick, B.tt, SECS[B.trick] or 1
		if trick and t >= len then
			if trick ~= "love" and trick ~= "sleep" and trick ~= "wave" then B.squash = 1 end
			play(nil)
			trick = nil
		end
		local u = math.min(t / len, 1)
		local ease, swell = u * u * (3 - 2 * u), math.clamp(math.min(t, len - t) / 0.4, 0, 1) -- 0 to 1 over the trick; in and out
		local yaw, pitch, roll, lift, tall, big, wave, look2 = 0, 0, 0, 0, 1, 1, 0, nil
		if trick == "spin" then yaw, lift, look2 = 6 * math.pi * ease, 0.8 * math.sin(math.pi * u), "happy"
		elseif trick == "flip" then pitch, lift, look2 = 2 * math.pi * ease, 16 * u * (1 - u), "happy"
		elseif trick == "joy" then yaw, lift, look2 = 2 * math.pi * ease, 26 * u * (1 - u), "happy"
		elseif trick == "dance" then
			local b = t * math.pi * 2.2
			roll, yaw, lift, tall, look2 = 0.4 * math.sin(b) * swell, 0.6 * math.sin(b / 2) * swell, 0.8 * math.abs(math.sin(b)) * swell, 1 - 0.14 * math.abs(math.cos(b)) * swell, "happy"
		elseif rolling and trick then
			local d = Vector3.new(at.X - was.X, 0, at.Z - was.Z).Magnitude
			B.pitch -= (B.on and 7 * dt * swell) or math.min(d, 2) / (SIZE / 2)
			pitch, look2 = B.pitch, "happy"
		elseif trick == "sleep" then tall, look2 = 0.66 + 0.035 * math.sin(now * 1.8), "sleep"
		elseif trick == "wave" then roll, wave, look2 = 0.16 * math.sin(t * 5) * swell, swell, "happy"
		elseif trick == "dizzy" then
			local s = math.clamp((t - 1.4) / 0.4, 0, 1) * math.clamp((len - t) / 1.5, 0, 1)
			yaw, look2 = 8 * math.pi * math.min(t / 1.6, 1) ^ 2, t > 1.3 and "dizzy" or "surprised"
			pitch, roll = 0.35 * s * math.sin(t * 5), 0.35 * s * math.cos(t * 5)
		elseif trick == "love" then roll, tall, look2 = 0.12 * math.sin(t * 4) * swell, 1 + 0.07 * math.sin(t * 9) * swell, "love"
		elseif trick == "big" then big, look2 = 1 + 1.3 * math.clamp(math.min(t / 1.2, (len - t) / 0.15), 0, 1), "surprised"
		elseif turned and t < 3 then -- without the model files it only shakes
			local g = math.min(t / 1.6, 1) * (B.mon and 1 or math.clamp((3 - t) / 0.6, 0, 1))
			roll, pitch, big, look2 = 0.3 * math.sin(t * 47) * g, 0.2 * math.sin(t * 39) * g, 1 + 0.7 * g, t < 0.6 and "surprised" or "dizzy" end
		local k = 1 - math.exp(-16 * dt)
		B.yaw += (yaw - B.yaw) * k; B.pitch += (pitch - B.pitch) * k; B.roll += (roll - B.roll) * k
		B.lift += (lift - B.lift) * k; B.tall += (tall - B.tall) * k; B.big += (big - B.big) * k; B.wave += (wave - B.wave) * k
		local shut = (now + B.id % 13) % 3.7
		face(look2 or B.leap and "surprised" or (shut < 0.14 or shut > 0.3 and shut < 0.42 and B.id % 2 == 0) and "blink" or now < (B.hello or 0) and "happy" or "face")
		B.squash *= math.exp(-9 * dt)
		local s = (B.t and not (rolling and B.h == 0) and 1 + 0.12 * math.abs(1 - 2 * B.t) or 1 - 0.28 * B.squash * math.cos((1 - B.squash) * 9)) * B.tall * (1 + B.bend) -- stretched on the way up and down, a wobble after it lands
		B.mesh.Scale = Vector3.new(1 / math.sqrt(s), s, 1 / math.sqrt(s)) * (B.big * (1 - (B.mon and B.form or 0)))
		local tip = B.lean.Magnitude > 1e-3 and CFrame.fromAxisAngle(Vector3.yAxis:Cross(B.lean).Unit, B.lean.Magnitude) or CFrame.new()
		local cf = CFrame.new(at) * tip * CFrame.new(0, SIZE / 2 * s * B.big + B.lift, 0) * CFrame.lookAt(Vector3.zero, B.look)
		B.ball.CFrame = cf * CFrame.Angles(0, B.yaw, B.roll) * CFrame.Angles(B.pitch, 0, 0)
		B.hand.Transparency = B.wave > 0.05 and 0 or 1
		if B.wave > 0.05 then
			B.hand.CFrame = cf * CFrame.new(1.45, 0.35 + 0.45 * B.wave, -0.35) * CFrame.Angles(0, 0, 0.5 * math.sin(now * 11)) * CFrame.new(0, 0.45, 0)
			B.hand.Size = Vector3.new(0.6, 0.75, 0.6) * B.wave
		end
		B.zzz.Enabled, B.hearts.Enabled = trick == "sleep" and t > 1, trick == "love"
		if B.zzz.Enabled then B.say.Text = ({ "z", "z Z", "z Z z" })[math.floor(now * 1.2) % 3 + 1] end
	end
	-- what only its owner decides, the signal tells the others: whose head, and falling asleep
	local function tick(dt)
		for p, b in pairs(others) do
			B = b
			local ok, err = pcall(step, dt)
			if not ok then others[p] = nil; b.ball:Destroy(); warn("[KLOSAD] verity: " .. tostring(err)) end
		end
		B = nil
	end
	local function make(root, radius, id) -- a new ball next to that root part, into B
		local ids = pictures()
		B = { radius = radius, mode = "follow", pos = root.Position + root.CFrame.LookVector * 4, look = -root.CFrame.LookVector, rest = 0, squash = 0, id = id, ids = ids, tt = 0, yaw = 0, pitch = 0, roll = 0, lift = 0, tall = 1, big = 1, wave = 0, bend = 0, form = 0, lean = Vector3.zero, lag = Vector3.zero, eyeAt = 0,
			face = ids.verity2_face or "rbxasset://textures/face.png", icon = ids.verity2_icon or "" }
		B.ball = new("Part", { Name = "Verity", Anchored = true })
		B.mesh, B.decal = dress(B.ball)
		B.hand = new("Part", { Name = "Hand", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.one * 0.7, Color = B.ball.Color, Material = Enum.Material.SmoothPlastic }, B.ball)
		new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, B.hand)
		B.zzz = new("BillboardGui", { Name = "Zzz", Enabled = false, Size = UDim2.fromScale(2.6, 1.5), StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0), LightInfluence = 0, Adornee = B.ball }, B.ball)
		B.say = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(255, 240, 190), TextStrokeTransparency = 0.4, Text = "z" }, B.zzz)
		B.hearts = new("ParticleEmitter", { Enabled = false, Texture = ids.verity2_heart or "", Rate = 5, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(2, 3.5), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 1, 0), Rotation = NumberRange.new(-20, 20),
			LightInfluence = 0, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.2, 0.7), NumberSequenceKeypoint.new(1, 0.5) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) }, B.ball)
		if next(ids) and not warm then -- or every new face would blink out once while it loads
			warm = true
			local l = {}
			for _, id in pairs(ids) do l[#l + 1] = id end
			task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(l) end) end)
		end
		B.pos = ground(B.pos) or B.pos - Vector3.new(0, 3, 0)
		B.at = B.pos
		B.ball.Parent = workspace
		ctx.connect("petVerity", RS.RenderStepped, tick)
	end
	local function whose(code, at) -- the player that number means; two with the same one: the nearest to the ball's owner
		local best, who = 150, nil
		for _, p in ipairs(Players:GetPlayers()) do
			local h = p.UserId % 48 == code and headOf(p)
			local d = h and (h.Position - at).Magnitude or math.huge
			if d < best then best, who = d, p end
		end
		return who
	end
	function veritySeen(codes, tricks, heads) -- the balls of other people, from the KL signal
		local mine = B
		for p, b in pairs(others) do
			if not (codes[p] and cfg.dragons and p.Parent) then others[p] = nil; b.ball:Destroy() end
		end
		for p, c in pairs(cfg.dragons and codes or {}) do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local mode, radius = MODES[c % 3 + 1], RADII[math.floor(c / 3) + 1] or 10
				if not others[p] then make(root, radius, p.UserId); B.owner, B.ball.CanQuery, others[p] = p, false, B end
				B = others[p]
				B.radius = radius
				if B.mode ~= mode then
					if B.mode == "held" then B.pos = B.ball.Position - Vector3.new(0, SIZE / 2, 0) end
					B.mode, B.t, B.rest = mode, nil, 0
					if mode == "placed" then -- the signal has no room for the exact spot: a few steps in front of them
						B.home = ground(root.Position + root.CFrame.LookVector * 6) or B.pos
						jump(B.home, 2, 0.5)
					end
				end
				local trick, hc = tricks and tricks[p], heads and heads[p]
				if B.trickCode ~= trick then
					B.trickCode = trick
					B.prey = nil
					if trick then play(trickOf(trick)) elseif B.trick and not B.auto then play(nil) end
				end
				if trick and trickOf(trick) == "hunt" and B.trick ~= "hunt" then hc = nil end -- over here already, the signal is late
				if B.headCode ~= hc then B.prey = nil end
				if B.headCode ~= hc or hc and not B.head then
					B.headCode = hc
					local to = hc and mode == "follow" and whose(hc, root.Position) or nil
					if to ~= B.head then ride(to) end
				end
			end
		end
		B = mine
		if not B and not next(others) then ctx.disconnect("petVerity") end
	end
end
-- ;dragon: the dragon from the DragonSoul film as a pet. 60 local mesh parts (repo/dragon) moved by plain math, no physics.
-- Everyone who runs this script draws it on their own screen: the KL signal below carries "on", the size and the trick (ctx.dragonCode). Others see nothing.
do
	local N, SL, K0 = 40, 1.15, 0.42 -- body pieces, length of one (model units), studs per model unit at size 1
	local SIZES = { 0.5, 0.75, 1, 1.5, 2, 3 }
	local TRICKS = { "loop", "spin", "fire", "sleep", "zoomies", "tail", "stare" } -- the number is sent to the others: only add at the end, 7 is the most that fits
	local SECS = { loop = 3, spin = 3, fire = 3.6, zoomies = 5, tail = 5, stare = 6.5, sneeze = 1.5, sleep = math.huge }
	local NUM = {}
	for i, t in ipairs(TRICKS) do NUM[t] = i end
	local LEGS = { { 6.5, 1, 1.16 }, { 7.3, -1, 1.16 }, { 25, 1, 1.1 }, { 26, -1, 1.1 } } -- how far down the body, side, body radius there
	local EYE = { CFrame.lookAlong(Vector3.new(-0.9, 0.5, -2.62), Vector3.new(-0.8, 0.1, -0.62)), CFrame.lookAlong(Vector3.new(0.9, 0.5, -2.62), Vector3.new(0.8, 0.1, -0.62)) }
	local UP, ZERO = Vector3.yAxis, Vector3.zero
	local all, files = {}, nil -- player -> dragon, mesh / picture name -> asset id
	local function flat(v) return Vector3.new(v.X, 0, v.Z) end
	local function unit(v, or_) return v.Magnitude > 1e-4 and v.Unit or or_ end
	local function toward(a, b, most) -- turn direction a toward b by at most that many radians
		local ang = a:Angle(b)
		if ang <= most then return b, ZERO, 0 end
		local ax = unit(a:Cross(b), unit(a:Cross(UP), Vector3.xAxis))
		return (CFrame.fromAxisAngle(ax, most) * a).Unit, ax, most
	end
	-- n + 1 spots, gap apart, along the trail P (newest first); past its end it runs on straight. U = the up direction at each spot
	local function along(P, U, gap, n, X, V)
		local j, done = 1, 0
		local len = (P[2] - P[1]).Magnitude
		for i = 1, n + 1 do
			local want = (i - 1) * gap
			while want > done + len and P[j + 2] do
				done, j = done + len, j + 1
				len = (P[j + 1] - P[j]).Magnitude
			end
			local f = len > 1e-6 and (want - done) / len or 0
			X[i], V[i] = P[j] + (P[j + 1] - P[j]) * f, U[j]:Lerp(U[j + 1], math.min(f, 1))
		end
		return j
	end
	do
		local X = {}
		along({ ZERO, Vector3.new(0, 0, 1), Vector3.new(0, 0, 3) }, { UP, UP, UP }, 1.5, 3, X, {})
		assert(math.abs(X[2].Z - 1.5) < 1e-4 and math.abs(X[4].Z - 4.5) < 1e-4, "dragon: along")
	end
	local function load()
		if files then return files end
		if not getcustomasset then error("your executor has no getcustomasset, the dragon needs it", 0) end
		local names, f = { "head.mesh", "jaw.mesh", "mane.mesh", "whiskerR.mesh", "whiskerL.mesh", "eye.mesh", "legu.mesh", "legl.mesh", "hand.mesh", "head.png", "body.png" }, {}
		for i = 1, N do names[#names + 1] = "body" .. i .. ".mesh" end
		for _, n in ipairs(names) do
			local ok, id = pcall(getcustomasset, "KLOSAD_Pets/" .. n)
			if not (ok and type(id) == "string" and id ~= "") then error("the dragon's files are missing: run update rosad files.bat", 0) end
			f[n] = id
		end
		files = f
		return f
	end
	local function piece(d, name, scale, size)
		local p = new("Part", { Name = name, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = d.p == lp, Material = Enum.Material.SmoothPlastic, Size = size * d.k }, d.box)
		local m = new("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = files[name .. ".mesh"], TextureId = files[name:find("^body") and "body.png" or "head.png"], Scale = Vector3.one * scale * d.k }, p)
		d.parts[#d.parts + 1], d.mesh[#d.mesh + 1], d.base[#d.base + 1] = p, m, scale
		return p
	end
	local function stop(p)
		local d = all[p]
		all[p] = nil
		if d then d.box:Destroy(); if d.gui then d.gui:Destroy() end end
		if not next(all) then ctx.disconnect("petDragon") end
	end
	local function play(d, trick, auto)
		if d.trick == "sleep" then d.P, d.U, d.w = table.clone(d.X), table.clone(d.V), 0 end -- the curled up body becomes its trail
		d.trick, d.t, d.auto = trick, 0, auto
	end
	local function appear(d, at, dir) -- in a puff: at the start and after a teleport
		d.pos, d.dir, d.up, d.w = at, dir, UP, 0
		d.P, d.U = { at, at - dir * SL * d.k }, { UP, UP }
		d.puff:Emit(30)
	end
	local function start(p, size)
		if p == lp then return end
		local root = p == lp and ctx.root() or p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		load()
		stop(p)
		local k = K0 * SIZES[size]
		local d = { p = p, size = size, k = k, parts = {}, mesh = {}, base = {}, X = {}, V = {}, cf = {}, seen = {}, jaw = 0.05, lid = 1, look = -Vector3.zAxis, last = root.Position, vel = ZERO, t = 0, blink = 3, v = 6, skip = 0, seed = p.UserId % 97 }
		d.box = new("Folder", { Name = "Dragon" })
		for i = 1, N do piece(d, "body" .. i, 1, Vector3.new(2.6, 3, 1.6)) end
		local head = piece(d, "head", 1.12, Vector3.new(4, 5, 8))
		piece(d, "mane", 1.12, Vector3.new(6, 6, 11)); piece(d, "jaw", 1.12, Vector3.new(3, 2, 5))
		piece(d, "whiskerR", 1.12, Vector3.new(4, 2, 9)); piece(d, "whiskerL", 1.12, Vector3.new(4, 2, 9))
		for _ = 1, 2 do piece(d, "eye", 1.12 * 0.42, Vector3.one) end
		for _ = 1, 4 do piece(d, "legu", 1.4, Vector3.new(2, 3, 2)); piece(d, "legl", 1.4, Vector3.new(1, 3, 1)); piece(d, "hand", 1.4, Vector3.new(3, 1, 4)) end
		local mouth = new("Attachment", { CFrame = CFrame.new(0, -0.5 * k, -5.6 * k) }, head)
		local fire = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 205, 95)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 125, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 35, 0)) })
		local function grow(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a * k), NumberSequenceKeypoint.new(1, b * k) }) end
		d.fire = new("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/fire_main.dds", Color = fire, LightEmission = 0.8, LightInfluence = 0, Brightness = 3, Rate = 120, Lifetime = NumberRange.new(0.35, 0.65), Speed = NumberRange.new(48 * k, 70 * k),
			SpreadAngle = Vector2.new(9, 9), Size = grow(1.2, 7.5), Transparency = NumberSequence.new(0.1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), EmissionDirection = Enum.NormalId.Front }, mouth)
		d.puff = new("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 190, 80)), LightEmission = 1, Lifetime = NumberRange.new(0.4, 1), Speed = NumberRange.new(8 * k, 34 * k),
			SpreadAngle = Vector2.new(180, 180), Size = grow(1.2, 0), Drag = 3 }, mouth)
		local embers = new("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 90, 20)), LightEmission = 1, Rate = 5, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180), Size = grow(0.45, 0), Acceleration = Vector3.new(0, 1.2, 0) })
		for _, i in ipairs({ 8, 20, 32 }) do embers:Clone().Parent = d.parts[i] end
		embers:Destroy()
		new("PointLight", { Color = Color3.fromRGB(255, 180, 80), Range = 26 * k, Brightness = 0.9 }, head)
		local a0, a1 = new("Attachment", { Position = Vector3.new(0, 0.25, 0) * k }, d.parts[N]), new("Attachment", { Position = Vector3.new(0, -0.25, 0) * k }, d.parts[N])
		new("Trail", { Attachment0 = a0, Attachment1 = a1, Color = ColorSequence.new(Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 70, 5)), LightEmission = 0.6, Transparency = NumberSequence.new(0.4, 1), WidthScale = NumberSequence.new(1, 0), Lifetime = 0.7, FaceCamera = true }, d.parts[N])
		local bill = new("BillboardGui", { Name = "Zzz", Enabled = false, Size = UDim2.fromScale(5 * k, 3 * k), StudsOffsetWorldSpace = Vector3.new(0, 4.5 * k, 0), LightInfluence = 0, Adornee = head }, d.box)
		d.zzz = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(255, 225, 150), TextStrokeTransparency = 0.4, Text = "z" }, bill)
		d.bill = bill
		all[p] = d
		appear(d, root.Position + Vector3.new(0, 5, 0) + root.CFrame.RightVector * 5, root.CFrame.LookVector)
		d.box.Parent = workspace
	end
	-- the trick it does by itself in this time slot: from the clock and the owner's id, so everyone sees the same one
	local function whim(slot, id)
		local r = Random.new(slot * 131 + id % 100003)
		if r:NextNumber() < 0.3 then return nil end
		return ({ "loop", "spin", "tail", "stare", "sneeze", "sleep", "zoomies", "sneeze" })[r:NextInteger(1, 8)]
	end
	local function move(d, root, dt, now)
		local k, cam = d.k, workspace.CurrentCamera
		local at, look = root.Position, unit(flat(root.CFrame.LookVector), -Vector3.zAxis)
		if (at - d.last).Magnitude > 80 then appear(d, at + Vector3.new(0, 6, 0) + root.CFrame.RightVector * 5, look); d.vel = ZERO -- you teleported
		else d.vel = d.vel:Lerp((at - d.last) / dt, 1 - math.exp(-8 * dt)) end
		d.last, d.t = at, d.t + dt
		local speed = math.min(d.vel.Magnitude, 200)
		local slot = math.floor(now / 17 + d.seed)
		if d.slot ~= slot then
			local w = d.slot and not d.trick and speed < 45 and whim(slot, d.p.UserId)
			d.slot = slot
			if w and (speed < 2 or w ~= "sleep" and w ~= "stare") then play(d, w, true) end
		end
		local trick, t = d.trick, d.t
		if trick and (t > SECS[trick] or trick == "sleep" and d.auto and (t > 11 or speed > 5)) then play(d, nil); trick = nil end
		-- where it wants to be
		local small = k / K0
		local home = at + Vector3.new(0, 4.2 + 1.6 * small, 0)
		local turn, vmax, slow, face = now * 0.95 / math.sqrt(small) + d.seed, 26 + speed * 1.7, 3, nil
		local R = 2.4 + 7.5 * k
		local idle = home + Vector3.new(math.cos(turn) * R, 1.3 * math.sin(turn * 0.7) * small, math.sin(turn) * R)
		local run = unit(flat(d.vel), look)
		local go = home + d.vel * 0.35 + run * 4 + run:Cross(UP) * (2.5 + 3 * small) * math.sin(now * 1.25 + d.seed) + UP * 1.4 * math.sin(now * 1.8)
		local goal = idle:Lerp(go, math.clamp((speed - 4) / 8, 0, 1))
		local jaw, lid = 0.04 + 0.05 * math.sin(now * 1.7), 1
		if math.sin(now * 0.41 + d.seed) > 0.7 then face = at + UP * 1.5 end -- looks at you now and then
		local breath = false
		if trick == "zoomies" then
			local r = Random.new(math.floor(now / 0.55) * 7 + d.seed)
			goal, vmax, slow, jaw = home + r:NextUnitVector() * (9 + 6 * small) + UP * 3, 48, 30, 0.45 + 0.2 * math.sin(now * 20)
			face = nil
		elseif trick == "spin" then slow, face = 11, nil
		elseif trick == "tail" then goal, slow, vmax, jaw, face = d.X[N] or goal, 13, 14, 0.12 + 0.4 * math.max(0, math.sin(now * 11)), nil
		elseif trick == "stare" then
			if d.p == lp then
				goal = cam.CFrame.Position + cam.CFrame.LookVector * (2.5 + 11 * k) - cam.CFrame.UpVector * 0.5
				face = cam.CFrame.Position
			else goal, face = at + UP * 2 + look * (3 + 12 * k), at + UP * 1.5 end
			slow, vmax, jaw = 0.3, 60, t > 4.5 and 0.6 or 0.04
		elseif trick == "fire" then
			goal = home + look * (2 + 3 * small)
			face, slow = d.pos + look * 40 - UP * 4, 0.5
			breath = t > 0.8 and t < 3.3
			jaw = breath and 0.62 or 0.1
		elseif trick == "sneeze" then
			breath = t > 0.9 and t < 1.1
			jaw = t < 0.9 and 0.15 + 0.3 * t or breath and 0.7 or 0.1
			lid = t > 0.5 and t < 1.2 and 0.12 or 1
			face = d.pos + d.dir * 10 + UP * (t < 0.9 and 9 * t or -5)
		elseif trick == "sleep" then goal, slow, face = at + UP * (3.2 + 2 * k), 1, nil end
		d.fire.Enabled = breath
		if d.w < 1 then -- flying: the head steers toward the goal, the body follows its trail
			local to = goal - d.pos
			local v = trick == "loop" and 4.4 * k / K0 * 4.2 or math.clamp(to.Magnitude * 2.6, slow, vmax)
			d.v += (v - d.v) * (1 - math.exp(-5 * dt))
			local before = d.dir
			if trick == "loop" then
				local q = CFrame.fromAxisAngle(unit(flat(d.dir:Cross(d.up)), unit(d.dir:Cross(d.up), Vector3.xAxis)), 2 * math.pi / 1.5 * dt)
				d.dir, d.up = (q * d.dir).Unit, (q * d.up).Unit
			else
				local want = unit(to, d.dir)
				if math.abs(want.Y) > 0.9 and to.Magnitude < 40 then want = unit(flat(d.dir) * 0.5 + want, want) end -- no straight up or down for a small climb
				local ax, a
				d.dir, ax, a = toward(d.dir, want, math.clamp(d.v / (5 * k), 1.4, 9) * dt)
				if a == 0 then ax, a = unit(before:Cross(d.dir), UP), before:Angle(d.dir) end
				d.up = CFrame.fromAxisAngle(ax, a) * d.up
				if trick == "spin" then d.up = CFrame.fromAxisAngle(d.dir, 2 * math.pi * 1.3 * dt) * d.up
				else d.up = d.up:Lerp(unit(UP + d.dir:Cross(UP) * math.clamp(-before:Cross(d.dir).Y / dt * 0.18, -0.7, 0.7), UP), 1 - math.exp(-3.5 * dt)) end -- it leans into turns and rights itself
			end
			d.up = unit(d.up - d.dir * d.up:Dot(d.dir), unit(d.dir:Cross(Vector3.xAxis), UP))
			d.pos += d.dir * d.v * dt
			local P, U = d.P, d.U
			P[1], U[1] = d.pos, d.up
			if (P[1] - P[2]).Magnitude > SL * k * 0.4 then table.insert(P, 1, d.pos); table.insert(U, 1, d.up) end
			local used = along(P, U, SL * k, N, d.X, d.V)
			for i = #P, used + 4, -1 do P[i], U[i] = nil, nil end
		end
		-- asleep: curled up on your head like a hat, head in the middle
		local hat = trick == "sleep"
		if hat then d.w = math.min(1, d.w + dt / 2) end
		local X, V = d.X, d.V
		if hat then
			local char = d.p == lp and ctx.char() or d.p.Character
			local h = char and char:FindFirstChild("Head")
			local base = CFrame.lookAlong(h and h.Position + UP * (h.Size.Y / 2 + 0.6 * k) or at + UP * 2.5, look)
			local r, a = 2.9 * k, 0
			for i = 1, N + 1 do
				local w = math.clamp(d.w * 1.8 - (N + 1 - i) / N * 0.8, 0, 1) -- tail first
				w = w * w * (3 - 2 * w)
				local s = base * Vector3.new(math.cos(a) * r, (0.9 - 0.16 * r / k + 0.12 * math.sin(now * 1.6)) * k, math.sin(a) * r)
				X[i], V[i] = X[i]:Lerp(s, w), unit(V[i]:Lerp(UP, w), UP)
				a += SL * k / r
				r = 2.9 * k + a * 0.45 * k
			end
			d.pos, d.dir, d.up, d.v = X[1], unit(X[1] - X[2], d.dir), V[1], 4
			jaw, lid = 0.05 + 0.05 * math.sin(now * 1.6), d.w > 0.6 and 0.08 or 1
			d.zzz.Text = ({ "z", "z Z", "z Z z" })[math.floor(now * 1.2) % 3 + 1]
		end
		local pos, dir, over = d.pos, d.dir, false
		local fat = over and d.over.fat or 1
		d.bill.Enabled = hat and d.w == 1
		d.blink -= dt
		if d.blink < 0.13 then lid = math.min(lid, 0.1); if d.blink < 0 then d.blink = 1.5 + math.random() * 4 end end
		d.lid += (lid - d.lid) * (1 - math.exp(-25 * dt)); d.jaw += (jaw - d.jaw) * (1 - math.exp(-14 * dt))
		-- the swimming wave on top, stronger toward the tail
		local cf, wave = d.cf, k * (hat and 1 - d.w or 1)
		local prev
		for i = 1, N + 1 do
			local s = (i - 1) * SL
			local tg = unit(X[math.max(i - 1, 1)] - X[math.min(i + 1, N + 1)], dir)
			local a = wave * 0.42 * math.min(s / 6, 1) ^ 1.3
			local q = X[i] + tg:Cross(V[i]) * a * math.sin(s * 0.42 - now * 3.1) + V[i] * a * 0.55 * math.sin(s * 0.33 - now * 2.3 + 1)
			if prev then cf[i - 1] = CFrame.lookAt((prev + q) / 2, prev, V[i]) end
			prev = q
		end
		-- head: keeps within reach of the neck
		local aim = face and unit(face - pos, dir) or dir
		aim = toward(dir, aim, 1.9)
		d.look = unit(d.look:Lerp(aim, 1 - math.exp(-(over and 18 or 7) * dt)), dir)
		local up = d.look:Cross(UP).Magnitude > 0.2 and d.trick ~= "loop" and d.trick ~= "spin" and unit(d.up:Lerp(UP, 0.5), UP) or d.up
		if over then up = V[1] end
		local tilt = not over and trick == "stare" and 0.35 * math.sin(math.min(t, 2.5) * 2.2) or hat and 0.25 * d.w or 0
		local kh = 1.12 * k * fat
		local head = CFrame.lookAlong(hat and pos + UP * 1.1 * k * d.w or pos, d.look, up) * CFrame.Angles(0, 0, tilt)
		local gust = math.min(d.v / 40, 1)
		cf[N + 1] = head
		cf[N + 2] = head * CFrame.Angles(0.03 * math.sin(now * 2.1) - 0.05 * gust, 0.04 * math.sin(now * 1.6), 0.03 * math.sin(now * 2.7))
		cf[N + 3] = head * CFrame.new(0, -0.35 * kh, -1.2 * kh) * CFrame.Angles(-d.jaw, 0, 0)
		cf[N + 4] = head * CFrame.new(-0.62 * kh, 0.02 * kh, -5.35 * kh) * CFrame.Angles(0.12 * math.sin(now * 2.3), 0.14 * math.sin(now * 1.9), 0.1 * math.sin(now * 1.4))
		cf[N + 5] = head * CFrame.new(0.62 * kh, 0.02 * kh, -5.35 * kh) * CFrame.Angles(0.12 * math.sin(now * 2.3 + 1), -0.14 * math.sin(now * 1.9 + 0.6), -0.1 * math.sin(now * 1.4 + 0.8))
		for i = 1, 2 do
			cf[N + 5 + i] = head * (EYE[i].Rotation + EYE[i].Position * kh)
			d.mesh[N + 5 + i].Scale = Vector3.new(1, d.lid, 1) * kh * 0.42
		end
		-- legs: paddle in the air, folded back when it is fast (angles from the film)
		local lag = math.clamp(d.v / k * 0.012, 0, 0.9)
		k *= fat
		for i, l in ipairs(LEGS) do
			local c = cf[math.floor(l[1] / SL) + 1]
			local tg, u, b = c.LookVector, c.UpVector, c.RightVector
			local dn = (b * l[2] * 0.62 - u * 0.75 - tg * (0.25 + lag - 0.22 * math.sin(now * 2.6 + l[1]))).Unit
			local a = CFrame.lookAlong(c.Position + (b * l[2] * 0.8 - u * 0.25) * l[3] * k, unit(tg - dn * tg:Dot(dn), u), -dn)
			local e = a * CFrame.new(0, -2.1 * k, 0.49 * k) * CFrame.Angles(0.75 + 0.5 * lag - 0.25 * math.sin(now * 2.6 + l[1] + 1), 0, 0)
			local n = N + 7 + (i - 1) * 3
			cf[n + 1], cf[n + 2], cf[n + 3] = a, e, e * CFrame.new(0, -2.24 * k, -0.42 * k) * CFrame.Angles(-0.35 - 0.35 * math.sin(now * 2.2 + l[1] * 2), 0, 0)
		end
		if over then for i, p in ipairs(d.parts) do p.CFrame = cf[i] end else workspace:BulkMoveTo(d.parts, cf, Enum.BulkMoveMode.FireCFrameChanged) end
		-- Preferences > My dragon in my accent colour: body, sparks, light and trail
		local tone = d.p == lp and cfg.dragonTint and S.accent or nil
		if d.tone ~= tone then
			d.tone = tone
			d.glows = d.glows or {}
			if not d.glows[1] then
				for _, o in ipairs(d.box:GetDescendants()) do if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("PointLight") then d.glows[#d.glows + 1] = { o, o.Color } end end
			end
			for _, o in ipairs(d.glows) do o[1].Color = not tone and o[2] or o[1]:IsA("PointLight") and tone or ColorSequence.new(tone) end
			for i = N + 1, #d.mesh do d.mesh[i].VertexColor = tone and Vector3.new(tone.R, tone.G, tone.B) * 1.8 + Vector3.one * 0.12 or Vector3.one end
		end
		-- gold runs down the body; pieces right in front of the camera turn see-through
		local eye = cam.CFrame.Position
		for i, m in ipairs(d.mesh) do
			local g = (0.5 + 0.5 * math.sin((i <= N and i * SL or 0) * 0.42 + now * 5.2)) ^ 4
			if i <= N and tone then m.VertexColor = Vector3.new(tone.R, tone.G, tone.B) * (1.8 + 1.4 * g) + Vector3.one * 0.12
			elseif i <= N then m.VertexColor = Vector3.new(1.25 + 0.95 * g, 1.2 + 0.5 * g, 1.15 + 0.05 * g) end
			local see = math.floor(math.clamp(1 - (cf[i].Position - eye).Magnitude / (2 + (i > N and i < N + 6 and 8 or 3) * k), 0, 0.85) * 10) / 10
			if over or trick == "stare" then see = 0 end
			if d.seen[i] ~= see then d.seen[i] = see; d.parts[i].Transparency = see end
		end
	end
	local function step(dt)
		local now, eye = workspace:GetServerTimeNow(), workspace.CurrentCamera.CFrame.Position
		for p, d in pairs(all) do
			local root = p == lp and ctx.root() or p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local far = root and (root.Position - eye).Magnitude or math.huge
			local on = root and (p == lp or far < 250)
			if (d.box.Parent ~= nil) ~= (on and true or false) then d.box.Parent = on and workspace or nil end
			d.skip += dt
			if on and (far < 100 or d.skip > 0.045) then
				local ok, err = pcall(move, d, root, math.clamp(d.skip, 1e-3, 0.1), now)
				d.skip = 0
				if not ok then warn("[KLOSAD] dragon: " .. tostring(err)); stop(p) end
			end
		end
	end
	local function run() ctx.connect("petDragon", RS.RenderStepped, step) end
	-- others' dragons, from the KL signal: codes[player] = trick + 8 * (size - 1)
	function dragonsSeen(codes)
		local n = 0
		for p, d in pairs(all) do
			if p ~= lp then if codes[p] and cfg.dragons then n += 1 else stop(p) end end
		end
		if not cfg.dragons then return end
		for p, c in pairs(codes) do
			local size, trick = math.clamp(math.floor(c / 8) + 1, 1, #SIZES), TRICKS[c % 8]
			local d = all[p]
			if (not d and n < 8) or d and d.size ~= size then
				if not d then n += 1 end
				if pcall(start, p, size) and all[p] then run() end
				d = all[p]
			end
			if d and d.sent ~= trick then
				d.sent = trick
				if trick then play(d, trick) elseif d.trick == "sleep" and not d.auto then play(d, nil) end
			end
		end
	end
	ctx.connect("petDragonLeft", Players.PlayerRemoving, function(p) if all[p] then stop(p) end end)
	ctx.bus.on("unload", function() for p in pairs(table.clone(all)) do stop(p) end; ctx.disconnect("petDragonLeft") end)
end
-- the signal: animation tracks frozen at 0.2 s + code * 0.012, the weight says what the code means
do
	local function codeOf(t, w)
		if t.Speed ~= 0 or math.abs(t.WeightTarget - w) > 2e-4 then return nil end
		local c = (t.TimePosition - 0.2) / 0.012
		local r = math.floor(c + 0.5)
		return r >= 0 and r < 48 and math.abs(c - r) < 0.45 and r or nil
	end
	local n = 0
	ctx.connect("petTick", RS.Heartbeat, function(dt)
		n += dt
		if n < 1 then return end
		n = 0
		local seen, any = { {}, {}, {}, {} }, false -- dragon, Verity, its trick, whose head
		for _, p in ipairs(Players:GetPlayers()) do
			local h = allowed(p) and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local an = h and h:FindFirstChildOfClass("Animator")
			for _, t in ipairs(an and an:GetPlayingAnimationTracks() or {}) do
				for i, w in ipairs({ 0.002, 0.003, 0.004, 0.005 }) do
					local c = codeOf(t, w)
					if c then seen[i][p] = seen[i][p] or c; any = any or i < 3 end
				end
			end
		end
		if any and not files() then return end
		dragonsSeen(seen[1]); veritySeen(seen[2], seen[3], seen[4])
	end)
	ctx.bus.on("unload", function() ctx.disconnect("petTick"); veritySeen({}) end)
end
