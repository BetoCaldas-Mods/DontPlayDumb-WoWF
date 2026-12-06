<img src="art/export/logo-400.png" width="128" align="right" alt="Goblin in front of a steel gear">

# Don't Play Dumb

*Psst! Over here, friend. Your interact key switched itself off again, didn't it?*

Thirty addons in your bag, and one of them keeps flipping your settings behind your back. Which one? They all swear it wasn't them. Of course they do. Nobody in Booty Bay ever did anything either.

Me? I'm an informant. I sit on the wire, I watch who touches what, and I talk. Cheap. (Cheaper than my cousin, and he's the one from Don't Be Fooled.)

## What this beauty does

- **I name names.** The moment an addon changes a setting I'm watching, I tell you in chat who did it, down to the file and the line:
  *"Psst! **SomeAddon** set SoftTargetInteract = 0 (Core.lua:71). Don't play dumb, I saw it."*
- **I know when it was you.** Changed it yourself in the game's options? I'll say so: *"That one was you, pal."* No framing the innocent.
- **Nobody sneaks past me.** If a setting changes and I can't see who did it, I still tell you it happened *behind my back*.
- **I don't flood your chat.** An addon flipping the same setting over and over gets one tip, then a summary when the minute is up: *"SomeAddon kept at it: changed 13 more times this minute."* But if it undoes something *you* just changed, you hear it at once.
- **I keep a notebook.** Some addons change things as you log out, when chat is gone. Every tip, plus the value at login and logout, goes into my notebook (your SavedVariables file, `DontPlayDumb.lua`), the last 200 lines.
- **My little black book.** Click my goblin face by the minimap and I open the history: every change other addons made to your settings, newest first, with the culprit, the value, the file and line, and when. An addon that keeps at it gets one line with a count (*"x14, last at 08:10"*), not a page of the same thing. Your own changes stay out of it; I'm not here to rat *you* out. Drag the button anywhere around the minimap.
- **I know who's eating your frames.** Right-click my button and I show you every loaded addon (me too, I've got nothing to hide) with its memory and how much of each frame it chews: milliseconds and a share of the frame. Heaviest on top, updated every 3 seconds, click **Memory** or **CPU** to sort. Red means it's costing you frames; orange means keep an eye on it. CPU numbers come from the game's own addon meter, so they're honest.
- **Server time? I'll translate.** Event boards and notices say *"Sunday from 14h to 16h"* in the realm's time, not yours. Ha! Classic. I add your own clock's time right next to it, the one your minimap shows: *"Domingo de 14h às 16h (17h às 19h no seu horário)"*. Books, letters and notices, the quest window and NPC announcements in chat. Only real clock times get the treatment ("14:00", "2 PM", "from 14h to 16h", "at 20h"); a "lasts 2h" stays a duration. The original text stays put, and `/dpd times` switches it off.
- **I get in first.** My folder starts with `!`, so the game loads me before the other addons and nobody gets to the wire before me.

## How to use it

1. Install it. Out of the box I watch the interact key setting (`SoftTargetInteract`), the one everybody fights over.
2. Play as usual. When a setting changes, I whisper the culprit's name in chat.
3. Want the whole story? Click the goblin by the minimap, or type `/dpd history`. Game feeling slow? Right-click it, or `/dpd weight`.
4. Want me on another setting? `/dpd watch <setting name>`, for example `/dpd watch autoLootDefault`.

## Commands

- `/dpd`: what I'm watching, and the commands
- `/dpd history`: open or close the history
- `/dpd weight`: open or close the memory and CPU list
- `/dpd times`: switch your-time notes next to server times off or on
- `/dpd minimap`: hide or show the minimap button
- `/dpd watch <cvar>`: watch one more setting (any CVar name, case doesn't matter)
- `/dpd unwatch <cvar>`: stop watching it

## The fine print

I only *tell*. I never change a setting back, and I never switch anybody off. What you do with the name is your business.

## Development

Tests, tools and release steps: [docs/development.md](docs/development.md). License: GPL-3.0.
