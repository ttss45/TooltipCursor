# Tooltip Cursor

## Game client
- I play WoW Forever. Its client uses the modern 12.x (Midnight) addon API, TOC `## Interface: 16001`
  (the TOC also lists 50504 for other clients).
- Combat-log events are blocked, and some values are "secret": check `issecretvalue` before using them.
- A new file in a TOC needs a full game restart; `/reload` doesn't load it.

## Where things are
- Repo: github.com/ttss45/TooltipCursor, default branch `master`.
- Installed by copying the repo files (not `.git`, not this file) to
  `F:\Blizzard Games\World of Warcraft\_forever_\Interface\AddOns\TooltipCursor`.
- `TooltipCursor.lua`: anchors the tooltip to the cursor; minimap button with an on/off toggle.
- `Kills.lua`: kill counter. Counts from `PARTY_KILL` (mine, my pet's and my group's, once per corpse).
  Mob tooltips show "Kill Count:  N kills"; the minimap button shows the total.
  Kills inside dungeons and raids can't be counted, because the game hides which mob died there.
  On first login it imports kills previously counted by Forever Ledger.
- No automated tests; changes are verified in game.

## Related
- ForeverLedger (github.com/ttss45/ForeverLedger, clone next to this one): my auction house addon.
