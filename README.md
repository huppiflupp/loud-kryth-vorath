# Kryth & Vorath – two new factions for LOUD

Two additional playable factions for [LOUD](https://github.com/LOUD-Project/Git-LOUD), the overhaul of
*Supreme Commander: Forged Alliance*. Both come with their own models, textures, animations, weapon effects,
icons and sounds, and the LOUD AI can play them.

**Early version.** It runs, but balance is not finished. Please report problems as an issue.

| | Kryth | Vorath |
|---|---|---|
| Theme | living crystal | biological swarm |
| Focus | holding ground: slowing, reflecting, growing | healing and multiplying |
| Unique units | Stasis Field, Mirror Field (returns projectiles), Resonance Web | Healing Pool, Parasite Spores (fallen land units hatch as your brood), units that mutate into stronger forms |

The pack also adds an experimental shield generator for the four original factions.

![Kryth](pictures/kryth.jpg)
![Vorath](pictures/vorath.jpg)
![Vorath experimentals in game](pictures/vorath_experimentals.jpg)

## Installation

You need *Supreme Commander: Forged Alliance* and an up-to-date LOUD installation.

1. Download `KrythVorath.scd` from the [latest release](../../releases/latest).
2. Put the file, unchanged, into `<Supreme Commander Forged Alliance>/LOUD/usermods/`.
3. Start LOUD. Kryth and Vorath appear in the faction list of the lobby.

To remove it, delete the file. No game file is changed.

## Known limits

- Multiplayer is untested. Every player would need the same version of the file.
- Balance has only been checked roughly.
- FAF and the unmodified game are not supported; the factions are derived from LOUD blueprints at load time.
- The Kryth use the Seraphim interface panels and the Vorath the Aeon ones.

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

Zwei neue spielbare Fraktionen für LOUD: die kristallinen **Kryth** und der biologische Schwarm **Vorath**.
`KrythVorath.scd` aus dem [neuesten Release](../../releases/latest) laden und unverändert nach `LOUD/usermods/` legen.
Frühe Fassung: Die Balance ist noch nicht fertig, Mehrspieler ist ungetestet. Fehler bitte als Issue melden.
