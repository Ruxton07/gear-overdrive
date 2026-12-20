# Gear Overdrive!

An original Roblox free-for-all prototype. Pick Ben or Beatrix, deploy into Sky Relay, and earn lifetime KOs with each fighter to unlock more gear for that fighter. Both fighters, their starting gear, and their signature abilities are available immediately.

## Studio and Rojo

Open the **Gear Overdrive!** place (`104543149368227`), run `rojo serve` in this repository, and connect the Studio plugin to `localhost:34872`. The project pins Rojo through Aftman and targets this place ID. Build a local place with `rojo build -o GearOverdrive.rbxlx`.

The place supplies `ServerScriptService.ProfileService`. Rojo owns only the game’s mapped folders in that service and preserves other children. If you build a standalone place file, bring over that existing ProfileService module before playtesting it. Workspace uses Roblox Server Authority. Sky Relay is built at runtime.

## Controls

| Action | Mouse and keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Move the captured mouse | Right stick | Drag the camera |
| Fire equipped gear | Left click | RT | Fire |
| Equip gear | 1–3 | D-pad left/up/right | Gear tile |
| Signature ability | F | LB | Ability tile |
| Return to lobby | M | Y | Lobby |

## Architecture and saves

- `src/server` holds request validation, player lifecycle, hit detection, cooldowns, progression, replication, and ProfileService integration.
- `src/client` owns input handlers, the shoulder camera, lobby, combat HUD, and visual effects. The client sends selections, action intents, and aim direction.
- `src/shared` holds the network types, tuning, roster and rig helpers, and the facing simulation. `src/inputs` contains the Studio-editable Input Action System bindings.
- Player attributes carry the UI state on change. One-shot effects use a separate RemoteEvent. The server resolves hits against server-simulated positions.
- The ProfileService store is `GearOverdrivePlayer`. Version 1 saves lifetime KO counts by fighter ID. The loader upgrades version 0’s flat counters and refuses invalid or newer data. Match KOs, falls, gear selection, and cooldowns are temporary. Studio uses ProfileService’s in-memory Mock store.

## Playtest

1. **Lobby and selection.** Start Studio Play. Select each fighter and review the gear cards. Deploy as Ben for 125 HP or Beatrix for 95 HP. Look and move with the shoulder camera. Press M to return and change fighters.
2. **Damage and movement.** Start a **Server & Clients** test with two clients. Deploy both and trade hits. A Ben Rivet Driver hit takes 16 HP. Check that a hit leaves movement available. Shoot through a wall, out of range, or at a player who has just spawned. Their HP should stay unchanged.
3. **Cooldowns and gear gates.** Try slots 2 and 3 with a new fighter. The starter gear stays equipped. Fire twice within the starter gear’s cooldown and check that the server accepts one shot. Earn two KOs with a fighter for slot 2 and five for slot 3. Switching fighters shows their own progression.
4. **KO and redeploy.** Land a finishing hit and check both players’ HUDs. The attacker receives one KO, and the victim receives one fall. The victim’s Redeploy button becomes available after three seconds. Returning to the roster from that screen also works.
5. **Request rejection.** Check that the server ignores an unknown fighter or gear ID, an equip request for locked gear, a fighter change while deployed, an attack outside the arena, invalid or non-unit aim, and early redeploy. Rejected attacks leave health and cooldowns unchanged. Each supported action has a request rate limit as well as its gameplay checks.
6. **Live save.** In a controlled published test environment with the existing ProfileService module, earn an unlock, leave and rejoin, and check that the fighter retains it while the match counters reset. This check requires live DataStore access.

Both fighters use Roblox Marketplace outfits in the roster and on spawn. Gear models and hit effects are prototypes. PvE, stuns, and damage types are outside this build.
