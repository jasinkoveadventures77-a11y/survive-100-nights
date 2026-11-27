-- Creates the RemoteEvents for server <-> client communication
-- and the shared game state (attributes on ReplicatedStorage.GameState).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local remotes: Folder
local stateFolder: Configuration

local REMOTE_NAMES = { "Attack", "Craft", "UseItem", "Notify" }

function Net.init()
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	for _, name in REMOTE_NAMES do
		local ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = remotes
	end
	remotes.Parent = ReplicatedStorage

	stateFolder = Instance.new("Configuration")
	stateFolder.Name = "GameState"
	stateFolder.Parent = ReplicatedStorage
end

function Net.event(name: string): RemoteEvent
	return remotes:FindFirstChild(name) :: RemoteEvent
end

-- kind: "info" | "good" | "bad" | "story" | "big"
function Net.notify(player: Player?, text: string, kind: string?)
	local ev = Net.event("Notify")
	if player then
		ev:FireClient(player, text, kind or "info")
	else
		ev:FireAllClients(text, kind or "info")
	end
end

function Net.setState(key: string, value: any)
	stateFolder:SetAttribute(key, value)
end

function Net.getState(key: string): any
	return stateFolder:GetAttribute(key)
end

return Net
