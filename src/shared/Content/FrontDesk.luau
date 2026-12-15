--!strict
-- Front Desk (H202 + H307) content. Source: docs/GDD.md §5 and §8 (ported from the web prototype).

export type Grade = "best" | "ok" | "bad"

export type Route = {
	id: string,
	q: string,
	opts: { string },
	right: string,
}

export type CaseOption = { t: string, q: Grade, why: string }

export type Case = {
	id: string,
	tag: string,
	emo: string,
	say: string,
	prop: string, -- what appears on the incident stage
	opts: { CaseOption },
}

local FrontDesk = {}

FrontDesk.Surnames = {
	"Tan",
	"Lim",
	"Lee",
	"Wong",
	"Kumar",
	"Rahman",
	"Chen",
	"Siti",
	"Goh",
	"Ng",
	"Devi",
	"Farhan",
	"Ong",
	"Ismail",
}

FrontDesk.RoomTypes = { "Standard", "Deluxe", "Suite" }
FrontDesk.Views = { "City", "Garden", "Pool" }

FrontDesk.CheckoutRates = { 120, 160, 180, 220 }
FrontDesk.CheckoutExtras = { 0, 8, 12, 15 }

FrontDesk.Routes = {
	{
		id = "CALL-01",
		q = "Can I get extra towels sent up to my room?",
		opts = { "Housekeeping", "Engineering", "Concierge" },
		right = "Housekeeping",
	},
	{
		id = "CALL-02",
		q = "The aircon in 812 sounds like a dying robot.",
		opts = { "Housekeeping", "Engineering", "Front Office" },
		right = "Engineering",
	},
	{
		id = "CALL-03",
		q = "Book me a chilli crab dinner somewhere good tonight?",
		opts = { "Concierge", "Housekeeping", "Engineering" },
		right = "Concierge",
	},
	{
		id = "CALL-04",
		q = "I'd like a late check-out tomorrow, is that possible?",
		opts = { "Front Office", "Engineering", "Concierge" },
		right = "Front Office",
	},
} :: { Route }

FrontDesk.Cases = {
	{
		id = "CASE-01",
		tag = "Code Durian",
		emo = "🍈",
		prop = "Durian",
		say = "Front office — we've had a durian report from Room 707. The corridor smells… assertive.",
		opts = {
			{
				t = "Politely explain the no-durian policy and offer to store it chilled at the bell desk",
				q = "best",
				why = "Enforce policy without confiscating guest property — offer an alternative.",
			},
			{
				t = "Confiscate it and bin it immediately",
				q = "bad",
				why = "It's the guest's property — binning it guarantees a complaint.",
			},
			{
				t = "Pretend you smell nothing",
				q = "bad",
				why = "Ignoring a policy breach just moves the complaint to the next 10 guests.",
			},
		},
	},
	{
		id = "CASE-02",
		tag = "The Influencer",
		emo = "🤳",
		prop = "Phone",
		say = '"Hi, I have 12k followers. Upgrade me to the suite for free and I\'ll post about it. Exposure!"',
		opts = {
			{
				t = "Decline warmly, offer the standard welcome amenity within policy",
				q = "best",
				why = "Rate integrity and fairness — perks follow policy, not pressure.",
			},
			{
				t = "Hand over the suite — free marketing!",
				q = "bad",
				why = "You just gave away your highest-rated room and taught everyone to ask.",
			},
			{
				t = "Ask them to prove their follower count first",
				q = "ok",
				why = "Not rude, but you've turned the desk into a negotiation.",
			},
		},
	},
	{
		id = "CASE-03",
		tag = "Lobby Peacock",
		emo = "🦚",
		prop = "Peacock",
		say = "A peacock has strolled in through the main doors and is admiring itself in the lift mirror.",
		opts = {
			{
				t = "Calmly cordon the area, call security/facilities, reassure nearby guests",
				q = "best",
				why = "Safety first, drama minimised, guests informed.",
			},
			{
				t = "Chase it out with a mop",
				q = "bad",
				why = "Now there is a peacock INCIDENT and it's on three guests' phones.",
			},
			{
				t = "Leave it — honestly, it matches the décor",
				q = "ok",
				why = "Funny, but an unmanaged animal in the lobby is a liability.",
			},
		},
	},
	{
		id = "CASE-04",
		tag = "The Underwater Room",
		emo = "🐠",
		prop = "Fish bowl",
		say = '"I booked your UNDERWATER ROOM. I saw it online. Where is my underwater room?"',
		opts = {
			{
				t = "Apologise for the confusion, check their booking, offer the pool-view room plus a small perk",
				q = "best",
				why = "Classic service recovery: acknowledge, verify, offer a real alternative.",
			},
			{
				t = '"We have never had an underwater room. You are mistaken."',
				q = "bad",
				why = "You may be right, but you just made the guest feel stupid.",
			},
			{
				t = "Silently upgrade them to the Presidential Suite",
				q = "ok",
				why = "Over-compensation calms one guest but costs revenue and sets precedent.",
			},
		},
	},
	{
		id = "CASE-05",
		tag = "The Negotiator",
		emo = "👵",
		prop = "Handbag",
		say = 'An auntie leans in: "Best price. Come on. Best price for auntie. I pay cash."',
		opts = {
			{
				t = "Hold the rate but offer value: breakfast add-on or late checkout within policy",
				q = "best",
				why = "Protect rate parity; add value instead of discounting.",
			},
			{
				t = "Give 50% off so the queue keeps moving",
				q = "bad",
				why = "Congratulations, every future guest is now auntie's group chat.",
			},
			{
				t = "Call the duty manager immediately",
				q = "ok",
				why = "Escalation is fine, but the desk should attempt resolution first.",
			},
		},
	},
	{
		id = "CASE-06",
		tag = "Button Gremlin",
		emo = "🛗",
		prop = "Lift buttons",
		say = "A kid pressed EVERY lift button. A VIP is now stopping on all 30 floors and radiating fury.",
		opts = {
			{
				t = "Apologise, escort the VIP via the service lift, comp a coffee",
				q = "best",
				why = "Fix the experience for the affected guest, fast and personally.",
			},
			{
				t = "Publicly scold the child",
				q = "bad",
				why = "Now two families are upset and you're the villain in the story.",
			},
			{
				t = "Apologise from the desk and hope",
				q = "ok",
				why = "Acknowledgement without action is only half a recovery.",
			},
		},
	},
	{
		id = "CASE-07",
		tag = "Koi Pond Keycard",
		emo = "🎏",
		prop = "Koi pond",
		say = '"Sooo… my keycard is at the bottom of your koi pond. The fish seem happy about it."',
		opts = {
			{
				t = "Verify ID against the booking, issue a new key, deactivate the old one",
				q = "best",
				why = "Key security 101: verify identity, kill the lost credential.",
			},
			{
				t = "Hand over a new key straight away, no checks",
				q = "bad",
				why = "Anyone can claim any room — that's a security breach, not service.",
			},
			{
				t = "Check their booking name only, then issue the key",
				q = "ok",
				why = "Partial verification; ID check is the standard.",
			},
		},
	},
	{
		id = "CASE-08",
		tag = "Mascot Down",
		emo = "🦁",
		prop = "Merlion mascot",
		say = "The event mascot — a giant merlion — is wedged in the revolving door. Photos are being taken.",
		opts = {
			{
				t = "Stop the door, assist them out, call engineering, keep the entrance clear",
				q = "best",
				why = "Person first, equipment second, crowd managed.",
			},
			{
				t = "Push the door harder",
				q = "bad",
				why = "You are now crushing a merlion in front of witnesses.",
			},
			{
				t = "Wait — it'll sort itself out",
				q = "ok",
				why = "It might, but a blocked entrance is a safety issue.",
			},
		},
	},
	{
		id = "CASE-09",
		tag = "Towel Baron",
		emo = "🧻",
		prop = "Towel stack",
		say = '"I need 47 extra towels. Do not ask why. Okay you can ask why. It\'s for a fort."',
		opts = {
			{
				t = "Send 4 now with a smile, flag the unusual request to housekeeping",
				q = "best",
				why = "Accommodate reasonably, keep control of inventory, log the oddity.",
			},
			{
				t = "Send all 47 towels",
				q = "ok",
				why = "Generous! Also, housekeeping now hates you.",
			},
			{
				t = "Refuse outright",
				q = "bad",
				why = "A flat no with no alternative is a guaranteed bad review.",
			},
		},
	},
	{
		id = "CASE-10",
		tag = "Double Booking?",
		emo = "👯",
		prop = "Twin keycards",
		say = 'Two different guests, both insisting: "The booking is under Tan Wei Ming." They are glaring at each other.',
		opts = {
			{
				t = "Stay calm, verify ID and booking reference for both, resolve on the record",
				q = "best",
				why = "Facts before judgement — verify, don't guess.",
			},
			{
				t = "First come, first served — next!",
				q = "bad",
				why = "You may have just given a room to the wrong Tan Wei Ming.",
			},
			{
				t = "Give them both rooms on the house",
				q = "bad",
				why = "That's two rooms of revenue gone to avoid one awkward minute.",
			},
		},
	},
} :: { Case }

FrontDesk.Reviews = {
	good = {
		'"Checked in faster than my kopi order. ⭐⭐⭐⭐⭐"',
		'"They handled the peacock situation with the grace of diplomats."',
		'"I felt SEEN. And also efficiently processed."',
	},
	neutral = {
		'"Decent, but I could hear the queue growing behind me."',
		'"Service was fine lah. Just fine."',
	},
	poor = {
		'"I aged one full year in that queue. ⭐"',
		'"They gave my room to a different Tan Wei Ming."',
		'"The front desk panicked more than the mascot in the door."',
	},
}

-- Coaching shown when a routine (non-incident) answer is wrong. From the prototype.
FrontDesk.RoutineCoaching = {
	checkin = "Wrong room — the reservation attributes must ALL match.",
	checkout = "Billing error — nights × rate + extras. Guests remember wrong bills forever.",
	route = "Mis-routed — right department, first time, keeps the promise.",
}

FrontDesk.Lesson = "Front office is a triage desk. Check-in is an exact matching problem, billing is accuracy under "
	.. "pressure, and the weird stuff is service recovery: acknowledge, verify, act within policy — never blame the "
	.. "guest, never give the shop away. Speed matters, but the score sheet shows it never beats getting it right."

-- Guest presentation per kind (GDD §5 "Guest generation", plate 10).
FrontDesk.GuestLooks = {
	checkin = {
		id = "GUEST-01",
		shirt = Color3.fromRGB(38, 166, 154),
		pants = Color3.fromRGB(196, 170, 120),
		prop = "Suitcase",
	},
	checkout = {
		id = "GUEST-02",
		shirt = Color3.fromRGB(40, 40, 48),
		pants = Color3.fromRGB(40, 40, 48),
		prop = "Card",
	},
	route = {
		id = "GUEST-03",
		shirt = Color3.fromRGB(245, 200, 40),
		pants = Color3.fromRGB(196, 170, 120),
		prop = "Map",
	},
	recovery = {
		id = "GUEST-04",
		shirt = Color3.fromRGB(140, 80, 200),
		pants = Color3.fromRGB(235, 232, 240),
		prop = "Handbag",
	},
}

return table.freeze(FrontDesk)
