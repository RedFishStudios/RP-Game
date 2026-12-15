--!strict
-- Hub atrium content. Source: docs/GDD.md §3.

local Hub = {}

export type Arch = { id: string, job: string, code: string, title: string, icon: string, open: boolean }

Hub.Arches = {
	{ id = "HUB-KITCHEN-01", job = "Kitchen", code = "H308", title = "The Pass", icon = "🍳", open = false },
	{ id = "HUB-DESK-01", job = "FrontDesk", code = "H202 + H307", title = "Front Desk", icon = "🔑", open = true },
	{ id = "HUB-OFFICE-01", job = "Revenue", code = "H323", title = "Revenue Office", icon = "📈", open = false },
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

Hub.PrototypeNotice = "Student prototype · not an official Republic Polytechnic product"

return table.freeze(Hub)
