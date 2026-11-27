-- Postaví celú mapu z kódu: regióny, stromy, kamene, rudy, brány,
-- tábor s ohňom a portály do dungeonov. Funguje aj na prázdnom Baseplate.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local Bus = require(script.Parent.Bus)
local PlayerData = require(script.Parent.PlayerData)

local World = {}

World.CAMP_POS = Vector3.new(0, 0, 0)
World.portals = {} :: { [number]: { part: BasePart, label: TextLabel, position: Vector3 } }
World.firePart = nil :: BasePart?

local rng = Random.new(1337)
local mapFolder: Folder
local gates = {} :: { [number]: { wall: BasePart, label: TextLabel } }

local TOOL_NAMES = { [1] = "Kamenný krompáč", [2] = "Železný krompáč", [3] = "Kryštálový krompáč" }

---------------------------------------------------------------------------
-- Pomocné funkcie
---------------------------------------------------------------------------
local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function billboard(parent: Instance, text: string, offsetY: number, color: Color3?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	gui.Parent = parent
	return label
end

function World.regionCenterX(i: number): number
	return (i - 1) * Config.REGION_SIZE
end

function World.regionOf(x: number): number
	local i = math.floor((x + Config.REGION_SIZE / 2) / Config.REGION_SIZE) + 1
	return math.clamp(i, 1, #Config.Regions)
end

-- vráti minX, maxX, minZ, maxZ
function World.regionBounds(i: number): (number, number, number, number)
	local cx = World.regionCenterX(i)
	local h = Config.REGION_SIZE / 2
	return cx - h, cx + h, -h, h
end

---------------------------------------------------------------------------
-- Modely surovín
---------------------------------------------------------------------------
local function buildNodeModel(kind: string, pos: Vector3): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = kind
	local main: BasePart
	local rot = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)

	if kind == "Tree" or kind == "DeadTree" then
		local h = rng:NextNumber(9, 14)
		main = part({
			Name = "Trunk",
			Size = Vector3.new(1.8, h, 1.8),
			CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * rot,
			Color = kind == "Tree" and Color3.fromRGB(90, 60, 35) or Color3.fromRGB(60, 50, 45),
			Material = Enum.Material.Wood,
			Parent = m,
		})
		if kind == "Tree" then
			part({
				Name = "Leaves",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * rng:NextNumber(8, 11),
				Position = pos + Vector3.new(0, h + 2, 0),
				Color = Color3.fromRGB(35, rng:NextInteger(70, 100), 40),
				Material = Enum.Material.Grass,
				CanCollide = false,
				Parent = m,
			})
		else
			part({
				Name = "Branch",
				Size = Vector3.new(0.8, 5, 0.8),
				CFrame = CFrame.new(pos + Vector3.new(0, h * 0.7, 0)) * rot * CFrame.Angles(0, 0, math.rad(50)) * CFrame.new(0, 2, 0),
				Color = Color3.fromRGB(60, 50, 45),
				Material = Enum.Material.Wood,
				CanCollide = false,
				Parent = m,
			})
		end
	elseif kind == "Bush" then
		main = part({
			Name = "Bush",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 4,
			Position = pos + Vector3.new(0, 1.6, 0),
			Color = Color3.fromRGB(40, 90, 45),
			Material = Enum.Material.Grass,
			Parent = m,
		})
		for _ = 1, 5 do
			local dir = rng:NextUnitVector()
			part({
				Name = "Berry",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.6,
				Position = main.Position + dir * 1.9,
				Color = Config.Items.Berry.color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = m,
			})
		end
	else
		-- kamene a rudy
		local size = Vector3.new(rng:NextNumber(4, 6), rng:NextNumber(3, 4.5), rng:NextNumber(4, 6))
		local rockColor = Color3.fromRGB(110, 110, 115)
		if kind == "AshVein" then
			rockColor = Color3.fromRGB(45, 40, 40)
		elseif kind == "CrystalNode" then
			rockColor = Color3.fromRGB(60, 70, 95)
		end
		main = part({
			Name = "Rock",
			Size = size,
			CFrame = CFrame.new(pos + Vector3.new(0, size.Y / 2 - 0.3, 0)) * rot,
			Color = rockColor,
			Material = Enum.Material.Rock,
			Parent = m,
		})
		local oreColor = nil
		if kind == "IronVein" then
			oreColor = Config.Items.Iron.color
		elseif kind == "CrystalNode" then
			oreColor = Config.Items.Crystal.color
		elseif kind == "AshVein" then
			oreColor = Config.Items.Ash.color
		end
		if oreColor then
			local count = kind == "CrystalNode" and 4 or 3
			for _ = 1, count do
				local tall = kind == "CrystalNode"
				part({
					Name = "Ore",
					Size = tall and Vector3.new(1, rng:NextNumber(3, 6), 1) or Vector3.new(1.2, 1.2, 1.2),
					CFrame = main.CFrame
						* CFrame.new(rng:NextNumber(-1.5, 1.5), size.Y / 2, rng:NextNumber(-1.5, 1.5))
						* CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)),
					Color = oreColor,
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = m,
				})
			end
		end
	end

	m.PrimaryPart = main
	return m, main
end

local function spawnNode(kind: string, pos: Vector3)
	local def = Config.Nodes[kind]
	local model, main = buildNodeModel(kind, pos)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = kind == "Bush" and "Zbierať" or "Ťažiť"
	prompt.ObjectText = def.name
	prompt.HoldDuration = def.hold
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = main

	local originals = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			originals[p] = p.Transparency
		end
	end

	prompt.Triggered:Connect(function(player)
		local tier = PlayerData.getToolTier(player)
		if tier < def.tier then
			Net.notify(player, "Potrebuješ " .. TOOL_NAMES[def.tier] .. "!", "bad")
			return
		end
		local amount = def.amount + math.floor(tier / 2)
		PlayerData.add(player, def.item, amount)
		PlayerData.addXP(player, def.xp)
		Net.notify(player, "+" .. amount .. " " .. Config.Items[def.item].name, "info")

		-- surovina sa vyčerpá a po čase znova narastie
		prompt.Enabled = false
		for p in originals do
			p.Transparency = 0.85
			p.CanCollide = false
		end
		task.delay(def.respawn, function()
			for p, t in originals do
				p.Transparency = t
				p.CanCollide = p == main
			end
			prompt.Enabled = true
		end)
	end)

	model.Parent = mapFolder
end

---------------------------------------------------------------------------
-- Tábor
---------------------------------------------------------------------------
local function buildCamp()
	local camp = Instance.new("Model")
	camp.Name = "Camp"
	local c = World.CAMP_POS

	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		part({
			Name = "Stone",
			Size = Vector3.new(1.6, 1, 1.6),
			Position = c + Vector3.new(math.cos(a) * 3.5, 0.5, math.sin(a) * 3.5),
			Color = Color3.fromRGB(80, 80, 85),
			Material = Enum.Material.Slate,
			Parent = camp,
		})
	end
	for i = 1, 4 do
		part({
			Name = "Log",
			Size = Vector3.new(0.9, 0.9, 5),
			CFrame = CFrame.new(c + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, i * math.pi / 4, 0),
			Color = Color3.fromRGB(70, 45, 25),
			Material = Enum.Material.Wood,
			Parent = camp,
		})
	end

	local fire = part({
		Name = "FlameCore",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2.5,
		Position = c + Vector3.new(0, 1.8, 0),
		Color = Color3.fromRGB(255, 140, 40),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = camp,
	})
	local flame = Instance.new("Fire")
	flame.Size = 8
	flame.Heat = 12
	flame.Parent = fire
	local light = Instance.new("PointLight")
	light.Name = "FireLight"
	light.Color = Color3.fromRGB(255, 160, 80)
	light.Brightness = 3
	light.Range = 40
	light.Shadows = true
	light.Parent = fire
	World.firePart = fire

	-- pracovný stôl na craftenie
	local bench = part({
		Name = "Workbench",
		Size = Vector3.new(6, 3, 3),
		Position = c + Vector3.new(10, 1.5, -6),
		Color = Color3.fromRGB(120, 85, 50),
		Material = Enum.Material.WoodPlanks,
		Parent = camp,
	})
	billboard(bench, "Pracovný stôl (stlač C)", 4, Color3.fromRGB(255, 220, 150))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CampSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 3
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = c + Vector3.new(0, 0.5, 14)
	spawn.Color = Color3.fromRGB(70, 55, 40)
	spawn.Material = Enum.Material.WoodPlanks
	spawn.Parent = camp

	camp.Parent = mapFolder
end

---------------------------------------------------------------------------
-- Portály do dungeonov
---------------------------------------------------------------------------
local function buildPortal(chapterIndex: number)
	local ch = Config.Chapters[chapterIndex]
	local base = Vector3.new(World.regionCenterX(ch.region) + ch.portal.X, 0, ch.portal.Y)
	local m = Instance.new("Model")
	m.Name = "Portal_" .. chapterIndex

	for _, side in { -5, 5 } do
		part({
			Name = "Pillar",
			Size = Vector3.new(2, 14, 2),
			Position = base + Vector3.new(side, 7, 0),
			Color = Color3.fromRGB(60, 55, 60),
			Material = Enum.Material.Cobblestone,
			Parent = m,
		})
	end
	part({
		Name = "Top",
		Size = Vector3.new(12, 2, 2),
		Position = base + Vector3.new(0, 15, 0),
		Color = Color3.fromRGB(60, 55, 60),
		Material = Enum.Material.Cobblestone,
		Parent = m,
	})
	local inner = part({
		Name = "Gate",
		Size = Vector3.new(8, 13, 0.6),
		Position = base + Vector3.new(0, 7, 0),
		Color = ch.color,
		Material = Enum.Material.Neon,
		Transparency = 0.7,
		CanCollide = false,
		Parent = m,
	})
	local light = Instance.new("PointLight")
	light.Color = ch.color
	light.Range = 18
	light.Brightness = 2
	light.Parent = inner

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vstúpiť"
	prompt.ObjectText = ch.dungeonName
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = inner
	prompt.Triggered:Connect(function(player)
		Bus.fire("PortalUsed", player, chapterIndex)
	end)

	local label = billboard(inner, ch.dungeonName, 10, ch.color)
	m.Parent = mapFolder
	World.portals[chapterIndex] = { part = inner, label = label, position = base + Vector3.new(0, 3, 8) }
end

---------------------------------------------------------------------------
-- Brány medzi regiónmi
---------------------------------------------------------------------------
local function buildGate(regionIndex: number)
	local x = World.regionCenterX(regionIndex) - Config.REGION_SIZE / 2
	local wall = part({
		Name = "Gate_" .. regionIndex,
		Size = Vector3.new(4, 40, Config.REGION_SIZE),
		Position = Vector3.new(x, 20, 0),
		Color = Color3.fromRGB(255, 120, 40),
		Material = Enum.Material.ForceField,
		Transparency = 0.2,
		Parent = mapFolder,
	})
	local holder = part({
		Name = "GateSign",
		Size = Vector3.one,
		Position = Vector3.new(x, 8, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = mapFolder,
	})
	local label = billboard(holder, "", 0, Color3.fromRGB(255, 200, 120))
	label.Parent.Size = UDim2.fromOffset(420, 80)
	label.Parent.MaxDistance = 200
	gates[regionIndex] = { wall = wall, label = label }
end

function World.updateGates(keys: number)
	for i, g in gates do
		local r = Config.Regions[i]
		if keys >= r.needKeys then
			g.wall.CanCollide = false
			g.wall.Transparency = 1
			g.label.Text = ""
		else
			g.wall.CanCollide = true
			g.wall.Transparency = 0.2
			g.label.Text = "🔒 " .. r.name .. "\nPotrebuješ " .. r.needKeys .. " úlomkov plameňa"
		end
	end
end

---------------------------------------------------------------------------
-- Stavba mapy
---------------------------------------------------------------------------
local function farFromSpecialSpots(pos: Vector3): boolean
	if (pos - World.CAMP_POS).Magnitude < 32 then
		return false
	end
	for _, ch in Config.Chapters do
		local p = Vector3.new(World.regionCenterX(ch.region) + ch.portal.X, 0, ch.portal.Y)
		if (pos - p).Magnitude < 16 then
			return false
		end
	end
	return true
end

function World.init()
	-- odstráň predvolený Baseplate a spawn zo šablóny
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace

	local size = Config.REGION_SIZE
	local regionCount = #Config.Regions

	for i, r in Config.Regions do
		local minX, maxX, minZ, maxZ = World.regionBounds(i)
		part({
			Name = "Ground_" .. i,
			Size = Vector3.new(size, 4, size),
			Position = Vector3.new((minX + maxX) / 2, -2, 0),
			Color = r.color,
			Material = r.material,
			Parent = mapFolder,
		})
		if i > 1 then
			buildGate(i)
		end
		for kind, count in r.nodes do
			local placed = 0
			local tries = 0
			while placed < count and tries < count * 20 do
				tries += 1
				local pos = Vector3.new(rng:NextNumber(minX + 12, maxX - 12), 0, rng:NextNumber(minZ + 12, maxZ - 12))
				if farFromSpecialSpots(pos) then
					spawnNode(kind, pos)
					placed += 1
				end
			end
		end
	end

	-- neviditeľné okrajové steny
	local totalMinX = -size / 2
	local totalMaxX = (regionCount - 0.5) * size
	local totalLen = totalMaxX - totalMinX
	local midX = (totalMinX + totalMaxX) / 2
	for _, z in { -size / 2, size / 2 } do
		part({ Name = "Border", Size = Vector3.new(totalLen, 80, 4), Position = Vector3.new(midX, 40, z), Transparency = 1, Parent = mapFolder })
	end
	for _, x in { totalMinX, totalMaxX } do
		part({ Name = "Border", Size = Vector3.new(4, 80, size), Position = Vector3.new(x, 40, 0), Transparency = 1, Parent = mapFolder })
	end

	buildCamp()
	for i in Config.Chapters do
		buildPortal(i)
	end
	World.updateGates(0)
end

return World
