# The Forgotten Ward - build progress

Live: https://mhmdalsbky155-code.github.io/forgotten-ward/
Repo: https://github.com/mhmdalsbky155-code/forgotten-ward (main = Godot source, gh-pages = export)
Engine: Godot 4.3 at /workspace/bin/Godot_v4.3-stable_linux.x86_64, templates in ~/.local/share/godot/export_templates/4.3.stable

## How to build
    cd /workspace/hospital
    /workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --import
    /workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --export-release "Web" build/web/index.html
    # then re-apply the HTML patch (coi script + loading overlay) - see tools/patch_html.py (TODO: scripted)
    # deploy: ./tools/deploy.sh (builds, patches html, pushes gh-pages and main)
    # token: /tmp/ghtok (copied from vault, 0600). Never print it.

## Screenshots
    xvfb-run -a -s "-screen 0 1280x720x24" /workspace/bin/Godot_v4.3-stable_linux.x86_64 --path . --resolution 1280x720 -- --shot=/tmp/shots/x.png --at=x,y,z,yaw

## State (Dec 29, pass 1)
- 4 floors generated from World.FLOORS: corridor + 9-10 rooms per floor, stairwell with ramp collider.
- Rooms.Rooms builds 21 room types with props (chairs, gurneys, beds, screens, IV, lockers, desks, posters, decals, debris).
- Player: FP/TP toggle, torch in hand (aim follows camera), footsteps by surface, jump, crouch, run.
- HUD: joystick left, buttons right (USE, TORCH, BAG, VIEW, RUN, SNEAK, BOOK, pause), battery bar, panels.
- Panels: letters, notebook (writable), bag, settings, keypad/order/connect/toggle/dial/text puzzles, ending.
- 15 puzzles wired to stations across floors + story letters (Story.LETTERS).
- Save/load to user://save.json, settings to user://settings.json.

## Pass 2 (Dec 29 03:50)
- Tile dado (long_white_tiles) to 1.15 m on every wall + dark trim: the corridor now reads as a hospital, not a concrete tunnel.
- Exposure 1.4, ambient 0.20, room fixtures x3.0 energy range 15, torch 9 + wide spill 1.2 + hand-held (aim follows camera).
- Locked doors: staff room (keypad 4173 on the wall beside it), decontamination (needs decon_key from the nurse drawers), sealed room (needs sealed_key from hydro valves). Morgue door open, drawer bank chained behind the 0310 keypad.
- Intercom station added in Isolation A (dial 87.6, needs power flag from the generator wiring).
- Self test: `--selftest` opens every station panel and solves every puzzle. 45 stations, 36 doors, 12 puzzles pass.
- Deploy is `./tools/deploy.sh` (build, patch html, push gh-pages + main).

## Pass 3 (Dec 29 04:50) - WEB BOOT FIXED, READ THIS BEFORE DEPLOYING
The live link was broken for a while: the page showed the loader and never started. Three separate causes, all fixed:
1. Threads build needs cross-origin isolation. Keep `variant/thread_support=true` and keep `coi-serviceworker.js` in build/web with `<script src="coi-serviceworker.js">` first in head. NOTHREADS export is broken in Godot 4.3: wasm import `godot_audio_worklet_start_no_threads` is missing and instantiation dies.
2. GitHub Pages caches for 600 s and serves a stale mix of index.js/index.wasm/index.pck. build.sh now renames the engine files to game-<timestamp>.{js,wasm,pck,worker.js,audio.worklet.js} and rewrites index.html, so every deploy is a fresh URL set. Do not remove that step.
3. My loading overlay only hid at 100% and the default loader resets value to 0 when it finishes, so the overlay covered the running game. It now hides when #status is hidden or the canvas is wider than 320 px.
Also added: a first-visit reload (location.replace with ?coi=1) when crossOriginIsolated is false, because the service worker needs one reload to take effect.

Verified in the cloud browser: crossOriginIsolated true, loader hidden, canvas resized to 1280x720 (engine running). Screenshots from the cloud browser time out because it renders WebGL in software; local xvfb screenshots are the reliable visual check.

## Pass 4 (Dec 29 04:55)
- Third-person body rebuilt: capsule torso, shoulders, sphere head, limbs on pivots with boots, backpack, torch in the right hand. It reads as a person now instead of a black box.

## Pass 5 (Dec 29 05:18)
- The creature exists: src/creature.gd, a woman in a gown with matted hair. She advances only when the player is not looking at her, freezes while the torch beam is on her (with a toast the first time), whispers and breathes louder as she closes, and on contact fades to black and returns the player to the last checkpoint with a scream.
- Checkpoints are the last save (every solved station) plus game start.
- Debug: `--creature` places her 5 m in front for screenshots; `--selftest` runs the station/puzzle test.

## Known broken / next
1. LOOK: torch blows out at close range (white disc), rooms stay black, body is a dark blob. Fix: torch energy ~8 + wide dim spill spot, room fixtures 2.0-2.6/range 11, ambient 0.05.
2. Body is crude boxes; needs better silhouette + rim light.
3. Puzzles untested in play; station raycast/interaction not verified on device.
4. No creature yet (stub), no co-op/chat mechanic, no CCTV tablet, no intercom station on floor 4 (dial puzzle data exists in Panels but no station placed).
5. pck is 18.6MB - check texture import (lossless) and audio sizes.
6. HTML patch is manual; make tools/patch_html.py.

## Pass 7 - creature rebuild + camera fix follow-up
- Third-person camera is now a manual raycast rig (SpringArm collapsed into the head in tight rooms). Body fades below 1.7 m.
- Flashlight is a real object in his hand; torch core dimmed (6.8), softer spill.
- Creature rebuilt: hunched, head tipped, gown to the floor, blood as drips not slabs, long arms, wet hair, bare feet, no eyes.
- Creature steering: 9-way ray fan so she follows corridors instead of grinding walls; footsteps play as she walks.
- Papers and debris cluster instead of scattering; ambient lifted 0.2 to 0.26 for floor legibility.
- Debug flags: --creaturestill, --hercam=N (inspection camera).
- Self-test 45/45 stations, 36/36 doors, 12/12 puzzles.
