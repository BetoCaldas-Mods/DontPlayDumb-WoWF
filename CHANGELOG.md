# Changelog

## 1.0.0 (unreleased)

First version. A goblin informant tells you which addon changed your game settings.

### Added
- Watches the interact key setting (SoftTargetInteract) out of the box; `/dpd watch` and `/dpd unwatch` add or remove any other setting.
- Every change names the addon, file and line that made it, or says it came from the game's own menus.
- Changes nobody can be blamed for are still reported.
- An addon flipping the same setting over and over gets one tip, then a summary at the end of the minute; undoing your own change is reported at once.
- A notebook in SavedVariables keeps the last 200 tips, plus the values at login and logout.
- A minimap button with the goblin opens the history: every change other addons made, newest first, with culprit, value, file and line, and time. Repeats by the same addon share one line with a count. `/dpd history` opens it too; `/dpd minimap` hides or shows the button.
- A "Who's heavy" tab (right click on the minimap button, or `/dpd weight`) lists every loaded addon, Don't Play Dumb included, with its memory and its CPU time per frame from the game's addon profiler, as milliseconds and as a share of a frame. Heaviest first, sortable by memory or CPU, refreshed every 3 seconds, with totals.
- Server times in event texts get your own time next to them: "Domingo de 14h às 16h (17h às 19h no seu horário)". Works in books, letters and notices, the quest window and NPC lines in chat; only clock times are converted (14:00, 2 PM, ranges, "at 20h"), durations are left alone, and crossing midnight says which day. The difference between your clock and the server's is worked out by itself. `/dpd times` turns it off or on.
