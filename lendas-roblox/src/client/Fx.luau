--!strict
-- Efeitos visuais e sonoros. Tudo aqui é só aparência: o dano fica no servidor.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local GameData = require(ReplicatedStorage.Shared.GameData)

local Fx = {}
local folder = Instance.new("Folder")
folder.Name = "Efeitos"
folder.Parent = workspace

local function part(size: Vector3, cf: CFrame, color: Color3, transparency: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = transparency or 0
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	return p
end

local function fade(p: BasePart, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	goal.Transparency = goal.Transparency or 1
	TweenService:Create(p, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, time + 0.05)
end

function Fx.sound(name: string, position: Vector3?, volume: number?)
	local id = GameData.Sounds[name]
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = 0.92 + math.random() * 0.16
	sound.RollOffMaxDistance = 160
	if position then
		local anchor = part(Vector3.one, CFrame.new(position), Color3.new(), 1)
		sound.Parent = anchor
		Debris:AddItem(anchor, 3)
	else
		sound.Parent = SoundService
		Debris:AddItem(sound, 3)
	end
	sound:Play()
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2)

local function sparks(position: Vector3, color: Color3, count: number, spread: number)
	for _ = 1, count do
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 2
		local size = 0.3 + math.random() * 0.6
		local p = part(Vector3.one * size, CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), color)
		fade(p, 0.35 + math.random() * 0.25, { CFrame = CFrame.new(position + dir * spread) * CFrame.Angles(math.random() * 6, 0, 0), Size = Vector3.one * 0.05, Transparency = 0.4 })
	end
end

function Fx.explosao(data: any)
	local at, r, color = data.position, data.radius, data.color
	local ball = part(Vector3.one * r * 0.5, CFrame.new(at), color, 0.2, Enum.PartType.Ball)
	fade(ball, 0.35, { Size = Vector3.one * r * 1.7 })
	local ring = part(Vector3.new(0.5, 2, 2), CFrame.new(at) * FLAT, color:Lerp(Color3.new(1, 1, 1), 0.5), 0.3, Enum.PartType.Cylinder)
	fade(ring, 0.4, { Size = Vector3.new(0.2, r * 2, r * 2) })
	sparks(at, color, 10, r * 0.7)
	Fx.sound("explosao", at, 0.45)
end

function Fx.aviso_area(data: any)
	local base = CFrame.new(data.position + Vector3.new(0, 0.25, 0)) * FLAT
	local d = data.radius * 2
	local edge = part(Vector3.new(0.15, d, d), base, Color3.fromRGB(255, 60, 40), 0.72, Enum.PartType.Cylinder)
	local fill = part(Vector3.new(0.2, 0.5, 0.5), base, Color3.fromRGB(255, 90, 50), 0.45, Enum.PartType.Cylinder)
	TweenService:Create(fill, TweenInfo.new(data.time, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, d, d) }):Play()
	Debris:AddItem(edge, data.time)
	Debris:AddItem(fill, data.time)
end

-- Meia-lua feita de segmentos.
local function crescent(cf: CFrame, radius: number, width: number, color: Color3, tilt: number): { BasePart }
	local parts = {}
	for i = -3, 3 do
		local a = i * 0.3
		local w = width * (1 - math.abs(i) * 0.22)
		local offset = cf * CFrame.Angles(0, 0, tilt) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radius)
		table.insert(parts, part(Vector3.new(radius * 0.33, 0.18, w), offset, if i % 2 == 0 then color else color:Lerp(Color3.new(1, 1, 1), 0.5), 0.1))
	end
	return parts
end

function Fx.corte(data: any)
	local tilt = ({ 0.45, -0.45, 0.1, 1.4 })[data.combo] or 0
	local size = if data.combo == 4 then 8 else 6
	local cf = CFrame.lookAlong(data.position, data.direction)
	for _, p in crescent(cf, size, 1.6, data.color, tilt) do
		fade(p, 0.22, { CFrame = p.CFrame * CFrame.new(0, 0, -2), Size = Vector3.new(p.Size.X, 0.05, 0.1) })
	end
	Fx.sound("golpe", data.position, 0.35)
end

-- Move peças para a frente até o fim do percurso.
local function travel(parts: { BasePart }, direction: Vector3, speed: number, distance: number)
	local starts: { [BasePart]: CFrame } = {}
	for _, p in parts do
		starts[p] = p.CFrame
	end
	local travelled = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		travelled += speed * dt
		if travelled >= distance then
			connection:Disconnect()
			for _, p in parts do
				fade(p, 0.15, {})
			end
			return
		end
		for p, start in starts do
			p.CFrame = start + direction * travelled
		end
	end)
end

function Fx.lamina(data: any)
	local cf = CFrame.lookAlong(data.position - data.direction * 4, data.direction)
	local parts = crescent(cf, 5 * data.size, 2 * data.size, data.color, if data.size > 2 then math.pi / 2 else 0.15)
	travel(parts, data.direction, data.speed, data.distance)
	Fx.sound("tecnica", data.position, 0.6)
end

function Fx.flecha(data: any)
	local arrow = part(Vector3.new(0.3, 0.3, 3), CFrame.lookAlong(data.position, data.direction), Color3.fromRGB(255, 130, 70))
	travel({ arrow }, data.direction, data.speed, data.distance)
end

function Fx.esfera(data: any)
	local core = part(Vector3.one * 3, CFrame.new(data.position), Color3.fromRGB(205, 240, 255), 0, Enum.PartType.Ball)
	local aura = part(Vector3.one * 5, CFrame.new(data.position), GameData.Skills.esfera_chakra.color, 0.55, Enum.PartType.Ball)
	local elapsed = 0
	Fx.sound("tecnica", data.position, 0.5)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		local goal = if data.target and data.target.Parent then data.target.Position else data.goal
		local t = math.min(1, elapsed / data.time)
		local at = data.position:Lerp(goal, t) + Vector3.new(0, math.sin(t * math.pi) * 3, 0)
		core.Position = at
		aura.Position = at
		aura.Size = Vector3.one * (5 + math.sin(elapsed * 40) * 0.8)
		if t >= 1 then
			connection:Disconnect()
			core:Destroy()
			aura:Destroy()
		end
	end)
end

function Fx.pilar(data: any)
	for i = 1, 3 do
		local w = 12 - i * 3
		local p = part(Vector3.new(120, w, w), CFrame.new(data.position + Vector3.new(0, 56, 0)) * FLAT, data.color:Lerp(Color3.new(1, 1, 1), i * 0.25), 0.7 - i * 0.12, Enum.PartType.Cylinder)
		fade(p, 0.9, { Size = Vector3.new(120, 0.2, 0.2) })
	end
	Fx.sound("tecnica", data.position, 0.7)
end

function Fx.esquiva(data: any)
	local color = if data.lightning then GameData.Skills.passo_relampago.color else Color3.fromRGB(220, 235, 255)
	local length = GameData.DODGE_DISTANCE
	for i = -1, 1 do
		local side = data.direction:Cross(Vector3.yAxis) * i * 1.2
		local cf = CFrame.lookAlong(data.position + data.direction * length / 2 + side + Vector3.new(0, i * 0.8, 0), data.direction)
		local p = part(Vector3.new(0.25, 0.25, length), cf, color, if data.lightning then 0.1 else 0.6)
		fade(p, 0.3, { Size = Vector3.new(0.02, 0.02, length) })
	end
	if data.lightning then
		sparks(data.position + data.direction * length, color, 8, 6)
		Fx.sound("tecnica", data.position, 0.4)
	end
end

function Fx.morte(data: any)
	sparks(data.position, Color3.fromRGB(120, 112, 130), 12, 5 * data.scale)
	sparks(data.position, Color3.fromRGB(255, 130, 70), 8, 4 * data.scale)
end

function Fx.dano(data: any)
	local start = data.position + Vector3.new(math.random(-15, 15) / 10, 3.5, 0)
	local anchor = part(Vector3.one, CFrame.new(start), Color3.new(), 1)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(120, 40)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = 140
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextSize = if data.crit then 32 else 22
	text.TextColor3 = if data.crit then Color3.fromRGB(255, 205, 90) else Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = tostring(data.amount) .. (if data.crit then "!" else "")
	text.Parent = board
	board.Parent = anchor
	TweenService:Create(anchor, TweenInfo.new(0.7), { Position = start + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.75)
	-- Pisca o inimigo atingido
	if data.model and data.model.Parent and not data.model:FindFirstChild("Brilho") then
		local glow = Instance.new("Highlight")
		glow.Name = "Brilho"
		glow.FillColor = Color3.new(1, 1, 1)
		glow.FillTransparency = 0.35
		glow.OutlineTransparency = 1
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = data.model
		Debris:AddItem(glow, 0.1)
	end
end

return Fx
