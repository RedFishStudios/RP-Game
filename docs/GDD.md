# RP Hospitality Training Hub
**R37 · Diploma in Hotel & Leisure Management | Roblox production brief 1.0**

## 1. The promise

A guest wants 47 towels. Behind them, a peacock has taken over the lobby. You have seconds to decide what to say. After the shift, a lecturer explains which part of a hotel you just ran.

Give Singapore secondary students a first taste of service recovery, kitchen coordination and commercial judgement. Start with a 3–5 minute job and allow 12–16 minutes for all three including travel. Let players discover R37 through their choices. On each report, show one actual decision, its consequence, a related job and the matching module. Measure interest with anonymous counts of completed shifts followed by visits to the course exhibit. Treat module labels as supplied project copy pending RP review.

## 2. Play, learn, return

Spawn → walk to a module → invite nearby friends or start alone → clock in → play → collect the report and Gold → return to the board, visit the shop or try another job. No minimum group or purchase. A retry starts fresh. Show Gold, current room and a return prompt only. Keep job controls attached to equipment.

|Settlement per participant|Gold|
|---|---|
|Kitchen timer expires|Greater of 40 and team score|
|VIP leaves|Greater of 20 and rounded 40% of team score|
|Front Desk, including closure|Greater of 50 and total team points plus rounded half of final satisfaction|
|Seven nights|Round 520 × mean nightly RevPAR ÷ property base anchor, then clamp to 60–450|
|Grand Slam|500 once when all three results have been recorded, in any order|

Use nearest integer with halves up. A failed shift with a report counts as in the original. Leaving early, observing or never acting gives no reward. Grant full team payout to each active finisher. Track participation from a validated work action. Settle using a unique shift receipt, including the Slam in the same update. Example: 180 points with a VIP loss pays 72. A first sweep with 72, 130 and 260 awards 962 including the bonus.

Persist Gold, three completion stamps, bonus claimed, owned/equipped cosmetics, personal bests and recent settlement receipts by UserId. Save on settlement and purchase, retry transient failures, show pending status and block spending while unavailable. Never replace a failed load with an empty save. Clear held food, queue and hotel week on exit. Board tabs show top ten by kitchen points and desk points per team size, then mean RevPAR per hotel. Rank descending, equal scores share rank. Retain personal best when offline.

### Shared world contract

Origin at inside lower left as seen on entry. X increases right and Z increases into the drawing. Map plan depth to negative Roblox Z. Floor Y is zero. All placements are centres. Use 1 stud ≈ 0.28 m, avatars 5 tall, walls 1 thick and 16 high, 12 × 12 primary openings, minimum 10-wide circulation, counters 3.5 high. Place a 10-wide approach at the bottom of each plan within its marked entrance. Green #7dc242 for actions, gold #f2c14e for rewards, navy text, cream floors. Pair colour with shape and words. Keep collision off for character pairs, trim and route markings.

Start with three copies of each job at 160-stud centre spacing. Reserve one by party ID for a 10-second ready check. The host can start immediately. If full, keep players in the hub with queue position and Cancel. Never join a live round. Return everyone to spawn on release, remove timers and props, reset state before reassignment. On disconnect, drop carried food at the shelf if space allows, otherwise discard without penalty. Stop assigning that desk and requeue its guest with remaining patience. Recalculate future load for remaining players. Close empty instances.

Use ProximityPrompts at 6 studs, line of sight required. E, touch or gamepad X. Tap unless a hold is specified. Show only the closest valid target in the aim cone. Paper and computer controls use 48 px minimum targets, directional focus, A to confirm and B to return. Reserve bottom corners for movement. Keep camera at least 6 studs behind the avatar with wall fade. Server owns instances, random rolls, clocks, availability, answers and rewards. Validate distance, ownership, stage, item and revision before committing once. Run timers from elapsed time with 0.1 s visual refresh. Resolve expiry before late actions. Never trust client payout or price results.

The following walking allowances, multiplayer parameters, placement coordinates and new cosmetic presentation are initial design choices. All economy formulas and content tables follow the supplied prototype except the explicitly replaced real brands and vouchers.

## 3. The atrium

Interior 80 × 64 studs. See plates 01 and 05.

![01 hub floorplan](../../reference/GDD/01_hub_floorplan.png)



![05 hub concept](../../reference/GDD/05_hub_concept.png)




|No.|Stable ID|Centre x,z|Width × depth × height|Function|
|---|---|---|---|---|
|1|HUB-SPAWN-01|40, 6|10 × 6 × 0|Arrival compass facing north|
|2|HUB-KITCHEN-01|14, 63|12 × 2 × 12|H308 • The Pass|
|3|HUB-DESK-01|40, 63|12 × 2 × 12|H202 + H307 • Front Desk|
|4|HUB-OFFICE-01|66, 63|12 × 2 × 12|H323 • Revenue Office|
|5|HUB-SHOP-01|10, 26|14 × 6 × 3.5|Cosmetic display and till|
|6|HUB-KEEPER-01|10, 32|3 × 3 × 5|Shop keeper|
|7|HUB-BOARD-01|70, 29|16 × 2 × 9|Grand Slam and personal records|
|8|HUB-INFO-01|69, 9|18 × 2 × 8|R37 three-panel exhibit|
|9|HUB-TUTOR-01|57, 10|3 × 3 × 5|RP lecturer|
|10|HUB-ISLAND-01|40, 35|16 × 10 × 2|Planted seating island|

Walk around either end of the central planter. The three north arches have a pan, key and rising chart above their module codes. A green trail leads first-time players to reception. The kiosk faces south. Only COS-01 and COS-02 are purchasable. Use plate 10 for staff uniforms, even when a room illustration shows another outfit. The keeper wears a green apron and waves once within eight studs. “That hat adds exactly zero cooking skill.” The lecturer in a navy blazer points at the exhibit. “Enjoyed fixing a guest’s day? Try H202 and H307.”

The info exhibit has three leaves. **Study** covers H308 service timing, H202/H307 guest recovery and H323 pricing. **Careers** connects these to restaurant supervisor, guest relations officer and revenue analyst. **Apply** tells visitors to find R37 in RP’s official course finder, check current qualifications, route and dates, then use the relevant official admissions portal. Collect no student details. Place a return-to-campus marker on each report.


|Object|Prompt|Physical action|Visual response|Sound|
|---|---|---|---|---|
|01|Arrive|Step off compass|Three symbols light|Campus chord|
|02–04|Start solo / Invite|Stand under arch and confirm at sign|Party silhouettes fill|Chime|
|05–06|Try on|Step to display and face keeper|Mirror shows preview|Fabric rustle|
|07|View records|Walk along three board panels|Stamps and ranks flip|Tick|
|08–09|Ask about R37|Face lecturer then turn exhibit leaves|Relevant module glows|Page turn|
|10|Sit|Approach seat edge|Avatar rests|Soft tap|

## 4. The Pass · H308

Interior 48 × 40 studs. See plates 02 and 06.

![02 kitchen floorplan](../../reference/GDD/02_kitchen_floorplan.png)



![06 kitchen concept](../../reference/GDD/06_kitchen_concept.png)




|No.|Stable ID|Centre x,z|Width × depth × height|Function|
|---|---|---|---|---|
|1|KIT-GRILL-01|4, 26|6 × 10 × 3.5|Patty and prawns|
|2|KIT-FRYER-01|4, 12|6 × 10 × 3.5|Fish and fries|
|3|KIT-STOVE-01|44, 26|6 × 10 × 3.5|Chicken, rice and noodles|
|4|KIT-PREP-01|44, 12|6 × 10 × 3.5|Bun and salad|
|5|KIT-PASS-01|24, 29|18 × 5 × 3.5|Dockets above plates and bell|
|6|KIT-SHELF-01|24, 14|10 × 4 × 3.5|Eight shared landing spots|
|7|KIT-CHEF-01|12, 35|3 × 3 × 5|Head chef|
|8|KIT-VIP-01|33, 36|3 × 3 × 5|Visiting diner|
|9|KIT-ENTRY-01|24, 1|12 × 2 × 12|Clock-in threshold|
|10|KIT-HATCH-01|46, 36|4 × 2 × 9|VIP service entrance|

### Shift sequence

Name options are **The Pass**, Service Sprint and Yes, Chef! Use **The Pass** because all four workstations feed the same service counter. The head chef wears a tall white toque and red scarf. He paces from (10,35) to (17,35), shouting “Stations ready. Don't embarrass me.” VIPs enter from the east hatch and face the pass. Their portraits and lines are in §8. Ordinary servers appear as signatures on paper.

1. Clock in, read the first hanging ticket and follow its ingredient icons. Each player has an independent selected ticket. Default to oldest.
2. Face a labelled ingredient bin on the station. Lift one portion and place it in an empty slot. Each station has two slots, A and B across the working face. Slots and bins are shared. Refuse a third cook. A short hand animation finishes the placement.
3. Lift a ready item before its hold expires. Carry one visible item. Run it directly to the pass or leave it in one of eight numbered shelf positions for a teammate. A full shelf rejects deposits. Held and shelved items stop cooking.
4. Place each component on the selected ticket’s plate. Wrong or duplicate food is lost for −5. Reject stale ticket updates without consuming food. Ring the bell only when all icons are checked. A late diner removes the plate.
5. At 150 seconds freeze unresolved normal tickets without penalty. Show score, best combo, VIPs, walkouts, payout and the lesson. A VIP walkout ends the shift immediately.

### Timing and teamwork

Start with one ticket, next after 1.6 s. Base interval starts at 6.8 s and drops 0.14 after each attempt to a 3.4 floor. Multiply intervals by 1.25 / 1.00 / 0.86 / 0.75 for 1–4 cooks after the first follow-up. The solo allowance covers the shelf trip. Skip ordinary spawns at 5 open tickets including VIPs. Original patience is 15 + 4.5 seconds per ingredient. Add 8 seconds per ticket for station travel. Two distinct VIPs arrive at 38 and 90 s, announced 3.5 s early, bypass cap and receive 38 seconds instead of 30. Prioritise their gold ticket for everyone on arrival. Keep ingredient timings in §8. A burnt item blocks its slot until cleared for −3.

Speed is remaining patience divided by initial patience. Normal points = 12 + rounded (10 × speed) + twice the previous streak capped at five. VIP uses 60 and 40 in place of 12 and 10. Increment streak after scoring. Normal expiry costs 6 and resets streak. Floor score at zero. Have two cooks divide the walls, a third run the pass and a fourth relay food. No role locks. Shared mutations are first valid action wins.

**What this trains · H308.** Ask “Which item should start first?” Compare chicken at 5.8 s with rice at 3.4 s. A cook who starts the chicken 2.4 seconds earlier can collect both together. Use the rail for ingredients, caller, patience and plated checks. Use overhead slot rings for heat, READY ticks and burnt crosses. HUD shows time, score, streak and VIP count.


|Object|Prompt|Physical action|Visual response|Sound|
|---|---|---|---|---|
|09|Clock in|Cross line and confirm|First ticket falls|Printer|
|01–04 bins|Take ingredient|Lift raw portion|Food in hand|Rustle|
|01–04 slots|Start cooking|Set down at A or B|Timer ring fills|Sizzle|
|01–04 slots|Collect|Lift cooked portion|Tick disappears|Ding|
|01–04 slots|Clear burnt food|Hold 0.4 s and scrape|Smoke fades, −3|Scrape|
|06|Leave / Take|Move portion between hand and shelf|Slot number changes|Clink|
|05 rail|Select ticket|Face paper and point|Personal outline|Paper flick|
|05 plate|Plate|Set portion down|Check or red −5|Clink or buzz|
|05 bell|Serve|Press brass bell|Ticket tears and points rise|Bell|
|07–08|Hear VIP call|Turn to diner|Gold star and speech bubble|Fanfare|
|09|Return|Walk through door after report|Stamps update|Chime|

## 5. Front Desk · H202 + H307

Interior 64 × 52 studs. See plates 03 and 07.

![03 front desk floorplan](../../reference/GDD/03_front_desk_floorplan.png)



![07 front desk concept](../../reference/GDD/07_front_desk_concept.png)




|No.|Stable ID|Centre x,z|Width × depth × height|Function|
|---|---|---|---|---|
|1|FD-ENTRY-01|32, 1|12 × 2 × 12|Staff entrance|
|2|FD-DESK-01|14, 32|12 × 4 × 3.5|Reception A|
|3|FD-DESK-02|32, 32|12 × 4 × 3.5|Reception B|
|4|FD-DESK-03|50, 32|12 × 4 × 3.5|Reception C|
|5|FD-DOOR-01|1, 11|2 × 10 × 12|Guest arrivals|
|6|FD-LINE-01|16, 16|24 × 4 × 0|Queue floor dots|
|7|FD-EXIT-01|63, 21|2 × 10 × 12|Lift lobby exit|
|8|FD-STAGE-01|49, 10|12 × 8 × 1|Incident display|
|9|FD-GUEST-01|25, 21|3 × 3 × 5|Next guest|
|10|FD-BOARD-01|32, 51|20 × 2 × 8|Day and team satisfaction|

### A day behind the counter

1. Walk up either side of reception to the staff side at Z 37. Claim the centre desk first, then A and C. Start the day when everyone is in place. The four initial guests stand at (25,21), (21,16), (15,16) and (9,16).
2. Ring to call the oldest unassigned guest. Guests enter from the west, follow the dots and approach Z 28 on the assigned desk axis. At 10 studs/s they reach the counter before patience begins. Give the next available desk the oldest ticket, breaking simultaneous claims by desk number. Exit east via Z 21. If blocked for 3 seconds, move to the next free waypoint.
3. Read the guest’s bubble. Hand over a physical key, present the bill, use the desk phone or speak a recovery line. Use shuffled printed options, never show the grade in advance. On resolution show the explanation. Guests leave and the next can be called. A timed-out guest storms out.
4. At closing, stop all timers, clear unresolved cases and print the day sheet. Show the two review quotes, three letter grades and one improvement. After everyone acknowledges or 15 seconds pass, recover 10 satisfaction up to 100 and start the next day. On day three or satisfaction zero issue the final report once.

### Guest generation

Each desk includes a four-key rack on the left, folio centre, phone right and bell at the near edge. Use the four guest rigs shown in plate 10. Give each a random surname from §8.

- **40% check-in**. Suitcase traveller in teal. “Garden view, Deluxe, non-smoking please.” Draw Standard/Deluxe/Suite and City/Garden/Pool uniformly, smoking 20%. Shuffle one correct key with three mismatches, numbers 200–599, random decoy smoking 25%. Reject duplicate numbers. Match all three attributes.
- **15% check-out**. Business guest with card. “Could I check the total?” Pick 1–3 nights, S$120/160/180/220 and S$0/8/12/15 extras. Offer nights × rate + extras, one extra night, and correct less 10 with a floor of 20. For two nights at 160 plus 12, the answer is 332.
- **20% routing**. Visitor with map and yellow shirt. Use the exact routing requests in §8. Only the matching department earns best.
- **25% recovery**. Expressive guest in violet. Shuffle the ten incident cards each morning, draw without replacement then sample freely. Show the corresponding prop on the stage with a desk letter. Concurrent cases use separate miniature platforms. See §8 for graded lines. Wrong routine answers count as bad.

### Grading and lesson

Keep 75 / 67 / 59 seconds for the three days. Day clock runs through service. Only start it when the first guest reaches a desk. Patience per active guest is 24 / 20 / 16 seconds plus six for recovery. Exclude queue time and walking from handling time. Start with 4 / 5 / 6 guests for 1 / 2 / 3 desks. Keep at most 5 / 6 / 7 including active guests. After an answer replace with 90% probability, after timeout always replace. Refill to at least one per staffed desk when low. This fixes the prototype’s empty queue. Team shares one 100-point satisfaction bar. Extra desks increase throughput and concurrent exposure.

Best gives 10 points and +3 satisfaction. OK gives 4 and −3. Bad gives 1 and −13. Timeout gives 0 and −13, counts as bad and uses full patience in the average. Clamp satisfaction to 0–100. Keep daily points separate and add each day just once. Daily S/A/B/C cutoffs are 90/75/55/35 for satisfaction and 85/70/50/30 for rounded percentage best of all resolved cases. Speed requires average seconds strictly below 6/9/12/16. Lower performance gets D. If nobody was served, show ungraded speed and zero service. Good review plus neutral when service and satisfaction are B or higher, otherwise poor plus neutral.

**What this trains · H202 + H307.** Show how quickly a careless answer erases four good interactions. Recap one missed preference or policy with its better response. Keep day, time and satisfaction on the wall, patience over the active guest, all options on real papers or in speech bubbles.


|Object|Prompt|Physical action|Visual response|Sound|
|---|---|---|---|---|
|01, 02–04|Take desk|Walk behind counter|Desk letter lights|Click|
|02–04 bell|Next guest|Tap bell|Guest follows route|Ding|
|02–04 rack|Give key|Lift matching key, hand over|Guest nods or frowns|Jingle|
|02–04 bill|Present total|Point at printed total and pass bill|Receipt stamps|Printer|
|02–04 phone|Transfer|Lift receiver and select department|Connection light|Phone trill|
|08–09|Respond|Face guest and choose spoken line|Prop resolves, reason appears|Voice reaction|
|05–07|Automatic|Watch queue advance|Dots fill then clear|Footsteps|
|10|Read report|Lift printed sheet|Grades and reviews|Page turn|
|01|Return|Walk out after settlement|Campus loads|Chime|

## 6. Revenue Office · H323

Interior 40 × 36 studs. See plates 04 and 08.

![04 revenue office floorplan](../../reference/GDD/04_revenue_office_floorplan.png)



![08 revenue office concept](../../reference/GDD/08_revenue_office_concept.png)




|No.|Stable ID|Centre x,z|Width × depth × height|Function|
|---|---|---|---|---|
|1|REV-ENTRY-01|20, 1|12 × 2 × 12|Office entrance|
|2|REV-REEL-01|5, 23|6 × 4 × 7|Hotel assignment drum|
|3|REV-FILE-01|5, 10|6 × 4 × 3.5|Hiring letter and hotel card|
|4|REV-DESK-01|20, 22|12 × 5 × 3.5|Computer and ledger|
|5|REV-SEAT-01|20, 17|4 × 4 × 3|Operator chair|
|6|REV-MODEL-01|20, 33|20 × 4 × 11|Window and occupancy model|
|7|REV-CAL-01|35, 23|7 × 2 × 6|Event calendar|
|8|REV-TUTOR-01|33, 28|3 × 3 × 5|Visiting lecturer|

### One manager, seven decisions

Plate 08 illustrates the colour treatment. Build exactly 100 windows and a Friday-first calendar as specified below. Keep the left folder locked until the hotel has been drawn.

1. Pull the assignment drum lever. It settles on one of 14 equally likely fictional hotels. Inspect the folder, draw one hiring story uniformly and replace {H} with the assigned name. Keep the same property for the week.
2. Sit at the terminal. The lecturer points towards the building model. “Those blue rooms already have guests. What can you still sell?” Read the Friday–Thursday calendar. Friday and Saturday are peaks. Place one random major event Monday–Wednesday and, with 60% probability, the sale on one random Friday–Sunday.
3. Adjust tonight’s S$ price within §8 limits. Start at 90% of base anchor rounded to five then snap to nearest legal step from minimum. Step 25 if maximum exceeds 1,200, otherwise 5. Retain last setting. Show event, competitor average, stayovers, sellable rooms and projected pickup of remaining inventory. Allow slider, touch +/− and D-pad.
4. Hold Open Night for 0.4 seconds. Commit once. Gold windows light for new sales, blue locked windows for carryovers, unlit for vacancies. Use a 10 × 10 proportional model and exact ledger counts. Read the latest row before opening the next night. No time limit, no reroll or early failure.
5. After Thursday, print property, seven-night revenue, average RevPAR and Gold. The lecturer links the largest lock-in to a prior rate. Stand and walk back to campus.

### Demand and stayovers

Let A be base anchor multiplied by 1.22 at peak and by tonight’s event factor. Draw competitor C once per night as rounded A × uniform 0.85–1.15. For rate P, projected share is 1 ÷ (1 + exp((P − A) ÷ (0.22 × A))). Multiply by 1 + (C − P) ÷ (4 × A), limiting the adjustment to ±0.12. Clamp final share to 0–1. Changing price must never redraw C.

Sell rounded available rooms × share × uniform 0.92–1.08, rounding only the final product. Clamp to available inventory. Revenue = new sales × P plus each continuing group’s rooms × original booked rate. Divide by total rooms for nightly RevPAR. Keep full precision until display. Advance existing groups by one night and remove expired stays. Of new sales, round 15% into three-night stays if two future nights remain and 30% into two-night stays if one remains. Cap two-night count at the remaining sales. Others check out tomorrow. No carry beyond Thursday.

**What this trains · H323.** Example with 37 rooms, 10 already locked at S$200 and 20 new at S$300. Revenue is S$8,000 and RevPAR is S$216.22. The manager can only reprice the 27 unsold rooms. On event nights with over 30% locked, display the average locked rate and discuss minimum stays. Otherwise ask about raising price above 95% projected pickup, flag dark rooms below 42%, or praise balance. The physical model and ledger must agree within one window.


|Object|Prompt|Physical action|Visual response|Sound|
|---|---|---|---|---|
|02|Draw hotel|Pull lever|Crest settles|Reel ticks|
|03|Read offer|Lift letter|Story and property details|Paper flick|
|07|Inspect week|Face wall|Event dates highlighted|Tick|
|04–05|Sit and price|Sit, adjust dial|Forecast changes|Dial|
|04|Open night|Hold confirm|Sales and ledger update|Till|
|06|Inspect stays|Look up at model|Lit and locked windows|Soft hum|
|08|Review week|Approach lecturer|Report and takeaway|Page turn|
|01|Return|Cross threshold|Stamp lights|Chime|

## 7. Cosmetics kiosk

Walk to the mirror. Preview one object at a time, hold Buy for 0.6 s at the till, then equip at its stand. Show price, current balance and resulting balance before purchase. Reject insufficient funds with the exact shortfall. Duplicate purchases become Equip. Keep both slots independent. No cash value, redemptions or gameplay boosts.


|ID|Item|Gold|Appearance|
|---|---|---|---|
|COS-01|Chef’s Hat Badge|300|Pleated white accessory with green band above the head. Purely for intimidation.|
|COS-02|Golden Name Tag|600|Brushed gold plate above display name with dark lettering. Guests will assume you’re management.|

## 8. Content library

### Food and dockets

![09 kitchen sheet](../../reference/GDD/09_kitchen_sheet.png)



Use plate 09. Each item has RAW, COOK, READY and BURNT variants. Prep uses wilt instead of literal flames. Times are seconds. Station IDs end in -01.

|ID|Portion|Station|Cook|Ready window|
|---|---|---|---|---|
|FOOD-01|Patty|KIT-GRILL-01|5.0|5.0|
|FOOD-02|Prawns|KIT-GRILL-01|3.2|3.2|
|FOOD-03|Toast Bun|KIT-PREP-01|2.4|6.5|
|FOOD-04|Side Salad|KIT-PREP-01|2.8|7.0|
|FOOD-05|Battered Fish|KIT-FRYER-01|5.2|4.2|
|FOOD-06|Fries|KIT-FRYER-01|3.8|4.6|
|FOOD-07|Poached Chicken|KIT-STOVE-01|5.8|5.0|
|FOOD-08|Fragrant Rice|KIT-STOVE-01|3.4|7.0|
|FOOD-09|Noodles|KIT-STOVE-01|4.3|4.8|


|ID|Dish|One each|
|---|---|---|
|DISH-01|RP Burger|FOOD-01, FOOD-03|
|DISH-02|Fish & Chips|FOOD-05, FOOD-06|
|DISH-03|Chicken Rice|FOOD-07, FOOD-08|
|DISH-04|Mee Goreng|FOOD-09, FOOD-02|
|DISH-05|Deluxe Burger Set|FOOD-01, FOOD-03, FOOD-06|
|DISH-06|Prawn Noodle Combo|FOOD-09, FOOD-02, FOOD-04|

A carried portion is always one item. Complete dishes shown on trays in the concept are presentation examples at handoff.

Server signatures · SRV-01 Aisyah, SRV-02 Marcus, SRV-03 Priya, SRV-04 Jun Jie, SRV-05 Siti, SRV-06 Dinesh, SRV-07 Mei Ling, SRV-08 Hafiz

|Chef trigger|Alternating lines|
|---|---|
|burn|"That is CHARCOAL, not dinner. Again!" / "You have invented a new element: Burnt-onium." / "The smoke alarm is judging you. So am I."|
|waste|"READ the docket! That is not on the ticket!" / "We do not freestyle in my kitchen!"|
|walk|"Table just walked. My heart walked with them." / "They left! LEFT! Do you know what that does to me?!"|
|good|"Finally. Beautiful. Do NOT get cocky." / "Yes! That is how we plate at RP!" / "Adequate. Which, from me, is a medal."|
|full|"Station is FULL. Eyes up, chef!"|

### VIP casting

![10 npc sheet](../../reference/GDD/10_npc_sheet.png)



KIT-VIP-01 is the visit position. VIP-01 to 10 are the actors. Use the first three portraits on plate 10 as references. Remaining signature props in order are a phone, dark glasses, film slate, rival toque, headphones, space helmet and top hat.

|ID|Visitor and role|Order|Call|After service|
|---|---|---|---|---|
|VIP-01|Sherman "The Anvil" Osei · Heavyweight Boxing Champion|FOOD-01, FOOD-03, FOOD-06|The champ wants the works. Don't make him wait.|"Champ says it hits harder than he does. Highest praise there is."|
|VIP-02|Nova Lin · Pop Superstar · Supernova World Tour|FOOD-05, FOOD-04, FOOD-08|Her rider says: fresh, fast, flawless.|"She just posted the plate to 90 million followers. We are SO famous."|
|VIP-03|Zico "Airtime" Mendes · Basketball League MVP|FOOD-07, FOOD-08, FOOD-06|Game in three hours. Fuel the MVP.|"MVP is fuelled. If he drops 40 tonight, that was US."|
|VIP-04|Auntie Rosalind · Food Critic · 2.3M followers|FOOD-09, FOOD-02, FOOD-04|She is filming EVERYTHING.|"She said — quote — NOT BAD. From her, that is a standing ovation."|
|VIP-05|The Phantom Inspector · Rumoured Michelin Scout|FOOD-05, FOOD-06, FOOD-04|Could be nobody. Could be THE guy.|"He nodded. TWICE. Start ironing your whites."|
|VIP-06|Dex Marlow · Action Movie Megastar|FOOD-01, FOOD-03, FOOD-04|Filming at Marina Bay. He eats between explosions.|"He finished it in one take. Absolute professional."|
|VIP-07|Chef Marguerite Bo · 3-Michelin-Star Rival Chef|FOOD-02, FOOD-08, FOOD-04|If it is not perfect she will open a restaurant next door out of spite.|"She said nothing at all. From a rival chef, silence is a medal."|
|VIP-08|DJ Vortexx · Festival Headliner|FOOD-09, FOOD-07, FOOD-06|Soundcheck in 40 minutes. Carbs. NOW.|"He is dedicating tonight's big drop to this kitchen."|
|VIP-09|Capt. Faridah Reyes · Astronaut · Landed Yesterday|FOOD-07, FOOD-08, FOOD-04|Her first real meal since orbit. NO pressure.|"She says it beats space food by 400 kilometres."|
|VIP-10|Sir Reginald Plum · Eccentric Billionaire|FOOD-05, FOOD-08, FOOD-02|He tips in gold bars. Allegedly.|"He tipped the pass a small yacht. We are keeping it."|

### Reception

FD-GUEST-01 marks the queue head. Cast GUEST-01 check-in, GUEST-02 checkout, GUEST-03 routing and GUEST-04 recovery. Random Mr/Ms surname pool: Tan, Lim, Lee, Wong, Kumar, Rahman, Chen, Siti, Goh, Ng, Devi, Farhan, Ong, Ismail.

|ID|Request|Choices|Best|
|---|---|---|---|
|CALL-01|Can I get extra towels sent up to my room?|Housekeeping / Engineering / Concierge|Housekeeping|
|CALL-02|The aircon in 812 sounds like a dying robot.|Housekeeping / Engineering / Front Office|Engineering|
|CALL-03|Book me a chilli crab dinner somewhere good tonight?|Concierge / Housekeeping / Engineering|Concierge|
|CALL-04|I'd like a late check-out tomorrow, is that possible?|Front Office / Engineering / Concierge|Front Office|

#### CASE-01 · Code Durian

Front office — we've had a durian report from Room 707. The corridor smells… assertive.

|Response|Grade|Coaching|
|---|---|---|
|Politely explain the no-durian policy and offer to store it chilled at the bell desk|best|Enforce policy without confiscating guest property — offer an alternative.|
|Confiscate it and bin it immediately|bad|It's the guest's property — binning it guarantees a complaint.|
|Pretend you smell nothing|bad|Ignoring a policy breach just moves the complaint to the next 10 guests.|

#### CASE-02 · The Influencer

"Hi, I have 12k followers. Upgrade me to the suite for free and I'll post about it. Exposure!"

|Response|Grade|Coaching|
|---|---|---|
|Decline warmly, offer the standard welcome amenity within policy|best|Rate integrity and fairness — perks follow policy, not pressure.|
|Hand over the suite — free marketing!|bad|You just gave away your highest-rated room and taught everyone to ask.|
|Ask them to prove their follower count first|ok|Not rude, but you've turned the desk into a negotiation.|

#### CASE-03 · Lobby Peacock

A peacock has strolled in through the main doors and is admiring itself in the lift mirror.

|Response|Grade|Coaching|
|---|---|---|
|Calmly cordon the area, call security/facilities, reassure nearby guests|best|Safety first, drama minimised, guests informed.|
|Chase it out with a mop|bad|Now there is a peacock INCIDENT and it's on three guests' phones.|
|Leave it — honestly, it matches the décor|ok|Funny, but an unmanaged animal in the lobby is a liability.|

#### CASE-04 · The Underwater Room

"I booked your UNDERWATER ROOM. I saw it online. Where is my underwater room?"

|Response|Grade|Coaching|
|---|---|---|
|Apologise for the confusion, check their booking, offer the pool-view room plus a small perk|best|Classic service recovery: acknowledge, verify, offer a real alternative.|
|"We have never had an underwater room. You are mistaken."|bad|You may be right, but you just made the guest feel stupid.|
|Silently upgrade them to the Presidential Suite|ok|Over-compensation calms one guest but costs revenue and sets precedent.|

#### CASE-05 · The Negotiator

An auntie leans in: "Best price. Come on. Best price for auntie. I pay cash."

|Response|Grade|Coaching|
|---|---|---|
|Hold the rate but offer value: breakfast add-on or late checkout within policy|best|Protect rate parity; add value instead of discounting.|
|Give 50% off so the queue keeps moving|bad|Congratulations, every future guest is now auntie's group chat.|
|Call the duty manager immediately|ok|Escalation is fine, but the desk should attempt resolution first.|

#### CASE-06 · Button Gremlin

A kid pressed EVERY lift button. A VIP is now stopping on all 30 floors and radiating fury.

|Response|Grade|Coaching|
|---|---|---|
|Apologise, escort the VIP via the service lift, comp a coffee|best|Fix the experience for the affected guest, fast and personally.|
|Publicly scold the child|bad|Now two families are upset and you're the villain in the story.|
|Apologise from the desk and hope|ok|Acknowledgement without action is only half a recovery.|

#### CASE-07 · Koi Pond Keycard

"Sooo… my keycard is at the bottom of your koi pond. The fish seem happy about it."

|Response|Grade|Coaching|
|---|---|---|
|Verify ID against the booking, issue a new key, deactivate the old one|best|Key security 101: verify identity, kill the lost credential.|
|Hand over a new key straight away, no checks|bad|Anyone can claim any room — that's a security breach, not service.|
|Check their booking name only, then issue the key|ok|Partial verification; ID check is the standard.|

#### CASE-08 · Mascot Down

The event mascot — a giant merlion — is wedged in the revolving door. Photos are being taken.

|Response|Grade|Coaching|
|---|---|---|
|Stop the door, assist them out, call engineering, keep the entrance clear|best|Person first, equipment second, crowd managed.|
|Push the door harder|bad|You are now crushing a merlion in front of witnesses.|
|Wait — it'll sort itself out|ok|It might, but an blocked entrance is a safety issue.|

#### CASE-09 · Towel Baron

"I need 47 extra towels. Do not ask why. Okay you can ask why. It's for a fort."

|Response|Grade|Coaching|
|---|---|---|
|Send 4 now with a smile, flag the unusual request to housekeeping|best|Accommodate reasonably, keep control of inventory, log the oddity.|
|Send all 47 towels|ok|Generous! Also, housekeeping now hates you.|
|Refuse outright|bad|A flat no with no alternative is a guaranteed bad review.|

#### CASE-10 · Double Booking?

Two different guests, both insisting: "The booking is under Tan Wei Ming." They are glaring at each other.

|Response|Grade|Coaching|
|---|---|---|
|Stay calm, verify ID and booking reference for both, resolve on the record|best|Facts before judgement — verify, don't guess.|
|First come, first served — next!|bad|You may have just given a room to the wrong Tan Wei Ming.|
|Give them both rooms on the house|bad|That's two rooms of revenue gone to avoid one awkward minute.|


|Review|Pool|
|---|---|
|Good|"Checked in faster than my kopi order. ⭐⭐⭐⭐⭐" / "They handled the peacock situation with the grace of diplomats." / "I felt SEEN. And also efficiently processed."|
|Neutral|"Decent, but I could hear the queue growing behind me." / "Service was fine lah. Just fine."|
|Poor|"I aged one full year in that queue. ⭐" / "They gave my room to a different Tan Wei Ming." / "The front desk panicked more than the mascot in the door."|

### Singapore hotel deck

All hotels and anecdotes are fictional. Did you know cards use calculations from the game, so they can be shown without real property branding. Prices are S$ per night. Use abstract two-letter crests.

|ID|Hotel|Archetype|Rooms|Range|Anchor|Backstory|Did you know?|
|---|---|---|---|---|---|---|---|
|HOTEL-01|Straits Spectacle|Integrated Resort|1850|300–1500|650|Two waterfront towers share a theatre. The curtain call empties straight into reception.|At the base rate a full house earns S$1,202,500.|
|HOTEL-02|Banyan Arcade|Heritage Icon|115|600–2500|1100|The doorman remembers every guest since the reopening. Nobody has dared test him.|One room represents 0.87% of inventory.|
|HOTEL-03|Meridian Central|Upscale City|1252|180–900|380|A tower above the trains hosts entire sales teams on Mondays.|At the base rate a full house earns S$475,760.|
|HOTEL-04|Quay & Column|Heritage Luxury|400|220–950|430|An old mail hall now delivers breakfast instead of parcels.|One room represents 0.25% of inventory.|
|HOTEL-05|Orchid Steps|Luxury Garden|792|220–1000|420|A hill garden grew around the original wedding pavilion.|At the base rate a full house earns S$332,640.|
|HOTEL-06|Gallery Eight|Luxury|608|250–1000|450|An art dealer bought a hotel to find wall space for her collection.|One room represents 0.16% of inventory.|
|HOTEL-07|Tideglass|Upscale|790|180–800|360|Sailing crews return every season for the harbour views.|At the base rate a full house earns S$284,400.|
|HOTEL-08|Lantern Walk|Upscale|512|180–800|350|Families check in for the toy library and occasionally see the city.|One room represents 0.20% of inventory.|
|HOTEL-09|Fort Canopy|Heritage Boutique|233|160–700|300|An old hillside lodge built a ballroom around a rain tree.|At the base rate a full house earns S$69,900.|
|HOTEL-10|Sundial Cay|Ultra-Luxury Resort|112|500–3000|950|A launch brings honeymooners to a very quiet stretch of beach.|One room represents 0.89% of inventory.|
|HOTEL-11|Fern Cascade|Eco Design|367|170–750|330|A gardener turned the car ramps into six terraced gardens.|At the base rate a full house earns S$121,110.|
|HOTEL-12|Little Porcelain|Boutique Heritage|37|200–900|400|A row of pottery workshops became 37 individually tiled rooms.|One room represents 2.70% of inventory.|
|HOTEL-13|Mango Junction|Budget Mega|1500|60–300|130|Coach tours arrive in waves. The breakfast team counts rice by the sack.|At the base rate a full house earns S$195,000.|
|HOTEL-14|Pocket Circuit|Smart Micro|610|80–380|165|A robotics club built compact rooms. The lift still outranks the delivery bot.|One room represents 0.16% of inventory.|


|ID|Event|Multiplier|
|---|---|---|
|EV-01|F1 Night Race 🏎️|1.9|
|EV-02|MICE Mega-Convention 🧑‍💼|1.6|
|EV-03|Concert at the Stadium 🎤|1.55|
|EV-04|Great Singapore Sale 🛍️|1.3|


|ID|Hiring story|Letter|
|---|---|---|
|JOB-01|THE PARK BENCH PROMOTION|You were asleep on the bench outside {H} when the General Manager spotted you re-organising a queue of pigeons by height. 'Finally,' she whispered, 'someone who understands capacity management.' You were hired before you were fully awake.|
|JOB-02|MISTAKEN IDENTITY|Everyone at {H} believes you are the legendary revenue wizard from Zurich. You are not. The wizard missed his connecting flight, and you happened to be standing near a rolling suitcase looking confident. It is far too late to correct anyone now.|
|JOB-03|THE LIFT PITCH|You got stuck in a lift at {H} with the owner for 43 minutes. To fill the silence, you began pricing imaginary rooms out loud. When the doors finally opened she handed you a lanyard and said, 'Don't make it weird.'|
|JOB-04|THE KOPI INCIDENT|At a hawker centre you corrected the GM of {H}'s coffee order — 'kopi C kosong peng, not kopi O' — with such quiet authority that he decided, on the spot, that you should control the price of everything he owns.|
|JOB-05|THE PREVIOUS GUY|The last revenue manager of {H} stood up mid-shift, announced he was becoming a durian farmer, and was never seen again. You were only there delivering bubble tea. The lanyard was still warm when they put it on you.|
|JOB-06|WON AT MAHJONG|Your auntie won 'one (1) week of employment at {H}' from the hotel's director during an extremely intense mahjong session. She doesn't want it. Congratulations — it's yours now. Do not shame the family.|
|JOB-07|THE COMPLAINT LETTER|You once mailed {H} a 14-page letter titled 'Your Pricing Makes No Sense: A Study'. Legal wanted it destroyed. The CEO had it framed, tracked you down, and said: 'Fine. YOU do it, then.'|
|JOB-08|THE FORTUNE TELLER|A fortune teller on Waterloo Street told the owner of {H} to hire the next person who walked past holding an umbrella on a sunny day. You were shielding your bak kwa from the birds. Destiny remains undefeated.|
|JOB-09|THE KARAOKE CLAUSE|The GM of {H} heard your 1 a.m. KTV rendition of 'My Way' and wept openly. 'Anyone who commits like THAT,' he declared, 'can commit to RevPAR.' HR is still trying to locate the paperwork for this decision.|
|JOB-10|THE WEDDING CRASHER|You crashed a wedding dinner at {H}, and when two tables got double-booked you re-seated 400 guests in nine minutes flat. The bride cried. The GM cried. You have a job now.|
|JOB-11|AUTOCORRECT|You applied online to water the lobby plants at {H}. The form autocorrected 'plant care' to 'price care'. Three interviews later, nobody has noticed, and honestly it feels too late to say anything.|
|JOB-12|THE CAT DECIDED|{H} has a resident cat that ignores everyone. It sat on your lap for two full hours. Management takes this extremely seriously — the cat outranks HR. Welcome aboard.|

## 9. Sound and visual cues

Use local 3D audio within 28 studs. Duck loops by 6 dB during calls. Provide mute and reduced motion. Use captions for all calls.

|Cue|Sound|Visual|
|---|---|---|
|FX-01|Campus chord|Spawn compass lights|
|FX-02|Chime|Door or return stamp glows|
|FX-03|Fabric rustle|Mirror outfit changes|
|FX-04|Tick|Board or calendar flips|
|FX-05|Page turn|Report unfolds|
|FX-06|Soft tap|Seat settles|
|FX-07|Printer|Paper ticket or bill slides out|
|FX-08|Rustle|Ingredient attaches to hand|
|FX-09|Sizzle|Steam over active heat|
|FX-10|Ding|Ready tick or desk letter pulses|
|FX-11|Scrape|Burn smoke clears|
|FX-12|Clink|Plate or shelf gains portion|
|FX-13|Paper flick|Outline selected document|
|FX-14|Buzz|Incorrect item crosses out|
|FX-15|Bell|Completed ticket lifts|
|FX-16|Fanfare|VIP star flashes twice|
|FX-17|Click|Desk lamp turns on|
|FX-18|Jingle|Key moves into guest hand|
|FX-19|Phone trill|Department lamp blinks|
|FX-20|Voice reaction|Guest expression changes|
|FX-21|Footsteps|Queue advances|
|FX-22|Reel ticks|Crest wheel slows|
|FX-23|Dial|Projected bar animates|
|FX-24|Till|Ledger adds row or purchase confirms|
|FX-25|Soft hum|Windows fill|
|FX-26|Low crackle|Grey smoke and burnt cross|
|FX-27|Clock pulse|Patience below 30%, triangle warning|
|FX-28|Low slide|Walkout and broken streak|
|FX-29|Three-note flourish|Grand Slam stamps join|

## 10. Asset register

Every numbered placement in §§3–6 is a model root. Repeated copies inherit these IDs under a unique room folder. Child IDs append the listed suffix to the parent. Use the same lecturer rig in both rooms.

|Root family|Geometry|Children and variants|
|---|---|---|
|HUB-SPAWN-01|simple parts|Arrival compass facing north|
|HUB-KITCHEN-01|simple parts|H308 • The Pass|
|HUB-DESK-01|simple parts|H202 + H307 • Front Desk|
|HUB-OFFICE-01|simple parts|H323 • Revenue Office|
|HUB-SHOP-01|simple parts|Cosmetic display and till|
|HUB-KEEPER-01|needs a mesh|Shop keeper|
|HUB-BOARD-01|simple parts|Grand Slam and personal records|
|HUB-INFO-01|simple parts|R37 three-panel exhibit|
|HUB-TUTOR-01|needs a mesh|RP lecturer|
|HUB-ISLAND-01|simple parts|Planted seating island|
|KIT-GRILL-01|simple parts|Patty and prawns|
|KIT-FRYER-01|simple parts|Fish and fries|
|KIT-STOVE-01|simple parts|Chicken, rice and noodles|
|KIT-PREP-01|simple parts|Bun and salad|
|KIT-PASS-01|simple parts|Dockets above plates and bell|
|KIT-SHELF-01|simple parts|Eight shared landing spots|
|KIT-CHEF-01|needs a mesh|Head chef|
|KIT-VIP-01|needs a mesh|Visiting diner|
|KIT-ENTRY-01|simple parts|Clock-in threshold|
|KIT-HATCH-01|simple parts|VIP service entrance|
|FD-ENTRY-01|simple parts|Staff entrance|
|FD-DESK-01|simple parts|Reception A|
|FD-DESK-02|simple parts|Reception B|
|FD-DESK-03|simple parts|Reception C|
|FD-DOOR-01|simple parts|Guest arrivals|
|FD-LINE-01|simple parts|Queue floor dots|
|FD-EXIT-01|simple parts|Lift lobby exit|
|FD-STAGE-01|simple parts|Incident display|
|FD-GUEST-01|needs a mesh|Next guest|
|FD-BOARD-01|simple parts|Day and team satisfaction|
|REV-ENTRY-01|simple parts|Office entrance|
|REV-REEL-01|simple parts|Hotel assignment drum|
|REV-FILE-01|simple parts|Hiring letter and hotel card|
|REV-DESK-01|simple parts|Computer and ledger|
|REV-SEAT-01|simple parts|Operator chair|
|REV-MODEL-01|simple parts|Window and occupancy model|
|REV-CAL-01|simple parts|Event calendar|
|REV-TUTOR-01|needs a mesh|Visiting lecturer|


|Asset IDs|Geometry|Required pieces|
|---|---|---|
|SHELL-01 per room|simple parts|Floor, wall panels, door trim, ceiling, light strips, skirting and signage|
|HUB-TRIM-01|simple parts|Three arch icons, seat, planter, leaves, display stands, mirror, till, course leaves and stamps|
|KIT station BIN-01 to 03, SLOT-A/B|simple parts|Labelled tubs, grate, fry baskets, stove pots, cutting mats, status rings and tongs|
|KIT-PASS-01 RAIL, BELL, PLATE-01 to 07|simple parts|Paper clips, tickets, ceramic circles, brass bell and pickup edge|
|KIT-SHELF-01 PAD-01 to 08|simple parts|Two rows of four trays|
|FOOD-01 to 09|needs a mesh|Nine silhouettes, four material states each, reuse for plated recipes|
|FD desk KEY-01 to 04, FOLIO, PHONE, BELL|simple parts|Colour key rack, bill, receiver, bell, lamp and printer|
|GUEST-01 to 04, VIP-01 to 10|needs a mesh|Shared block rig, face decals, modular hair and clothing, individual props from §8 and plate 10|
|CASE-01 to 10 in order|simple parts|Durian, phone, peacock, fish bowl, handbag, lift buttons, koi pond and key, lion mascot at revolving door, towel stack, twin keycards|
|REV-DESK-01 PC, BOOK|simple parts|Monitor, keyboard, rate knob and ledger|
|REV-MODEL-01 WIN-001 to 100|simple parts|Facade, pane grid, lock marks, three light states|
|REV-REEL-01 DRUM and ARM|simple parts|Wheel, lever and 14 crest cards|
|REV-FILE-01 PAPER|simple parts|Folder and letter|
|COS-01|needs a mesh|Pleated chef hat|
|COS-02|simple parts|Gold nameplate|

## 11. Build order and acceptance

**Claude handoff.** Open the existing Roblox project and inspect its sync mapping first. Use the shared content, server simulation and client presentation separation described here. Start with milestone 1. Preserve unrelated work. Use plates 01–04 for placement and 05–10 for appearance. Numbers in drawings map to the table in that room. Dimensions and IDs in the tables take precedence over perspective. Keep all 3D tasks playable with touch.

1. **Hub + Front Desk demo.** Build the atrium, reception and return path. Mark other doors as coming soon. Start solo with a guaranteed check-in in the tutorial. Finish a three-day run with all four guest types, ten cases and an itemised report. Test two desks claiming one guest simultaneously, a timeout, closure at zero and a phone-sized screen. Verify 100 points and 80 satisfaction yield 140 Gold.
2. **Persistence and party copies.** Add receipts, stamps, shop, records and room reservations. Test two simultaneous parties, disconnects, duplicate confirmations and a failed save. Verify another party cannot affect this queue.
3. **Kitchen.** Build a single two-slot grill first. Verify ready, burn, carry and handoff. Add all nine items, six dishes, VIPs and four players. Test last-second bell, two cooks taking one item and VIP failure. Half patience with two previous successes pays 21 ordinary or 84 VIP points.
4. **Revenue.** Test the 37-room example, last two nights, sellout, price limits and repeat confirmation. Force all event combinations. At mean RevPAR 200 and base 400 award 260.
5. **Full campus.** Complete three activities in different orders, rejoin and confirm one bonus. Check collision, contrast, keyboard, touch and gamepad. Run five solo and five group sessions. Record time to first action, VIP misses and unassisted explanation of stayovers. If fewer than four of five beginners understand a task, revise that room’s first prompt before adding content.

## 12. Questions before release

- Which module titles, course copy and branding has RP approved? Keep the build labelled student prototype until confirmed.
- Should public rankings reset per open house? Default to lifetime per category.
- Do larger teams earn too much Gold per minute? Compare team sizes before changing payouts.
- Can the target school devices sustain nine active rooms? Begin with the specified copies and profile before expanding.
- Should the third-person camera stay behind the player while pricing? Start seated with a legible close-up and an unobstructed view of the window.

