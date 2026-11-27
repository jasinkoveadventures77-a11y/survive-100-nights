-- Crafting at the campfire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)

local Crafting = {}

local recipesById = {}
for _, r in Config.Recipes do
	recipesById[r.id] = r
end

local function onCraft(player: Player, recipeId: any)
	if typeof(recipeId) ~= "string" then
		return
	end
	local recipe = recipesById[recipeId]
	if not recipe then
		return
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - World.CAMP_POS).Magnitude > Config.Fire.craftRange then
		Net.notify(player, "You can only craft at the campfire!", "bad")
		return
	end

	local isItem = recipe.consumable == true
	local def = isItem and Config.Items[recipe.id] or Config.Equipment[recipe.id]
	if not isItem and PlayerData.hasEquip(player, recipe.id) then
		Net.notify(player, "You already have that.", "info")
		return
	end
	if not PlayerData.hasAll(player, recipe.cost) then
		Net.notify(player, "Not enough materials.", "bad")
		return
	end

	for item, amount in recipe.cost do
		PlayerData.remove(player, item, amount)
	end
	if isItem then
		PlayerData.add(player, recipe.id, 1)
	else
		PlayerData.giveEquip(player, recipe.id)
	end
	PlayerData.addXP(player, 10)
	Net.notify(player, "Crafted: " .. def.name, "good")
end

function Crafting.init()
	Net.event("Craft").OnServerEvent:Connect(onCraft)
end

return Crafting
