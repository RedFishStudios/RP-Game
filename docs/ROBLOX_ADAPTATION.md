# Roblox adaptation of the RP Hospitality Training Hub

Source prototype: `Desktop/RP Game/reference/rp-hospitality-hub.html` (single-file web game, outside git).
Goal: an educational Roblox game that makes students want to join Republic Polytechnic's Diploma in Hotel & Leisure Management (R37).

## 1. What the prototype is

A hub with three timed minigames, a shared Gold balance, and a shop.

| Game | Module | Core loop | Session length |
|---|---|---|---|
| Hell's Kitchen | H308 Casual Dining Ops | Dockets arrive. Fire items at 4 stations (2 slots each), pull them in the READY window before they burn, plate onto the selected docket, serve before patience runs out. 2 VIP dockets per shift: ~5x points, and a dropped VIP ends the shift. | 2:30 |
| Serving Customers | H202 + H307 Guest Service | Front-desk queue with 4 guest types: check-in (match type/view/smoking), check-out (nights × rate + extras), routing (pick the department), and "wacky" service-recovery scenarios (best/ok/bad). Graded daily on Satisfaction, Service and Speed. | 3 days × ~75 s |
| Money Machine | H323 Revenue Management | Roulette deals one of 14 real Singapore hotels, then a joke hiring story. Price 7 nights against demand (weekends, events, competitor rate). 2–3 night stays lock rooms at today's price into future nights. Score = RevPAR. | 7 turns, untimed |
| Shop | — | Gold → badge cosmetics and real RP food-stall vouchers (demo codes only). | — |

Every game ends with a "What this trains" panel tying the mechanic to the module. That is the core educational content and must survive the port.

All the content is plain data arrays (`ITEMS`, `MENU`, `VIPS`, `WACKY`, `ROUTES`, `HOTELS`, `EVENTS`, `STORIES`, `SKUS`). They translate almost 1:1 into Luau tables under `src/shared/Content/`.

## 2. Ways to port it

**A. Port it as flat UI.** Rebuild each screen as ScreenGuis. This is fast, but a Roblox game made of menus feels like a website. Roblox players expect to walk around, see other players, and touch things.

**B. Make it a 3D hospitality campus (recommended).** The hub becomes a walkable building. Each game is a real place you walk into: the kitchen, the hotel lobby and front desk, and the revenue office. UI is used only where the job really is a screen: dockets, the pricing panel, score sheets.

| Prototype | Roblox version (B) |
|---|---|
| Hub page with 4 cards | Lobby/atrium styled as an RP hospitality school. Three doors with module "stamps" (H308 etc.), a shop kiosk, and a Grand Slam board. |
| Kitchen clicks | Physical kitchen. Stations (grill, fryer, stove, prep) are parts with ProximityPrompts. Food sits on the station with a progress/colour BillboardGui (cooking → ready glow → smoke when burnt). Carry food to the pass, plate it onto a docket. The docket rail is a SurfaceGui above the pass, and the angry chef is an NPC with chat bubbles. |
| Front-desk queue | NPC guests (R15 rigs) spawn at the door, queue in the lobby with patience bars overhead, and walk up to the counter. Choices happen in a dialogue panel at the desk. Wacky events can be staged for real: a peacock in the lobby, a mascot stuck in the revolving door. |
| Money Machine | Revenue office. The pricing panel stays UI: slider, signals, ledger. A big hotel model outside the window lights up its windows to show tonight's occupancy. Locked stayover rooms glow a different colour, which makes the length-of-stay lesson visible. The roulette becomes a slot-machine UI. |
| Gold pill | Top-bar UI plus `leaderstats`. Saved per player. |
| Shop | Kiosk NPC. The chef hat becomes a real accessory; the golden name tag becomes a BillboardGui over the player's head. |
| "What this trains" modal | End-of-shift report card, plus a short line from an "RP lecturer" NPC. |

## 3. Multiplayer: the big upgrade

The prototype is single-player. Roblox's strength is playing with friends, and a group of friends is exactly how students hear about a polytechnic.

- **Kitchen co-op (best fit).** 1–4 players share a kitchen. Roles appear naturally (one on grill, one plating, one running the pass), and that teaches the real lesson about expediting and communication. Scale docket spawn rate by player count.
- **Front desk.** 1–3 desks in the lobby, one per player, sharing a single queue. Players can see a colleague handling the peacock.
- **Money Machine.** Stays solo, or becomes a light competition: two players price rival hotels on the same week, and the winner has the higher RevPAR.
- Each game runs as an **instance** (one kitchen per party), so strangers don't wreck each other's shifts. Simplest version: several copies of each room in the same place, assigned on entry. Alternative: teleport parties into reserved servers. That needs a published game and more plumbing, so leave it for later.

Recommendation: build everything solo-first, with server-side state per instance, so co-op is a change in player count rather than a rewrite.

## 4. Technical architecture

Follows the repo layout (`src/shared`, `src/server`, `src/client`, synced by Lync).

```
src/shared/
  Content/      Items, Menu, Vips, Chef lines, Guests, Wacky, Hotels, Events, Stories, Shop   (data ported from the prototype)
  Net.luau      RemoteEvent/RemoteFunction definitions
  Config.luau
src/server/
  Economy/      Gold, purchases, Grand Slam, ProfileStore-style DataStore save keyed by UserId
  Kitchen/      shift simulation (slots, dockets, patience, VIPs, scoring)
  FrontDesk/    queue simulation, guest generation, grading
  Revenue/      demand curve (projOcc), cohorts, RevPAR
  Instances/    which players are in which room copy
src/client/
  UI/           HUD, dockets, dialogue panel, pricing panel, report cards, shop
  Controllers/  per-game client views (station visuals, NPC animation, camera)
```

Key rules:

- **The server owns all state and scoring.** The prototype says itself that client-side Gold can be manipulated. The client sends only intents (`FireItem(station, item)`, `PullSlot`, `Plate(docketId)`, `Serve`, `AnswerGuest(choice)`, `OpenNight(price)`). The server checks each one and sends back state. Gold is only ever added by the server at the end of a shift.
- **Timers:** the 100 ms `setInterval` ticks become one server loop per game instance, using `time()` deltas. Cook, hold and patience values stay in the same milliseconds-based units.
- **Persistence:** DataStore keyed by `UserId`: Gold, cosmetics owned, Grand Slam flag, best scores. Keying by UserId is the current best practice and makes "right to be forgotten" deletion requests automatic.
- **Input:** ProximityPrompts for stations, plus the Input Action System (InputContext/InputAction) for any hotkeys. Use `UserInputService.PreferredInput` to switch between phone and PC layouts. Many students will play on phones, so every panel must work by touch: the 8-slot kitchen and the pricing slider especially.
- **Leaderboards:** a global "Best RevPAR" / "Kitchen high score" through an OrderedDataStore keyed by UserId. Roblox's built-in Friends/Global leaderboard tabs need the game published and registered in Creator Hub.
- Engine features to enable in Studio (scripts can't set these): `Workspace.PlayerScriptsUseInputActionSystem`. Server Authority mode isn't needed: this isn't a physics or competitive game, so plain server-validated RemoteEvents are enough.

## 5. Risks and decisions to settle before building

1. **Real-world food vouchers.** This is the biggest open question. Trading in-game currency for real-world goods may conflict with Roblox's rules on prizes and giveaways, and the wording I found was older and unclear. It also needs to link a Roblox account to a real student. Asking for names, student IDs or emails inside the game is not allowed on Roblox. Safer options:
   - Keep the in-game shop to cosmetics only.
   - Run any real voucher offer *outside* Roblox. For example, RP staff at an open-house booth hand out vouchers when a student shows their Grand Slam badge or final report card on screen.
   - Check Roblox's current Terms of Use / Community Standards, or ask Roblox, before promising any real reward.
2. **Real hotel names (Marina Bay Sands, Ritz-Carlton, Raffles…).** The facts are educational, but in a public Roblox game the brand names are trademarks. A brand owner could file a complaint, and Roblox moderates unauthorised brand use. Options: fictionalised hotels "inspired by" each archetype (a heritage icon, a budget mega-hotel, a 37-room boutique), with the real-world fact shown as "Did you know?" trivia. Or get permission. The monogram crests in the prototype already avoid the logos.
3. **"Hell's Kitchen"** is a TV show's title. Rename it, e.g. "The Pass", "Kitchen Rush" or "Chef's Table". The angry-chef character is a generic archetype and is fine.
4. **Republic Polytechnic branding.** The prototype footer says "Not an official Republic Polytechnic product". A game whose purpose is recruiting for RP should be published with RP's approval, especially if it uses the RP name, crest or module codes.
5. **The recruitment call-to-action is missing.** The prototype teaches the modules but never says how to join R37. Add an RP info corner: course overview, the modules behind each game, career paths, intake info. Roblox restricts showing off-platform URLs in-game, so the R37 course page link should go in the experience's approved **Social Links**, and in-game text should just point there.
6. **Content tone.** The VIP and wacky-guest writing is great and should be kept. Check the joke hiring stories for anything RP wouldn't want under its name.

## 6. Suggested build order

1. **Foundation:** lobby greybox, Gold economy with DataStore saving, Content modules ported from the prototype, HUD, and a simple shop with cosmetics only.
2. **Front desk** (smallest 3D build): the counter plus NPC queue. Mostly dialogue logic, a straight port of `SC`. This proves the "walk-in game room" pattern end to end.
3. **Money Machine:** a straight port of `MM` (the demand curve and cohorts are pure logic), pricing UI, and the hotel occupancy-window effect.
4. **Kitchen:** the most 3D work (stations, food models, carrying and plating, chef NPC) and the showcase. Solo first, then co-op.
5. **Polish and recruitment:** Grand Slam, leaderboards, the RP info corner, mobile pass, publish, then set `placeId`/`experienceId` in `default.project.json`.

A vertical slice of steps 1–2 is enough to show stakeholders how it feels before the bigger kitchen build.
