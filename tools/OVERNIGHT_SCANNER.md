# ZeroXVN Overnight Scanner 2.1

Indefinite local cosmetic metadata collection until F8, client exit, or an interruption. No anti-AFK, restriction bypass, gameplay changes, or account metadata uploads.

## Run

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/tools/ZeroXVN_OvernightScanner.lua"))()
```

Start in a public Trade Central server. Animation tracks are sampled every second, cosmetic animators and joint anchors every five seconds, and template IDs every 30 seconds. Anchors require two consistent observations and use body-relative CFrame (translation and rotation), attachment sizes, joint/rest offsets and model root when observable. Template-only IDs do not establish playback permissions.

The scanner attempts a different public server after 20 seconds using Roblox's public server list, excludes full/current/recent servers, and backs off to 240–900 seconds after failures. Actual rotation takes longer if loading, collection, saving or teleporting is still in progress. It uses normal TeleportService and requires an executor-provided queue-on-teleport function to restart in the next server. If unavailable, collection stays local. No authentication cookies or tokens are used. Recent server identifiers exist transiently in local teleport settings only, not in reports. F8 stops and saves; no AFK or disconnect prevention is included.

Files in executor workspace:
- AOTR_Overnight_Animations.json (44 existing IDs plus discoveries)
- AOTR_Overnight_Anchors.json (new observed mounts; created on first discovery)
- .bak backups

Each database retains its 10,000-record / 4 MB safety limit. Existing invalid files are preserved. A failed save prevents hopping.

## Optional GitHub sync

Install Python 3 and GitHub CLI, download the updated tools/SyncAnimationIDs.py, and authenticate with an account authorized to write to the repository.

```powershell
gh auth login
python SyncAnimationIDs.py "C:\\path\\to\\executor\\workspace"
```

The old animation JSON path also works. The program reads both files in the directory and publishes new/improved records to data/overnight_animation_ids.json and data/overnight_anchors.json. It validates only cosmetic metadata, merges duplicates, and checks the remote blob SHA to avoid overwriting concurrent updates. The default sync interval is 60 seconds. Ctrl+C stops syncing. Use --once for one upload.

No GitHub token is included in Lua. GitHub database files are public. Results require review before incorporation into SkinChanger.lua. Roblox runtime and authenticated end-to-end sync remain untested.
