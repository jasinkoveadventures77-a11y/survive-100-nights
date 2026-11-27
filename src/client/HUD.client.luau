-- Survive 100 Nights: player HUD, crafting menu and controls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local State = ReplicatedStorage:WaitForChild("GameState")

local AttackRemote = Remotes:WaitForChild("Attack") :: RemoteEvent
local CraftRemote = Remotes:WaitForChild("Craft") :: RemoteEvent
local UseItemRemote = Remotes:WaitForChild("UseItem") :: RemoteEvent
local NotifyRemote = Remotes:WaitForChild("Notify") :: RemoteEvent

---------------------------------------------------------------------------
-- UI helpers
---------------------------------------------------------------------------
local FONT = Enum.Font.GothamBold
local PANEL = Color3.fromRGB(18, 16, 22)
local ACCENT = Color3.fromRGB(255, 150, 60)

local function make(className: string, props: { [string]: any }, children: { Instance }?)
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r: number?)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or PANEL
	props.BackgroundTransparency = props.BackgroundTransparency or 0.25
	props.BorderSizePixel = 0
	return make("Frame", props, { corner() })
end

local function label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextScaled = props.TextScaled ~= false
	return make("TextLabel", props)
end

local function bar(parent: Instance, pos: UDim2, size: UDim2, color: Color3): (Frame, TextLabel)
	local bg = panel({ Parent = parent, Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.2 })
	local fill = make("Frame", { Parent = bg, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, { corner() })
	local text = label({ Parent = bg, Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), ZIndex = 2 })
	return fill :: Frame, text :: TextLabel
end

local function fmtTime(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", s // 60, s % 60)
end

---------------------------------------------------------------------------
-- HUD layout
---------------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "HUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- top center: night / day + time
local timePanel = panel({ Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(300, 74) })
local phaseLabel = label({ Parent = timePanel, Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 4), TextColor3 = ACCENT })
local timerLabel = label({ Parent = timePanel, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 36) })
local chapterLabel = label({ Parent = timePanel, Size = UDim2.new(1, -12, 0, 14), Position = UDim2.fromOffset(6, 56), TextColor3 = Color3.fromRGB(190, 180, 200), Font = Enum.Font.Gotham })

-- boss bar
local bossPanel = panel({ Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88), Size = UDim2.fromOffset(460, 44), Visible = false })
local bossName = label({ Parent = bossPanel, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 2), TextColor3 = Color3.fromRGB(255, 210, 120) })
local bossFill, bossText = bar(bossPanel, UDim2.fromOffset(6, 22), UDim2.new(1, -12, 0, 16), Color3.fromRGB(200, 40, 40))

-- top left: HP, level, XP
local statsPanel = panel({ Parent = gui, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(250, 84) })
local hpFill, hpText = bar(statsPanel, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 24), Color3.fromRGB(200, 50, 60))
local levelLabel = label({ Parent = statsPanel, Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 36), TextXAlignment = Enum.TextXAlignment.Left })
local xpFill, xpText = bar(statsPanel, UDim2.fromOffset(8, 58), UDim2.new(1, -16, 0, 16), Color3.fromRGB(90, 140, 255))

-- top right: fire and shards
local firePanel = panel({ Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(230, 64) })
local fuelFill, fuelText = bar(firePanel, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 22), ACCENT)
local keysLabel = label({ Parent = firePanel, Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 36), TextColor3 = Color3.fromRGB(255, 220, 140) })

-- left: inventory
local invPanel = panel({ Parent = gui, Position = UDim2.fromOffset(10, 104), Size = UDim2.fromOffset(200, 40 + #Config.ItemOrder * 22) })
label({ Parent = invPanel, Text = "INVENTORY", Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 6), TextColor3 = ACCENT })
local invLabels: { [string]: TextLabel } = {}
for i, item in Config.ItemOrder do
	local def = Config.Items[item]
	local row = make("Frame", { Parent = invPanel, BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 10 + i * 22) })
	make("Frame", { Parent = row, Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = def.color, BorderSizePixel = 0 }, { corner(6) })
	invLabels[item] = label({ Parent = row, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(20, 0), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham })
end

-- gear
local equipLabel = label({
	Parent = gui,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -60),
	Size = UDim2.fromOffset(420, 18),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.4,
	Font = Enum.Font.Gotham,
})

-- controls hint
label({
	Parent = gui,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -38),
	Size = UDim2.fromOffset(560, 16),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.4,
	TextColor3 = Color3.fromRGB(200, 200, 200),
	Font = Enum.Font.Gotham,
	Text = "Click/F = attack   E = harvest/interact   C = crafting   1 = berries   2 = bandage",
})

-- buttons (also for mobile)
local buttonRow = make("Frame", {
	Parent = gui,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.fromOffset(420, 44),
}, {
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
local function button(text: string, color: Color3, onClick: () -> ()): TextButton
	local b = make("TextButton", {
		Parent = buttonRow,
		Size = UDim2.fromOffset(130, 44),
		BackgroundColor3 = color,
		AutoButtonColor = true,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
	}, { corner(), make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
	b.Activated:Connect(onClick)
	return b
end

-- notifications on the right
local feed = make("Frame", {
	Parent = gui,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 84),
	Size = UDim2.fromOffset(330, 300),
}, {
	make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- big banner in the center
local banner = label({
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.32),
	Size = UDim2.new(0.8, 0, 0, 60),
	TextColor3 = ACCENT,
	Font = Enum.Font.GothamBlack,
	TextStrokeTransparency = 0.2,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
})

-- story text at the bottom
local storyPanel = panel({
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -64),
	Size = UDim2.new(0.6, 0, 0, 90),
	Visible = false,
	BackgroundTransparency = 0.15,
})
make("UIStroke", { Parent = storyPanel, Color = ACCENT, Thickness = 1.5 })
local storyText = label({
	Parent = storyPanel,
	Size = UDim2.new(1, -24, 1, -16),
	Position = UDim2.fromOffset(12, 8),
	TextWrapped = true,
	Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.fromRGB(240, 230, 215),
})

---------------------------------------------------------------------------
-- Notifications
---------------------------------------------------------------------------
local COLORS = {
	info = Color3.fromRGB(235, 235, 235),
	good = Color3.fromRGB(120, 230, 120),
	bad = Color3.fromRGB(255, 110, 110),
}
local feedOrder = 0
local bannerToken = 0
local storyToken = 0

local function pushFeed(text: string, kind: string)
	feedOrder += 1
	local item = panel({ Parent = feed, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = feedOrder, BackgroundTransparency = 0.35 })
	local t = label({ Parent = item, Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = text, TextColor3 = COLORS[kind] or COLORS.info, TextXAlignment = Enum.TextXAlignment.Right })
	local children = feed:GetChildren()
	if #children > 9 then
		for _, c in children do
			if c:IsA("Frame") then
				c:Destroy()
				break
			end
		end
	end
	task.delay(4.5, function()
		if item.Parent then
			TweenService:Create(item, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			task.wait(0.5)
			item:Destroy()
		end
	end)
end

local function showBanner(text: string)
	bannerToken += 1
	local my = bannerToken
	banner.Text = text
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.2
	task.delay(3.5, function()
		if my == bannerToken then
			TweenService:Create(banner, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function showStory(text: string)
	storyToken += 1
	local my = storyToken
	storyText.Text = text
	storyPanel.Visible = true
	task.delay(math.clamp(#text / 14, 6, 14), function()
		if my == storyToken then
			storyPanel.Visible = false
		end
	end)
end

NotifyRemote.OnClientEvent:Connect(function(text: string, kind: string)
	if kind == "big" then
		showBanner(text)
	elseif kind == "story" then
		showStory(text)
	else
		pushFeed(text, kind)
	end
end)

---------------------------------------------------------------------------
-- Crafting menu
---------------------------------------------------------------------------
local craftPanel = panel({
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(460, 440),
	Visible = false,
	BackgroundTransparency = 0.08,
	ZIndex = 5,
})
make("UIStroke", { Parent = craftPanel, Color = ACCENT, Thickness = 2 })
label({ Parent = craftPanel, Text = "WORKBENCH", Size = UDim2.new(1, -60, 0, 28), Position = UDim2.fromOffset(12, 8), TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
label({ Parent = craftPanel, Text = "You can only craft at the campfire", Size = UDim2.new(1, -24, 0, 14), Position = UDim2.fromOffset(12, 38), Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(180, 180, 180), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
local closeBtn = make("TextButton", { Parent = craftPanel, Text = "X", Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(150, 40, 40), Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -42, 0, 8), ZIndex = 6 }, { corner() })

local list = make("ScrollingFrame", {
	Parent = craftPanel,
	Position = UDim2.fromOffset(10, 60),
	Size = UDim2.new(1, -20, 1, -70),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 5,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local recipeRows = {}

local function costText(cost: { [string]: number }): string
	local parts = {}
	for _, item in Config.ItemOrder do
		if cost[item] then
			table.insert(parts, cost[item] .. "× " .. Config.Items[item].name)
		end
	end
	return table.concat(parts, ", ")
end

local function describe(recipe): string
	if recipe.consumable then
		local d = Config.Items[recipe.id]
		return "Heals +" .. d.heal .. " HP"
	end
	local d = Config.Equipment[recipe.id]
	if d.slot == "weapon" then
		return "Weapon: " .. d.damage .. " damage"
	elseif d.slot == "armor" then
		return "Armor: -" .. math.floor(d.defense * 100) .. "% damage taken"
	end
	return "Tier " .. d.tier .. " pickaxe"
end

for i, recipe in Config.Recipes do
	local def = recipe.consumable and Config.Items[recipe.id] or Config.Equipment[recipe.id]
	local row = panel({ Parent = list, Size = UDim2.new(1, -8, 0, 62), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(35, 32, 40), ZIndex = 5 })
	label({ Parent = row, Text = def.name, Size = UDim2.new(1, -130, 0, 20), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
	label({ Parent = row, Text = describe(recipe), Size = UDim2.new(1, -130, 0, 15), Position = UDim2.fromOffset(10, 25), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(170, 200, 255), ZIndex = 5 })
	local cost = label({ Parent = row, Text = costText(recipe.cost), Size = UDim2.new(1, -130, 0, 14), Position = UDim2.fromOffset(10, 43), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, ZIndex = 5 })
	local btn = make("TextButton", {
		Parent = row,
		Size = UDim2.fromOffset(105, 40),
		Position = UDim2.new(1, -115, 0.5, -20),
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Craft",
		ZIndex = 6,
	}, { corner(), make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })
	btn.Activated:Connect(function()
		CraftRemote:FireServer(recipe.id)
	end)
	recipeRows[recipe.id] = { button = btn, cost = cost, recipe = recipe }
end

local function refreshCrafting()
	for id, row in recipeRows do
		local owned = not row.recipe.consumable and player:GetAttribute("eq_" .. id) == true
		local affordable = true
		for item, amount in row.recipe.cost do
			if (player:GetAttribute("inv_" .. item) or 0) < amount then
				affordable = false
			end
		end
		if owned then
			row.button.Text = "Owned"
			row.button.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
		elseif affordable then
			row.button.Text = "Craft"
			row.button.BackgroundColor3 = Color3.fromRGB(60, 150, 70)
		else
			row.button.Text = "Missing"
			row.button.BackgroundColor3 = Color3.fromRGB(110, 50, 50)
		end
		row.cost.TextColor3 = affordable and Color3.fromRGB(200, 230, 200) or Color3.fromRGB(230, 150, 150)
	end
end

local function toggleCrafting()
	craftPanel.Visible = not craftPanel.Visible
	if craftPanel.Visible then
		refreshCrafting()
	end
end
closeBtn.Activated:Connect(toggleCrafting)

button("🔨 Crafting (C)", Color3.fromRGB(150, 95, 40), toggleCrafting)
local berryBtn = button("🍓 Berries (1)", Color3.fromRGB(150, 40, 70), function()
	UseItemRemote:FireServer("Berry")
end)
local bandageBtn = button("🩹 Bandage (2)", Color3.fromRGB(90, 90, 100), function()
	UseItemRemote:FireServer("Bandage")
end)

---------------------------------------------------------------------------
-- Updating values
---------------------------------------------------------------------------
local function refreshInventory()
	for item, lbl in invLabels do
		local n = player:GetAttribute("inv_" .. item) or 0
		lbl.Text = Config.Items[item].name .. ": " .. n
		lbl.TextColor3 = n > 0 and Color3.new(1, 1, 1) or Color3.fromRGB(120, 120, 120)
	end
	berryBtn.Text = "🍓 Berries ×" .. (player:GetAttribute("inv_Berry") or 0)
	bandageBtn.Text = "🩹 Bandage ×" .. (player:GetAttribute("inv_Bandage") or 0)

	local best = { weapon = Config.FISTS.name, armor = "none", tool = "none" }
	local bestVal = { weapon = Config.FISTS.damage, armor = 0, tool = 0 }
	for id, d in Config.Equipment do
		if player:GetAttribute("eq_" .. id) then
			local v = d.damage or d.defense or d.tier
			if v > bestVal[d.slot] then
				bestVal[d.slot] = v
				best[d.slot] = d.name
			end
		end
	end
	equipLabel.Text = "⚔ " .. best.weapon .. "   🛡 " .. best.armor .. "   ⛏ " .. best.tool
	if craftPanel.Visible then
		refreshCrafting()
	end
end

local function refreshLevel()
	local lvl = player:GetAttribute("Level") or 1
	local xp = player:GetAttribute("XP") or 0
	local nextXp = player:GetAttribute("XPNext") or 1
	levelLabel.Text = "Level " .. lvl
	xpFill.Size = UDim2.fromScale(math.clamp(xp / nextXp, 0, 1), 1)
	xpText.Text = "XP " .. xp .. " / " .. nextXp
end

local function refreshBoss()
	local name = player:GetAttribute("BossName")
	if not name or name == "" then
		bossPanel.Visible = false
		return
	end
	local hp = player:GetAttribute("BossHP") or 0
	local maxHp = player:GetAttribute("BossMaxHP") or 1
	bossPanel.Visible = true
	bossName.Text = name .. (player:GetAttribute("BossShielded") and "  (IMMUNE)" or "")
	bossFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
	bossText.Text = hp .. " / " .. maxHp
end

player.AttributeChanged:Connect(function(attr)
	if string.sub(attr, 1, 4) == "inv_" or string.sub(attr, 1, 3) == "eq_" then
		refreshInventory()
	elseif attr == "Level" or attr == "XP" or attr == "XPNext" then
		refreshLevel()
	elseif string.sub(attr, 1, 4) == "Boss" then
		refreshBoss()
	end
end)
refreshInventory()
refreshLevel()
refreshBoss()

local victoryShown = false
RunService.RenderStepped:Connect(function()
	-- time and phase
	local nightN = State:GetAttribute("Night") or 1
	local isNight = State:GetAttribute("IsNight")
	if State:GetAttribute("Won") then
		phaseLabel.Text = "☀ VICTORY ☀"
		timerLabel.Text = "You survived 100 nights"
		if not victoryShown then
			victoryShown = true
			showBanner("YOU SURVIVED 100 NIGHTS!")
		end
	elseif isNight then
		phaseLabel.Text = "🌙 NIGHT " .. nightN .. " / " .. Config.TOTAL_NIGHTS
		phaseLabel.TextColor3 = Color3.fromRGB(150, 160, 255)
		timerLabel.Text = "Until dawn: " .. fmtTime(State:GetAttribute("TimeLeft") or 0)
	else
		phaseLabel.Text = "☀ DAY " .. nightN
		phaseLabel.TextColor3 = ACCENT
		timerLabel.Text = "Until night: " .. fmtTime(State:GetAttribute("TimeLeft") or 0)
	end
	local ch = Config.Chapters[State:GetAttribute("Chapter") or 1]
	chapterLabel.Text = ch and ch.title or ""

	-- fire and shards
	local fuel = State:GetAttribute("Fuel") or 0
	fuelFill.Size = UDim2.fromScale(math.clamp(fuel / Config.Fire.max, 0, 1), 1)
	fuelFill.BackgroundColor3 = fuel > 25 and ACCENT or Color3.fromRGB(200, 60, 40)
	fuelText.Text = fuel > 0 and ("🔥 Flame " .. fuel .. "%") or "❄ THE FIRE IS OUT!"
	keysLabel.Text = "✦ Flame Shards: " .. (State:GetAttribute("Keys") or 0) .. " / " .. #Config.Chapters

	-- health
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hpFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
		hpText.Text = "❤ " .. math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end
end)

---------------------------------------------------------------------------
-- Controls
---------------------------------------------------------------------------
local holdingAttack = false
local lastAttack = 0

local function tryAttack()
	local now = os.clock()
	if now - lastAttack >= Config.ATTACK_COOLDOWN then
		lastAttack = now
		AttackRemote:FireServer()
	end
end

RunService.Heartbeat:Connect(function()
	if holdingAttack then
		tryAttack()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdingAttack = true
	elseif input.KeyCode == Enum.KeyCode.C then
		toggleCrafting()
	elseif input.KeyCode == Enum.KeyCode.One then
		UseItemRemote:FireServer("Berry")
	elseif input.KeyCode == Enum.KeyCode.Two then
		UseItemRemote:FireServer("Bandage")
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdingAttack = false
	end
end)

-- F, gamepad R2 and the touch button on mobile
ContextActionService:BindAction("Attack", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		holdingAttack = true
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		holdingAttack = false
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
ContextActionService:SetTitle("Attack", "⚔")
ContextActionService:SetPosition("Attack", UDim2.new(1, -170, 1, -170))
