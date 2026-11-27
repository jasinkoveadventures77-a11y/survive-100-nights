# Posledný Plameň: 100 nocí

Survival RPG pre Roblox. Popolavý Kráľ ukradol slnko a rozbil Prvý plameň na 10 úlomkov.
Musíš prežiť **100 nocí**, udržať táborák, craftiť výbavu, čistiť dungeony a zabíjať bossov.
Každý boss dropne úlomok (kľúč), ktorý odomkne ďalší dungeon a nové regióny.
Na 100. noc príde k ohňu samotný Kráľ.

## Ako hru otvoriť v Roblox Studiu

1. Dvakrát klikni na **`PoslednyPlamen.rbxlx`**. Otvorí sa v Roblox Studiu.
2. Stlač **Play** (F5).

Celá mapa sa postaví sama z kódu, nemusíš nič stavať.

Ak niečo zmeníš v priečinku `src`, súbor hry znova zostavíš týmto príkazom:

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

(Ak používaš Rojo, funguje aj `rojo serve`.)

## Ovládanie

| Kláves | Akcia |
|---|---|
| Klik / F | útok (podrž pre neustále útočenie) |
| E | ťažiť strom alebo kameň, priložiť drevo do ohňa, vstúpiť do portálu |
| C | crafting menu (funguje len pri táboráku) |
| 1 / 2 | zjesť bobule / použiť obväz |

Na mobile sú na obrazovke tlačidlá.

## Ako hra funguje

- **Deň:** ťažíš drevo, kamene a rudy a craftíš.
- **Noc:** z tmy prichádzajú príšery, ktoré každou nocou silnejú. Do svetla táboráka nevojdú a pália sa v ňom.
- **Táborák:** stále mu ubúda palivo. Prikladaj drevo (E). Ak v noci vyhasne, mrzneš a strácaš HP.
- **Smrť:** oživíš sa pri ohni, ale stratíš 25 % surovín.
- **Level:** XP dostávaš za ťaženie, zabíjanie a craftenie. Každý level ti pridá HP a poškodenie.

### Príbeh: 10 kapitol, každá má 10 nocí

| Kapitola | Dungeon sa otvorí | Boss | Odmena |
|---|---|---|---|
| I | noc 5 | Hniloba Koreňov | úlomok 1 |
| II | noc 15 | Vlčia Matriarcha | úlomok 2, otvorí **Kamenné pláne** (železo) |
| III | noc 25 | Kamenný Obor | úlomok 3 |
| IV | noc 35 | Bažinná Vdova | úlomok 4, otvorí **Kryštálové hlbiny** |
| V | noc 45 | Kryštálový Golem | úlomok 5 |
| VI | noc 55 | Bledá Mora | úlomok 6 |
| VII | noc 65 | Strážca Hlbín | úlomok 7, otvorí **Popolavé pustatiny** |
| VIII | noc 75 | Popolavý Červ | úlomok 8 |
| IX | noc 85 | Kováčka Tieňov | úlomok 9 |
| X | noc 95 | Hlas Kráľa | Srdce plameňa (úlomok 10) |
| Finále | noc 100 | **Popolavý Kráľ** | bez 10 úlomkov je nezraniteľný |

Do dungeonu sa dostaneš len vtedy, keď už máš úlomok z predošlého. Boss každých pár sekúnd udrie do zeme (uhni z červeného kruhu) a pri polovici HP privolá posily.

## Testovanie v Studiu

V Studiu ide čas rýchlejšie a do chatu môžeš písať príkazy:

- `/noc 5`: skočí na noc 5 (napríklad na otestovanie prvého dungeonu)
- `/suroviny`: dá ti 50 kusov každej suroviny
- `/kluce 9`: nastaví počet úlomkov

V hre zverejnenej na Roblox tieto príkazy nefungujú.

## Kde čo zmeniť

Všetky čísla sú v **`src/shared/Config.luau`**: dĺžka dňa a noci, recepty, bossovia, príbehové texty, sila príšer a palivo ohňa.

| Súbor | Čo robí |
|---|---|
| `src/server/Main.server.luau` | spúšťa všetko a obsahuje testovacie príkazy |
| `src/server/Systems/World.luau` | stavba mapy, suroviny, brány, portály |
| `src/server/Systems/DayNight.luau` | deň a noc, táborák, nočné príšery |
| `src/server/Systems/Enemies.luau` | AI príšer a bossov |
| `src/server/Systems/Progression.luau` | príbeh, dungeony, úlomky, finálny boss |
| `src/server/Systems/Combat.luau` | útok a liečenie |
| `src/server/Systems/Crafting.luau` | craftenie |
| `src/server/Systems/PlayerData.luau` | inventár, výbava, levely |
| `src/client/HUD.client.luau` | obrazovka hráča, crafting menu, ovládanie |

## Nápady na ďalšie kroky

- ukladanie postupu (DataStore), aby sa 100 nocí nemuselo prejsť naraz
- vlastné 3D modely príšer a bossov namiesto kociek
- zvuky, hudba a animácie útoku
- triedy postáv (lovec, liečiteľ, kováč) a strom schopností
- vedľajšie questy od NPC v tábore
