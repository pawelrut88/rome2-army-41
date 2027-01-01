# Armies of 41 (Total War: Rome II)

Raises the limit of units in a land army from 20 to 41, for you and for the AI. It works with the game without mods, Divide et Impera and my First Triumvirate mod. It may work with other mods too, but I have only tested it with these three.

The mod is on the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3867693604). It needs one file that Steam doesn't install, `paw_army41.dll`. You get it here, with all the source code.

## Installation

1. Subscribe to the mod on Steam.
2. Close the game and download [paw_army41.dll](paw_army41.dll) (open the file here on GitHub, then press the download button).
3. Put it in your Total War Rome II folder, next to `Rome2.exe`. In Steam: right-click the game, Manage, Browse local files.

To remove it, delete the file and unsubscribe. The limit is saved with a campaign, so a campaign that has 41 keeps it.

Check your download in PowerShell with `Get-FileHash paw_army41.dll`. The SHA-256 should be:

    328d2b9e1669f02ea6288a84b1666e26ad60f670ee641fa674f27d18b5fb522a

## Multiplayer campaigns: untested

The mod also raises the limit in multiplayer campaigns, but I have not tested that at all. Both players need the mod and the same `paw_army41.dll`. If one of you is missing the file, your limits differ and the campaign can break. The game may not warn you about it in multiplayer, so check it yourselves before you start. Try it in a new campaign, not one you care about.

## What the DLL does

The game sets the limit to 20 in every new campaign, and I found no table or script that can change it. The DLL changes that one number in the game's memory, and nothing else. It starts no other program, has no network code and writes no files.

- The mod's script loads the DLL from the game folder when a campaign starts.
- Before it writes, it checks that the game code around the number is exactly the code it knows, and that the number is 20. If not, it changes nothing.
- It was made for Rome II 2.4.0 (`Empire.Retail.dll`, 28,708,352 bytes). It does not work on 2.5.0 (Pantheon): there it changes nothing.
- If the limit can't be set, Armies of 41 units shows a message, and its script writes the reason to `paw_army41_log.txt` in the game folder.

The DLL is new and isn't signed, so Chrome may warn that it's rarely downloaded, and Windows or your antivirus may ask about it. You can see its virus scan on [VirusTotal](https://www.virustotal.com/gui/file/328d2b9e1669f02ea6288a84b1666e26ad60f670ee641fa674f27d18b5fb522a), check its SHA-256 (above), or build your own.

## The other mod: 82 v 82 battles + Armies of 41

A mod of its own, for battles with up to 82 units on each side. It has everything in Armies of 41 units, so use one of the two, not both. In single player campaigns an army and its reinforcements can have up to 82 units on the battlefield at the same time, instead of 40, and the bar with the unit cards in battle is wider. You need a good CPU for battles this big. It is on the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3867892551).

It needs two files next to `Rome2.exe`: [paw_army41.dll](paw_army41.dll) (see above) and [paw_battle82.dll](paw_battle82.dll). If you only use Armies of 41 units, you don't need the second one. The SHA-256 of `paw_battle82.dll` should be:

    3a84ae50c5d7161a567f7f7bdf3e611ecbc3ac09068e6dfffcf7bc132c776a2d

`paw_battle82.dll` changes two things in the game's memory: the number 40 for units in a battle, and the number that sets how wide the card bar can get. Before it writes, it checks that the game code around them is exactly the code it knows. It starts no other program, has no network code and writes no files. It was made for the same game version as `paw_army41.dll` (2.4.0, not 2.5.0). If a limit can't be set, the mod shows a message, and its script writes the reason to `paw_battle82_log.txt` in the game folder. To build it yourself, run `battle82/build.bat`. You can see its virus scan on [VirusTotal](https://www.virustotal.com/gui/file/3a84ae50c5d7161a567f7f7bdf3e611ecbc3ac09068e6dfffcf7bc132c776a2d). On 1 January 2027, 3 of 69 virus scanners flagged it (Cynet, SecureAge and Sangfor). The others, including Microsoft, found nothing. I believe the three are false alarms: the file is new and unsigned, and it changes numbers in the game's memory.

## Build it yourself

Run `build.bat` (for `paw_army41.dll`) with the Visual Studio 2019 Build Tools (C++). The result is `built\paw_army41.dll`. When I built it again with the same tools, only the build time inside the file differed.

## Files

| File | What it is |
| --- | --- |
| `paw_army41.dll` | the file you need |
| `paw_army41.c` | its source code |
| `test_part.h` | only for my offline tests, not part of the DLL |
| `build.bat` | builds the DLL |
| `LICENSE` | the GPL v3 |
| `lua/paw_army41.lua` | the mod's script that calls the DLL (in the Steam pack) |
| `lua/paw_army41_cards.lua` | shows the unit cards in two rows for large armies (in the Steam pack) |
| `lua/paw_army41_battle.lua` | shows all unit cards of large armies in the panels before and after a battle (in the Steam pack) |
| `lua/paw_army41_exchange.lua` | shows the unit cards in two rows in the window for exchanging units (in the Steam pack) |
| `paw_battle82.dll` | the second file for the mod 82 v 82 battles + Armies of 41 |
| `battle82/` | the source code of 82 v 82 battles + Armies of 41: the DLL's (`paw_battle82.c`), its `build.bat`, the two scripts in its pack that differ from Armies of 41 units (`paw_army41.lua`, `paw_battle82.lua`) and `test_part.h`, only for my offline tests |

The pack also has the game's own `lua_scripts/export_historic_characters.lua` with four lines added at the end, which load the four scripts:

```lua
pcall(require, "data.lua_scripts.paw_army41")
pcall(require, "data.lua_scripts.paw_army41_cards")
pcall(require, "data.lua_scripts.paw_army41_battle")
pcall(require, "data.lua_scripts.paw_army41_exchange")
```

It also has the game's own `ui/campaign ui/unit_exchange` and `ui/campaign ui/3c/unit_exchange` with one change: the two rows of unit cards are 1722 wide instead of 640, so the game makes the cards wide enough to read.

## Known issues

See the [Steam page](https://steamcommunity.com/sharedfiles/filedetails/?id=3867693604).

## Licence

Copyright (C) 2027 pawelrut88. GPL v3: you may use, change and share this code, but if you share your version, it must be under the GPL too and come with its source code. See [LICENSE](LICENSE).

This covers my own files here, not the game's files.
