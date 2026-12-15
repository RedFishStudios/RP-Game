--!strict
-- Hub atrium content. Source: docs/GDD.md §3.

local Hub = {}

export type Arch = {
	id: string,
	job: string,
	code: string,
	title: string,
	icon: string,
	open: boolean,
	blurb: string, -- main menu card text
	players: string,
	minutes: string,
}

Hub.Arches = {
	{
		id = "HUB-KITCHEN-01",
		job = "Kitchen",
		code = "H308",
		title = "The Pass",
		icon = "🍳",
		open = true,
		blurb = "Cook, plate and send dishes before the tickets go cold. Feed the VIPs.",
		players = "1–4 players",
		minutes = "≈ 5 min",
	},
	{
		id = "HUB-DESK-01",
		job = "FrontDesk",
		code = "H202 + H307",
		title = "Front Desk",
		icon = "🔑",
		open = true,
		blurb = "Check guests in, settle bills, route calls and rescue three chaotic days at reception.",
		players = "1–3 players",
		minutes = "≈ 4 min",
	},
	{
		id = "HUB-OFFICE-01",
		job = "Revenue",
		code = "H323",
		title = "Revenue Office",
		icon = "📈",
		open = true,
		blurb = "Run a fictional Singapore hotel for a week. Price each night, fill rooms without giving them away.",
		players = "Solo",
		minutes = "≈ 5 min",
	},
} :: { Arch }

Hub.KeeperLine = "That hat adds exactly zero cooking skill."
Hub.TutorLine = "Enjoyed fixing a guest's day? Try H202 and H307."

-- R37 exhibit: three leaves. Module labels are supplied project copy pending RP review (GDD §1, §12).
Hub.Exhibit = {
	{
		title = "STUDY",
		body = "H308 · Casual Dining Operations — service timing on a real kitchen line.\n\n"
			.. "H202 + H307 · Guest Service — reading guests and recovering a bad day.\n\n"
			.. "H323 · Revenue Management — pricing rooms against demand.",
	},
	{
		title = "CAREERS",
		body = "The Pass → Restaurant Supervisor\n\nFront Desk → Guest Relations Officer\n\nRevenue Office → Revenue Analyst",
	},
	{
		title = "APPLY",
		body = "Find the Diploma in Hotel & Leisure Management (R37) in Republic Polytechnic's official course "
			.. "finder.\n\nCheck the current entry qualifications, admission route and dates, then apply through the "
			.. "official admissions portal.",
	},
}

Hub.MenuTitle = "RP Hospitality Training Hub"
Hub.MenuSubtitle = "Pick a job to try. Every one is a real room you walk into."

Hub.PrototypeNotice = "Student prototype · not an official Republic Polytechnic product"

return table.freeze(Hub)
