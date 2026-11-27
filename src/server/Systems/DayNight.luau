-- Day/night cycle (100 nights), the campfire, and night monster spawning.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local Bus = require(script.Parent.Bus)
local PlayerData = require(script.Parent.PlayerData)
local Enemies = require(script.Parent.Enemies)
local World = require(script.Parent.World)

local DayNight = {}

local timeScale = RunService:IsStudio() and Config.STUDIO_TIME_SCALE or 1
local DAY = Config.DAY_LENGTH * timeScale
local NIGHT = Config.NIGHT_LENGTH * timeScale

local phase = "day"
local night = 1
local timeLeft = DAY
local fuel = Config.Fire.start
local won = false

---------------------------------------------------------------------------
-- Lighting
---------------------------------------------------------------------------
local atmosphere: Atmosphere

local function setupLighting()
	Lighting.ClockTime = 8
	Lighting.Brightness = 2
	Lighting.GlobalShadows = true
	Lighting.FogColor = Color3.fromRGB(20, 22, 30)
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Haze = 1
	atmosphere.Color = Color3.fromRGB(200, 200, 210)
	atmosphere.Decay = Color3.fromRGB(90, 90, 110)
	atmosphere.Parent = Lighting
end

local function tweenLighting(isNight: boolean)
	local info = TweenInfo.new(8)
	if isNight then
		TweenService:Create(Lighting, info, {
			Ambient = Color3.fromRGB(10, 10, 20),
			OutdoorAmbient = Color3.fromRGB(25, 25, 45),
			Brightness = 0.4,
		}):Play()
		TweenService:Create(atmosphere, info, { Density = 0.55, Color = Color3.fromRGB(40, 40, 60) }):Play()
	else
		TweenService:Create(Lighting, info, {
			Ambient = Color3.fromRGB(70, 70, 70),
			OutdoorAmbient = Color3.fromRGB(128, 128, 128),
			Brightness = 2,
		}):Play()
		TweenService:Create(atmosphere, info, { Density = 0.3, Color = Color3.fromRGB(200, 200, 210) }):Play()
	end
end

---------------------------------------------------------------------------
-- Campfire
---------------------------------------------------------------------------
local function fireRadius(): number
	local f = Config.Fire
	return f.minRadius + (f.maxRadius - f.minRadius) * (fuel / f.max)
end

local function updateFireVisual()
	Net.setState("Fuel", math.floor(fuel))
	Net.setState("FireRadius", fuel > 0 and fireRadius() or 0)
	local core = World.firePart
	if not core then
		return
	end
	local ratio = fuel / Config.Fire.max
	local flame = core:FindFirstChildOfClass("Fire")
	local light = core:FindFirstChild("FireLight") :: PointLight?
	if flame then
		flame.Enabled = fuel > 0
		flame.Size = 3 + ratio * 12
	end
	if light then
		light.Enabled = fuel > 0
		light.Range = fireRadius()
	end
	core.Transparency = fuel > 0 and 0 or 0.9
end

local function setupCampfirePrompt()
	local core = World.firePart
	if not core then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Add Wood"
	prompt.ObjectText = "The Last Flame"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = core
	prompt.Triggered:Connect(function(player)
		if fuel >= Config.Fire.max - 1 then
			Net.notify(player, "The fire is already burning at full strength.", "info")
			return
		end
		if not PlayerData.remove(player, "Wood", 1) then
			Net.notify(player, "You don't have any wood!", "bad")
			return
		end
		fuel = math.min(Config.Fire.max, fuel + Config.Fire.woodValue)
		PlayerData.addXP(player, 1)
		updateFireVisual()
	end)
end

---------------------------------------------------------------------------
-- Night monsters
---------------------------------------------------------------------------
local function pickMonster(n: number)
	local options = {}
	for _, m in Config.NightMonsters do
		if n >= m.minNight then
			table.insert(options, m)
		end
	end
	-- newer (stronger) monsters have a higher chance
	local total = 0
	for i in options do
		total += i
	end
	local roll = math.random() * total
	for i, m in options do
		roll -= i
		if roll <= 0 then
			return m
		end
	end
	return options[#options]
end

local function spawnNightWave(n: number)
	local cfg = Config.NightSpawn
	local cap = math.min(cfg.maxPerPlayer, cfg.basePerPlayer + math.floor(n / cfg.extraEveryNights))
	local hpMult = 1 + (n - 1) * cfg.hpScale
	local dmgMult = 1 + (n - 1) * cfg.damageScale

	for _, c in PlayerData.aliveCharacters() do
		if c.player:GetAttribute("Dungeon") ~= 0 then
			continue
		end
		local pos = c.root.Position
		if Enemies.countNear(pos, 120, 0) >= cap then
			continue
		end
		local region = World.regionOf(pos.X)
		local minX, maxX, minZ, maxZ = World.regionBounds(region)
		local angle = math.random() * math.pi * 2
		local dist = math.random(55, 85)
		local spawnPos = Vector3.new(
			math.clamp(pos.X + math.cos(angle) * dist, minX + 6, maxX - 6),
			0,
			math.clamp(pos.Z + math.sin(angle) * dist, minZ + 6, maxZ - 6)
		)
		if (spawnPos - World.CAMP_POS).Magnitude < fireRadius() + 8 then
			continue
		end
		local base = pickMonster(n)
		local def = table.clone(base)
		def.hp = math.floor(base.hp * hpMult)
		def.damage = base.damage * dmgMult
		def.xp = base.xp + math.floor(n / 5)
		Enemies.spawn(def, spawnPos, {
			zone = 0,
			burnsInFire = true,
			burnsInDay = true,
			essenceChance = cfg.essenceChance,
		})
	end
end

---------------------------------------------------------------------------
-- Main loop
---------------------------------------------------------------------------
local function startDay(n: number)
	phase = "day"
	night = n
	timeLeft = DAY
	Net.setState("Night", n)
	Net.setState("IsNight", false)
	Net.setState("Chapter", math.clamp(math.ceil(n / 10), 1, #Config.Chapters))
	tweenLighting(false)
	Enemies.burnAtDawn()
	Bus.fire("DayStart", n)
end

local function startNight(n: number)
	phase = "night"
	timeLeft = NIGHT
	Net.setState("IsNight", true)
	tweenLighting(true)
	Net.notify(nil, "NIGHT " .. n .. " / " .. Config.TOTAL_NIGHTS, "big")
	Bus.fire("NightStart", n)
end

-- For testing: jump straight to the day before night n
function DayNight.skipTo(n: number)
	n = math.clamp(n, 1, Config.TOTAL_NIGHTS)
	startDay(n)
	timeLeft = 3
end

function DayNight.win()
	won = true
	Net.setState("Won", true)
	Net.setState("IsNight", false)
	tweenLighting(false)
	Lighting.ClockTime = 12
	Enemies.burnAtDawn()
end

function DayNight.init()
	setupLighting()
	setupCampfirePrompt()
	Net.setState("Won", false)
	startDay(1)
	updateFireVisual()

	local spawnTimer = 0
	local coldTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		if won then
			return
		end
		timeLeft -= dt

		-- sky clock
		if phase == "day" then
			local a = 1 - timeLeft / DAY
			Lighting.ClockTime = 6.5 + a * 11.5
		else
			local a = 1 - timeLeft / NIGHT
			Lighting.ClockTime = (18 + a * 12.5) % 24
		end
		Net.setState("TimeLeft", math.max(0, math.ceil(timeLeft)))

		-- fuel
		local drain = phase == "night" and Config.Fire.drainNight or Config.Fire.drainDay
		local before = fuel
		fuel = math.max(0, fuel - drain * dt)
		if math.floor(before) ~= math.floor(fuel) then
			updateFireVisual()
		end

		if phase == "night" then
			spawnTimer += dt
			if spawnTimer >= Config.NightSpawn.interval then
				spawnTimer = 0
				spawnNightWave(night)
			end
			-- fire out = freezing cold
			if fuel <= 0 then
				coldTimer += dt
				if coldTimer >= 1 then
					coldTimer = 0
					for _, c in PlayerData.aliveCharacters() do
						if c.player:GetAttribute("Dungeon") == 0 then
							c.humanoid:TakeDamage(Config.Fire.coldDamage)
						end
					end
				end
			end
		end

		if timeLeft <= 0 then
			if phase == "day" then
				startNight(night)
			else
				Bus.fire("NightEnd", night)
				if night >= Config.TOTAL_NIGHTS then
					-- the King is still alive: the hundredth night repeats
					Net.notify(nil, Config.FinalBoss.retry, "story")
					timeLeft = NIGHT
					Bus.fire("NightStart", night)
				else
					Net.notify(nil, "You survived night " .. night .. "!", "good")
					startDay(night + 1)
				end
			end
		end
	end)
end

return DayNight
