--!strict
-- Revenue Office · H323 content (docs/GDD.md §6 and §8 "Singapore hotel deck"). All hotels and stories are
-- fictional. Prices are S$ per night. Generated from the GDD tables; edit the GDD and regenerate, or edit here.

export type Hotel = {
	id: string,
	name: string,
	archetype: string,
	rooms: number,
	min: number,
	max: number,
	anchor: number,
	story: string,
	fact: string,
	crest: string,
}

export type Event = { id: string, name: string, icon: string, mult: number }
export type Story = { id: string, title: string, letter: string }

local Revenue = {}

Revenue.Hotels = {
	{
		id = "HOTEL-01",
		name = "Straits Spectacle",
		archetype = "Integrated Resort",
		rooms = 1850,
		min = 300,
		max = 1500,
		anchor = 650,
		story = "Two waterfront towers share a theatre. The curtain call empties straight into reception.",
		fact = "At the base rate a full house earns S$1,202,500.",
		crest = "SS",
	},
	{
		id = "HOTEL-02",
		name = "Banyan Arcade",
		archetype = "Heritage Icon",
		rooms = 115,
		min = 600,
		max = 2500,
		anchor = 1100,
		story = "The doorman remembers every guest since the reopening. Nobody has dared test him.",
		fact = "One room represents 0.87% of inventory.",
		crest = "BA",
	},
	{
		id = "HOTEL-03",
		name = "Meridian Central",
		archetype = "Upscale City",
		rooms = 1252,
		min = 180,
		max = 900,
		anchor = 380,
		story = "A tower above the trains hosts entire sales teams on Mondays.",
		fact = "At the base rate a full house earns S$475,760.",
		crest = "MC",
	},
	{
		id = "HOTEL-04",
		name = "Quay & Column",
		archetype = "Heritage Luxury",
		rooms = 400,
		min = 220,
		max = 950,
		anchor = 430,
		story = "An old mail hall now delivers breakfast instead of parcels.",
		fact = "One room represents 0.25% of inventory.",
		crest = "QC",
	},
	{
		id = "HOTEL-05",
		name = "Orchid Steps",
		archetype = "Luxury Garden",
		rooms = 792,
		min = 220,
		max = 1000,
		anchor = 420,
		story = "A hill garden grew around the original wedding pavilion.",
		fact = "At the base rate a full house earns S$332,640.",
		crest = "OS",
	},
	{
		id = "HOTEL-06",
		name = "Gallery Eight",
		archetype = "Luxury",
		rooms = 608,
		min = 250,
		max = 1000,
		anchor = 450,
		story = "An art dealer bought a hotel to find wall space for her collection.",
		fact = "One room represents 0.16% of inventory.",
		crest = "GE",
	},
	{
		id = "HOTEL-07",
		name = "Tideglass",
		archetype = "Upscale",
		rooms = 790,
		min = 180,
		max = 800,
		anchor = 360,
		story = "Sailing crews return every season for the harbour views.",
		fact = "At the base rate a full house earns S$284,400.",
		crest = "TG",
	},
	{
		id = "HOTEL-08",
		name = "Lantern Walk",
		archetype = "Upscale",
		rooms = 512,
		min = 180,
		max = 800,
		anchor = 350,
		story = "Families check in for the toy library and occasionally see the city.",
		fact = "One room represents 0.20% of inventory.",
		crest = "LW",
	},
	{
		id = "HOTEL-09",
		name = "Fort Canopy",
		archetype = "Heritage Boutique",
		rooms = 233,
		min = 160,
		max = 700,
		anchor = 300,
		story = "An old hillside lodge built a ballroom around a rain tree.",
		fact = "At the base rate a full house earns S$69,900.",
		crest = "FC",
	},
	{
		id = "HOTEL-10",
		name = "Sundial Cay",
		archetype = "Ultra-Luxury Resort",
		rooms = 112,
		min = 500,
		max = 3000,
		anchor = 950,
		story = "A launch brings honeymooners to a very quiet stretch of beach.",
		fact = "One room represents 0.89% of inventory.",
		crest = "SC",
	},
	{
		id = "HOTEL-11",
		name = "Fern Cascade",
		archetype = "Eco Design",
		rooms = 367,
		min = 170,
		max = 750,
		anchor = 330,
		story = "A gardener turned the car ramps into six terraced gardens.",
		fact = "At the base rate a full house earns S$121,110.",
		crest = "FE",
	},
	{
		id = "HOTEL-12",
		name = "Little Porcelain",
		archetype = "Boutique Heritage",
		rooms = 37,
		min = 200,
		max = 900,
		anchor = 400,
		story = "A row of pottery workshops became 37 individually tiled rooms.",
		fact = "One room represents 2.70% of inventory.",
		crest = "LP",
	},
	{
		id = "HOTEL-13",
		name = "Mango Junction",
		archetype = "Budget Mega",
		rooms = 1500,
		min = 60,
		max = 300,
		anchor = 130,
		story = "Coach tours arrive in waves. The breakfast team counts rice by the sack.",
		fact = "At the base rate a full house earns S$195,000.",
		crest = "MJ",
	},
	{
		id = "HOTEL-14",
		name = "Pocket Circuit",
		archetype = "Smart Micro",
		rooms = 610,
		min = 80,
		max = 380,
		anchor = 165,
		story = "A robotics club built compact rooms. The lift still outranks the delivery bot.",
		fact = "One room represents 0.16% of inventory.",
		crest = "PC",
	},
} :: { Hotel }

Revenue.Events = {
	{ id = "EV-01", name = "F1 Night Race", icon = "🏎️", mult = 1.9 },
	{ id = "EV-02", name = "MICE Mega-Convention", icon = "🧑‍💼", mult = 1.6 },
	{ id = "EV-03", name = "Concert at the Stadium", icon = "🎤", mult = 1.55 },
} :: { Event }

-- The sale lands on one random Friday–Sunday night with 60% probability.
Revenue.Sale = { id = "EV-04", name = "Great Singapore Sale", icon = "🛍️", mult = 1.3 } :: Event

Revenue.Stories = {
	{
		id = "JOB-01",
		title = "THE PARK BENCH PROMOTION",
		letter = "You were asleep on the bench outside {H} when the General Manager spotted you re-organising a queue of pigeons by height. 'Finally,' she whispered, 'someone who understands capacity management.' You were hired before you were fully awake.",
	},
	{
		id = "JOB-02",
		title = "MISTAKEN IDENTITY",
		letter = "Everyone at {H} believes you are the legendary revenue wizard from Zurich. You are not. The wizard missed his connecting flight, and you happened to be standing near a rolling suitcase looking confident. It is far too late to correct anyone now.",
	},
	{
		id = "JOB-03",
		title = "THE LIFT PITCH",
		letter = "You got stuck in a lift at {H} with the owner for 43 minutes. To fill the silence, you began pricing imaginary rooms out loud. When the doors finally opened she handed you a lanyard and said, 'Don't make it weird.'",
	},
	{
		id = "JOB-04",
		title = "THE KOPI INCIDENT",
		letter = "At a hawker centre you corrected the GM of {H}'s coffee order — 'kopi C kosong peng, not kopi O' — with such quiet authority that he decided, on the spot, that you should control the price of everything he owns.",
	},
	{
		id = "JOB-05",
		title = "THE PREVIOUS GUY",
		letter = "The last revenue manager of {H} stood up mid-shift, announced he was becoming a durian farmer, and was never seen again. You were only there delivering bubble tea. The lanyard was still warm when they put it on you.",
	},
	{
		id = "JOB-06",
		title = "WON AT MAHJONG",
		letter = "Your auntie won 'one (1) week of employment at {H}' from the hotel's director during an extremely intense mahjong session. She doesn't want it. Congratulations — it's yours now. Do not shame the family.",
	},
	{
		id = "JOB-07",
		title = "THE COMPLAINT LETTER",
		letter = "You once mailed {H} a 14-page letter titled 'Your Pricing Makes No Sense: A Study'. Legal wanted it destroyed. The CEO had it framed, tracked you down, and said: 'Fine. YOU do it, then.'",
	},
	{
		id = "JOB-08",
		title = "THE FORTUNE TELLER",
		letter = "A fortune teller on Waterloo Street told the owner of {H} to hire the next person who walked past holding an umbrella on a sunny day. You were shielding your bak kwa from the birds. Destiny remains undefeated.",
	},
	{
		id = "JOB-09",
		title = "THE KARAOKE CLAUSE",
		letter = "The GM of {H} heard your 1 a.m. KTV rendition of 'My Way' and wept openly. 'Anyone who commits like THAT,' he declared, 'can commit to RevPAR.' HR is still trying to locate the paperwork for this decision.",
	},
	{
		id = "JOB-10",
		title = "THE WEDDING CRASHER",
		letter = "You crashed a wedding dinner at {H}, and when two tables got double-booked you re-seated 400 guests in nine minutes flat. The bride cried. The GM cried. You have a job now.",
	},
	{
		id = "JOB-11",
		title = "AUTOCORRECT",
		letter = "You applied online to water the lobby plants at {H}. The form autocorrected 'plant care' to 'price care'. Three interviews later, nobody has noticed, and honestly it feels too late to say anything.",
	},
	{
		id = "JOB-12",
		title = "THE CAT DECIDED",
		letter = "{H} has a resident cat that ignores everyone. It sat on your lap for two full hours. Management takes this extremely seriously — the cat outranks HR. Welcome aboard.",
	},
} :: { Story }

-- Friday-first week. Friday and Saturday are peaks.
Revenue.Days = { "Friday", "Saturday", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday" }
Revenue.Short = { "Fri", "Sat", "Sun", "Mon", "Tue", "Wed", "Thu" }

Revenue.TutorLine = "Those blue rooms already have guests. What can you still sell?"

function Revenue.Hotel(id: string): Hotel
	for _, h in Revenue.Hotels do
		if h.id == id then
			return h
		end
	end
	error(`Unknown hotel {id}`)
end

return table.freeze(Revenue)
