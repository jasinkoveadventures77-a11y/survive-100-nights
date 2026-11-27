-- Player inventory, gear, levels and XP.
-- Everything is stored as attributes on the Player object, so the client sees it instantly.
--   inv_<Item>  = count
--   eq_<Gear>   = true
--   Level, XP, XPNext, Dungeon (chapter number, or 0 when in the world)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local Bus = require(script.Parent.Bus)

local PlayerData = {}

---------------------------------------------------------------------------
-- Inventory
---------------------------------------------------------------------------
function PlayerData.count(player: Player, item: string): number
	return player:GetAttribute("inv_" .. item) or 0
end

function PlayerData.add(player: Player, item: string, amount: number)
	player:SetAttribute("inv_" .. item, PlayerData.count(player, item) + amount)
end

function PlayerData.remove(player: Player, item: string, amount: number): boolean
	local have = PlayerData.count(player, item)
	if have < amount then
		return false
	end
	player:SetAttribute("inv_" .. item, have - amount)
	return true
end

function PlayerData.hasAll(player: Player, cost: { [string]: number }): boolean
	for item, amount in cost do
		if PlayerData.count(player, item) < amount then
			return false
		end
	end
	return true
end

function PlayerData.giveLoot(player: Player, loot: { [string]: number })
	local parts = {}
	for item, amount in loot do
		PlayerData.add(player, item, amount)
		local def = Config.Items[item]
		table.insert(parts, "+" .. amount .. " " .. (def and def.name or item))
	end
	if #parts > 0 then
		Net.notify(player, table.concat(parts, ", "), "good")
	end
end

---------------------------------------------------------------------------
-- Gear
---------------------------------------------------------------------------
function PlayerData.hasEquip(player: Player, id: string): boolean
	return player:GetAttribute("eq_" .. id) == true
end

local function bestOf(player: Player, slot: string, field: string)
	local bestId, bestDef = nil, nil
	for id, def in Config.Equipment do
		if def.slot == slot and PlayerData.hasEquip(player, id) then
			if not bestDef or def[field] > bestDef[field] then
				bestId, bestDef = id, def
			end
		end
	end
	return bestId, bestDef
end

function PlayerData.getWeapon(player: Player)
	local _, def = bestOf(player, "weapon", "damage")
	return def or Config.FISTS
end

function PlayerData.getDefense(player: Player): number
	local _, def = bestOf(player, "armor", "defense")
	return def and def.defense or 0
end

function PlayerData.getToolTier(player: Player): number
	local _, def = bestOf(player, "tool", "tier")
	return def and def.tier or 0
end

-- Weapon in the character's hand (visual only)
function PlayerData.refreshWeaponVisual(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("WeaponVisual")
	if old then
		old:Destroy()
	end
	local weapon = PlayerData.getWeapon(player)
	if weapon == Config.FISTS then
		return
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local blade = Instance.new("Part")
	blade.Name = "WeaponVisual"
	blade.Size = Vector3.new(0.35, 0.35, 4)
	blade.Color = weapon.color or Color3.new(1, 1, 1)
	blade.Material = weapon.damage >= 60 and Enum.Material.Neon or Enum.Material.Metal
	blade.CanCollide = false
	blade.CanQuery = false
	blade.CanTouch = false
	blade.Massless = true
	blade.CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -1.8)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = blade
	weld.Parent = blade
	blade.Parent = char
end

function PlayerData.giveEquip(player: Player, id: string)
	player:SetAttribute("eq_" .. id, true)
	PlayerData.refreshWeaponVisual(player)
end

---------------------------------------------------------------------------
-- Levels and XP
---------------------------------------------------------------------------
local function applyMaxHealth(player: Player, heal: boolean)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local level = player:GetAttribute("Level") or 1
	hum.MaxHealth = Config.Player.baseHealth + (level - 1) * Config.Player.healthPerLevel
	if heal then
		hum.Health = hum.MaxHealth
	end
end

function PlayerData.getDamageMult(player: Player): number
	local level = player:GetAttribute("Level") or 1
	return 1 + (level - 1) * Config.Player.damagePerLevel
end

function PlayerData.addXP(player: Player, amount: number)
	local level = player:GetAttribute("Level") or 1
	if level >= Config.Player.maxLevel then
		return
	end
	local xp = (player:GetAttribute("XP") or 0) + amount
	local leveled = false
	while xp >= Config.xpForLevel(level) and level < Config.Player.maxLevel do
		xp -= Config.xpForLevel(level)
		level += 1
		leveled = true
	end
	player:SetAttribute("XP", xp)
	player:SetAttribute("Level", level)
	player:SetAttribute("XPNext", Config.xpForLevel(level))
	local stats = player:FindFirstChild("leaderstats")
	local levelValue = stats and stats:FindFirstChild("Level")
	if levelValue and levelValue:IsA("IntValue") then
		levelValue.Value = level
	end
	if leveled then
		applyMaxHealth(player, true)
		Net.notify(player, "LEVEL UP! You are now level " .. level, "good")
	end
end

---------------------------------------------------------------------------
-- Damaging the player (armor reduces it)
---------------------------------------------------------------------------
function PlayerData.damagePlayer(player: Player, amount: number)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	hum:TakeDamage(amount * (1 - PlayerData.getDefense(player)))
end

function PlayerData.heal(player: Player, amount: number): boolean
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.Health >= hum.MaxHealth then
		return false
	end
	hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
	return true
end

---------------------------------------------------------------------------
-- Player joining
---------------------------------------------------------------------------
local function onCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	applyMaxHealth(player, true)
	player:SetAttribute("Dungeon", 0)
	task.defer(PlayerData.refreshWeaponVisual, player)

	hum.Died:Connect(function()
		-- on death you lose part of your materials
		local lost = {}
		for _, item in Config.ItemOrder do
			local have = PlayerData.count(player, item)
			local loss = math.floor(have * Config.Player.deathMaterialLoss)
			if loss > 0 then
				player:SetAttribute("inv_" .. item, have - loss)
				table.insert(lost, loss .. " " .. Config.Items[item].name)
			end
		end
		local text = "You died."
		if #lost > 0 then
			text ..= " You lost: " .. table.concat(lost, ", ")
		end
		Net.notify(player, text, "bad")
		Bus.fire("PlayerDied", player)
	end)
end

local function onPlayer(player: Player)
	player:SetAttribute("Level", 1)
	player:SetAttribute("XP", 0)
	player:SetAttribute("XPNext", Config.xpForLevel(1))
	player:SetAttribute("Dungeon", 0)
	for _, item in Config.ItemOrder do
		player:SetAttribute("inv_" .. item, 0)
	end

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local lvl = Instance.new("IntValue")
	lvl.Name = "Level"
	lvl.Value = 1
	lvl.Parent = stats
	stats.Parent = player

	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayer, p)
	end
end

-- Living player characters: { {player, root, humanoid} }
function PlayerData.aliveCharacters()
	local list = {}
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			table.insert(list, { player = p, root = root :: BasePart, humanoid = hum })
		end
	end
	return list
end

return PlayerData
