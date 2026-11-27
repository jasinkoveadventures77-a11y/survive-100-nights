# Survive 100 Nights: The Last Flame

A story-driven survival RPG for Roblox.

The Ashen King stole the sun and shattered the First Flame into 10 shards.
You have to **survive 100 nights**: keep the campfire burning, craft gear, clear dungeons and defeat bosses.
Every boss drops a Flame Shard, which works as a key: it unlocks the next dungeon and new regions of the map.
On night 100, the King himself comes to your fire.

## How to open it in Roblox Studio

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. Double-click **`Survive100Nights.rbxlx`**. It opens in Roblox Studio.
3. Press **Play** (F5).

The whole map builds itself from code, so you don't have to build anything.

If you change anything in the `src` folder, rebuild the game file with:

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

(If you use Rojo, `rojo serve` works too.)

## Controls

| Key | Action |
|---|---|
| Click / F | attack (hold to keep attacking) |
| E | harvest trees and rocks, add wood to the fire, enter portals |
| C | crafting menu (only works near the campfire) |
| 1 / 2 | eat berries / use a bandage |

On mobile, there are buttons on the screen.

## How the game works

- **Day:** gather wood, stone and ores, and craft gear.
- **Night:** monsters come out of the dark, and they get stronger every night. They can't enter the campfire's light, and they burn if they try.
- **Campfire:** it keeps losing fuel, so add wood (E). If it goes out at night, you freeze and lose HP.
- **Death:** you respawn at the fire, but you lose 25% of your materials.
- **Levels:** you earn XP by harvesting, killing and crafting. Every level gives you more HP and damage.

### Story: 10 chapters, 10 nights each

| Chapter | Dungeon opens | Boss | Reward |
|---|---|---|---|
| I | night 5 | Rootrot | Shard 1 |
| II | night 15 | Wolf Matriarch | Shard 2, opens the **Stone Plains** (iron) |
| III | night 25 | Stone Giant | Shard 3 |
| IV | night 35 | Swamp Widow | Shard 4, opens the **Crystal Depths** |
| V | night 45 | Crystal Golem | Shard 5 |
| VI | night 55 | Pale Mara | Shard 6 |
| VII | night 65 | Warden of the Deep | Shard 7, opens the **Ashen Wastes** |
| VIII | night 75 | Ash Wyrm | Shard 8 |
| IX | night 85 | Shadow Smith | Shard 9 |
| X | night 95 | Voice of the King | Heart of the Flame (Shard 10) |
| Finale | night 100 | **The Ashen King** | invulnerable without all 10 shards |

You can only enter a dungeon once you have the shard from the previous one. Every few seconds a boss slams the ground (get out of the red circle), and at half HP it calls in reinforcements.

## Testing in Studio

In Studio, time runs faster, and you can type these commands in the chat:

- `/night 5`: jump to night 5 (for example, to test the first dungeon)
- `/resources`: get 50 of every material
- `/shards 9`: set the number of Flame Shards

These commands don't work in the published game.

## Where to change things

All the numbers are in **`src/shared/Config.luau`**: day and night length, recipes, bosses, story text, monster strength and campfire fuel.

| File | What it does |
|---|---|
| `src/server/Main.server.luau` | starts everything and contains the test commands |
| `src/server/Systems/World.luau` | builds the map, resources, gates and portals |
| `src/server/Systems/DayNight.luau` | day and night, the campfire, night monsters |
| `src/server/Systems/Enemies.luau` | monster and boss AI |
| `src/server/Systems/Progression.luau` | story, dungeons, shards and the final boss |
| `src/server/Systems/Combat.luau` | attacking and healing |
| `src/server/Systems/Crafting.luau` | crafting |
| `src/server/Systems/PlayerData.luau` | inventory, gear and levels |
| `src/client/HUD.client.luau` | the player's screen, crafting menu and controls |

## Planned updates

- saving progress (DataStore), so you don't have to play all 100 nights in one sitting
- a new map every 10 nights instead of chapters on one map
- enchanting (Burning, Frost, Lifesteal, Chain, Thorns…)
- character classes (Hunter, Healer, Blacksmith, Mage)
- companions and pets
- NPC side quests in camp
- custom 3D models, sounds, music and attack animations
