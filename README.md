# Four new factions for LOUD: Kryth, Vorath, Terraner, Thyrax

Four additional playable factions for [LOUD](https://github.com/LOUD-Project/Git-LOUD), the overhaul of
*Supreme Commander: Forged Alliance*. They come with their own models, textures, animations, weapon effects and
icons, and the LOUD AI can play them.

**Early version.** It runs, but balance is not finished. This is a spare-time project without regular support: issues are
welcome as notes for other players, but may stay unanswered. Anyone who wants to carry it on is welcome to.

| | Kryth | Vorath | Terraner | Thyrax |
|---|---|---|---|---|
| Theme | living crystal | mutated biological swarm | angular human technology | chitin-armoured brood |
| Focus | holding ground: slowing, reflecting, growing | healing and multiplying | shields, artillery, heavy machines | healing and multiplying |
| Examples | Stasis Field, Mirror Field (returns projectiles), Resonance Web | Healing Pool, Parasite Spores (fallen land units hatch as your brood), World Hive | Tractor Tower, Rail Cannon, Grand Ballistic Screen, Jump Gate | same unit roster and abilities as the Vorath, with completely separate models and textures |

Vorath and Thyrax units can mutate into stronger forms.

Every faction has field engineers at tier 2 and tier 3. They build defences and the special weapons of their faction.
With unit mods each faction also gets a cube-shaped experimental shield with an upgrade, an experimental mass and energy
storage and an experimental anti-air tower.

The pack also adds an experimental shield generator for the four original factions.

## With and without unit mods

The new factions follow the four original ones. Without unit mods (BlackOps, BrewLAN, Total Mayhem and so on) they have
about as many units per tier as the originals, for example one experimental each on land, in the air and at sea. With such
mods up to 99 additional units become available: in each group (such as tier 3 structures) as many as the mods add to the original faction
that gains the most. Upgrades of hydrocarbon plants and tier 2 generators likewise appear only if the original factions have
them. The pictures and the structure list show the full roster.

## Screenshots

All pictures are taken in the game.

![Kryth against Vorath](pictures/battle_kryth_vorath.jpg)
![Thyrax against Terraner](pictures/battle_thyrax_terraner.jpg)

**Kryth**

| Experimentals | Structures |
|---|---|
| ![Kryth experimentals](pictures/kryth_experimentals.jpg) | ![Kryth structures](pictures/kryth_buildings.jpg) |
| **Land units** | **Navy** |
| ![Kryth land units](pictures/kryth_army.jpg) | ![Kryth navy](pictures/kryth_navy.jpg) |

**Vorath**

| Experimentals | Structures |
|---|---|
| ![Vorath experimentals](pictures/vorath_experimentals.jpg) | ![Vorath structures](pictures/vorath_buildings.jpg) |
| **Land units** | **Navy** |
| ![Vorath land units](pictures/vorath_army.jpg) | ![Vorath navy](pictures/vorath_navy.jpg) |

**Terraner**

| Experimentals | Structures |
|---|---|
| ![Terraner experimentals](pictures/terraner_experimentals.jpg) | ![Terraner structures](pictures/terraner_buildings.jpg) |
| **Land units** | **Navy** |
| ![Terraner land units](pictures/terraner_army.jpg) | ![Terraner navy](pictures/terraner_navy.jpg) |

**Thyrax**

| Experimentals | Structures |
|---|---|
| ![Thyrax experimentals](pictures/thyrax_experimentals.jpg) | ![Thyrax structures](pictures/thyrax_buildings.jpg) |
| **Land units** | **Navy** |
| ![Thyrax land units](pictures/thyrax_army.jpg) | ![Thyrax navy](pictures/thyrax_navy.jpg) |

**[All structures of the four factions with names](STRUCTURES.md)**

## Installation

You need *Supreme Commander: Forged Alliance* and an up-to-date LOUD installation.

1. Download `KrythVorath.scd` (about 1.8 GB) from the [latest release](../../releases/latest). The file keeps its
   old name so that it replaces earlier versions; it contains all four factions.
2. Put the file, unchanged, into `<Supreme Commander Forged Alliance>/LOUD/usermods/`.
3. Start LOUD. The four factions appear in the faction list of the lobby.

To remove it, delete the file. No game file is changed.

## Known limits

- Multiplayer is untested. Every player would need the same version of the file.
- Balance has only been checked roughly. The costs and strength of the newest units (v0.1.6) are estimates.
- The LOUD AI has not been seen building the newest units in test games.
- On dark maps the units switch to a higher-contrast look. Maps are recognised from a fixed list; unknown maps use the normal look.
- Saved games from an older version may not load correctly.
- FAF and the unmodified game are not supported; the factions are derived from LOUD blueprints at load time.
- The interface panels and loading movies are those of the original factions (Seraphim for Kryth, Aeon for Vorath and
  Thyrax, UEF for Terraner).
- The pack uses a lot of texture memory.

## How it works

`src/` holds the hand-written Lua. When the game loads, it derives the new units from LOUD's own blueprints and
swaps in models, weapons and effects. No LOUD or game files are included. Models, textures and sounds are only in
the release file, because of their size. Comments in the code are in German.

## Credits and legal

- Built on [LOUD](https://github.com/LOUD-Project/Git-LOUD) by the LOUD Project. This is an independent fan project,
  not part of LOUD and not endorsed by its team.
- *Supreme Commander* and *Forged Alliance* belong to their respective owners. This mod is free and non-commercial.
- Code, models and textures were made with the help of AI tools.
- The LOUD Project may include, change and redistribute this pack or parts of it as part of LOUD. No general licence has been
  chosen yet for other uses.

## Deutsch

Vier neue spielbare Fraktionen für LOUD: die kristallinen **Kryth**, der mutierte Schwarm **Vorath**, die technischen
**Terraner** und die gepanzerte Brut **Thyrax**.
`KrythVorath.scd` aus dem [neuesten Release](../../releases/latest) laden und unverändert nach `LOUD/usermods/` legen.
Der Dateiname ist gleich geblieben, damit die Datei ältere Fassungen ersetzt.
Frühe Fassung: Die Balance ist noch nicht fertig, Mehrspieler ist ungetestet. Ohne
Einheiten-Mods haben die Fraktionen etwa so viele Einheiten wie die Originale, mit Mods kommen weitere dazu. Eine laufende Betreuung gibt es nicht.
