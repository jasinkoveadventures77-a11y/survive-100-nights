-- Player attacks. The client only says "I want to attack"; the server checks the cooldown,
-- finds monsters in front of the player and damages them (so the client can't cheat).
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Enemies = require(script.Parent.Enemies)

local Combat = {}

local lastAttack: { [Player]: number } = {}
local MAX_TARGETS = 3

local function slashEffect(root: BasePart, color: Color3)
	local slash = Instance.new("Part")
	slash.Anchored = true
	slash.CanCollide = false
	slash.CanQuery = false
	slash.CanTouch = false
	slash.Material = Enum.Material.Neon
	slash.Color = color
	slash.Transparency = 0.2
	slash.Size = Vector3.new(7, 0.25, 1)
	slash.CFrame = root.CFrame * CFrame.new(0, 0.5, -4) * CFrame.Angles(0, 0, math.rad(math.random(-25, 25)))
	slash.Parent = workspace
	TweenService:Create(slash, TweenInfo.new(0.18), { Transparency = 1, Size = Vector3.new(9, 0.1, 1.5) }):Play()
	Debris:AddItem(slash, 0.2)
end

local function onAttack(player: Player)
	local now = os.clock()
	if now - (lastAttack[player] or 0) < Config.ATTACK_COOLDOWN then
		return
	end
	lastAttack[player] = now

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return
	end

	local weapon = PlayerData.getWeapon(player)
	local damage = weapon.damage * PlayerData.getDamageMult(player)
	slashEffect(root, weapon.color or Color3.new(1, 1, 1))

	local zone = player:GetAttribute("Dungeon") or 0
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local hits = {}
	for _, entry in Enemies.getNear(root.Position, Config.ATTACK_RANGE, zone) do
		local to = entry.body.Position - root.Position
		to = Vector3.new(to.X, 0, to.Z)
		-- only monsters in front of the player (or right next to them)
		if to.Magnitude < entry.radius + 2 or to.Unit:Dot(look) > 0.2 then
			table.insert(hits, { entry = entry, d = to.Magnitude })
		end
	end
	table.sort(hits, function(a, b)
		return a.d < b.d
	end)
	for i = 1, math.min(MAX_TARGETS, #hits) do
		Enemies.damage(hits[i].entry, damage, player)
	end
end

local function onUseItem(player: Player, itemId: any)
	if typeof(itemId) ~= "string" then
		return
	end
	local def = Config.Items[itemId]
	if not def or not def.heal then
		return
	end
	if PlayerData.count(player, itemId) <= 0 then
		Net.notify(player, "You don't have any " .. def.name, "bad")
		return
	end
	if PlayerData.heal(player, def.heal) then
		PlayerData.remove(player, itemId, 1)
		Net.notify(player, "Used " .. def.name .. " (+" .. def.heal .. " HP)", "good")
	end
end

function Combat.init()
	Net.event("Attack").OnServerEvent:Connect(onAttack)
	Net.event("UseItem").OnServerEvent:Connect(onUseItem)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastAttack[p] = nil
	end)
end

return Combat
