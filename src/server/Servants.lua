-- Necromancer's summoned bone servants: small floating skulls that hunt enemies for you.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Enemies = require(script.Parent.Enemies)

local Servants = {}

local list = {}
local folder = nil
local rng = Random.new(5150)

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

function Servants.spawn(owner, position, damage, lifetime)
	if not folder then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "BoneServant"

	local skull = newPart("Skull", Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(234, 230, 210))
	skull.CFrame = CFrame.new(position + Vector3.new(0, 4, 0))
	skull.Parent = model
	model.PrimaryPart = skull

	local jaw = newPart("Jaw", Vector3.new(1.0, 0.4, 0.9), Color3.fromRGB(210, 206, 188))
	jaw.CFrame = skull.CFrame * CFrame.new(0, -0.7, -0.1)
	jaw.Parent = model

	local body = newPart("Body", Vector3.new(1.5, 1.8, 1.1), Color3.fromRGB(200, 196, 178))
	body.CFrame = skull.CFrame * CFrame.new(0, -1.9, 0)
	body.Parent = model

	for _, part in ipairs({ jaw, body }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = skull
		weld.Part1 = part
		weld.Parent = part
	end

	for _, side in ipairs({ -1, 1 }) do
		local eye = newPart("Eye", Vector3.new(0.28, 0.28, 0.16), Color3.fromRGB(150, 255, 140), Enum.Material.Neon)
		eye.CFrame = skull.CFrame * CFrame.new(side * 0.3, 0.12, -0.66)
		eye.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = skull
		weld.Part1 = eye
		weld.Parent = eye
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 255, 140)
	light.Range = 16
	light.Brightness = 1.4
	light.Parent = skull

	model.Parent = folder

	list[#list + 1] = {
		owner = owner,
		model = model,
		part = skull,
		damage = damage,
		life = lifetime or 12,
		nextHit = 0,
		bob = rng:NextNumber(0, 6),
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

function Servants.clear()
	for _, servant in ipairs(list) do
		if servant.model and servant.model.Parent then
			servant.model:Destroy()
		end
	end
	list = {}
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
			local target = nearestEnemy(position, 45)
			local goal = nil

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
				if flat.Magnitude > 2.5 then
					local dir = flat.Unit
					local step = 20 * dt
					local bob = math.sin(servant.bob) * 0.35
					servant.part.CFrame = CFrame.lookAt(
						position + dir * step + Vector3.new(0, bob, 0),
						position + dir * step + Vector3.new(0, bob, 0) + dir
					)
				end
				if target and flat.Magnitude < 5 and now > servant.nextHit then
					servant.nextHit = now + 1.1
					Enemies.damage(target, servant.damage, servant.owner)
					local burst = Instance.new("Part")
					burst.Shape = Enum.PartType.Ball
					burst.Anchored = true
					burst.CanCollide = false
					burst.CanQuery = false
					burst.CanTouch = false
					burst.Material = Enum.Material.Neon
					burst.Color = Color3.fromRGB(150, 255, 140)
					burst.Transparency = 0.4
					burst.Size = Vector3.new(1.5, 1.5, 1.5)
					burst.Position = target.part.Position
					burst.Parent = folder
					TweenService:Create(burst, TweenInfo.new(0.25), {
						Size = Vector3.new(6, 6, 6),
						Transparency = 1,
					}):Play()
					task.delay(0.3, function()
						if burst.Parent then
							burst:Destroy()
						end
					end)
				end
			end
		end
	end
end

return Servants
