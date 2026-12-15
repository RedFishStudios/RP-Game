--!strict
-- Server-owned NPCs: R15 rigs built from a HumanoidDescription, coloured per role (GDD plate 10),
-- animated from the server with Roblox's default walk/idle clips (the rig's Animate LocalScript cannot run on
-- an NPC). Joints are AnimationConstraints on current rigs: never touch them directly.

local Players = game:GetService("Players")

local World = require(script.Parent.World)

local Npc = {}

local SKIN_TONES = {
	Color3.fromRGB(255, 214, 120),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(198, 140, 100),
	Color3.fromRGB(150, 100, 70),
	Color3.fromRGB(255, 226, 180),
}

export type Look = {
	shirt: Color3,
	pants: Color3,
	skin: Color3?,
	prop: string?, -- Suitcase | Card | Map | Handbag | Clipboard
	hat: Color3?, -- simple hat block (chef toque etc.)
	tallHat: boolean?,
}

export type SpawnOpts = {
	name: string,
	look: Look,
	cframe: CFrame,
	parent: Instance,
	anchored: boolean?,
	walkSpeed: number?,
}

local function makeProp(kind: string, hand: BasePart): BasePart?
	local size, color, offset
	if kind == "Suitcase" then
		size, color, offset = Vector3.new(1.6, 2.2, 0.8), Color3.fromRGB(40, 110, 200), CFrame.new(0, -1.1, 0)
	elseif kind == "Card" then
		size, color, offset = Vector3.new(0.6, 0.05, 0.4), Color3.fromRGB(30, 60, 140), CFrame.new(0, -0.3, -0.3)
	elseif kind == "Map" then
		size, color, offset = Vector3.new(1.4, 1.0, 0.05), Color3.fromRGB(120, 200, 140), CFrame.new(0, -0.2, -0.6)
	elseif kind == "Handbag" then
		size, color, offset = Vector3.new(1, 0.8, 0.4), Color3.fromRGB(150, 80, 200), CFrame.new(0, -0.7, 0)
	elseif kind == "Clipboard" then
		size, color, offset = Vector3.new(0.9, 1.2, 0.08), Color3.fromRGB(120, 80, 50), CFrame.new(0, -0.1, -0.5)
	else
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "Prop"
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = hand.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = p
	weld.Parent = p
	p.Parent = hand.Parent
	return p
end

local function makeHat(head: BasePart, color: Color3, tall: boolean)
	local p = Instance.new("Part")
	p.Name = "Hat"
	p.Shape = Enum.PartType.Cylinder
	p.Color = color
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	-- Cylinder axis is X; stand it upright.
	p.Size = if tall then Vector3.new(1.6, 1.3, 1.3) else Vector3.new(0.5, 1.5, 1.5)
	p.CFrame = head.CFrame * CFrame.new(0, (if tall then 1.3 else 0.75), 0) * CFrame.Angles(0, 0, math.rad(90))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = p
	weld.Parent = p
	p.Parent = head.Parent
end

function Npc.Spawn(o: SpawnOpts): Model
	local look = o.look
	local skin = look.skin or SKIN_TONES[math.random(1, #SKIN_TONES)]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = look.shirt
	desc.LeftLegColor = look.pants
	desc.RightLegColor = look.pants

	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = o.name
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed = o.walkSpeed or 10
	humanoid.BreakJointsOnDeath = false

	-- Take the default clip ids from the rig's Animate script, then drop the script.
	local clips: { [string]: string } = {}
	local animate = model:FindFirstChild("Animate")
	if animate then
		for _, child in animate:GetChildren() do
			local anim = child:FindFirstChildOfClass("Animation")
			if anim then
				clips[child.Name] = anim.AnimationId
			end
		end
		animate:Destroy()
	end

	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = o.anchored == true
	model:PivotTo(o.cframe)

	if look.prop then
		local hand = model:FindFirstChild("RightHand") :: BasePart?
		if hand then
			makeProp(look.prop, hand)
		end
	end
	if look.hat then
		local head = model:FindFirstChild("Head") :: BasePart?
		if head then
			makeHat(head, look.hat, look.tallHat == true)
		end
	end

	World.SetCollisionGroup(model, World.Groups.Npcs)
	model.Parent = o.parent
	if not root.Anchored then
		root:SetNetworkOwner(nil)
	end

	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	local function load(name: string): AnimationTrack?
		local id = clips[name]
		if not id then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		return if ok then track else nil
	end
	local idle, walk = load("idle"), load("walk")
	if idle then
		idle.Looped = true
		idle:Play()
	end
	if walk then
		walk.Looped = true
		humanoid.Running:Connect(function(speed)
			if speed > 0.5 then
				if not walk.IsPlaying then
					walk:Play(0.15)
				end
			elseif walk.IsPlaying then
				walk:Stop(0.2)
			end
		end)
	end
	return model
end

-- Walks through `points` in order (yields). Returns false if the model was removed on the way or a newer
-- Walk call took over. GDD §5: a guest blocked for 3 seconds moves on to the next waypoint.
function Npc.Walk(model: Model, points: { Vector3 }): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	local walkId = ((model:GetAttribute("WalkId") :: number?) or 0) + 1
	model:SetAttribute("WalkId", walkId)
	local function superseded()
		return model:GetAttribute("WalkId") ~= walkId
	end
	for _, p in points do
		if not model.Parent or superseded() then
			return false
		end
		humanoid:MoveTo(p)
		local done = false
		local conn = humanoid.MoveToFinished:Connect(function()
			done = true
		end)
		local started = os.clock()
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local lastPos = root and root.Position
		local stuckSince = os.clock()
		while not done and model.Parent do
			task.wait(0.1)
			if superseded() then
				conn:Disconnect()
				return false
			end
			if root then
				if lastPos and (root.Position - lastPos).Magnitude > 0.2 then
					stuckSince = os.clock()
				end
				lastPos = root.Position
			end
			if os.clock() - stuckSince > 3 or os.clock() - started > 12 then
				-- Blocked: hop to the waypoint so the queue keeps moving.
				model:PivotTo(CFrame.new(p) * (model:GetPivot() - model:GetPivot().Position))
				break
			end
		end
		conn:Disconnect()
	end
	return model.Parent ~= nil and not superseded()
end

-- Turns the NPC to face a point (instant).
function Npc.Face(model: Model, target: Vector3)
	local pivot = model:GetPivot()
	model:PivotTo(CFrame.lookAt(pivot.Position, Vector3.new(target.X, pivot.Position.Y, target.Z)))
end

return Npc
