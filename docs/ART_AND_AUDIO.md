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
| `house_garden_<condition>` | 520×300 | Garden plot (dirt bed; the fence, bench and mailbox are props) |
| `house_lock_plank` | 420×46 | Board nailed over locked rooms |
| `prop_<object>_<condition>` | see below | Furniture and garden features. `<condition>`: rundown, renovated. Dirty objects use the rundown art with a grime tint on top |
| `ui_bubble_<symbol>` | 76×84 | "Tap me" hint bubble over objects (`bubbles.and.sparkles.fill` = scrub, `hammer.fill` = repair) |
| `item_welcome_gift` | 100×104 | First-launch gift box |
| `ui_padlock` | 72×88 | Lock icon |
| `pet_<kind>_stand`, `pet_<kind>_sleep` | cat 100×80, dog 116×92, rabbit 80×92, guineaPig 74×48 | Pets, side view **facing right** (flipped in code), feet on the bottom edge. `<kind>`: cat, dog, rabbit, guineaPig. The stand image is also used in the pet popups |
| `guest_<id>` | 76×132 | Guests, **front view**, feet on the bottom edge. `<id>`: anna, mads, freja, oskar, ida, karl. Also used in the guest popups |
| `friend_<id>` | 76×132 | Simulated friends (same figure as the guests). `<id>`: sofie, viktor, maja, elias, nora. Shown in their home and the friend popups |
| `ui_wish_bubble` | 80×84 | Speech bubble over a waiting guest; the wished-for dish is drawn on top in code (tail points down to the guest) |
| `decor_<id>` | see below | Shop decorations, drawn in their room once bought. Bottom edge = where they stand (wall items: centre) |
| `fx_sparkle`, `fx_dot`, `fx_glow`, `fx_shadow`, `fx_smoke`, `fx_bubble`, `fx_grime`, `fx_heart` | small | Particle textures, soap bubble, dirt smudge on dirty objects, heart (white, tinted in code) |

Object sizes (points). Positions are in `HouseLayout.placement(for:)` (`MyLife/House/HouseObject.swift`):

| Room | `<object>` and size |
|---|---|
| Living room | `sofa` 240×140, `rug` 300×70, `lamp` 80×200, `picture` 90×74 |
| Kitchen | `fridge` 100×210, `counter` 210×124, `stove` 110×128 |
| Bathroom | `bathtub` 230×120, `sink` 90×130, `mirror` 76×92 |
| Bedroom | `bed` 240×130, `wardrobe` 110×210, `nightstand` 56×80 |
| Garden | `fence` 504×140, `bench` 150×84, `mailbox` 56×120 |

Decoration sizes (points). Positions are in `HouseLayout.placement(for:)` (`MyLife/Kitchen/Decor.swift`):

| Room | `<id>` and size |
|---|---|
| Living room | `plant` 70×120, `clock` 60×60 (on the wall), gift: `gramophone` 60×84 |
| Kitchen | `herbs` 100×44 (window sill), `cakeStand` 64×44 (on the fridge), gift: `copperPans` 100×56 (on the wall) |
| Bathroom | `towels` 70×84, gift: `rubberDuck` 40×36 (on the bathtub) |
| Bedroom | `teddy` 50×56, gift: `fairyLights` 400×32 (under the ceiling) |
| Garden | `birdbath` 70×90, `gnome` 48×72, gift: `birdhouse` 50×110 |

"Gift" decorations are never sold; a best friend gives them (milestone 8).

The friend's home (`FriendHouseView`) reuses the renovated room art and props. The mess to tidy up uses emoji placeholders (🧦📚☕️🧸🍂); planned asset names `item_mess_<n>` (square, 64×64).

Naming rule for new art: `<area>_<thing>_<variant>`, lowercase area (`world`, `house`, `prop`, `item`, `pet`, `ui`, `fx`), camelCase thing.

## SwiftUI icons

Ingredients and recipes (shop, kitchen and cooking popups) use **emoji as placeholders** (`IngredientID.emoji`, `RecipeID.emoji` in `MyLife/Kitchen/Cooking.swift`). Planned asset names when real icons arrive: `item_ingredient_<id>` and `item_dish_<id>` (square, 128×128).

The farm (`MyLife/Farm/FarmView.swift`) is SwiftUI with emoji placeholders: crops 🌾🍅🥔🍎 (`CropID.emoji`) and animals 🐔🐄🐝 (`FarmAnimal.emoji`); fields are drawn as brown soil with furrows. Planned asset names: `farm_crop_<id>_<stage>` (stage: sprout, growing, ripe; 128×128), `farm_animal_<id>` (128×128) and `farm_field` (soil, 180×120).

The zoo (`MyLife/Zoo/ZooView.swift`) is SwiftUI with emoji placeholders: animals 🐧🐒🦓🦒🦁🐘 (`ZooAnimalID.emoji`) and the cash box 🎟️. Planned asset names: `zoo_animal_<id>` (128×128, a happy and a hungry pose: `zoo_animal_<id>_hungry`) and `zoo_cashbox` (128×128).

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
| `sfx_scrub` | Scrubbing a dirty object |
| `sfx_repair` | Object repaired |
| `sfx_pet` | Petting a pet, a pet moving in |
| `music_home` | Background music at home (loops) |

Formats: `.caf`, `.wav`, `.m4a` or `.mp3`. Keep effects short (< 1 s) and music quiet (it plays at 45% volume and mixes with other audio).
