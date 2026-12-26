# Claw Through Time development notes

Start with [the player guide](README.md). The regular place and the all-eras tour are self-contained. Neither needs an active Blender connection, an upload or a plugin.

## Source map

| Folder | Roblox destination | Main responsibilities |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.CTT` | Era definitions, names, geometry, timing, probabilities, income and formatting |
| `src/server` | `ServerScriptService.CTTServer` | Player sessions, seat ownership, clock ring, rounds, museum, purchases with game cash, quests and saves |
| `src/client` | `StarterPlayer.StarterPlayerScripts.CTTClient` | Camera, tunnel, claw, reveals, exhibit movement, controls, audio, English and Thai menus |
| `Art` | Optional authoring files | Two Blender scenes, 40 individual GLBs, their metadata and a packed palette |
| `tools` | Local development only | Source checks, Studio tests, art generation and packaging |

The 20 Luau files have one client entry point and one server entry point. The two sides share the same math in `Logic.luau`. The server selects the three candidates before the grab, checks the input time and decides the result. A miss still gives a creature. Player progress and inventory actions stay on the server. Each client creates its own theater and renders the other museums from public display records.

`Config.luau` holds the five eras, species order, six rarities, equipment, quest targets and tuning. The order of the species, sizes and mutations is part of the save format. Keep existing IDs stable. A new era also needs eight named creatures and art, translated strings, its scene, a new sealed gate and an update to the 40-entry asset checks. Check the level cap when moving the gate.

## Decisions in this build

- All drops are free. Upgrades use earned game cash. Auto unlocks after 20 completed drops. The largest museum has 12 displays and 100 additional stored creatures. There are no real-money purchases or ads.
- Unlocked eras are permanent. Timing affects travel within an era. An Index trip visits the selected era once and the next usual trip uses full Wind Power.
- The two rarer timing windows are wider than the draft. The ring, rarity label and diamond count give cues during the grab. The first two drops have a visible starter bonus.
- The five playable eras end in Dino Age. The time counter can reach the closed 4.5 billion year gate. Molten Earth, Big Bang and Rewind remain future content.
- Studio uses temporary memory even with API access enabled. Stop clears the session. The tour adds a Studio-only starting profile through `tools/TourProfile.luau`.
- Published servers have a separate code path in `Profiles.luau` using `UpdateAsync` and an expiring session lease in `CTT_Museum_v1`. The server saves before a reveal, about once a minute, on exit and at shutdown. A load error blocks play to protect existing records. Offline earnings are half the displayed rate for up to eight hours.
- The runtime uses anchored native Roblox geometry and local sound cues. The GLBs are optional alternatives for art editing. The 2,000-triangle check applies to each exported GLB. The runtime part geometry has a separate rendering cost.

## Working on the game

Work on a copy if customizing the scene in Studio. The supplied `default.project.json` maps just the scripts for a Rojo workflow. The included place already has Time Harbor and lighting. If the world is missing, the server builds it at runtime.

To refresh script sources in the bundled binary template, use a recent Node.js with Zstandard support. These commands were tested with Node 26. Run them from the project folder. Pick new output filenames on each build.

```powershell
node tools/place.mjs CTT.rbxl
node tools/place.mjs CTT.rbxl Build/CTT-next.rbxl
node tools/place.mjs Build/CTT-next.rbxl Build/CTT-All-Eras.rbxl --tour
node tools/place.mjs Build/CTT-next.rbxl
node tools/place.mjs Build/CTT-All-Eras.rbxl --tour
```

An empty `changes` array on the last two lines means every expected source matches. This tool updates scripts already present in this template. It checks the other instance data and refuses to overwrite an existing output. New or renamed script objects need matching Studio changes.

To regenerate the plaza on a working copy, run `tools/Rebuild.luau` in Studio’s Edit Command Bar. It replaces the generated `Workspace.TimeHarbor` and moves the default baseplate and spawn into `ServerStorage.CTTOriginals`. Any manual edits inside the generated model will be replaced. `tools/Lighting.luau` resets the lighting on that copy. Save only once you have inspected the result.


## Repeatable checks

### Roblox Studio

1. Open the regular place in Edit mode and run [VerifyStudio.luau](tools/VerifyStudio.luau) in the Command Bar. It builds 240 temporary models including 200 species and mutation combinations, exercises all era gates and checks duplicate grabs. Run [ValidateCollection.luau](tools/ValidateCollection.luau) in Edit to exercise a million samples across four settings using Roblox’s random number generator. It checks 16 percentage tables and that all species appear.
2. Press Play, wait for the plaza and select the **Client** Command Bar. Run [MeasurePlaytest.luau](tools/MeasurePlaytest.luau) once, then begin. Look for `[CTT Playtest]` in Output. The timer starts when the observer is installed. It measures input to visible result, frame intervals, winding and later era unlocks. The message says **meter** instead of **input** when timing starts at meter acknowledgement. It keeps no names and sends no analytics. Stop clears the observer.
3. To repeat a local multiplayer test, create a disposable copy with the command below. Open the new test file in Studio Edit and run [RunMultiplayer.luau](tools/RunMultiplayer.luau). The first line of code selects two clients by default. Use six to check every seat. Several Studio processes will open temporarily. Look for `[CTT local test]` and a PASS or FAIL result. The extra test code is absent from both player builds.

```powershell
node tools/place.mjs CTT.rbxl Build/CTT.studio-test.rbxl --multiplayer-test
```

### Offline checks

Run these in the project root with Python 3 and NumPy. Blender’s bundled Python works too. The small Luau adapter only supports the constructs used here. It does structural and behavioral checks with simulated services. Studio provides the engine tests.

```powershell
python -B tools/check_source.py
python -B tools/test_gameplay.py
python -B tools/test_panels.py
python -B tools/test_sessions.py
python -B tools/test_stage.py
python -B tools/test_integration.py
python -B tools/balance.py
```

### Art workflow

Open [Claw Through Time.blend](Art/Claw%20Through%20Time.blend) for the creature collection or [Time Harbor.blend](Art/Time%20Harbor.blend) for the map and cameras. [Manifest.json](Art/Manifest.json) maps species IDs to the GLB exports. Each GLB contains one textured mesh, with the origin at ground level. Keep the originals before making manual changes. The two generation scripts write over their respective generated files. Changes made in Blender stay in the art files unless you bring them back into the game.

```powershell
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/check_art.py
```

Use Blender 5.3 with its bundled Python for this check. To regenerate art from the shared Luau geometry on a working copy, substitute `tools/blender_pack.py` for the creature collection and `tools/blender_stage.py` for the harbor. Both scripts can also render their preview images.

## Playtest results and release checks

| Check | Result for this local build |
| --- | --- |
| Fresh Studio run | First result in 8.22 seconds from input, winding at 16.96 seconds and Castle at 66.96 seconds from the start of the observer. One measured run with scripted input. |
| Quests | The Epic catch quest paid $16,800 once at $28 per second. Repeated clicks on the claimed button left the panel open. An outside click closed it. |
| Studio multiplayer | Two-client and six-client local sessions passed. In the full-gallery run each of six clients saw 72 exhibits. All 36 gallery swap checks passed, and losing one client cleared only its museum. The full galleries used temporary test data after each client's normal first catch. |
| Studio display checks | Desktop, Galaxy A06, iPhone 17 Pro and 13-inch iPad Pro simulator layouts. The simulator runs on the computer and cannot establish frame rates on a real phone. |
| Collection | The in-engine check generated 1,000,000 samples. All 40 species appeared. All 16 percentage tables totaled 100.00% and the largest sampling difference was 2.57 standard errors. |
| Offline checks | 196 timing and level combinations, 668 valid return conditions, 768 interface states over 16 sizes in two languages, 28 stage sequences, session contention, an eight-hour offline cap, and simulated server shutdown. |
| Art | Reopened both Blender files. Reimported all 40 GLBs, checked UVs, materials, bounds, triangle counts and two rendered previews. |

**Before a public release**

1. Use the regular `CTT.rbxl` and set the experience’s maximum server size to **6**. The previously connected cloud place reported 60. There are six galleries and a seventh arrival is refused.
2. Test persistence in an isolated private environment before relying on live saves. Check quick rejoins, service failures, a disconnect during reveal, offline earnings and server shutdown. Only the in-memory and simulated stores have been exercised. No public upload, live analytics or production data test is part of this build.
3. Test ordinary and slow connections on actual phones. Check text sizes, drag and tap behavior, rare shadow timing, frame pacing in a full plaza and an entire Time Storm. Small screens can shrink long labels. The layout harness checks button bounds and overlap, and cannot measure a particular phone’s fonts.
4. Observe five new players without guidance. Record first reveal under 15 seconds, Castle under two minutes, whether four of five can finish the tutorial and how long Pyramid takes. In 400 modeled runs, the two scenarios had medians of 4.16 and 5.09 minutes for Pyramid, ahead of the 6–10 minute target. Keep the draft XP curve until there is human feedback.

### Packaging

Run `python -B tools/package.py` in a folder with both final places, documentation, images and videos. It verifies the embedded sources using Node, checks the file list and reads the archive back. Supply a new .zip file name if the default already exists. Backups, private design notes, temporary Studio files and generated test places stay outside the archive.
