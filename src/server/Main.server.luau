-- Posledný Plameň: 100 nocí
-- Hlavný serverový skript: spustí všetky systémy v správnom poradí.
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
DayNight.init() -- musí byť posledný, spúšťa 1. deň

-- Nový hráč dostane úvod aktuálnej kapitoly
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
-- Testovacie príkazy do chatu (fungujú LEN v Roblox Studiu):
--   /noc 5      skoč na deň pred nocou 5
--   /suroviny   daj mi kopu surovín
--   /kluce 3    nastav počet úlomkov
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

	command("noc", function(player, args)
		local n = tonumber(args[2]) or 1
		DayNight.skipTo(n)
		Net.notify(player, "[DEV] Skok na noc " .. n, "info")
	end)

	command("suroviny", function(player)
		for _, item in Config.ItemOrder do
			PlayerData.add(player, item, 50)
		end
		Net.notify(player, "[DEV] +50 všetkého", "info")
	end)

	command("kluce", function(player, args)
		local n = tonumber(args[2]) or 0
		Progression.setKeys(n)
		Net.notify(player, "[DEV] Úlomky: " .. n, "info")
	end)
end

print("[Posledný Plameň] Server pripravený.")
