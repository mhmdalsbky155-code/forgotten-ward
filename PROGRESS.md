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

## Known broken / next
1. LOOK: torch blows out at close range (white disc), rooms stay black, body is a dark blob. Fix: torch energy ~8 + wide dim spill spot, room fixtures 2.0-2.6/range 11, ambient 0.05.
2. Body is crude boxes; needs better silhouette + rim light.
3. Puzzles untested in play; station raycast/interaction not verified on device.
4. No creature yet (stub), no co-op/chat mechanic, no CCTV tablet, no intercom station on floor 4 (dial puzzle data exists in Panels but no station placed).
5. pck is 18.6MB - check texture import (lossless) and audio sizes.
6. HTML patch is manual; make tools/patch_html.py.
