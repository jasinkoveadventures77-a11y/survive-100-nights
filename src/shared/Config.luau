-- Survive 100 Nights: The Last Flame
-- The whole game is driven by this file. Feel free to tweak the numbers.

local Config = {}

---------------------------------------------------------------------------
-- TIME
---------------------------------------------------------------------------
Config.TOTAL_NIGHTS = 100
Config.DAY_LENGTH = 150 -- seconds per day
Config.NIGHT_LENGTH = 120 -- seconds per night
-- In Roblox Studio time runs faster (for testing). 1 = normal speed.
Config.STUDIO_TIME_SCALE = 0.35

---------------------------------------------------------------------------
-- CAMPFIRE (The Last Flame)
---------------------------------------------------------------------------
Config.Fire = {
	start = 70,
	max = 100,
	drainDay = 0.2, -- per second
	drainNight = 0.45,
	woodValue = 10, -- 1 wood = +10 fuel
	minRadius = 14,
	maxRadius = 60,
	burnDamage = 25, -- damage per second to monsters inside the light
	coldDamage = 3, -- damage per second to players when the fire is out at night
	craftRange = 30, -- you can only craft near the fire
}

---------------------------------------------------------------------------
-- PLAYER
---------------------------------------------------------------------------
Config.Player = {
	baseHealth = 100,
	healthPerLevel = 12,
	damagePerLevel = 0.04, -- +4% damage per level
	maxLevel = 60,
	deathMaterialLoss = 0.25, -- you lose 25% of your materials when you die
}

function Config.xpForLevel(level: number): number
	return 40 + level * 30
end

---------------------------------------------------------------------------
-- ITEMS (materials and consumables)
---------------------------------------------------------------------------
Config.ItemOrder = { "Wood", "Stone", "Berry", "Iron", "Crystal", "Ash", "Essence", "Bandage" }

Config.Items = {
	Wood = { name = "Wood", color = Color3.fromRGB(150, 105, 60) },
	Stone = { name = "Stone", color = Color3.fromRGB(140, 140, 140) },
	Berry = { name = "Wild Berries", color = Color3.fromRGB(200, 40, 80), heal = 15 },
	Iron = { name = "Iron", color = Color3.fromRGB(190, 160, 140) },
	Crystal = { name = "Crystal", color = Color3.fromRGB(110, 220, 255) },
	Ash = { name = "Ash Ore", color = Color3.fromRGB(255, 110, 40) },
	Essence = { name = "Shadow Essence", color = Color3.fromRGB(150, 70, 255) },
	Bandage = { name = "Bandage", color = Color3.fromRGB(235, 235, 220), heal = 55 },
}

---------------------------------------------------------------------------
-- GEAR (weapons, armor, pickaxes)
-- slot: weapon / armor / tool
---------------------------------------------------------------------------
Config.Equipment = {
	WoodClub = { name = "Wooden Club", slot = "weapon", damage = 12, color = Color3.fromRGB(130, 90, 50) },
	StoneSword = { name = "Stone Sword", slot = "weapon", damage = 22, color = Color3.fromRGB(150, 150, 150) },
	IronSword = { name = "Iron Sword", slot = "weapon", damage = 38, color = Color3.fromRGB(200, 200, 210) },
	CrystalBlade = { name = "Crystal Blade", slot = "weapon", damage = 62, color = Color3.fromRGB(110, 220, 255) },
	EmberBlade = { name = "Ember Blade", slot = "weapon", damage = 100, color = Color3.fromRGB(255, 120, 30) },

	BarkArmor = { name = "Bark Armor", slot = "armor", defense = 0.12 },
	IronArmor = { name = "Iron Armor", slot = "armor", defense = 0.28 },
	CrystalArmor = { name = "Crystal Armor", slot = "armor", defense = 0.42 },
	EmberArmor = { name = "Ember Armor", slot = "armor", defense = 0.55 },

	StonePick = { name = "Stone Pickaxe", slot = "tool", tier = 1 },
	IronPick = { name = "Iron Pickaxe", slot = "tool", tier = 2 },
	CrystalPick = { name = "Crystal Pickaxe", slot = "tool", tier = 3 },
}

Config.FISTS = { name = "Fists", damage = 6, color = Color3.fromRGB(230, 200, 170) }
Config.ATTACK_COOLDOWN = 0.55
Config.ATTACK_RANGE = 9

---------------------------------------------------------------------------
-- RECIPES
---------------------------------------------------------------------------
Config.Recipes = {
	{ id = "WoodClub", cost = { Wood = 5 } },
	{ id = "StonePick", cost = { Wood = 4, Stone = 6 } },
	{ id = "Bandage", cost = { Wood = 1, Berry = 3 }, consumable = true },
	{ id = "StoneSword", cost = { Wood = 4, Stone = 10 } },
	{ id = "BarkArmor", cost = { Wood = 18, Stone = 6 } },
	{ id = "IronPick", cost = { Wood = 6, Iron = 8 } },
	{ id = "IronSword", cost = { Wood = 4, Iron = 14 } },
	{ id = "IronArmor", cost = { Iron = 22, Essence = 4 } },
	{ id = "CrystalPick", cost = { Iron = 8, Crystal = 10 } },
	{ id = "CrystalBlade", cost = { Iron = 6, Crystal = 16, Essence = 6 } },
	{ id = "CrystalArmor", cost = { Crystal = 22, Essence = 10 } },
	{ id = "EmberBlade", cost = { Crystal = 10, Ash = 18, Essence = 16 } },
	{ id = "EmberArmor", cost = { Ash = 24, Essence = 20 } },
}

---------------------------------------------------------------------------
-- RESOURCE NODES ON THE MAP
-- tier = which pickaxe you need (0 = nothing needed)
---------------------------------------------------------------------------
Config.Nodes = {
	Tree = { name = "Tree", item = "Wood", amount = 3, tier = 0, hold = 1.0, respawn = 45, xp = 2 },
	DeadTree = { name = "Dead Tree", item = "Wood", amount = 2, tier = 0, hold = 1.0, respawn = 50, xp = 2 },
	Rock = { name = "Rock", item = "Stone", amount = 2, tier = 0, hold = 1.4, respawn = 50, xp = 3 },
	Bush = { name = "Berry Bush", item = "Berry", amount = 2, tier = 0, hold = 0.6, respawn = 60, xp = 1 },
	IronVein = { name = "Iron Vein", item = "Iron", amount = 2, tier = 1, hold = 1.6, respawn = 60, xp = 5 },
	CrystalNode = { name = "Crystal", item = "Crystal", amount = 2, tier = 2, hold = 1.8, respawn = 70, xp = 8 },
	AshVein = { name = "Ash Vein", item = "Ash", amount = 2, tier = 3, hold = 2.0, respawn = 80, xp = 12 },
}

---------------------------------------------------------------------------
-- MAP REGIONS (laid out one after another along the X axis, each 300x300)
-- needKeys = how many shards are needed to open the gate into the region
---------------------------------------------------------------------------
Config.Regions = {
	{
		name = "Whispering Forest",
		needKeys = 0,
		color = Color3.fromRGB(58, 92, 48),
		material = Enum.Material.Grass,
		nodes = { Tree = 60, Rock = 26, Bush = 18 },
	},
	{
		name = "Stone Plains",
		needKeys = 2,
		color = Color3.fromRGB(95, 92, 85),
		material = Enum.Material.Slate,
		nodes = { Tree = 25, Rock = 30, IronVein = 28, Bush = 8 },
	},
	{
		name = "Crystal Depths",
		needKeys = 4,
		color = Color3.fromRGB(45, 55, 80),
		material = Enum.Material.Glacier,
		nodes = { Tree = 15, IronVein = 15, CrystalNode = 30, Bush = 10 },
	},
	{
		name = "Ashen Wastes",
		needKeys = 7,
		color = Color3.fromRGB(50, 35, 32),
		material = Enum.Material.Basalt,
		nodes = { DeadTree = 25, CrystalNode = 12, AshVein = 30 },
	},
}
Config.REGION_SIZE = 300

---------------------------------------------------------------------------
-- NIGHT MONSTERS (they get stronger every night)
---------------------------------------------------------------------------
Config.NightMonsters = {
	{ id = "ShadowWolf", name = "Shadow Wolf", minNight = 1, hp = 40, damage = 8, speed = 14,
		size = Vector3.new(3, 3, 5), color = Color3.fromRGB(25, 25, 35), eyes = Color3.fromRGB(255, 60, 60), xp = 8 },
	{ id = "Whisperer", name = "Whisperer", minNight = 8, hp = 70, damage = 12, speed = 11,
		size = Vector3.new(2, 8, 2), color = Color3.fromRGB(15, 15, 15), eyes = Color3.fromRGB(255, 255, 255), xp = 12 },
	{ id = "BarkCrawler", name = "Bark Crawler", minNight = 20, hp = 150, damage = 18, speed = 9,
		size = Vector3.new(6, 4, 6), color = Color3.fromRGB(70, 50, 30), eyes = Color3.fromRGB(255, 200, 0), xp = 20 },
	{ id = "AshShade", name = "Ash Shade", minNight = 40, hp = 130, damage = 22, speed = 17,
		size = Vector3.new(3, 6, 3), color = Color3.fromRGB(60, 40, 40), eyes = Color3.fromRGB(255, 120, 30), xp = 28 },
	{ id = "EyelessHunter", name = "Eyeless Hunter", minNight = 65, hp = 260, damage = 30, speed = 15,
		size = Vector3.new(4, 9, 4), color = Color3.fromRGB(230, 225, 215), eyes = Color3.fromRGB(0, 0, 0), xp = 40 },
}
Config.NightSpawn = {
	interval = 7, -- tries to spawn every X seconds
	basePerPlayer = 3,
	extraEveryNights = 10, -- +1 monster per player every 10 nights
	maxPerPlayer = 12,
	hpScale = 0.06, -- +6% HP per night
	damageScale = 0.03, -- +3% damage per night
	essenceChance = 0.3,
}

---------------------------------------------------------------------------
-- CHAPTERS: each one lasts 10 nights and has a dungeon with a boss
-- that drops a Flame Shard (the key to the next chapter)
---------------------------------------------------------------------------
Config.Chapters = {
	{
		title = "Chapter I: Ash on the Snow",
		intro = "You wake up by the last fire in the world. The Ashen King stole the sun and shattered the First Flame into 10 shards. In 100 nights, darkness will swallow everything. Gather wood, keep the fire alive, and get ready.",
		dungeonName = "Rotten Roots",
		dungeonNight = 5,
		region = 1,
		portal = Vector2.new(-95, -100),
		color = Color3.fromRGB(90, 140, 60),
		boss = { name = "Rootrot", hp = 450, damage = 12, speed = 9, size = Vector3.new(8, 8, 8), color = Color3.fromRGB(80, 60, 30) },
		minions = 4,
		loot = { Wood = 15, Stone = 10, Essence = 3 },
		outro = "The first shard glows in your hand. For a moment, the forest falls silent.",
	},
	{
		title = "Chapter II: Howls in the Fog",
		intro = "The wolves aren't just animals anymore. Something is leading them. The shard pulls you toward an old den at the edge of the forest.",
		dungeonName = "Matriarch's Den",
		dungeonNight = 15,
		region = 1,
		portal = Vector2.new(100, 95),
		color = Color3.fromRGB(120, 120, 140),
		boss = { name = "Wolf Matriarch", hp = 750, damage = 16, speed = 16, size = Vector3.new(7, 7, 11), color = Color3.fromRGB(40, 40, 50) },
		minions = 6,
		loot = { Wood = 10, Stone = 15, Essence = 5 },
		outro = "With the second shard, the gate to the Stone Plains opens. Iron awaits there.",
	},
	{
		title = "Chapter III: Heart of Stone",
		intro = "Statues stand on the plains, and at night they move. The biggest of them guards the third shard.",
		dungeonName = "Giant's Ravine",
		dungeonNight = 25,
		region = 2,
		portal = Vector2.new(-90, 100),
		color = Color3.fromRGB(160, 150, 130),
		boss = { name = "Stone Giant", hp = 1300, damage = 24, speed = 7, size = Vector3.new(12, 16, 12), color = Color3.fromRGB(120, 115, 105) },
		minions = 6,
		loot = { Stone = 20, Iron = 12, Essence = 6 },
		outro = "The giant crumbles to dust. In its chest lies a shard, warm as a heart.",
	},
	{
		title = "Chapter IV: The Swamp Widow",
		intro = "A song drifts from the swamps. Whoever listens never comes back. The fourth shard lies beneath the water.",
		dungeonName = "Drowned Halls",
		dungeonNight = 35,
		region = 2,
		portal = Vector2.new(95, -95),
		color = Color3.fromRGB(60, 120, 90),
		boss = { name = "Swamp Widow", hp = 1700, damage = 26, speed = 13, size = Vector3.new(9, 10, 9), color = Color3.fromRGB(40, 70, 50) },
		minions = 8,
		loot = { Iron = 18, Essence = 8 },
		outro = "The song goes quiet. Four shards open the way to the Crystal Depths.",
	},
	{
		title = "Chapter V: Light Below",
		intro = "The depths shine with a cold light. Crystals grow here like trees, and something guards them.",
		dungeonName = "Crystal Cathedral",
		dungeonNight = 45,
		region = 3,
		portal = Vector2.new(-100, -90),
		color = Color3.fromRGB(110, 220, 255),
		boss = { name = "Crystal Golem", hp = 2400, damage = 30, speed = 9, size = Vector3.new(12, 14, 12), color = Color3.fromRGB(120, 210, 255) },
		minions = 8,
		loot = { Iron = 10, Crystal = 16, Essence = 10 },
		outro = "Half the shards are yours. The campfire burns higher than ever before.",
	},
	{
		title = "Chapter VI: The Pale Mara",
		intro = "Your dreams are no longer your own. The Mara walks among the sleeping and steals their shadows.",
		dungeonName = "Hall of Dreams",
		dungeonNight = 55,
		region = 3,
		portal = Vector2.new(100, 0),
		color = Color3.fromRGB(200, 200, 230),
		boss = { name = "Pale Mara", hp = 3100, damage = 34, speed = 18, size = Vector3.new(6, 12, 6), color = Color3.fromRGB(220, 220, 240) },
		minions = 10,
		loot = { Crystal = 18, Essence = 12 },
		outro = "The Mara fades away. At last, you dream of the sun.",
	},
	{
		title = "Chapter VII: Warden of the Deep",
		intro = "At the bottom of the depths stands a castle without doors. Its Warden knows neither fear nor sleep.",
		dungeonName = "Bottomless Gate",
		dungeonNight = 65,
		region = 3,
		portal = Vector2.new(-30, 110),
		color = Color3.fromRGB(70, 90, 180),
		boss = { name = "Warden of the Deep", hp = 3900, damage = 38, speed = 11, size = Vector3.new(14, 14, 14), color = Color3.fromRGB(40, 50, 110) },
		minions = 10,
		loot = { Crystal = 20, Essence = 14 },
		outro = "The seventh shard opens the way to the Ashen Wastes, the King's own realm.",
	},
	{
		title = "Chapter VIII: The Ash Wyrm",
		intro = "The wastes burn without flame. Something enormous moves beneath the sand.",
		dungeonName = "Ember Hollows",
		dungeonNight = 75,
		region = 4,
		portal = Vector2.new(-90, -100),
		color = Color3.fromRGB(255, 100, 30),
		boss = { name = "Ash Wyrm", hp = 5000, damage = 42, speed = 14, size = Vector3.new(10, 8, 22), color = Color3.fromRGB(90, 40, 25) },
		minions = 12,
		loot = { Ash = 18, Essence = 16 },
		outro = "You pull the eighth shard from the Wyrm's jaws. The King knows about you now.",
	},
	{
		title = "Chapter IX: The Shadow Smith",
		intro = "Someone forges the King's weapons. The Shadow Smith has never let her forge go cold.",
		dungeonName = "Black Forge",
		dungeonNight = 85,
		region = 4,
		portal = Vector2.new(100, 90),
		color = Color3.fromRGB(180, 60, 40),
		boss = { name = "Shadow Smith", hp = 6500, damage = 46, speed = 12, size = Vector3.new(10, 13, 10), color = Color3.fromRGB(50, 25, 25) },
		minions = 12,
		loot = { Ash = 22, Essence = 20 },
		outro = "The forge goes cold. Only the King's last voice remains.",
	},
	{
		title = "Chapter X: Voice of the King",
		intro = "The King speaks through his herald. Defeat it and claim the Heart of the Flame. Without it, you cannot harm the King.",
		dungeonName = "Throne Room",
		dungeonNight = 95,
		region = 4,
		portal = Vector2.new(110, -40),
		color = Color3.fromRGB(255, 200, 80),
		boss = { name = "Voice of the King", hp = 8000, damage = 50, speed = 13, size = Vector3.new(11, 15, 11), color = Color3.fromRGB(30, 20, 20) },
		minions = 14,
		loot = { Ash = 20, Crystal = 10, Essence = 25 },
		outro = "The Heart of the Flame is whole. On the hundredth night, the King comes in person. Be by the fire.",
	},
}

-- Final boss at the campfire on night 100
Config.FinalBoss = {
	name = "The Ashen King",
	hp = 16000,
	damage = 55,
	speed = 12,
	size = Vector3.new(14, 22, 14),
	color = Color3.fromRGB(20, 15, 15),
	intro = "THE HUNDREDTH NIGHT. The Ashen King marches on the last fire!",
	shieldText = "Darkness shields the King. You can't hurt him without all 10 shards!",
	ending = "The King has fallen. The shards join into the First Flame, and the sun returns to the sky. You survived 100 nights. THE END.",
	retry = "The sun did not rise... The King lives. The hundredth night begins again!",
}

-- Boss fights: every X seconds a ground slam; at 50% HP the boss summons minions
Config.BossSlam = { interval = 7, radius = 16, warn = 1.2, damageMult = 1.6 }
Config.BOSS_HP_PER_EXTRA_PLAYER = 0.5 -- +50% HP for each extra player

return Config
