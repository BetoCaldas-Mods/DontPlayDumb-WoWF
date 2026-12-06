# Development

The repository is the addon folder itself (`!DontPlayDumb`) plus dev files (`art`, `tools`, `tests`, `docs`) that are left
out of releases.

## Install from source

Copy the repository into `World of Warcraft\_forever_\Interface\AddOns\!DontPlayDumb` (or use `tools/deploy.ps1`).
The folder name must start with `!`: the client loads addons in name order, and Don't Play Dumb has to hook
`SetCVar` before the others can keep their own copy of it.

## How it works

- `hooksecurefunc` on `SetCVar` and `C_CVar.SetCVar`; the culprit is the first addon (not `Blizzard_*`) in
  `debugstack`. Only `Blizzard_*` frames in the stack means the player did it in the game's menus.
- `CVAR_UPDATE` fires inside `SetCVar`, before the hooks. It waits one frame (`C_Timer.After(0)`) and only says
  "behind my back" when no hook claimed the change.
- The same culprit on the same CVar is told once per minute, then summed up; a change by someone else in between makes
  the next tip immediate.
- `DontPlayDumbDB.log` keeps the last 200 lines, colour codes removed, plus the values at login and logout.
- `DontPlayDumbDB.history` (last 300 entries) holds every change by an addon or by someone unseen, unthrottled;
  the same culprit on the same CVar within 10 minutes grows the last entry (`count`, `value`, `last`). Player
  changes are left out.
- `LocalTime.lua`: `ns.ServerOffset()` is `date("*t")` minus `GetGameTime()`, rounded to 15 min; `ns.LocalTimes(text,
  offset)` appends your time after clock times (styles `14h`, `14:00`, `2 PM`; ranges joined by às/a/e/-/to; a lone
  `14h` only after às/das/até/at/from/until). Hooks `SetText` of `ItemTextPageText` (SimpleHTML) and the quest text
  FontStrings, plus chat filters on system and NPC messages, at `PLAYER_LOGIN`. Text already converted (it has the
  green `|cff33cc33(`) is left as is.
- `UI/Window.lua` is the window; tabs register with `ns.AddTab` (`UI/HistoryTab.lua`, `UI/WeightTab.lua`).
  The weight tab reads `GetAddOnMemoryUsage` and `C_AddOnProfiler.GetAddOnMetric(name, RecentAverageTime)` every
  3 s, only while it shows. `UI/MinimapButton.lua`: left click history, right click weight. Frames are built at
  `PLAYER_LOGIN` (`ns.onLogin`) or on first use.

## Logo

`art/goblin-gear.svg` is the source: the Don't Be Fooled goblin in front of a steel gear. `node tools/export-art.js`
renders the CurseForge PNGs (`art/export/logo-400.png`, `logo-1024.png`, `logo-64.png`) and the in-game
`Media/Logo.tga` (the addon list icon, `## IconTexture` in the .toc).

## Tests

Requires Node.js. Lua code is tested with [fengari](https://github.com/fengari-lua/fengari) (no Lua install needed),
against a fake client in `tests/bootstrap.lua`.

```powershell
cd tools; npm install; cd ..
node tools/runlua.js tests/run_all.lua
```

## Releasing

Build the zip and upload it on the CurseForge project's Files tab:

```powershell
powershell -File tools\package.ps1 -Version 1.0.0   # -> dist\DontPlayDumb-1.0.0.zip
git tag v1.0.0; git push origin v1.0.0              # optional: mark the release in git
```

The zip holds a single `!DontPlayDumb` folder with the addon files only; `@project-version@` in the .toc becomes the
version. `.pkgmeta` describes the same contents, in case CurseForge's tag packaging is turned on later.

The CurseForge description is [curseforge-description.md](curseforge-description.md); the repository README uses
the same text.
