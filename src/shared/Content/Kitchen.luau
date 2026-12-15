--!strict
-- The Pass · H308 content (docs/GDD.md §4 and §8 "Food and dockets", "VIP casting").

export type Food = {
	id: string,
	name: string,
	station: string, -- Grill | Fryer | Stove | Prep
	cook: number, -- seconds until READY
	window: number, -- seconds READY before it burns (or wilts)
	color: Color3,
	icon: string,
}

export type Dish = { id: string, name: string, items: { string } }

export type Vip = {
	id: string,
	name: string,
	role: string,
	order: { string },
	call: string,
	after: string,
	prop: string,
	shirt: Color3,
}

local Kitchen = {}

Kitchen.Foods = {
	{
		id = "FOOD-01",
		name = "Patty",
		station = "Grill",
		cook = 5.0,
		window = 5.0,
		color = Color3.fromRGB(120, 66, 40),
		icon = "🥩",
	},
	{
		id = "FOOD-02",
		name = "Prawns",
		station = "Grill",
		cook = 3.2,
		window = 3.2,
		color = Color3.fromRGB(240, 120, 90),
		icon = "🦐",
	},
	{
		id = "FOOD-03",
		name = "Toast Bun",
		station = "Prep",
		cook = 2.4,
		window = 6.5,
		color = Color3.fromRGB(222, 170, 90),
		icon = "🍞",
	},
	{
		id = "FOOD-04",
		name = "Side Salad",
		station = "Prep",
		cook = 2.8,
		window = 7.0,
		color = Color3.fromRGB(110, 190, 80),
		icon = "🥗",
	},
	{
		id = "FOOD-05",
		name = "Battered Fish",
		station = "Fryer",
		cook = 5.2,
		window = 4.2,
		color = Color3.fromRGB(230, 190, 110),
		icon = "🐟",
	},
	{
		id = "FOOD-06",
		name = "Fries",
		station = "Fryer",
		cook = 3.8,
		window = 4.6,
		color = Color3.fromRGB(250, 210, 80),
		icon = "🍟",
	},
	{
		id = "FOOD-07",
		name = "Poached Chicken",
		station = "Stove",
		cook = 5.8,
		window = 5.0,
		color = Color3.fromRGB(245, 225, 190),
		icon = "🍗",
	},
	{
		id = "FOOD-08",
		name = "Fragrant Rice",
		station = "Stove",
		cook = 3.4,
		window = 7.0,
		color = Color3.fromRGB(250, 248, 235),
		icon = "🍚",
	},
	{
		id = "FOOD-09",
		name = "Noodles",
		station = "Stove",
		cook = 4.3,
		window = 4.8,
		color = Color3.fromRGB(235, 190, 70),
		icon = "🍜",
	},
} :: { Food }

Kitchen.Dishes = {
	{ id = "DISH-01", name = "RP Burger", items = { "FOOD-01", "FOOD-03" } },
	{ id = "DISH-02", name = "Fish & Chips", items = { "FOOD-05", "FOOD-06" } },
	{ id = "DISH-03", name = "Chicken Rice", items = { "FOOD-07", "FOOD-08" } },
	{ id = "DISH-04", name = "Mee Goreng", items = { "FOOD-09", "FOOD-02" } },
	{ id = "DISH-05", name = "Deluxe Burger Set", items = { "FOOD-01", "FOOD-03", "FOOD-06" } },
	{ id = "DISH-06", name = "Prawn Noodle Combo", items = { "FOOD-09", "FOOD-02", "FOOD-04" } },
} :: { Dish }

Kitchen.Servers = { "Aisyah", "Marcus", "Priya", "Jun Jie", "Siti", "Dinesh", "Mei Ling", "Hafiz" }

Kitchen.Stations = { "Grill", "Fryer", "Stove", "Prep" }
Kitchen.StationTitles = { Grill = "GRILL", Fryer = "FRYER", Stove = "STOVE", Prep = "PREP" }

Kitchen.ChefLines = {
	burn = {
		"That is CHARCOAL, not dinner. Again!",
		"You have invented a new element: Burnt-onium.",
		"The smoke alarm is judging you. So am I.",
	},
	waste = { "READ the docket! That is not on the ticket!", "We do not freestyle in my kitchen!" },
	walk = { "Table just walked. My heart walked with them.", "They left! LEFT! Do you know what that does to me?!" },
	good = {
		"Finally. Beautiful. Do NOT get cocky.",
		"Yes! That is how we plate at RP!",
		"Adequate. Which, from me, is a medal.",
	},
	full = { "Station is FULL. Eyes up, chef!" },
}
Kitchen.ChefIntro = "Stations ready. Don't embarrass me."

Kitchen.Vips = {
	{
		id = "VIP-01",
		name = 'Sherman "The Anvil" Osei',
		role = "Heavyweight Boxing Champion",
		order = { "FOOD-01", "FOOD-03", "FOOD-06" },
		call = "The champ wants the works. Don't make him wait.",
		after = '"Champ says it hits harder than he does. Highest praise there is."',
		prop = "Belt",
		shirt = Color3.fromRGB(200, 40, 40),
	},
	{
		id = "VIP-02",
		name = "Nova Lin",
		role = "Pop Superstar · Supernova World Tour",
		order = { "FOOD-05", "FOOD-04", "FOOD-08" },
		call = "Her rider says: fresh, fast, flawless.",
		after = '"She just posted the plate to 90 million followers. We are SO famous."',
		prop = "Mic",
		shirt = Color3.fromRGB(230, 90, 200),
	},
	{
		id = "VIP-03",
		name = 'Zico "Airtime" Mendes',
		role = "Basketball League MVP",
		order = { "FOOD-07", "FOOD-08", "FOOD-06" },
		call = "Game in three hours. Fuel the MVP.",
		after = '"MVP is fuelled. If he drops 40 tonight, that was US."',
		prop = "Ball",
		shirt = Color3.fromRGB(250, 170, 40),
	},
	{
		id = "VIP-04",
		name = "Auntie Rosalind",
		role = "Food Critic · 2.3M followers",
		order = { "FOOD-09", "FOOD-02", "FOOD-04" },
		call = "She is filming EVERYTHING.",
		after = '"She said — quote — NOT BAD. From her, that is a standing ovation."',
		prop = "Phone",
		shirt = Color3.fromRGB(120, 60, 160),
	},
	{
		id = "VIP-05",
		name = "The Phantom Inspector",
		role = "Rumoured Michelin Scout",
		order = { "FOOD-05", "FOOD-06", "FOOD-04" },
		call = "Could be nobody. Could be THE guy.",
		after = '"He nodded. TWICE. Start ironing your whites."',
		prop = "Glasses",
		shirt = Color3.fromRGB(40, 40, 50),
	},
	{
		id = "VIP-06",
		name = "Dex Marlow",
		role = "Action Movie Megastar",
		order = { "FOOD-01", "FOOD-03", "FOOD-04" },
		call = "Filming at Marina Bay. He eats between explosions.",
		after = '"He finished it in one take. Absolute professional."',
		prop = "Slate",
		shirt = Color3.fromRGB(70, 90, 60),
	},
	{
		id = "VIP-07",
		name = "Chef Marguerite Bo",
		role = "3-Michelin-Star Rival Chef",
		order = { "FOOD-02", "FOOD-08", "FOOD-04" },
		call = "If it is not perfect she will open a restaurant next door out of spite.",
		after = '"She said nothing at all. From a rival chef, silence is a medal."',
		prop = "Toque",
		shirt = Color3.fromRGB(240, 240, 240),
	},
	{
		id = "VIP-08",
		name = "DJ Vortexx",
		role = "Festival Headliner",
		order = { "FOOD-09", "FOOD-07", "FOOD-06" },
		call = "Soundcheck in 40 minutes. Carbs. NOW.",
		after = '"He is dedicating tonight\'s big drop to this kitchen."',
		prop = "Headphones",
		shirt = Color3.fromRGB(30, 200, 200),
	},
	{
		id = "VIP-09",
		name = "Capt. Faridah Reyes",
		role = "Astronaut · Landed Yesterday",
		order = { "FOOD-07", "FOOD-08", "FOOD-04" },
		call = "Her first real meal since orbit. NO pressure.",
		after = '"She says it beats space food by 400 kilometres."',
		prop = "Helmet",
		shirt = Color3.fromRGB(235, 235, 245),
	},
	{
		id = "VIP-10",
		name = "Sir Reginald Plum",
		role = "Eccentric Billionaire",
		order = { "FOOD-05", "FOOD-08", "FOOD-02" },
		call = "He tips in gold bars. Allegedly.",
		after = '"He tipped the pass a small yacht. We are keeping it."',
		prop = "TopHat",
		shirt = Color3.fromRGB(110, 30, 90),
	},
} :: { Vip }

Kitchen.Lesson = "A kitchen is a timing puzzle. Which item should start first? Poached chicken takes 5.8 s, "
	.. "rice only 3.4 s, so a cook who starts the chicken 2.4 seconds earlier collects both together. Read the "
	.. "docket, start the slowest item first, keep stations clear, and hand off through the shelf."

function Kitchen.Food(id: string): Food
	for _, f in Kitchen.Foods do
		if f.id == id then
			return f
		end
	end
	error(`Unknown food {id}`)
end

return table.freeze(Kitchen)
