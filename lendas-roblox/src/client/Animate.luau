--!strict
-- Animação dos inimigos feita por código: andar, golpear e barra de vida.
local RunService = game:GetService("RunService")
local GameData = require(game:GetService("ReplicatedStorage").Shared.GameData)

local Animate = {}
type Rig = { root: BasePart, joints: { [string]: Motor6D }, base: { [string]: CFrame }, phase: number, swingAt: number, amp: number }
local rigs: { [Model]: Rig } = {}
local JOINTS = { "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip", "Neck" }

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local torso: any = model:WaitForChild("Torso", 5)
	local head: any = model:WaitForChild("Head", 5)
	if not root or not torso or not head then
		return
	end
	local rig: Rig = { root = root :: BasePart, joints = {}, base = {}, phase = math.random() * 6, swingAt = 0, amp = 0 }
	for _, name in JOINTS do
		local joint = torso:WaitForChild(name, 5)
		if not joint then
			return
		end
		rig.joints[name] = joint
		rig.base[name] = joint.C0
	end
	rigs[model] = rig
	model:GetAttributeChangedSignal("Golpe"):Connect(function()
		rig.swingAt = os.clock()
	end)
	local fill = head:WaitForChild("Placa"):WaitForChild("Barra"):WaitForChild("Cheia")
	local function life()
		local hp, max = model:GetAttribute("Hp") or 1, model:GetAttribute("MaxHp") or 1
		fill.Size = UDim2.fromScale(math.clamp((hp :: number) / (max :: number), 0, 1), 1)
	end
	model:GetAttributeChangedSignal("Hp"):Connect(life)
	life()
end

function Animate.start()
	local folder = workspace:WaitForChild("Inimigos")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(model)
		rigs[model :: Model] = nil
	end)
	for _, model in folder:GetChildren() do
		task.spawn(add, model)
	end
	RunService.RenderStepped:Connect(function(dt)
		local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
		for model, rig in rigs do
			if (rig.root.Position - eye).Magnitude > 220 then
				continue
			end
			local v = rig.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			rig.amp += (math.min(1, speed / 9) - rig.amp) * math.min(1, dt * 10)
			local size = GameData.Enemies[model.Name].scale
			rig.phase += dt * (2 + speed * 0.75 / size)
			local step = math.sin(rig.phase) * 0.85 * rig.amp
			local breathe = math.sin(now * 2 + rig.phase * 0.1) * 0.04
			-- Golpe: ergue o braço por 0,3 s e desce rápido.
			local t, arm = now - rig.swingAt, -step * 0.7 + 0.15
			if t < 0.3 then
				arm = 2.7 * math.sin(t / 0.3 * math.pi / 2)
			elseif t < 0.6 then
				arm = 2.7 - 2.4 * math.min(1, (t - 0.3) / 0.1)
			end
			local pose: { [string]: number } = { ["Left Shoulder"] = step * 0.7 + breathe, ["Right Shoulder"] = arm, ["Left Hip"] = -step, ["Right Hip"] = step, Neck = breathe }
			for name, angle in pose do
				rig.joints[name].C0 = rig.base[name] * CFrame.Angles(angle, 0, 0)
			end
		end
	end)
end

return Animate
