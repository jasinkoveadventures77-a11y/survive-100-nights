-- All hostile monsters and bosses: spawning, movement (AI), attacks,
-- HP bars, damage numbers and death.
-- zone = 0 means the world, otherwise it's the chapter number (dungeon).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)

local Enemies = {}

local active = {} :: { [any]: any } -- entry -> true
local folder: Folder

local CAMP = Vector3.new(0, 0, 0)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------------------
-- Model
---------------------------------------------------------------------------
local function newPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = true
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function buildModel(def, isBoss: boolean): (Model, BasePart, { BasePart })
	local m = Instance.new("Model")
	m.Name = def.name
	local size: Vector3 = def.size
	local body = newPart({
		Name = "Body",
		Size = size,
		Color = def.color,
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	local parts = { body }
	local eyeColor = def.eyes or Color3.fromRGB(255, 60, 60)
	for _, side in { -1, 1 } do
		local eye = newPart({
			Name = "Eye",
			Size = Vector3.one * math.max(0.4, size.X * 0.12),
			Color = eyeColor,
			Material = Enum.Material.Neon,
			Parent = m,
		})
		eye:SetAttribute("Offset", CFrame.new(side * size.X * 0.22, size.Y * 0.3, -size.Z / 2 - 0.05))
		table.insert(parts, eye)
	end
	if isBoss then
		for _, side in { -1, 1 } do
			local horn = newPart({
				Name = "Horn",
				Size = Vector3.new(size.X * 0.12, size.Y * 0.35, size.X * 0.12),
				Color = eyeColor,
				Material = Enum.Material.Neon,
				Parent = m,
			})
			horn:SetAttribute(
				"Offset",
				CFrame.new(side * size.X * 0.3, size.Y / 2 + size.Y * 0.12, 0) * CFrame.Angles(0, 0, -side * 0.35)
			)
			table.insert(parts, horn)
		end
	end
	local light = Instance.new("PointLight")
	light.Color = eyeColor
	light.Range = isBoss and 24 or 10
	light.Brightness = 1.5
	light.Parent = body
	m.PrimaryPart = body
	return m, body, parts
end

local function placeModel(entry, cf: CFrame)
	entry.body.CFrame = cf
	for _, p in entry.parts do
		local off = p:GetAttribute("Offset")
		if off then
			p.CFrame = cf * off
		end
	end
end

local function buildHealthBar(entry)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HP"
	gui.Size = entry.isBoss and UDim2.fromOffset(260, 46) or UDim2.fromOffset(130, 34)
	gui.StudsOffset = Vector3.new(0, entry.body.Size.Y / 2 + 2.5, 0)
	gui.MaxDistance = entry.isBoss and 200 or 80
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0.55, 0)
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextColor3 = entry.isBoss and Color3.fromRGB(255, 210, 120) or Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = entry.name
	name.Parent = gui
	local bg = Instance.new("Frame")
	bg.Position = UDim2.fromScale(0, 0.62)
	bg.Size = UDim2.fromScale(1, 0.32)
	bg.BackgroundColor3 = Color3.fromRGB(30, 10, 10)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	gui.Parent = entry.body
	entry.hpFill = fill
end

local function popupText(at: BasePart, text: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 40)
	gui.StudsOffset = Vector3.new(math.random(-20, 20) / 10, at.Size.Y / 2 + 1, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 70
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = at
	TweenService:Create(gui, TweenInfo.new(0.7), { StudsOffset = gui.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.75)
end

---------------------------------------------------------------------------
-- Spawn
---------------------------------------------------------------------------
-- def: { name, hp, damage, speed, size, color, eyes?, xp? }
-- opts: { zone, isBoss, burnsInFire, burnsInDay, aggro, essenceChance,
--         shielded, onDeath(entry), onHalf(entry), onHpChanged(entry) }
function Enemies.spawn(def, position: Vector3, opts)
	opts = opts or {}
	local isBoss = opts.isBoss == true
	local model, body, parts = buildModel(def, isBoss)
	local entry = {
		name = def.name,
		model = model,
		body = body,
		parts = parts,
		hp = def.hp,
		maxHp = def.hp,
		damage = def.damage,
		speed = def.speed,
		xp = def.xp or 0,
		range = math.max(def.size.X, def.size.Z) / 2 + 3.5,
		radius = math.max(def.size.X, def.size.Z) / 2,
		groundY = def.size.Y / 2,
		aggro = opts.aggro or 140,
		zone = opts.zone or 0,
		isBoss = isBoss,
		burnsInFire = opts.burnsInFire == true,
		burnsInDay = opts.burnsInDay == true,
		essenceChance = opts.essenceChance or 0,
		shielded = opts.shielded == true,
		onDeath = opts.onDeath,
		onHalf = opts.onHalf,
		onHpChanged = opts.onHpChanged,
		lastAttack = 0,
		lastSlam = os.clock() + 3,
		lastShieldMsg = 0,
		halfDone = false,
		dead = false,
		contributors = {} :: { [Player]: boolean },
	}
	placeModel(entry, CFrame.new(Vector3.new(position.X, entry.groundY, position.Z)))
	buildHealthBar(entry)
	model.Parent = folder
	active[entry] = true
	return entry
end

---------------------------------------------------------------------------
-- Damage and death
---------------------------------------------------------------------------
local function updateBar(entry)
	if entry.hpFill then
		entry.hpFill.Size = UDim2.fromScale(math.clamp(entry.hp / entry.maxHp, 0, 1), 1)
	end
	if entry.onHpChanged then
		entry.onHpChanged(entry)
	end
end

local function die(entry, killer: Player?)
	entry.dead = true
	active[entry] = nil

	-- XP: a boss gives XP to everyone who hit it; a normal monster to whoever killed it
	if entry.isBoss then
		for p in entry.contributors do
			if p.Parent then
				PlayerData.addXP(p, entry.xp)
			end
		end
	elseif killer and killer.Parent then
		PlayerData.addXP(killer, entry.xp)
		if entry.essenceChance > 0 and math.random() < entry.essenceChance then
			PlayerData.add(killer, "Essence", 1)
			Net.notify(killer, "+1 " .. Config.Items.Essence.name, "good")
		end
	end

	if entry.onDeath then
		task.spawn(entry.onDeath, entry, killer)
	end

	for _, p in entry.parts do
		TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1, Size = p.Size * 0.3 }):Play()
	end
	Debris:AddItem(entry.model, 0.7)
end

function Enemies.damage(entry, amount: number, attacker: Player?)
	if entry.dead then
		return
	end
	if entry.shielded then
		if attacker and os.clock() - entry.lastShieldMsg > 2 then
			entry.lastShieldMsg = os.clock()
			popupText(entry.body, "IMMUNE", Color3.fromRGB(180, 180, 255))
			Net.notify(attacker, Config.FinalBoss.shieldText, "bad")
		end
		return
	end
	entry.hp -= amount
	if attacker then
		entry.contributors[attacker] = true
		popupText(entry.body, tostring(math.floor(amount)), Color3.fromRGB(255, 230, 90))
	end
	updateBar(entry)
	if entry.isBoss and not entry.halfDone and entry.hp <= entry.maxHp / 2 then
		entry.halfDone = true
		if entry.onHalf then
			task.spawn(entry.onHalf, entry)
		end
	end
	if entry.hp <= 0 then
		die(entry, attacker)
	end
end

function Enemies.setShielded(entry, value: boolean)
	entry.shielded = value
end

---------------------------------------------------------------------------
-- Queries
---------------------------------------------------------------------------
function Enemies.getNear(pos: Vector3, radius: number, zone: number)
	local list = {}
	for entry in active do
		if entry.zone == zone and not entry.dead then
			local d = (flat(entry.body.Position) - flat(pos)).Magnitude - entry.radius
			if d <= radius then
				table.insert(list, entry)
			end
		end
	end
	return list
end

function Enemies.countNear(pos: Vector3, radius: number, zone: number): number
	return #Enemies.getNear(pos, radius, zone)
end

function Enemies.clearZone(zone: number)
	for entry in active do
		if entry.zone == zone then
			entry.dead = true
			active[entry] = nil
			entry.model:Destroy()
		end
	end
end

-- Dawn: night monsters burn up in the sun
function Enemies.burnAtDawn()
	for entry in active do
		if entry.burnsInDay then
			die(entry, nil)
		end
	end
end

---------------------------------------------------------------------------
-- Boss ground slam
---------------------------------------------------------------------------
local function bossSlam(entry)
	local cfg = Config.BossSlam
	local center = flat(entry.body.Position)
	local warn = newPart({
		Name = "SlamWarning",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, cfg.radius * 2, cfg.radius * 2),
		CFrame = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 40, 40),
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanQuery = false,
		Parent = folder,
	})
	task.wait(cfg.warn)
	warn:Destroy()
	if entry.dead then
		return
	end
	local boom = newPart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		Position = center,
		Color = Color3.fromRGB(255, 150, 60),
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		CanQuery = false,
		Parent = folder,
	})
	TweenService:Create(boom, TweenInfo.new(0.35), { Size = Vector3.one * cfg.radius * 2, Transparency = 1 }):Play()
	Debris:AddItem(boom, 0.4)
	for _, c in PlayerData.aliveCharacters() do
		if c.player:GetAttribute("Dungeon") == entry.zone then
			if (flat(c.root.Position) - center).Magnitude <= cfg.radius then
				PlayerData.damagePlayer(c.player, entry.damage * cfg.damageMult)
			end
		end
	end
end

---------------------------------------------------------------------------
-- AI loop
---------------------------------------------------------------------------
local function step(dt: number)
	local chars = PlayerData.aliveCharacters()
	local fireRadius = Net.getState("FireRadius") or 0
	local now = os.clock()

	for entry in active do
		if entry.dead or not entry.model.Parent then
			active[entry] = nil
			continue
		end
		local pos = flat(entry.body.Position)

		-- the fire's light burns night monsters
		if entry.burnsInFire and entry.zone == 0 then
			local toCamp = pos - flat(CAMP)
			if toCamp.Magnitude < fireRadius then
				Enemies.damage(entry, Config.Fire.burnDamage * dt, nil)
				if entry.dead then
					continue
				end
				local away = toCamp.Magnitude > 0.1 and toCamp.Unit or Vector3.new(1, 0, 0)
				local newPos = pos + away * entry.speed * dt
				placeModel(entry, CFrame.lookAt(newPos + Vector3.new(0, entry.groundY, 0), newPos + away + Vector3.new(0, entry.groundY, 0)))
				continue
			end
		end

		-- nearest player in the same zone
		local target, best = nil, entry.aggro
		for _, c in chars do
			if c.player:GetAttribute("Dungeon") == entry.zone then
				local d = (flat(c.root.Position) - pos).Magnitude
				if d < best then
					target, best = c, d
				end
			end
		end
		if not target then
			continue
		end

		local targetPos = flat(target.root.Position)
		local dir = targetPos - pos
		local dist = dir.Magnitude
		local unit = dist > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
		local newPos = pos
		if dist > entry.range * 0.75 then
			newPos = pos + unit * math.min(entry.speed * dt, dist)
			-- night monsters won't step into the light
			if entry.burnsInFire and entry.zone == 0 and (newPos - flat(CAMP)).Magnitude < fireRadius then
				newPos = pos
			end
		end
		local y = Vector3.new(0, entry.groundY, 0)
		placeModel(entry, CFrame.lookAt(newPos + y, newPos + unit + y))

		if dist <= entry.range and now - entry.lastAttack >= 1.2 then
			entry.lastAttack = now
			PlayerData.damagePlayer(target.player, entry.damage)
		end

		if entry.isBoss and now - entry.lastSlam >= Config.BossSlam.interval and dist < 45 then
			entry.lastSlam = now
			task.spawn(bossSlam, entry)
		end
	end
end

function Enemies.init()
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(step)
end

return Enemies
