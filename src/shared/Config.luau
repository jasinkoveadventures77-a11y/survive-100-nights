-- Posledný Plameň: 100 nocí
-- Celá hra je riadená týmto súborom. Čísla môžeš kľudne meniť.

local Config = {}

---------------------------------------------------------------------------
-- ČAS
---------------------------------------------------------------------------
Config.TOTAL_NIGHTS = 100
Config.DAY_LENGTH = 150 -- sekúnd trvá deň
Config.NIGHT_LENGTH = 120 -- sekúnd trvá noc
-- V Roblox Studiu sa čas zrýchli (na testovanie). 1 = normálne.
Config.STUDIO_TIME_SCALE = 0.35

---------------------------------------------------------------------------
-- TÁBORÁK (Posledný plameň)
---------------------------------------------------------------------------
Config.Fire = {
	start = 70,
	max = 100,
	drainDay = 0.2, -- za sekundu
	drainNight = 0.45,
	woodValue = 10, -- 1 drevo = +10 paliva
	minRadius = 14,
	maxRadius = 60,
	burnDamage = 25, -- poškodenie príšerám v svetle za sekundu
	coldDamage = 3, -- poškodenie hráčom za sekundu, keď oheň v noci vyhasne
	craftRange = 30, -- craftiť sa dá len pri ohni
}

---------------------------------------------------------------------------
-- HRÁČ
---------------------------------------------------------------------------
Config.Player = {
	baseHealth = 100,
	healthPerLevel = 12,
	damagePerLevel = 0.04, -- +4 % poškodenia za level
	maxLevel = 60,
	deathMaterialLoss = 0.25, -- pri smrti stratíš 25 % surovín
}

function Config.xpForLevel(level: number): number
	return 40 + level * 30
end

---------------------------------------------------------------------------
-- PREDMETY (suroviny a spotrebné veci)
---------------------------------------------------------------------------
Config.ItemOrder = { "Wood", "Stone", "Berry", "Iron", "Crystal", "Ash", "Essence", "Bandage" }

Config.Items = {
	Wood = { name = "Drevo", color = Color3.fromRGB(150, 105, 60) },
	Stone = { name = "Kameň", color = Color3.fromRGB(140, 140, 140) },
	Berry = { name = "Lesné bobule", color = Color3.fromRGB(200, 40, 80), heal = 15, key = "One" },
	Iron = { name = "Železo", color = Color3.fromRGB(190, 160, 140) },
	Crystal = { name = "Kryštál", color = Color3.fromRGB(110, 220, 255) },
	Ash = { name = "Popolová ruda", color = Color3.fromRGB(255, 110, 40) },
	Essence = { name = "Tieňová esencia", color = Color3.fromRGB(150, 70, 255) },
	Bandage = { name = "Obväz", color = Color3.fromRGB(235, 235, 220), heal = 55, key = "Two" },
}

---------------------------------------------------------------------------
-- VÝBAVA (zbrane, brnenia, krompáče)
-- slot: weapon / armor / tool
---------------------------------------------------------------------------
Config.Equipment = {
	WoodClub = { name = "Drevený kyj", slot = "weapon", damage = 12, color = Color3.fromRGB(130, 90, 50) },
	StoneSword = { name = "Kamenný meč", slot = "weapon", damage = 22, color = Color3.fromRGB(150, 150, 150) },
	IronSword = { name = "Železný meč", slot = "weapon", damage = 38, color = Color3.fromRGB(200, 200, 210) },
	CrystalBlade = { name = "Kryštálová čepeľ", slot = "weapon", damage = 62, color = Color3.fromRGB(110, 220, 255) },
	EmberBlade = { name = "Žeravá čepeľ", slot = "weapon", damage = 100, color = Color3.fromRGB(255, 120, 30) },

	BarkArmor = { name = "Kôrové brnenie", slot = "armor", defense = 0.12 },
	IronArmor = { name = "Železné brnenie", slot = "armor", defense = 0.28 },
	CrystalArmor = { name = "Kryštálové brnenie", slot = "armor", defense = 0.42 },
	EmberArmor = { name = "Žeravé brnenie", slot = "armor", defense = 0.55 },

	StonePick = { name = "Kamenný krompáč", slot = "tool", tier = 1 },
	IronPick = { name = "Železný krompáč", slot = "tool", tier = 2 },
	CrystalPick = { name = "Kryštálový krompáč", slot = "tool", tier = 3 },
}

Config.FISTS = { name = "Päste", damage = 6, color = Color3.fromRGB(230, 200, 170) }
Config.ATTACK_COOLDOWN = 0.55
Config.ATTACK_RANGE = 9

---------------------------------------------------------------------------
-- RECEPTY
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
-- SUROVINOVÉ ZDROJE NA MAPE
-- tier = aký krompáč potrebuješ (0 = netreba nič)
---------------------------------------------------------------------------
Config.Nodes = {
	Tree = { name = "Strom", item = "Wood", amount = 3, tier = 0, hold = 1.0, respawn = 45, xp = 2 },
	DeadTree = { name = "Mŕtvy strom", item = "Wood", amount = 2, tier = 0, hold = 1.0, respawn = 50, xp = 2 },
	Rock = { name = "Kameň", item = "Stone", amount = 2, tier = 0, hold = 1.4, respawn = 50, xp = 3 },
	Bush = { name = "Bobuľový ker", item = "Berry", amount = 2, tier = 0, hold = 0.6, respawn = 60, xp = 1 },
	IronVein = { name = "Železná žila", item = "Iron", amount = 2, tier = 1, hold = 1.6, respawn = 60, xp = 5 },
	CrystalNode = { name = "Kryštál", item = "Crystal", amount = 2, tier = 2, hold = 1.8, respawn = 70, xp = 8 },
	AshVein = { name = "Popolová žila", item = "Ash", amount = 2, tier = 3, hold = 2.0, respawn = 80, xp = 12 },
}

---------------------------------------------------------------------------
-- REGIÓNY MAPY (idú za sebou na osi X, každý 300x300)
-- needKeys = koľko úlomkov treba na otvorenie brány do regiónu
---------------------------------------------------------------------------
Config.Regions = {
	{
		name = "Šepkajúci les",
		needKeys = 0,
		color = Color3.fromRGB(58, 92, 48),
		material = Enum.Material.Grass,
		nodes = { Tree = 60, Rock = 26, Bush = 18 },
	},
	{
		name = "Kamenné pláne",
		needKeys = 2,
		color = Color3.fromRGB(95, 92, 85),
		material = Enum.Material.Slate,
		nodes = { Tree = 25, Rock = 30, IronVein = 28, Bush = 8 },
	},
	{
		name = "Kryštálové hlbiny",
		needKeys = 4,
		color = Color3.fromRGB(45, 55, 80),
		material = Enum.Material.Glacier,
		nodes = { Tree = 15, IronVein = 15, CrystalNode = 30, Bush = 10 },
	},
	{
		name = "Popolavé pustatiny",
		needKeys = 7,
		color = Color3.fromRGB(50, 35, 32),
		material = Enum.Material.Basalt,
		nodes = { DeadTree = 25, CrystalNode = 12, AshVein = 30 },
	},
}
Config.REGION_SIZE = 300

---------------------------------------------------------------------------
-- NOČNÉ PRÍŠERY (silnejú každou nocou)
---------------------------------------------------------------------------
Config.NightMonsters = {
	{ id = "ShadowWolf", name = "Tieňový vlk", minNight = 1, hp = 40, damage = 8, speed = 14,
		size = Vector3.new(3, 3, 5), color = Color3.fromRGB(25, 25, 35), eyes = Color3.fromRGB(255, 60, 60), xp = 8 },
	{ id = "Whisperer", name = "Šepkár", minNight = 8, hp = 70, damage = 12, speed = 11,
		size = Vector3.new(2, 8, 2), color = Color3.fromRGB(15, 15, 15), eyes = Color3.fromRGB(255, 255, 255), xp = 12 },
	{ id = "BarkCrawler", name = "Kôrovec", minNight = 20, hp = 150, damage = 18, speed = 9,
		size = Vector3.new(6, 4, 6), color = Color3.fromRGB(70, 50, 30), eyes = Color3.fromRGB(255, 200, 0), xp = 20 },
	{ id = "AshShade", name = "Popolavý tieň", minNight = 40, hp = 130, damage = 22, speed = 17,
		size = Vector3.new(3, 6, 3), color = Color3.fromRGB(60, 40, 40), eyes = Color3.fromRGB(255, 120, 30), xp = 28 },
	{ id = "EyelessHunter", name = "Bezoký lovec", minNight = 65, hp = 260, damage = 30, speed = 15,
		size = Vector3.new(4, 9, 4), color = Color3.fromRGB(230, 225, 215), eyes = Color3.fromRGB(0, 0, 0), xp = 40 },
}
Config.NightSpawn = {
	interval = 7, -- každých X sekúnd skúsi spawnúť
	basePerPlayer = 3,
	extraEveryNights = 10, -- +1 príšera na hráča každých 10 nocí
	maxPerPlayer = 12,
	hpScale = 0.06, -- +6 % HP za noc
	damageScale = 0.03, -- +3 % poškodenia za noc
	essenceChance = 0.3,
}

---------------------------------------------------------------------------
-- KAPITOLY: každá má 10 nocí, dungeon a bossa, ktorý dropne úlomok (kľúč)
---------------------------------------------------------------------------
Config.Chapters = {
	{
		title = "Kapitola I: Popol na snehu",
		intro = "Prebúdzaš sa pri poslednom ohni sveta. Popolavý Kráľ ukradol slnko a rozbil Prvý plameň na 10 úlomkov. O 100 nocí pohltí tma všetko. Nazbieraj drevo, udrž oheň a priprav sa.",
		dungeonName = "Hnilé korene",
		dungeonNight = 5,
		region = 1,
		portal = Vector2.new(-95, -100),
		color = Color3.fromRGB(90, 140, 60),
		boss = { name = "Hniloba Koreňov", hp = 450, damage = 12, speed = 9, size = Vector3.new(8, 8, 8), color = Color3.fromRGB(80, 60, 30) },
		minions = 4,
		loot = { Wood = 15, Stone = 10, Essence = 3 },
		outro = "Prvý úlomok žiari v tvojej dlani. Les na chvíľu stíchol.",
	},
	{
		title = "Kapitola II: Vytie v hmle",
		intro = "Vlky už nie sú zvieratá. Niečo ich vedie. Úlomok ťa ťahá k starej nore na okraji lesa.",
		dungeonName = "Brloh Matriarchy",
		dungeonNight = 15,
		region = 1,
		portal = Vector2.new(100, 95),
		color = Color3.fromRGB(120, 120, 140),
		boss = { name = "Vlčia Matriarcha", hp = 750, damage = 16, speed = 16, size = Vector3.new(7, 7, 11), color = Color3.fromRGB(40, 40, 50) },
		minions = 6,
		loot = { Wood = 10, Stone = 15, Essence = 5 },
		outro = "S druhým úlomkom sa otvorila brána do Kamenných plání. Tam čaká železo.",
	},
	{
		title = "Kapitola III: Kamenné srdce",
		intro = "Na pláňach stoja sochy, ktoré sa v noci hýbu. Najväčšia z nich stráži tretí úlomok.",
		dungeonName = "Obria rokľina",
		dungeonNight = 25,
		region = 2,
		portal = Vector2.new(-90, 100),
		color = Color3.fromRGB(160, 150, 130),
		boss = { name = "Kamenný Obor", hp = 1300, damage = 24, speed = 7, size = Vector3.new(12, 16, 12), color = Color3.fromRGB(120, 115, 105) },
		minions = 6,
		loot = { Stone = 20, Iron = 12, Essence = 6 },
		outro = "Obor sa rozpadol na prach. V jeho hrudi bol úlomok, teplý ako srdce.",
	},
	{
		title = "Kapitola IV: Vdova z močiara",
		intro = "Z močiarov sa ozýva spev. Kto ho počúva, už sa nevráti. Štvrtý úlomok je pod vodou.",
		dungeonName = "Utopené sály",
		dungeonNight = 35,
		region = 2,
		portal = Vector2.new(95, -95),
		color = Color3.fromRGB(60, 120, 90),
		boss = { name = "Bažinná Vdova", hp = 1700, damage = 26, speed = 13, size = Vector3.new(9, 10, 9), color = Color3.fromRGB(40, 70, 50) },
		minions = 8,
		loot = { Iron = 18, Essence = 8 },
		outro = "Spev utíchol. Štyri úlomky otvorili cestu do Kryštálových hlbín.",
	},
	{
		title = "Kapitola V: Svetlo pod zemou",
		intro = "Hlbiny žiaria studeným svetlom. Kryštály tu rastú ako stromy a niečo ich stráži.",
		dungeonName = "Kryštálová katedrála",
		dungeonNight = 45,
		region = 3,
		portal = Vector2.new(-100, -90),
		color = Color3.fromRGB(110, 220, 255),
		boss = { name = "Kryštálový Golem", hp = 2400, damage = 30, speed = 9, size = Vector3.new(12, 14, 12), color = Color3.fromRGB(120, 210, 255) },
		minions = 8,
		loot = { Iron = 10, Crystal = 16, Essence = 10 },
		outro = "Polovica úlomkov je tvoja. Oheň v tábore horí vyššie ako kedykoľvek predtým.",
	},
	{
		title = "Kapitola VI: Bledá Mora",
		intro = "Tvoje sny už nie sú tvoje. Mora chodí medzi spiacimi a kradne im tiene.",
		dungeonName = "Sieň snov",
		dungeonNight = 55,
		region = 3,
		portal = Vector2.new(100, 0),
		color = Color3.fromRGB(200, 200, 230),
		boss = { name = "Bledá Mora", hp = 3100, damage = 34, speed = 18, size = Vector3.new(6, 12, 6), color = Color3.fromRGB(220, 220, 240) },
		minions = 10,
		loot = { Crystal = 18, Essence = 12 },
		outro = "Mora sa rozplynula. Konečne sa ti sníva o slnku.",
	},
	{
		title = "Kapitola VII: Strážca hlbín",
		intro = "Na dne hlbín je zámok bez dverí. Strážca nepozná strach ani spánok.",
		dungeonName = "Bezodná brána",
		dungeonNight = 65,
		region = 3,
		portal = Vector2.new(-30, 110),
		color = Color3.fromRGB(70, 90, 180),
		boss = { name = "Strážca Hlbín", hp = 3900, damage = 38, speed = 11, size = Vector3.new(14, 14, 14), color = Color3.fromRGB(40, 50, 110) },
		minions = 10,
		loot = { Crystal = 20, Essence = 14 },
		outro = "Siedmy úlomok otvoril cestu do Popolavých pustatín, do Kráľovej ríše.",
	},
	{
		title = "Kapitola VIII: Popolavý Červ",
		intro = "Pustatiny horia bez plameňa. Pod pieskom sa hýbe niečo obrovské.",
		dungeonName = "Žeravé dutiny",
		dungeonNight = 75,
		region = 4,
		portal = Vector2.new(-90, -100),
		color = Color3.fromRGB(255, 100, 30),
		boss = { name = "Popolavý Červ", hp = 5000, damage = 42, speed = 14, size = Vector3.new(10, 8, 22), color = Color3.fromRGB(90, 40, 25) },
		minions = 12,
		loot = { Ash = 18, Essence = 16 },
		outro = "Z Červovej tlamy si vytiahol ôsmy úlomok. Kráľ už o tebe vie.",
	},
	{
		title = "Kapitola IX: Kováčka tieňov",
		intro = "Kráľove zbrane niekto kuje. Kováčka tieňov nikdy nezhasla svoju vyhňu.",
		dungeonName = "Čierna vyhňa",
		dungeonNight = 85,
		region = 4,
		portal = Vector2.new(100, 90),
		color = Color3.fromRGB(180, 60, 40),
		boss = { name = "Kováčka Tieňov", hp = 6500, damage = 46, speed = 12, size = Vector3.new(10, 13, 10), color = Color3.fromRGB(50, 25, 25) },
		minions = 12,
		loot = { Ash = 22, Essence = 20 },
		outro = "Vyhňa vychladla. Zostáva posledný Kráľov hlas.",
	},
	{
		title = "Kapitola X: Hlas Kráľa",
		intro = "Kráľ hovorí ústami svojho herolda. Porazíš ho a získaš Srdce plameňa. Bez neho Kráľa nezraníš.",
		dungeonName = "Trónna sieň",
		dungeonNight = 95,
		region = 4,
		portal = Vector2.new(110, -40),
		color = Color3.fromRGB(255, 200, 80),
		boss = { name = "Hlas Kráľa", hp = 8000, damage = 50, speed = 13, size = Vector3.new(11, 15, 11), color = Color3.fromRGB(30, 20, 20) },
		minions = 14,
		loot = { Ash = 20, Crystal = 10, Essence = 25 },
		outro = "Srdce plameňa je celé. V stou noc príde Kráľ osobne. Buď pri ohni.",
	},
}

-- Finálny boss na 100. noc pri táboráku
Config.FinalBoss = {
	name = "Popolavý Kráľ",
	hp = 16000,
	damage = 55,
	speed = 12,
	size = Vector3.new(14, 22, 14),
	color = Color3.fromRGB(20, 15, 15),
	intro = "STÁ NOC. Popolavý Kráľ prichádza k poslednému ohňu!",
	shieldText = "Kráľa chráni tma. Bez 10 úlomkov ho nezraníš!",
	ending = "Kráľ padol. Úlomky sa spojili do Prvého plameňa a na oblohu sa vrátilo slnko. Prežil si 100 nocí. KONIEC.",
	retry = "Slnko nevyšlo... Kráľ žije. Stá noc sa začína znova!",
}

-- Bossovia v dueli: každých X sekúnd úder do zeme, pri 50 % HP privolá pomocníkov
Config.BossSlam = { interval = 7, radius = 16, warn = 1.2, damageMult = 1.6 }
Config.BOSS_HP_PER_EXTRA_PLAYER = 0.5 -- +50 % HP za každého ďalšieho hráča

return Config
