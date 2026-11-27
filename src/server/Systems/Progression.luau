-- Story, dungeons, bosses, Flame Shards (keys) and the final boss on night 100.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local Bus = require(script.Parent.Bus)
local PlayerData = require(script.Parent.PlayerData)
local Enemies = require(script.Parent.Enemies)
local World = require(script.Parent.World)
local DayNight = require(script.Parent.DayNight)

local Progression = {}

local ARENA_SIZE = 150
local runs = {} :: { [number]: { active: boolean, players: { [Player]: boolean }, origin: Vector3 } }
local finalBoss = nil

local function keys(): number
	return Net.getState("Keys") or 0
end

local function currentNight(): number
	return Net.getState("Night") or 1
end

---------------------------------------------------------------------------
-- Boss HP bar in the HUD
---------------------------------------------------------------------------
local function setBossBar(player: Player, entry)
	if entry and not entry.dead then
		player:SetAttribute("BossName", entry.name)
		player:SetAttribute("BossHP", math.max(0, math.floor(entry.hp)))
		player:SetAttribute("BossMaxHP", entry.maxHp)
		player:SetAttribute("BossShielded", entry.shielded)
	else
		player:SetAttribute("BossName", "")
	end
end

---------------------------------------------------------------------------
-- Portals
---------------------------------------------------------------------------
local function refreshPortals()
	local k = keys()
	local n = currentNight()
	for c, ch in Config.Chapters do
		local portal = World.portals[c]
		if not portal then
			continue
		end
		local text, open
		if k >= c then
			text, open = "✔ " .. ch.dungeonName .. "\n(cleared)", false
		elseif k < c - 1 then
			text, open = "🔒 " .. ch.dungeonName .. "\nNeeds Flame Shard #" .. (c - 1), false
		elseif n < ch.dungeonNight then
			text, open = ch.dungeonName .. "\nOpens on night " .. ch.dungeonNight, false
		else
			text, open = "⚔ " .. ch.dungeonName .. "\nBoss: " .. ch.boss.name, true
		end
		portal.label.Text = text
		portal.part.Transparency = open and 0.25 or 0.8
	end
end

---------------------------------------------------------------------------
-- Dungeon arenas (built far away from the map)
---------------------------------------------------------------------------
local function arenaOrigin(c: number): Vector3
	return Vector3.new(3000, 0, (c - 1) * 400)
end

local function buildArena(c: number)
	local ch = Config.Chapters[c]
	local o = arenaOrigin(c)
	local m = Instance.new("Model")
	m.Name = "Dungeon_" .. c
	local dark = ch.color:Lerp(Color3.new(0, 0, 0), 0.75)

	local function wall(size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Material = material or Enum.Material.Cobblestone
		p.Parent = m
		return p
	end

	wall(Vector3.new(ARENA_SIZE, 4, ARENA_SIZE), o + Vector3.new(0, -2, 0), dark, Enum.Material.Slate)
	local h = ARENA_SIZE / 2
	for _, s in { -1, 1 } do
		wall(Vector3.new(ARENA_SIZE, 30, 4), o + Vector3.new(0, 15, s * h), dark)
		wall(Vector3.new(4, 30, ARENA_SIZE), o + Vector3.new(s * h, 15, 0), dark)
	end
	-- ceiling, so it's dark inside
	wall(Vector3.new(ARENA_SIZE, 2, ARENA_SIZE), o + Vector3.new(0, 31, 0), dark)

	for _, corner in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1), Vector3.new(0, 0, 0) } do
		local torch = wall(Vector3.new(1.5, 7, 1.5), o + corner * (h - 10) + Vector3.new(0, 3.5, 0), Color3.fromRGB(60, 45, 30), Enum.Material.Wood)
		local flame = Instance.new("Part")
		flame.Anchored = true
		flame.CanCollide = false
		flame.Shape = Enum.PartType.Ball
		flame.Size = Vector3.one * 1.6
		flame.Material = Enum.Material.Neon
		flame.Color = ch.color
		flame.Position = torch.Position + Vector3.new(0, 4.3, 0)
		flame.Parent = m
		local light = Instance.new("PointLight")
		light.Color = ch.color
		light.Range = 45
		light.Brightness = 2.5
		light.Parent = flame
	end

	local exit = wall(Vector3.new(8, 1, 8), o + Vector3.new(0, 0.5, h - 8), Color3.fromRGB(80, 200, 255), Enum.Material.Neon)
	exit.Name = "Exit"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Leave"
	prompt.ObjectText = "Back to the world"
	prompt.HoldDuration = 1
	prompt.RequiresLineOfSight = false
	prompt.Parent = exit
	prompt.Triggered:Connect(function(player)
		Progression.leave(player)
	end)

	m.Parent = workspace
	runs[c] = { active = false, players = {}, origin = o }
end

---------------------------------------------------------------------------
-- Dungeon runs
---------------------------------------------------------------------------
local function minionDef(c: number)
	local base = Config.NightMonsters[math.clamp(math.ceil(c / 2), 1, #Config.NightMonsters)]
	local def = table.clone(base)
	def.hp = math.floor(base.hp * (1 + c * 0.45))
	def.damage = base.damage * (1 + c * 0.15)
	def.xp = base.xp + c * 3
	return def
end

local function playersIn(c: number): { Player }
	local list = {}
	for p in runs[c].players do
		if p.Parent then
			table.insert(list, p)
		end
	end
	return list
end

local function resetRun(c: number)
	local run = runs[c]
	run.active = false
	Enemies.clearZone(c)
end

local function sendBack(player: Player, c: number)
	runs[c].players[player] = nil
	player:SetAttribute("Dungeon", 0)
	setBossBar(player, nil)
	local char = player.Character
	local portal = World.portals[c]
	if char and portal then
		char:PivotTo(CFrame.new(portal.position + Vector3.new(0, 3, 0)))
	end
end

local function bossDefeated(c: number)
	local ch = Config.Chapters[c]
	if keys() < c then
		Net.setState("Keys", c)
		World.updateGates(c)
		Bus.fire("KeyObtained", c)
	end
	Net.notify(nil, ch.boss.name .. " has fallen! Flame Shard " .. c .. "/10 obtained.", "big")
	Net.notify(nil, ch.outro, "story")
	for _, p in playersIn(c) do
		PlayerData.giveLoot(p, ch.loot)
		setBossBar(p, nil)
	end
	refreshPortals()

	task.wait(6)
	for _, p in playersIn(c) do
		sendBack(p, c)
	end
	resetRun(c)
end

local function startRun(c: number)
	local ch = Config.Chapters[c]
	local run = runs[c]
	run.active = true
	local o = run.origin
	local playerCount = #Players:GetPlayers()

	local mdef = minionDef(c)
	for i = 1, ch.minions do
		local a = i / ch.minions * math.pi * 2
		Enemies.spawn(mdef, o + Vector3.new(math.cos(a) * 35, 0, math.sin(a) * 25 - 10), { zone = c, aggro = 70 })
	end

	local bdef = table.clone(ch.boss)
	bdef.hp = math.floor(ch.boss.hp * (1 + Config.BOSS_HP_PER_EXTRA_PLAYER * (playerCount - 1)))
	bdef.xp = 150 * c
	bdef.eyes = ch.color
	Enemies.spawn(bdef, o + Vector3.new(0, 0, -45), {
		zone = c,
		isBoss = true,
		aggro = 130,
		onHpChanged = function(entry)
			for _, p in playersIn(c) do
				setBossBar(p, entry)
			end
		end,
		onHalf = function(entry)
			Net.notify(nil, entry.name .. " calls for reinforcements!", "bad")
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2
				Enemies.spawn(mdef, entry.body.Position + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), { zone = c, aggro = 90 })
			end
		end,
		onDeath = function()
			bossDefeated(c)
		end,
	})
end

local function enter(player: Player, c: number)
	if Net.getState("Won") then
		return
	end
	local ch = Config.Chapters[c]
	local k = keys()
	if k >= c then
		Net.notify(player, "This dungeon has already been cleared.", "info")
		return
	elseif k < c - 1 then
		Net.notify(player, "First get the shard from " .. Config.Chapters[c - 1].dungeonName .. ".", "bad")
		return
	elseif currentNight() < ch.dungeonNight then
		Net.notify(player, "This gate opens on night " .. ch.dungeonNight .. ".", "bad")
		return
	end
	local char = player.Character
	if not char then
		return
	end
	if not runs[c] then
		buildArena(c)
	end
	local run = runs[c]
	run.players[player] = true
	player:SetAttribute("Dungeon", c)
	char:PivotTo(CFrame.new(run.origin + Vector3.new(math.random(-6, 6), 4, ARENA_SIZE / 2 - 18)))
	Net.notify(player, ch.dungeonName .. ": defeat " .. ch.boss.name .. "!", "big")
	if not run.active then
		startRun(c)
	end
end

function Progression.leave(player: Player)
	local c = player:GetAttribute("Dungeon") or 0
	if c == 0 or not runs[c] then
		return
	end
	sendBack(player, c)
	if #playersIn(c) == 0 then
		resetRun(c)
	end
end

local function onPlayerGone(player: Player)
	for c, run in runs do
		if run.players[player] then
			run.players[player] = nil
			if #playersIn(c) == 0 then
				task.delay(2, function()
					if #playersIn(c) == 0 then
						resetRun(c)
					end
				end)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Final boss
---------------------------------------------------------------------------
local function spawnFinalBoss()
	if finalBoss and not finalBoss.dead then
		return
	end
	local fb = Config.FinalBoss
	local def = {
		name = fb.name,
		hp = math.floor(fb.hp * (1 + Config.BOSS_HP_PER_EXTRA_PLAYER * (#Players:GetPlayers() - 1))),
		damage = fb.damage,
		speed = fb.speed,
		size = fb.size,
		color = fb.color,
		eyes = Color3.fromRGB(255, 90, 20),
		xp = 3000,
	}
	Net.notify(nil, fb.intro, "big")
	if keys() < #Config.Chapters then
		Net.notify(nil, fb.shieldText, "bad")
	end
	finalBoss = Enemies.spawn(def, World.CAMP_POS + Vector3.new(0, 0, -55), {
		zone = 0,
		isBoss = true,
		aggro = 400,
		shielded = keys() < #Config.Chapters,
		onHpChanged = function(entry)
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("Dungeon") == 0 then
					setBossBar(p, entry)
				end
			end
		end,
		onHalf = function(entry)
			local mdef = minionDef(10)
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				Enemies.spawn(mdef, entry.body.Position + Vector3.new(math.cos(a) * 14, 0, math.sin(a) * 14), { zone = 0, aggro = 200 })
			end
		end,
		onDeath = function()
			for _, p in Players:GetPlayers() do
				setBossBar(p, nil)
			end
			DayNight.win()
			Net.notify(nil, "VICTORY!", "big")
			Net.notify(nil, Config.FinalBoss.ending, "story")
		end,
	})
	finalBoss.onHpChanged(finalBoss)
end

---------------------------------------------------------------------------
-- For testing
---------------------------------------------------------------------------
function Progression.setKeys(n: number)
	n = math.clamp(n, 0, #Config.Chapters)
	Net.setState("Keys", n)
	World.updateGates(n)
	if n >= #Config.Chapters and finalBoss and not finalBoss.dead then
		Enemies.setShielded(finalBoss, false)
	end
	refreshPortals()
end

---------------------------------------------------------------------------
function Progression.init()
	Net.setState("Keys", 0)

	Bus.on("DayStart", function(n: number)
		if (n - 1) % 10 == 0 then
			local ch = Config.Chapters[math.ceil(n / 10)]
			if ch then
				Net.notify(nil, ch.title, "big")
				Net.notify(nil, ch.intro, "story")
			end
		end
		refreshPortals()
	end)

	Bus.on("NightStart", function(n: number)
		for c, ch in Config.Chapters do
			if ch.dungeonNight == n then
				local extra = keys() < c - 1 and " (but you need the previous shard first)" or ""
				Net.notify(nil, "The gate to " .. ch.dungeonName .. " has opened!" .. extra, "good")
			end
		end
		if n >= Config.TOTAL_NIGHTS then
			spawnFinalBoss()
		end
		refreshPortals()
	end)

	Bus.on("KeyObtained", function(c: number)
		if c >= #Config.Chapters and finalBoss and not finalBoss.dead then
			Enemies.setShielded(finalBoss, false)
			Net.notify(nil, "The Heart of the Flame shatters the King's shield!", "good")
		end
	end)

	Bus.on("PortalUsed", enter)
	Bus.on("PlayerDied", onPlayerGone)
	Players.PlayerRemoving:Connect(onPlayerGone)

	refreshPortals()
end

return Progression
