# ZeroXVN overnight animation scanner

Collects cosmetic animation IDs from locally available AOT:R templates and active cosmetic AnimationControllers. Does not collect account names, user IDs, chat, server IDs, or inventory. No server hopping, remote calls, or permission bypass. Stops after 12 hours or F8; saves every 5 seconds when new data exists. Results are not guaranteed if no new cosmetics are loaded.

## Run the scanner

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/tools/ZeroXVN_OvernightScanner.lua"))()
```

Use Trade Central or another populated AOT:R location. Run once, leave the client open, and look for `[NEW ID]` and `[SAVED]` in the console. Output: `AOTR_Overnight_Animations.json` in your executor workspace. Includes a 44-ID baseline, plus discoveries. Template-only IDs have unverified playback metadata until a playing track is observed. If JSON is corrupt, the scanner preserves it instead of replacing it. Backups use `.bak`.

## Optional GitHub sync (Windows / PC)

Install Python 3 and GitHub CLI, sign in to an account with write access to this repository, and download `tools/SyncAnimationIDs.py`.

```powershell
gh auth login
python SyncAnimationIDs.py "C:\\path\\to\\executor\\workspace\\AOTR_Overnight_Animations.json"
```

Replace the example path with your actual scanner output path. This explicit command publishes cosmetic metadata to the public repository's `data/overnight_animation_ids.json`. It checks for changed local data every 60 seconds, merges by cosmetic name and animation ID, preserves better existing observations, and uses GitHub's blob SHA to avoid overwriting concurrent changes. No token is put in Lua. Keep the terminal open; Ctrl+C stops sync. For one upload, add `--once`. GitHub Pages alone cannot write to the repository.

The standalone scanner is separate from SkinChanger.lua. Newly collected IDs are not automatically activated by the hub. Runtime Roblox and authenticated end-to-end synchronization tests are still needed.
