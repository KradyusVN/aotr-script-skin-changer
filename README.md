# ZeroXVN Hub · AOT:R V7.10

A hub for local cosmetic visualization with optional titan-grab key automation. It uses the models available in the client and preserves settings from earlier versions.

## Open the hub

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/SkinChanger.lua"))()
```

Press **J** to open or minimize the hub. **X** closes it and restores the visual changes it controls. Running the script again first closes the previous session.

## English interface

The navigation, category labels, settings, color editor, loadout controls, status messages and Kazeshini notice are in English. The four main sections are **Cosmetics**, **Loadouts**, **Performance** and **Misc**. Cosmetic asset names and saved names entered by the user remain unchanged. New unnamed slots use **Loadout 1**, **Loadout 2** and **Loadout 3**.

The hub disables automatic localization for its own UI so the experience's translation table does not replace its English labels.

## V7.10: automatic titan-grab escape

Open **Misc → Titan Grab Escape** and enable **Auto Titan Grab Escape**. The option starts disabled in a fresh configuration. It reads the keys currently displayed by the grab minigame and sends individual key-down/key-up pairs.

The **Key speed** slider runs from **1 to 20 keys per second**, with a default of **8 keys per second**. Its label also shows the interval in milliseconds. Drag with the mouse or touch, or use **− / +** for single-step changes. Moving right is faster. The setting takes effect immediately; dragging saves once when released, following the existing autosave preference. **Misc → Preferences → Save settings now** also saves it.

The controller reads the live prompt list before each keypress. It does not keep an old sequence or send a catch-up burst after a slow frame. It pauses while typing into any text box, while the Roblox menu is open, while adjusting the slider, when the window loses focus, and when the character is missing or dead. A restored enabled setting waits for focus or input observed in the new session. Disabling, respawning and closing release any simulated key; shutdown also makes a bounded set of key-up retries if the client temporarily rejects a release.

The status below the slider reports whether the feature is waiting, pressing a key, paused, or unable to simulate keyboard input. The preferred backend is Roblox's [VirtualInput API](https://create.roblox.com/docs/reference/engine/classes/VirtualInput), with the existing `VirtualInputManager` API used when available in the current context. A permission error stops attempts until the option is toggled again.

**Compatibility:** detection targets `PlayerGui.Interface.Buttons` and visible, direct GUI children whose names are valid keyboard keys. This hierarchy is supported by [readable public AOT:R integration code](https://github.com/PetKunggamer/Roblox-scripts/blob/90ca70584467b8b58ef19c6b741f22327904afb8/AOT.lua#L362-L375). The current game's prompt lifecycle and input acceptance still need live-client confirmation. If that panel is absent, the controller waits without sending keys. The feature uses input events and does not invoke game remotes or alter the minigame's result.

## V7.9: organization and named loadouts

The main navigation has four sections:

| Section | Contents |
| --- | --- |
| **Cosmetics** | Catalog, search, favorites, equipped items and individual item editors. |
| **Loadouts** | Three saved looks with editable names and actions to save, update, load or delete. |
| **Performance** | FPS options, the FPS counter and local environment settings. |
| **Misc** | Cards grouped into everyday use, appearance and animation, and advanced tools. |

Catalog categories are grouped into **Equipment**, **Clothing** and **Accessories**. At a logical window width of at least 960 px, they appear in a sidebar. Smaller windows use the category button beside the search box. The category drawer closes when a category is selected, the user clicks outside, a preview opens, or the section or window size changes. Background catalog scrolling and thumbnail loading pause while the drawer is open.

The search and filter bars use less vertical space, leaving another 44–46 px for the catalog. The compact grid has four columns at the default window size, with a black and white theme and smooth scrolling. Resizing repositions existing cards without rebuilding the catalog.

To rename a loadout, open **Loadouts**, edit its name, and click **Rename** or press **Enter**. Names support up to 40 characters, including accents and emoji. Renaming preserves the cosmetics and adjustments already saved in that slot. **Save loadout / Update** saves the visible name together with the current selection and adjustments.

Each card indicates whether it is empty or how many items it contains. An empty slot can be named before saving a look; **Load** becomes available once the slot has a saved appearance. Older unnamed loadouts receive the default labels **Loadout 1**, **Loadout 2** and **Loadout 3**.

## V7.8: Toji Shirt arm colors

Light, neutral arm and hand pieces in **Toji Shirt / Toji's Attire** use the color of the corresponding avatar limb instead of the template's white color. Each arm's color is respected separately, with `BodyColors` as a fallback if the limb is not available yet.

These pieces are separate from the garment tint: changing the tint, choosing **Solid color**, or pressing **Restore original appearance** preserves the skin tone. The same correction applies to the equipped avatar, thumbnails, preview and color editor. A check once per second updates copies when the avatar or its skin tone changes.

Detection is limited to light pieces in Toji arm and hand groups under **Shirts / Outfits**. Dark pieces and pieces with dark color multipliers remain fabric. Textures, maps, materials and geometry are preserved. Pants, the torso, legs, feet and other garments do not receive this adaptation.

## V7.7: smoother mouse-wheel scrolling

The catalog and settings lists in the main menu move gradually when using the mouse wheel. The animation adapts to the time between frames and slows as it approaches its destination. Reversing the wheel discards the remaining movement in the previous direction.

Roblox continues to handle wheel, scrollbar and touch input. The hub smooths only the visual position of the content using a single container; it does not add another scroll movement for each wheel step. Clicking a card preserves its position under the cursor. Section changes, filters, previews, resizing and closing synchronize or cancel the pending animation.

Smoothing is enabled by default in the main list and requires no setting or loader changes.

## V7.6 features

### Compact catalog grid

Cosmetics appear in compact 118 px cards with a thumbnail, name, favorite button, and equip or remove action. Equipped items retain their **Edit** and **Color** shortcuts. The grid displays **2 columns at the minimum size, 4 by default and up to 6 when expanded**. Individual controls and configuration pages continue to use the full width.

Resizing rearranges cards without rebuilding the complete catalog. Thumbnail loading focuses on visible items and nearby rows, with a cache limited to 64 views, or 32 in lightweight mode. At most two thumbnails are processed every 100 ms, or one every 180 ms in lightweight mode. An expensive operation stops the remainder of that batch. Models without geometry yet are retried after 2 seconds. Changing a color invalidates only the affected thumbnail.

### Two color modes per item

The editor offers **Preserve texture** and **Solid color** for each cosmetic. The first keeps the original patterns. The second removes textures and materials from the visual copy to apply the selected color directly, including when the original texture is dark.

The mode is saved together with the color, including within loadouts. Earlier configurations continue to use **Preserve texture**. The restore button recovers the original appearance and disables that item's custom color.

### Kazeshini: In progress

Kazeshini displays **In progress** on its card, in its preview, and in the status when equipped. Search also accepts `kazenishi` and `kazanishi`. The notice identifies the blade's pending fit adjustment; the per-piece mounting restored in V7.5 remains in use.

### Less repeated work

- Catalog entries and ordering are reused while sources, selection, favorites and options remain unchanged.
- Thumbnails update with a limited budget instead of checking every item each frame.
- Visual catalog maintenance pauses when the menu is hidden and checks again when it opens.
- Late-loading assets continue to be detected through the brief catalog polling interval.

## Features and compatibility

### Blade correction

The per-piece mounting system from V7.3 was restored. Each `Handle` and `Blade_i` follows the movement and transparency of its native counterpart.

This corrects two V7.4 regressions: a template stored invisibly could leave the equipped blade invisible, and original pieces were hidden even when their replacements had not been created. An original piece is now hidden only when its matching clone is ready. If a template is missing or cloning fails, the original remains visible.

Kazeshini uses the earlier mounting system again. Manual position, rotation and scale adjustments are available under **Cosmetics → Blades → Show blade adjustments → Both / Left / Right**. Final visual confirmation of the grip requires the Roblox client.

### Movable launcher and FPS counter

Open the hub with **J** to free the cursor. The launcher remains visible while the menu is open. Hold the left mouse button over the launcher or FPS counter and drag it. On touch screens, hold and drag the widget with a finger.

- A short click on the launcher opens or minimizes the hub. Releasing it after a drag does not toggle the menu.
- Enable the counter under **Performance → Show FPS counter**.
- Both widgets remain within the screen and adjust when the resolution changes.
- Their positions are saved after dragging when autosave is enabled. **Misc → Preferences → Save settings now** also saves them.

### Black and white theme

The main background is black, with dark gray panels and white text. Selected controls and light buttons use black text for contrast. The tint editor's palette continues to show the colors that can be applied to cosmetics.

### Using the color editor

1. Equip an accessory under **Cosmetics → Accessories**.
2. Click **Color** on its card, or open its adjustment editor.
3. Choose **Preserve texture** or **Solid color**.
4. Select a palette color or enter HEX / RGB values and click **Apply HEX / Apply RGB**.
5. **Restore original appearance** recovers the original appearance.

Each accessory has an independent color, including when multiple accessories are equipped. The editor also supports cloaks, clothing, ODM gear and canisters. It includes a scrollable selector for equipped cosmetics and a static preview.

**Preserve texture** changes the color multipliers on visual copies. It preserves texture IDs, PBR maps, materials, UV coordinates and transparency. It also preserves the shape textures and temporal gradients used by particles, beams and trails.

**Solid color** removes mesh textures, hides decals and temporarily detaches PBR maps from the copy. It uses a smooth material and the chosen RGB value directly. Switching modes first restores the base appearance so changes do not accumulate. Original data is retained for restoration and released when the copy is removed. Preserved foot pieces are not tinted.

Texture-preserving tint multiplies the colors already in an image: choosing white does not make a black area light. Solid mode resolves that limitation for meshes. Particles, beams and trails retain the textures that define their shape. Solid mode applies the RGB value directly to their color sequence but does not turn those images into an untextured mesh. Previews do not simulate particles or final game lighting. [Roblox reference: SurfaceAppearance color tinting](https://create.roblox.com/docs/art/modeling/surface-appearance#color-tinting).

### Catalog navigation and performance

- Star items to save favorites; filters include **All / Favorites / Equipped**.
- Use **Sort: value / Sort: A-Z** and **Refresh**.
- Multiword search is independent of word order and capitalization. It also recognizes `kazenishi` and `kazanishi` as searches for `Kazeshini`.
- Equipped cosmetics provide direct shortcuts to adjustments and color.
- A brief model and compatibility cache is invalidated when the asset folder changes or **Refresh** is pressed.
- Search waits 160 ms to group keystrokes and avoid rebuilding the list for every key.
- Catalogs under both `Customisation` and `Customization` are supported, including when both folders exist.

### Loadouts and saving

**Loadouts** stores three named appearances. Saving captures the cosmetics, colors, color modes, positions, rotations, scales, and blade, aura and wing adjustments. Older loadouts that saved only the selection remain compatible. Renaming changes only the label; updating captures the current appearance.

The configuration remains in `AOTR_CosmeticLab_v6_0_<UserId>.json`. Autosave groups changes over 0.5 seconds and verifies the write. Before replacing a valid file, it saves a `.bak` copy.

If the file is damaged, unreadable or changed externally, the hub preserves it and pauses saving. **Misc → Preferences → Back up the preserved file and resume saving** creates an additional copy before resuming. Saving status appears in Misc and Loadouts. If a name or loadout could be changed only for the current session, the notice says so without claiming it was saved to disk.

Closing the hub and respawning the avatar clean up old connections, references and visualizations. Optional contribution collection retains its behavior and stays disabled by default.

## Validation

The complete file compiles with the official Luau compiler. The regression suite extracts functions from the current source on each run and checks them with controlled test doubles:

| Area | Checks |
| --- | ---: |
| Blade compatibility, hidden templates and partial replacements | 34 |
| Catalog, favorites, cache, search and Kazeshini notice | 23 |
| Saving, recovery and data validation | 30 |
| Cleanup and isolation between sessions | 6 |
| Tints, solid color, restoration, effects and independent accessories | 112 |
| Dragging, bounds, clicks, and launcher and FPS positions | 47 |
| Catalog reuse, late assets and menu maintenance | 51 |
| Grid, actions, scaling, scrolling and thumbnail cache | 231 |
| Wheel smoothing, direction changes, navigation, scrollbar and touch input | 84 |
| Toji skin, fabric separation, previews and avatar updates | 91 |
| Loadout names, compatibility, cards and persistence | 109 |
| Navigation, categories, drawer, responsive layout and slider scroll ownership | 192 |
| Titan-grab prompts, key timing, cleanup, input gates and speed slider | 481 |

The suite contains **1491 checks**, in addition to whole-file compilation. These checks verify code behavior; they are not an in-game FPS measurement.

Blade tests use the actual creation and visibility functions. The hidden-template regression fails against V7.4 and passes with the restored mounting system.

The 45 embedded animation records and 350 embedded mounting candidates are also verified. Blade template records are not used as confirmed body mounts.

**These tests do not run the Roblox engine.** Kazeshini's final appearance, lighting, asset loading, animations and the current titan-grab minigame must be checked in the client. Texture state, input capabilities and loading permissions may vary between environments.

### Running the checks

Requires Python 3 and the official `luau` and `luau-compile` binaries from the [Luau project](https://github.com/luau-lang/luau).

```bash
python3 tests/verify_hub.py --luau /path/to/luau --compiler /path/to/luau-compile
```

If both binaries are in `PATH`, run `python3 tests/verify_hub.py`. Generated test files use a temporary directory that is removed when the run ends.
