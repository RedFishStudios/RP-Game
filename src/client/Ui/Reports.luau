--!strict
-- End-of-day score sheet and end-of-shift report (GDD §5 "Grading and lesson", §1 report contents).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Net = require(ReplicatedStorage.Shared.Net)
local Theme = require(script.Parent.Theme)

local Reports = {}

local gui: ScreenGui
local open: Frame? = nil

function Reports.Mount(screen: ScreenGui)
	gui = screen
end

local function closeOpen()
	if open then
		open:Destroy()
		open = nil
	end
	GuiService.SelectedObject = nil
end

local function focus(b: GuiObject)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = b
	end
end

local function gradeRow(parent: Instance, order: number, label: string, pct: number, grade: string)
	local row = Theme.make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		ZIndex = 53,
		Parent = parent,
	})
	Theme.make("TextLabel", {
		Size = UDim2.new(0, 130, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Bold,
		TextSize = 15,
		TextColor3 = Theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = label,
		ZIndex = 53,
		Parent = row,
	})
	local bar = Theme.make("Frame", {
		Position = UDim2.new(0, 135, 0.5, -5),
		Size = UDim2.new(1, -185, 0, 10),
		BackgroundColor3 = Color3.fromRGB(221, 211, 180),
		BorderSizePixel = 0,
		ZIndex = 53,
		Parent = row,
	}, { Theme.corner(5) })
	Theme.make("Frame", {
		Size = UDim2.fromScale(math.clamp(pct / 100, 0.03, 1), 1),
		BackgroundColor3 = Theme.Green,
		BorderSizePixel = 0,
		ZIndex = 54,
		Parent = bar,
	}, { Theme.corner(5) })
	Theme.make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 40, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Heading,
		TextSize = 24,
		TextColor3 = Theme.GradeColors[grade] or Theme.Ink,
		Text = grade,
		ZIndex = 53,
		Parent = row,
	})
end

export type DaySheet = {
	day: number,
	served: number,
	points: number,
	satisfaction: number,
	satGrade: string,
	serviceGrade: string,
	speedGrade: string,
	servicePct: number,
	avgSeconds: number,
	goodDay: boolean,
	reviews: { string },
	improvement: string,
	lastDay: boolean,
}

function Reports.DaySheet(s: DaySheet)
	closeOpen()
	local root, card = Theme.modal(gui, 520)
	open = root
	local stamp = Theme.make("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Font = Theme.Heading,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = if s.goodDay then Theme.DarkGreen else Theme.Red,
		Text = if s.goodDay then "SHIFT CLEARED" else "NEEDS COACHING",
		Rotation = 4,
		ZIndex = 53,
		Parent = card,
	})
	local _ = stamp
	Theme.text(
		`DAY {s.day} SCORE SHEET`,
		26,
		{ LayoutOrder = 1, Font = Theme.Heading, TextColor3 = Theme.Navy, ZIndex = 53, Parent = card }
	)
	Theme.text(`Front Office · {s.served} guests handled · {s.points} points`, 14, {
		LayoutOrder = 2,
		TextColor3 = Theme.PaperDim,
		ZIndex = 53,
		Parent = card,
	})
	gradeRow(card, 3, "SATISFACTION", s.satisfaction, s.satGrade)
	gradeRow(card, 4, "SERVICE", s.servicePct, s.serviceGrade)
	local speedPct = if s.served > 0 then math.max(6, 100 - s.avgSeconds * 6) else 0
	gradeRow(card, 5, "SPEED", speedPct, s.speedGrade)
	Theme.text(
		"📝 Guest reviews:\n" .. table.concat(s.reviews, "\n"),
		15,
		{ LayoutOrder = 6, ZIndex = 53, Parent = card }
	)
	local note = Theme.text(`<b>Coach's note:</b> {s.improvement}`, 15, {
		LayoutOrder = 7,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(229, 244, 212),
		ZIndex = 53,
		Parent = card,
	})
	Theme.corner(10).Parent = note
	Theme.pad(10).Parent = note

	local label = if s.lastDay then "See final report →" else `Start Day {s.day + 1} →`
	local b = Theme.button(label, Theme.Green)
	b.LayoutOrder = 8
	b.ZIndex = 53
	b.Parent = card
	b.Activated:Connect(function()
		closeOpen()
		Net.Event("Ack"):FireServer("DaySheet")
	end)
	focus(b)
	-- The server moves on after 15 s even without an answer; close with it.
	task.delay(15, function()
		if open == root then
			closeOpen()
		end
	end)
end

export type Final = {
	icon: string?,
	title: string?,
	summary: string?,
	unit: string?,
	revolt: boolean,
	served: number,
	perfect: number,
	best: boolean?,
	observed: boolean?,
	teamSize: number?,
	avgSeconds: number,
	points: number,
	satisfaction: number,
	gold: number,
	slam: number,
	balance: number,
	lesson: string,
	module: string,
}

function Reports.Final(r: Final)
	closeOpen()
	local root, card = Theme.modal(gui, 560)
	open = root
	Theme.text(
		r.icon or (if r.revolt then "🌋" else "🛎️"),
		48,
		{ LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 53, Parent = card }
	)
	Theme.text(r.title or (if r.revolt then "THE LOBBY REVOLTED" else "THREE DAYS SURVIVED"), 30, {
		LayoutOrder = 2,
		Font = Theme.Heading,
		TextColor3 = Theme.Navy,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 53,
		Parent = card,
	})
	Theme.text(
		r.summary
			or `{r.served} guests handled · {r.perfect} perfect resolutions · avg {string.format("%.1f", r.avgSeconds)}s per guest · final satisfaction {r.satisfaction}%`,
		15,
		{
			LayoutOrder = 3,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Theme.PaperDim,
			ZIndex = 53,
			Parent = card,
		}
	)
	local goldLine = if r.observed then "No Gold — you didn't work a station this shift." else `+ {r.gold} 💰 Gold`
	if r.best then
		local team = if (r.teamSize or 1) > 1 then " · team of " .. tostring(r.teamSize) else ""
		goldLine ..= `\n⭐ New personal best ({r.points} {r.unit or "points"}{team})`
	end
	if r.slam > 0 then
		goldLine ..= `\n🏅 GRAND SLAM! +{r.slam} Gold`
	end
	Theme.text(goldLine, 24, {
		LayoutOrder = 4,
		Font = Theme.Heading,
		TextColor3 = Color3.fromRGB(160, 120, 10),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 53,
		Parent = card,
	})
	local learn = Theme.text(`<b>What this trains · {r.module}</b>\n{r.lesson}`, 15, {
		LayoutOrder = 5,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(229, 244, 212),
		ZIndex = 53,
		Parent = card,
	})
	Theme.corner(10).Parent = learn
	Theme.pad(12).Parent = learn
	Theme.text(
		"Like this? Ask the RP lecturer in the atrium about the Diploma in Hotel & Leisure Management (R37).",
		14,
		{
			LayoutOrder = 6,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Theme.PaperDim,
			ZIndex = 53,
			Parent = card,
		}
	)
	local b = Theme.button("Back to campus →", Theme.Green)
	b.LayoutOrder = 7
	b.ZIndex = 53
	b.Parent = card
	b.Activated:Connect(function()
		closeOpen()
		Net.Event("ReturnToCampus"):FireServer()
	end)
	local stay = Theme.button("Look around first", Theme.Navy, Theme.White)
	stay.LayoutOrder = 8
	stay.ZIndex = 53
	stay.TextSize = 15
	stay.Parent = card
	stay.Activated:Connect(function()
		closeOpen()
		Hud.Toast("Walk out through the green staff entrance when you're ready to go back.", "")
	end)
	focus(b)
end

function Reports.CloseAll()
	closeOpen()
end

return Reports
