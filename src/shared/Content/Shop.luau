--!strict
-- Cosmetics kiosk items (docs/GDD.md §7). Gold only; no cash value, redemptions or gameplay boosts.

export type Item = { id: string, name: string, price: number, slot: string, blurb: string }

local Shop = {}

Shop.Items = {
	{
		id = "COS-01",
		name = "Chef's Hat Badge",
		price = 300,
		slot = "Hat",
		blurb = "Pleated white hat with a green band. Purely for intimidation.",
	},
	{
		id = "COS-02",
		name = "Golden Name Tag",
		price = 600,
		slot = "Tag",
		blurb = "Brushed gold plate above your name. Guests will assume you're management.",
	},
} :: { Item }

function Shop.Find(id: string): Item?
	for _, item in Shop.Items do
		if item.id == id then
			return item
		end
	end
	return nil
end

return table.freeze(Shop)
