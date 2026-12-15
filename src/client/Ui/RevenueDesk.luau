--!strict
-- Revenue Office terminal and hiring letter (GDD §6). The panel sits on the right so the window model and the
-- calendar stay visible. The projected pickup is a preview computed with the shared rules from the anchor and
-- competitor the server sent; the server rolls the real sales when the night opens.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Rules = require(Shared:WaitForChild("RevenueRules"))
local Theme = require(script.Parent.Theme)

local RevenueDesk = {}

local HOLD = 0.4

local gui: ScreenGui
local panel: Frame?
local letter: Frame?
local state: any = nil
local price = 0
local refreshPrice: (() -> ())? = nil
local conns: { RBXScriptConnection } = {}

local function money(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "S$" .. (out:gsub("^,", ""))
end

local function closePanel()
	if panel then
		panel:Destroy()
		panel = nil
		GuiService.TouchControlsEnabled = true
		refreshPrice = nil
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		if GuiService.SelectedObject then
			GuiService.SelectedObject = nil
		end
	end
end

local function closeLetter()
	if letter then
		letter:Destroy()
		letter = nil
	end
end

local function setPrice(p: number)
	if not state then
		return
	end
	price = Rules.Snap(state.hotel, p)
	if refreshPrice then
		refreshPrice()
	end
end

local function showLetter(l: any)
	closeLetter()
	local root, card = Theme.modal(gui, 520)
	letter = root
	Theme.text(`🏨 <b>{l.title}</b>`, 24, {
		LayoutOrder = 1,
		Font = Theme.Heading,
		TextColor3 = Theme.Navy,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 53,
		Parent = card,
	})
	Theme.text(l.letter, 16, { LayoutOrder = 2, ZIndex = 53, Parent = card })
	local info = Theme.text(
		`<b>{l.crest} · {l.hotel}</b> · {l.archetype}\n{l.rooms} rooms · price range {l.range} · base anchor S${l.anchor}\n<i>{l.story}</i>\n💡 Did you know? {l.fact}`,
		15,
		{
			LayoutOrder = 3,
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(229, 244, 212),
			ZIndex = 53,
			Parent = card,
		}
	)
	Theme.corner(10).Parent = info
	Theme.pad(10).Parent = info
	local ok = Theme.button("Got it, sit at the terminal →", Theme.Green)
	ok.LayoutOrder = 4
	ok.ZIndex = 53
	ok.Parent = card
	ok.Activated:Connect(closeLetter)
	GuiService.SelectedObject = ok
end

local function buildPanel()
	closePanel()
	local s = state
	local root = Theme.make("Frame", {
		Name = "RevenueDesk",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(380, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Paper,
		ZIndex = 40,
		Parent = gui,
	}, { Theme.corner(14), Theme.pad(12), Theme.list(6) })
	panel = root
	-- Seated at the terminal: hide the thumbstick and jump button so they never cover the controls.
	GuiService.TouchControlsEnabled = false
	Theme.fit(root, 0.8)
	local order = 0
	local function add(inst: GuiObject): GuiObject
		order += 1
		inst.LayoutOrder = order
		inst.ZIndex = 41
		inst.Parent = root
		return inst
	end
	local h = s.hotel
	add(Theme.text(`<b>{h.crest} · {h.name}</b>  <font size="13">{h.archetype} · {h.rooms} rooms</font>`, 18, {
		Font = Theme.Heading,
		TextColor3 = Theme.Navy,
	}))
	local chips = {}
	if s.peak then
		table.insert(chips, "📈 PEAK NIGHT")
	end
	if s.event then
		table.insert(chips, `{s.event.icon} {s.event.name} ×{s.event.mult}`)
	end
	local title = if s.done then "Week closed" else `Night {s.night} of {s.nights} · <b>{s.day}</b>`
	add(Theme.text(title .. (if #chips > 0 then "\n" .. table.concat(chips, " · ") else ""), 16, {
		TextColor3 = Theme.Ink,
	}))

	if not s.done then
		add(
			Theme.text(
				`Competitor average <b>{money(s.competitor)}</b>\n🔵 Stayovers (already sold) <b>{s.locked}</b>\nRooms you can still sell <b>{s.available}</b>`,
				15,
				{}
			)
		)
		-- Price row: − [price] +
		local row = add(Theme.make("Frame", {
			Size = UDim2.new(1, 0, 0, Theme.MinTarget),
			BackgroundTransparency = 1,
		}, { Theme.list(8, true) })) :: Frame
		local minus = Theme.button("−", Theme.Navy, Theme.White)
		minus.Size = UDim2.fromOffset(Theme.MinTarget + 8, Theme.MinTarget)
		minus.TextSize = 26
		minus.LayoutOrder = 1
		minus.ZIndex = 41
		minus.Parent = row
		local value = Theme.make("TextLabel", {
			Size = UDim2.fromOffset(170, Theme.MinTarget),
			BackgroundColor3 = Theme.White,
			Font = Theme.Heading,
			TextSize = 26,
			TextColor3 = Theme.Navy,
			LayoutOrder = 2,
			ZIndex = 41,
			Parent = row,
		}, { Theme.corner(10) })
		local plus = Theme.button("+", Theme.Navy, Theme.White)
		plus.Size = UDim2.fromOffset(Theme.MinTarget + 8, Theme.MinTarget)
		plus.TextSize = 26
		plus.LayoutOrder = 3
		plus.ZIndex = 41
		plus.Parent = row
		minus.Name, plus.Name = "Minus", "Plus"
		minus.Activated:Connect(function()
			setPrice(price - h.step)
		end)
		plus.Activated:Connect(function()
			setPrice(price + h.step)
		end)

		-- Slider across the legal range.
		local track = add(Theme.make("TextButton", {
			Name = "Slider",
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundColor3 = Color3.fromRGB(210, 205, 185),
			AutoButtonColor = false,
			Text = "",
			Selectable = false,
		}, { Theme.corner(14) })) :: TextButton
		local fill = Theme.make("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Theme.Gold,
			ZIndex = 42,
			Parent = track,
		}, { Theme.corner(14) })
		local rangeLabel = add(Theme.text(`{money(h.min)} … {money(h.max)} · steps of {h.step}`, 13, {
			TextColor3 = Theme.PaperDim,
			TextXAlignment = Enum.TextXAlignment.Center,
		}))
		local _ = rangeLabel
		local dragging = false
		local function fromX(x: number)
			local a = (x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
			setPrice(h.min + math.clamp(a, 0, 1) * (h.max - h.min))
		end
		track.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = true
				fromX(input.Position.X)
			end
		end)
		table.insert(
			conns,
			UserInputService.InputChanged:Connect(function(input)
				if
					dragging
					and (
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					)
				then
					fromX(input.Position.X)
				end
			end)
		)
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					dragging = false
				end
			end)
		)

		local projection = add(Theme.text("", 15, { TextColor3 = Theme.Navy })) :: TextLabel

		-- Hold to open the night (0.4 s). Commits once on the server.
		local open = Theme.button("Hold to open " .. s.day, Theme.Green)
		open.Name = "OpenNight"
		open.AutoButtonColor = false
		add(open)
		local bar = Theme.make("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Theme.DarkGreen,
			BackgroundTransparency = 0.5,
			ZIndex = 41,
			Parent = open,
		}, { Theme.corner(10) })
		local holding = 0
		local sent = false
		local function beginHold()
			if sent then
				return
			end
			holding += 1
			local id = holding
			local t0 = os.clock()
			task.spawn(function()
				while holding == id and panel == root do
					local a = (os.clock() - t0) / HOLD
					bar.Size = UDim2.fromScale(math.min(1, a), 1)
					if a >= 1 then
						sent = true
						open.Text = "Opening…"
						Net.Event("RevenueAction"):FireServer("open", s.night, price)
						return
					end
					task.wait()
				end
				bar.Size = UDim2.fromScale(0, 1)
			end)
		end
		local function endHold()
			holding += 1
		end
		open.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
				or input.KeyCode == Enum.KeyCode.Return
			then
				beginHold()
			end
		end)
		open.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
				or input.KeyCode == Enum.KeyCode.Return
			then
				endHold()
			end
		end)

		refreshPrice = function()
			value.Text = money(price)
			fill.Size = UDim2.fromScale((price - h.min) / math.max(1, h.max - h.min), 1)
			local share = Rules.Share(price, s.anchor, s.competitor)
			local pick = Rules.Round(s.available * share)
			local revenue = pick * price
			local vsComp = if price > s.competitor
				then "above"
				elseif price < s.competitor then "below"
				else "level with"
			projection.Text = string.format(
				"Projected pickup ≈ <b>%d of %d</b> sellable rooms (%d%%)\nNew-sales revenue ≈ %s · you are %s the competitor",
				pick,
				s.available,
				Rules.Round(share * 100),
				money(revenue),
				vsComp
			)
		end
		setPrice(price)
		GuiService.SelectedObject = plus
	end

	if s.coach then
		local coach = add(Theme.text("🎓 " .. s.coach, 14, {
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(229, 244, 212),
		}))
		Theme.corner(8).Parent = coach
		Theme.pad(8).Parent = coach
	end

	if #s.ledger > 0 then
		local lines = { "<b>LEDGER</b>  night · price · new · stay · RevPAR" }
		for _, r in s.ledger do
			table.insert(
				lines,
				string.format(
					"%s%s · %s · %d · %d · S$%.2f",
					string.sub(r.day, 1, 3),
					if r.event then " " .. string.sub(r.event, 1, 4) else "",
					money(r.price),
					r.sold,
					r.locked,
					r.revpar
				)
			)
		end
		add(Theme.text(table.concat(lines, "\n"), 13, { Font = Theme.Mono, TextColor3 = Theme.Ink }))
	end

	local stand = Theme.button("Stand up", Theme.Navy, Theme.White)
	stand.TextSize = 15
	add(stand)
	stand.Activated:Connect(closePanel)
end

function RevenueDesk.Mount(screen: ScreenGui)
	gui = screen
	-- Keyboard nudges while the terminal is open. On a gamepad the D-pad moves the selection between − and +,
	-- and A presses them (GuiService selection).
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not panel or not state or state.done then
			return
		end
		if input.KeyCode == Enum.KeyCode.Left then
			setPrice(price - state.hotel.step)
		elseif input.KeyCode == Enum.KeyCode.Right then
			setPrice(price + state.hotel.step)
		end
	end)
end

-- Server state: { kind = "desk" | "letter", ... } or nil to close everything.
function RevenueDesk.Show(s: any)
	if s == nil then
		state = nil
		closePanel()
		closeLetter()
		return
	end
	if s.kind == "letter" then
		showLetter(s)
		return
	end
	closeLetter()
	local newWeek = state == nil or state.hotel.id ~= s.hotel.id
	-- Retain the last setting between nights (GDD §6 step 3).
	if newWeek or price == 0 then
		price = s.price
	end
	state = s
	buildPanel()
end

function RevenueDesk.IsOpen(): boolean
	return panel ~= nil
end

return RevenueDesk
