-- Survive 100 Nights: The Last Flame
-- Main server script: starts every system in the right order.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Systems = script.Parent:WaitForChild("Systems")

local Net = require(Systems.Net)
local PlayerData = require(Systems.PlayerData)
local World = require(Systems.World)
local Enemies = require(Systems.Enemies)
local Combat = require(Systems.Combat)
local Crafting = require(Systems.Crafting)
local DayNight = require(Systems.DayNight)
local Progression = require(Systems.Progression)

Net.init()
PlayerData.init()
World.init()
Enemies.init()
Combat.init()
Crafting.init()
Progression.init()
DayNight.init() -- must be last, it starts day 1

-- New players get the intro of the current chapter
Players.PlayerAdded:Connect(function(player)
	task.delay(5, function()
		if not player.Parent then
			return
		end
		local ch = Config.Chapters[Net.getState("Chapter") or 1]
		Net.notify(player, ch.title, "big")
		Net.notify(player, ch.intro, "story")
	end)
end)

---------------------------------------------------------------------------
-- Test commands for the chat (they ONLY work in Roblox Studio):
--   /night 5      jump to the day before night 5
--   /resources    give me lots of materials
--   /shards 3     set the number of Flame Shards
---------------------------------------------------------------------------
if RunService:IsStudio() then
	local function command(alias: string, handler: (Player, { string }) -> ())
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "Dev_" .. alias
		cmd.PrimaryAlias = "/" .. alias
		cmd.Parent = TextChatService
		cmd.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player then
				handler(player, string.split(text, " "))
			end
		end)
	end

	command("night", function(player, args)
		local n = tonumber(args[2]) or 1
		DayNight.skipTo(n)
		Net.notify(player, "[DEV] Jumped to night " .. n, "info")
	end)

	command("resources", function(player)
		for _, item in Config.ItemOrder do
			PlayerData.add(player, item, 50)
		end
		Net.notify(player, "[DEV] +50 of everything", "info")
	end)

	command("shards", function(player, args)
		local n = tonumber(args[2]) or 0
		Progression.setKeys(n)
		Net.notify(player, "[DEV] Flame Shards: " .. n, "info")
	end)
end

print("[Survive 100 Nights] Server ready.")
