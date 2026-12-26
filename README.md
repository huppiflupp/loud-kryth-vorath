# Four new factions for LOUD: Kryth, Vorath, Terraner, Thyrax

Four additional playable factions for [LOUD](https://github.com/LOUD-Project/Git-LOUD), the overhaul of
*Supreme Commander: Forged Alliance*. They come with their own models, textures, animations, weapon effects and
icons, and the LOUD AI can play them.

**Early version.** It runs, but balance is not finished. Please report problems as an issue.

| | Kryth | Vorath | Terraner | Thyrax |
|---|---|---|---|---|
| Theme | living crystal | mutated biological swarm | angular human technology | chitin-armoured brood |
| Focus | holding ground: slowing, reflecting, growing | healing and multiplying | shields, artillery, heavy machines | healing and multiplying |
| Examples | Stasis Field, Mirror Field (returns projectiles), Resonance Web | Healing Pool, Parasite Spores (fallen land units hatch as your brood), World Hive | Tractor Tower, Rail Cannon, Grand Ballistic Screen, Jump Gate | same unit roster and abilities as the Vorath, with completely separate models and textures |

Vorath and Thyrax units can mutate into stronger forms.

The pack also adds an experimental shield generator for the four original factions.

![Kryth](pictures/kryth.jpg)
![Kryth structures and ships in game](pictures/kryth_new.jpg)
![Vorath](pictures/vorath.jpg)
![Vorath experimentals in game](pictures/vorath_experimentals.jpg)
![New Vorath models in game](pictures/vorath_new.jpg)
![Terraner defences in game](pictures/terraner_defences.jpg)
![Thyrax in game](pictures/thyrax.jpg)

## Installation

You need *Supreme Commander: Forged Alliance* and an up-to-date LOUD installation.

1. Download `KrythVorath.scd` (about 1.4 GB) from the [latest release](../../releases/latest). The file keeps its
   old name so that it replaces earlier versions; it contains all four factions.
2. Put the file, unchanged, into `<Supreme Commander Forged Alliance>/LOUD/usermods/`.
3. Start LOUD. The four factions appear in the faction list of the lobby.

To remove it, delete the file. No game file is changed.

## Known limits

- Multiplayer is untested. Every player would need the same version of the file.
- Balance has only been checked roughly.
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
- No licence has been chosen yet. Please ask via an issue before reusing parts of it.

## Deutsch

Vier neue spielbare Fraktionen für LOUD: die kristallinen **Kryth**, der mutierte Schwarm **Vorath**, die technischen
**Terraner** und die gepanzerte Brut **Thyrax**.
`KrythVorath.scd` aus dem [neuesten Release](../../releases/latest) laden und unverändert nach `LOUD/usermods/` legen.
Der Dateiname ist gleich geblieben, damit die Datei ältere Fassungen ersetzt.
Frühe Fassung: Die Balance ist noch nicht fertig, Mehrspieler ist ungetestet. Fehler bitte als Issue melden.
