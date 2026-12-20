# Gear Overdrive!

A Roblox free-for-all on Sky Relay. The Home screen deploys the selected fighter or opens a separate character selection screen. The selected fighter’s preview, stats, and loadout appear alongside either screen. Both fighters start with an equipped weapon and a movement passive. Earn Gold for PvP knockouts and spend it in the lobby to upgrade the selected fighter. Upgrades unlock that fighter’s abilities.

## Studio and Rojo

Open the **Gear Overdrive!** place (`104543149368227`), run `rojo serve` in this repository, and connect the Studio plugin to `localhost:34872`. The project pins Rojo through Aftman and targets this place ID. Build a local place with `rojo build -o GearOverdrive.rbxlx`.

The place supplies `ServerScriptService.ProfileService`. Rojo owns only the game’s mapped folders in that service and preserves other children. If you build a standalone place file, bring over that existing ProfileService module before playtesting it. Workspace uses Roblox Server Authority. Sky Relay is built at runtime.

## Controls

| Action | Mouse and keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Move the captured mouse. With shift lock off, aim with the cursor and rotate with right drag. | Right stick | Drag the camera |
| Toggle shift lock | Ctrl | — | — |
| Ready the gear weapon | 1 | D-pad left | Slot 1 |
| Ready an ability | 2–4 | D-pad up/right/down | Ability tile |
| Use the readied weapon or ability | Left click | RT | Fire |
| Activate the fighter’s passive | F | LB | Passive tile |
| Open or close move descriptions | E | X | Move Info |
| Return to the lobby | M | Y | Lobby |

Ben’s **Twin Lasers** fire one green beam from each muzzle, for 12.5 total damage when both beams hit. Beatrix’s **Facet Bow** deals 13 damage along a straight server ray. Its arrow and gray air trace are visual effects. The models are Roblox’s [Double Fire Laser Gun](https://www.roblox.com/catalog/183355892/Double-Fire-Laser-Gun) and [Dynamically Lit Bow and Arrow](https://www.roblox.com/catalog/160198008/Dynamically-Lit-Bow-and-Arrow).

For **Tri-Beam Bow**, ready slot 2, hold fire up to five seconds, then release. A full draw deals up to 40 damage per beam. Ben’s **Forward Roll** moves him forward and stops against solid cover. Beatrix’s passive is **Wingstep**, a short forward burst. Ben’s slots 3 and 4 are reserved.

## Character upgrades

Credited PvP KOs pay **50 Gold**. The wallet is shared across fighters, and each fighter begins at **Level 1**. A fighter’s next upgrade costs **100 Gold** for Level 2, **200 Gold** for Level 3, and **300 Gold** for Level 4, where available. Ben’s Level 2 unlocks Tri-Beam Bow. Beatrix unlocks Glass Talon, Spectral Coil, and Prism Wave across Levels 2, 3, and 4. Gold and fighter levels last for the current server session, including returns to the lobby.

## Architecture and saves

- `src/server` owns request validation, player lifecycle, hits, charge timing, cooldowns, progression, replication, and ProfileService integration.
- `src/client` owns input handling, camera, Home and character selection, combat HUD, move descriptions, and visual effects. The client sends intentions and aim direction.
- `src/shared` holds network types, tuning, the roster, gear rig helpers, and the facing and movement simulation. `src/inputs` contains the Input Action System bindings.
- Player attributes replicate UI state when it changes. One-shot effects use a separate RemoteEvent. The server resolves hits against server-simulated positions.
- The ProfileService store is `GearOverdrivePlayer`. Version 2 saves lifetime KO counts by fighter ID, the gold balance, and the last active timestamp. Gold carries over when the player rejoins within 30 minutes. Fighter levels, match KOs, falls, readied moves, charge timers, and cooldowns start fresh on rejoin. The loader migrates versions 0 and 1 and refuses invalid or newer data. Studio uses ProfileService’s in-memory Mock store.

## Playtest

1. **Home and roster.** Start Studio Play. Open Select Character, switch from Ben to Beatrix, and check the preview, stats, and loadout alongside the menu. Return Home and deploy. Press M to return Home.
2. **Camera.** While deployed, open Roblox Settings and lower Mouse Sensitivity. After closing Settings, move the mouse the same distance and confirm the camera turns less. Press Ctrl to release the cursor and use the standard Roblox camera. Press it again to restore the shoulder camera. Use E to open Move Info and browse the hotbar.
3. **Gear and abilities.** Deploy as Ben and check for the Twin Lasers Tool on spawn. Press E then 2 to read the bow description while it’s locked. Close Move Info and try slot 2 at Level 1. Earn 100 Gold, return to Home, and buy Ben’s Level 2 upgrade. Redeploy and ready slot 2, then hold fire until full draw and release. Repeat with a short hold and compare damage. Slot 1 returns to the weapon. Ben’s slots 3 and 4 stay locked.
4. **Passives and cooldowns.** Fire the gear and verify its translucent overlay starts full, drains toward the bottom, and clears when the gear becomes ready. Press F as Ben in a clear lane and again facing solid cover. Watch Ben tuck into a forward roll while movement stops at cover. Try F on Beatrix and check that Wingstep has its own cooldown. F browses the passive description while Move Info is open.
5. **Upgrades.** Try to upgrade at zero Gold and while deployed. Check that Gold and level stay unchanged. Earn Gold, buy Ben’s upgrade, and verify that Beatrix stays at Level 1. Upgrade Beatrix and verify that each purchase only unlocks the corresponding ability.
6. **PvP and rejected requests.** Use **Server & Clients** with two players. Landing both Twin Lasers beams takes 12.5 HP, and a Facet Bow hit takes 13 HP. Both leave the victim free to move. Cover blocks shots. A KO awards the attacker one KO and 50 Gold, and the victim receives one fall. The victim returns to Home automatically after the knockout message. Try firing during a cooldown, starting a charge with the weapon selected, releasing the bow without charging, changing fighter in the arena, sending non-unit aim, or attempting to deploy during the knockout message. Check that rejected attacks do not damage anyone or spend an attack cooldown.
7. **Live save.** In a controlled published test environment, earn more gold than an upgrade costs and buy it. Rejoin within 30 minutes and verify the leftover gold and lifetime KO count. Leave again, wait over 30 minutes, and rejoin to verify the gold expires while lifetime KOs persist. Verify fighter levels start at Level 1 on both rejoins. This check requires live DataStore access.

Both fighters use Roblox Marketplace outfits.
