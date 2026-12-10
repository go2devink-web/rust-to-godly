-- Summoned allies: necromancer bone servants (melee) and soldier reinforcements (rifle).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Enemies = require(script.Parent.Enemies)

local Servants = {}

local list = {}
local folder = nil
local rng = Random.new(5150)

local BONE = Color3.fromRGB(234, 230, 210)
local BONE_DARK = Color3.fromRGB(210, 206, 188)
local OLIVE = Color3.fromRGB(78, 92, 60)
local OLIVE_DARK = Color3.fromRGB(52, 62, 40)
local GUNMETAL = Color3.fromRGB(44, 46, 48)

function Servants.init(parent)
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Servants"
	folder.Parent = parent
	list = {}
end

local function newPart(name, size, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Material = material or Enum.Material.Slate
	p.Color = color
	p.Transparency = transparency or 0
	p.Parent = folder
	return p
end

local function weldTo(root, part)
	part.CFrame = root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

local function buildBoneServant(model, position)
	local skull = newPart("Skull", Vector3.new(1.3, 1.3, 1.3), BONE)
	skull.CFrame = CFrame.new(position + Vector3.new(0, 4, 0))
	skull.Parent = model
	model.PrimaryPart = skull

	local jaw = newPart("Jaw", Vector3.new(1.0, 0.4, 0.9), BONE_DARK)
	jaw.CFrame = skull.CFrame * CFrame.new(0, -0.7, -0.1)
	jaw.Parent = model
	weldTo(skull, jaw)

	local body = newPart("Body", Vector3.new(1.5, 1.8, 1.1), BONE_DARK)
	body.CFrame = skull.CFrame * CFrame.new(0, -1.9, 0)
	body.Parent = model
	weldTo(skull, body)

	for _, side in ipairs({ -1, 1 }) do
		local eye = newPart("Eye", Vector3.new(0.28, 0.28, 0.16), Color3.fromRGB(150, 255, 140), Enum.Material.Neon)
		eye.CFrame = skull.CFrame * CFrame.new(side * 0.3, 0.12, -0.66)
		eye.Parent = model
		weldTo(skull, eye)
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 255, 140)
	light.Range = 16
	light.Brightness = 1.4
	light.Parent = skull

	return skull
end

local function buildSoldier(model, position)
	local torso = newPart("Torso", Vector3.new(1.6, 1.8, 1.0), OLIVE)
	torso.CFrame = CFrame.new(position + Vector3.new(0, 3.4, 0))
	torso.Parent = model
	model.PrimaryPart = torso

	local helmet = newPart("Helmet", Vector3.new(1.3, 0.8, 1.3), OLIVE_DARK, Enum.Material.Metal)
	helmet.CFrame = torso.CFrame * CFrame.new(0, 1.25, 0)
	helmet.Parent = model
	weldTo(torso, helmet)

	local visor = newPart("Visor", Vector3.new(1.0, 0.22, 0.2), Color3.fromRGB(30, 34, 30), Enum.Material.SmoothPlastic)
	visor.CFrame = torso.CFrame * CFrame.new(0, 1.2, -0.62)
	visor.Parent = model
	weldTo(torso, visor)

	local legL = newPart("LegL", Vector3.new(0.55, 1.6, 0.55), OLIVE_DARK)
	legL.CFrame = torso.CFrame * CFrame.new(-0.4, -1.6, 0)
	legL.Parent = model
	weldTo(torso, legL)

	local legR = newPart("LegR", Vector3.new(0.55, 1.6, 0.55), OLIVE_DARK)
	legR.CFrame = torso.CFrame * CFrame.new(0.4, -1.6, 0)
	legR.Parent = model
	weldTo(torso, legR)

	local rifle = newPart("Rifle", Vector3.new(0.25, 0.3, 2.2), GUNMETAL, Enum.Material.Metal)
	rifle.CFrame = torso.CFrame * CFrame.new(0.75, 0.1, -0.7)
	rifle.Parent = model
	weldTo(torso, rifle)

	local mag = newPart("Magazine", Vector3.new(0.22, 0.6, 0.3), GUNMETAL, Enum.Material.Metal)
	mag.CFrame = torso.CFrame * CFrame.new(0.75, -0.3, -0.5)
	mag.Parent = model
	weldTo(torso, mag)

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(120, 160, 110)
	light.Range = 14
	light.Brightness = 1
	light.Parent = torso

	-- parachute canopy that lowers them in
	local canopy = newPart("Canopy", Vector3.new(5, 0.25, 5), Color3.fromRGB(96, 110, 74), Enum.Material.Fabric, 0.1)
	canopy.CFrame = CFrame.new(position + Vector3.new(0, 10, 0))
	canopy.Parent = model

	local cord = newPart("Cord", Vector3.new(0.08, 4, 0.08), Color3.fromRGB(220, 220, 210))
	cord.CFrame = torso.CFrame * CFrame.new(0, 3.0, 0)
	cord.Parent = model
	weldTo(torso, cord)
	weldTo(torso, canopy)
	canopy.CFrame = torso.CFrame * CFrame.new(0, 5.5, 0)

	task.delay(1.4, function()
		if canopy.Parent then
			TweenService:Create(canopy, TweenInfo.new(0.4), {
				Transparency = 1,
			}):Play()
			task.delay(0.5, function()
				if canopy.Parent then
					canopy:Destroy()
				end
			end)
		end
	end)

	return torso
end

function Servants.spawn(owner, position, damage, lifetime, kind)
	if not folder then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = (kind == "soldier") and "Soldier" or "BoneServant"

	local root
	if kind == "soldier" then
		root = buildSoldier(model, position)
	else
		root = buildBoneServant(model, position)
	end
	model.Parent = folder

	list[#list + 1] = {
		kind = kind or "bone",
		owner = owner,
		model = model,
		part = root,
		damage = damage,
		life = lifetime or 12,
		nextHit = 0,
		bob = rng:NextNumber(0, 6),
		ranged = (kind == "soldier"),
	}
	return model
end

local function nearestEnemy(position, maxDistance)
	local best = nil
	local bestDist = maxDistance or 45
	for _, enemy in ipairs(Enemies.list()) do
		if enemy.alive then
			local dist = (enemy.part.Position - position).Magnitude
			if dist < bestDist then
				best = enemy
				bestDist = dist
			end
		end
	end
	return best, bestDist
end

local function tracer(fromPos, toPos, color)
	local delta = toPos - fromPos
	local length = delta.Magnitude
	if length < 0.1 then
		return
	end
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.2
	beam.Size = Vector3.new(0.18, 0.18, length)
	beam.CFrame = CFrame.lookAt(fromPos, toPos) * CFrame.new(0, 0, -length / 2)
	beam.Parent = folder

	TweenService:Create(beam, TweenInfo.new(0.12), { Transparency = 1 }):Play()
	task.delay(0.15, function()
		if beam.Parent then
			beam:Destroy()
		end
	end)
end

function Servants.clear()
	for _, servant in ipairs(list) do
		if servant.model and servant.model.Parent then
			servant.model:Destroy()
		end
	end
	list = {}
end

function Servants.count()
	return #list
end

function Servants.countFor(owner)
	local n = 0
	for _, servant in ipairs(list) do
		if servant.owner == owner and servant.model and servant.model.Parent then
			n = n + 1
		end
	end
	return n
end

function Servants.update(dt)
	local now = os.clock()

	for index = #list, 1, -1 do
		local servant = list[index]
		if servant.life <= 0 or not servant.model.Parent or not servant.part.Parent then
			if servant.model and servant.model.Parent then
				servant.model:Destroy()
			end
			table.remove(list, index)
		else
			servant.life = servant.life - dt
			servant.bob = servant.bob + dt * 4

			local position = servant.part.Position
			local target = nearestEnemy(position, servant.ranged and 26 or 45)
			local goal = nil
			local attackRange = servant.ranged and 16 or 5

			if target then
				goal = target.part.Position
			else
				local ownerRoot = servant.owner and servant.owner.Character
					and servant.owner.Character:FindFirstChild("HumanoidRootPart")
				if ownerRoot then
					goal = ownerRoot.Position + Vector3.new(2.5, 2, 0)
				end
			end

			if goal then
				local flat = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
				if flat.Magnitude > attackRange then
					local dir = flat.Unit
					local step = (servant.ranged and 17 or 20) * dt
					local bob = math.sin(servant.bob) * 0.35
					servant.part.CFrame = CFrame.lookAt(
						position + dir * step + Vector3.new(0, bob, 0),
						position + dir * step + Vector3.new(0, bob, 0) + dir
					)
				elseif target then
					local look = Vector3.new(flat.X, 0, flat.Z)
					if look.Magnitude > 0.05 then
						servant.part.CFrame = CFrame.lookAt(position, position + look.Unit)
					end
				end

				if target and flat.Magnitude <= attackRange and now > servant.nextHit then
					servant.nextHit = now + (servant.ranged and 0.9 or 1.1)
					if servant.ranged then
						tracer(servant.part.Position + Vector3.new(0, 0.3, 0), target.part.Position, Color3.fromRGB(255, 235, 170))
					end
					Enemies.damage(target, servant.damage, servant.owner)
				end
			end
		end
	end
end

return Servants
