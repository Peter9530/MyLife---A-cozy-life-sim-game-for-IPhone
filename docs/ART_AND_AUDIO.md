# Replacing placeholder art and sounds

Everything you see and hear in MyLife is a code-made placeholder that can be swapped for final assets **without changing code**.

## Sprites (house, world, items)

All SpriteKit textures are requested by name through `ArtProvider` (`MyLife/Core/Art/ArtProvider.swift`).
If `Assets.xcassets` contains an image set with that exact name, it is used instead of the code-drawn version.

1. Draw the asset at the size listed below (points; export @2x and @3x or a single PDF/vector).
2. Add an Image Set to `MyLife/Resources/Assets.xcassets/Art/` with exactly the asset name.
3. Build. Done.

| Asset name | Size (pt) | What |
|---|---|---|
| `world_sky` | stretched to screen | Sky gradient |
| `world_sun` | 240×240 | Sun glow |
| `world_cloud` | 200×100 | Drifting cloud |
| `world_hill` | 2900×560 | Grass hill (flat top 10 pt below the top edge) |
| `world_tree` | 260×340 | Tree (trunk base at the bottom center) |
| `house_shell_rundown` | 958×758 | House walls around the rooms |
| `house_roof_rundown` | 1058×250 | Roof |
| `house_chimney` | 90×170 | Chimney |
| `house_foundation` | 998×40 | Stone foundation |
| `house_room_<room>_<condition>` | 440×340 | Room interior. `<room>`: livingRoom, kitchen, bathroom, bedroom. `<condition>`: rundown, renovated |
| `house_garden_<condition>` | 520×300 | Garden plot |
| `house_lock_plank` | 420×46 | Board nailed over locked rooms |
| `prop_sofa_rundown`, `prop_rug_rundown`, `prop_lamp_rundown`, `prop_picture_rundown` | see `HouseArt.swift` | Living room furniture |
| `prop_fridge_rundown`, `prop_counter_rundown`, `prop_stove_rundown` | see `HouseArt.swift` | Kitchen furniture |
| `item_welcome_gift` | 100×104 | First-launch gift box |
| `ui_padlock` | 72×88 | Lock icon |
| `fx_sparkle`, `fx_dot`, `fx_glow`, `fx_shadow`, `fx_smoke` | small | Particle textures |

Naming rule for new art: `<area>_<thing>_<variant>`, lowercase area (`world`, `house`, `prop`, `item`, `pet`, `ui`, `fx`), camelCase thing.

## SwiftUI icons

- `ui_coin` — coin icon in the HUD and flying rewards (square)
- `ui_xp` — XP star (square)

## Sounds

`AudioManager` (`MyLife/Core/Audio/AudioManager.swift`) looks for files in the app bundle first and falls back to soft synthesized tones.
Add a file anywhere inside the `MyLife/` folder (for example `MyLife/Resources/Audio/`) named:

| File | When |
|---|---|
| `sfx_tap` | Any button press |
| `sfx_pop` | XP lands in the HUD |
| `sfx_coin` | Coins land in the HUD |
| `sfx_sparkle` | Reward collected |
| `sfx_levelUp` | Level-up popup |
| `sfx_error` | Not allowed / locked |
| `sfx_unlock` | Room unlocked |
| `music_home` | Background music at home (loops) |

Formats: `.caf`, `.wav`, `.m4a` or `.mp3`. Keep effects short (< 1 s) and music quiet (it plays at 45% volume and mixes with other audio).
