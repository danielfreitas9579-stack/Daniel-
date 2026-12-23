--!strict
-- Controles do jogador (teclado, controle e toque) e recebimento das mensagens do servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local GameData = require(ReplicatedStorage.Shared.GameData)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Hud = require(script:WaitForChild("Hud")) :: any
local Fx = require(script:WaitForChild("Fx")) :: any
local Animate = require(script:WaitForChild("Animate")) :: any

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local enemies = workspace:WaitForChild("Inimigos")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local acao = remotes:WaitForChild("Acao") :: RemoteEvent
local evento = remotes:WaitForChild("Evento") :: RemoteEvent

Hud.send = function(kind: string, a: any?, b: any?)
	acao:FireServer(kind, a, b)
end

local function getRoot(): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else -Vector3.zAxis
end

-- Mira: inimigo mais próximo ao alcance; se não houver, para onde a câmera olha.
local function aim(root: BasePart, range: number): Vector3
	local forward = flat(camera.CFrame.LookVector)
	local best, bestScore = forward, math.huge
	for _, model in enemies:GetChildren() do
		local target = model:FindFirstChild("HumanoidRootPart")
		if target and target:IsA("BasePart") then
			local delta = target.Position - root.Position
			local distance = delta.Magnitude
			if distance < range then
				local dot = flat(delta):Dot(forward)
				local score = distance * (1.6 - dot)
				if (distance < 13 or dot > 0.5) and score < bestScore then
					best, bestScore = flat(delta), score
				end
			end
		end
	end
	return best
end

local function face(root: BasePart, direction: Vector3)
	root.CFrame = CFrame.lookAlong(root.Position, direction)
end

-- Animação de golpe do próprio Roblox (R15 e R6).
local track: AnimationTrack? = nil
local trackFor: Humanoid? = nil
local function playSlash(humanoid: Humanoid)
	if trackFor ~= humanoid then
		trackFor, track = humanoid, nil
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = if humanoid.RigType == Enum.HumanoidRigType.R15 then "rbxassetid://522635514" else "rbxassetid://129967390"
			local ok, result = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok then
				track = result
				result.Priority = Enum.AnimationPriority.Action
			end
		end
	end
	if track then
		track:Play(0.05, 1, 1.4)
	end
end

local lastAttack = 0
local function attack()
	local root, humanoid = getRoot()
	local p: Stats.Profile? = Hud.profile
	if not root or not humanoid or not p or os.clock() - lastAttack < 0.38 / Stats.derive(p).atkSpeed then
		return
	end
	lastAttack = os.clock()
	local direction = aim(root, 14)
	face(root, direction)
	playSlash(humanoid)
	acao:FireServer("ataque", direction)
end

local function skill(id: string)
	local root, humanoid = getRoot()
	local p: Stats.Profile? = Hud.profile
	if not root or not humanoid or not p or not p.skills[id] then
		return
	end
	local direction = aim(root, 75)
	face(root, direction)
	playSlash(humanoid)
	acao:FireServer("tecnica", id, direction)
end

local lastDodge = 0
local function dodge()
	local root, humanoid = getRoot()
	if not root or not humanoid or os.clock() - lastDodge < GameData.DODGE_COOLDOWN + 0.05 then
		return
	end
	lastDodge = os.clock()
	local direction = if humanoid.MoveDirection.Magnitude > 0.1 then flat(humanoid.MoveDirection) else flat(root.CFrame.LookVector)
	acao:FireServer("esquiva", direction)
	face(root, direction)
	-- Para antes de paredes.
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: Instance, enemies }
	params.CollisionGroup = "Jogadores"
	local hit = workspace:Raycast(root.Position, direction * (GameData.DODGE_DISTANCE + 2), params)
	-- Subida suave não é parede.
	local distance = if hit and hit.Normal.Y < 0.5 then math.max(0, hit.Distance - 2) else GameData.DODGE_DISTANCE
	local velocity = direction * distance / GameData.DODGE_TIME
	local elapsed = 0
	while elapsed < GameData.DODGE_TIME and root.Parent do
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(0, root.AssemblyLinearVelocity.Y), velocity.Z)
		elapsed += RunService.Heartbeat:Wait()
	end
	root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
end

-- Entrada ------------------------------------------------------------------
local playing = false
local holding: InputObject? = nil
local actions: { [string]: () -> () } = {
	ataque = attack,
	esquiva = dodge,
	vida = function()
		acao:FireServer("pocao", "vida")
	end,
	chakra = function()
		acao:FireServer("pocao", "chakra")
	end,
}
for id in GameData.Skills do
	if id ~= "passo_relampago" then
		actions[id] = function()
			skill(id)
		end
	end
end
local KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Q] = "lamina_vento", [Enum.KeyCode.E] = "esfera_chakra", [Enum.KeyCode.R] = "pulso_celeste", [Enum.KeyCode.F] = "ceu_partido",
	[Enum.KeyCode.LeftShift] = "esquiva", [Enum.KeyCode.One] = "vida", [Enum.KeyCode.Two] = "chakra",
	[Enum.KeyCode.ButtonL1] = "lamina_vento", [Enum.KeyCode.ButtonR1] = "esfera_chakra", [Enum.KeyCode.ButtonL2] = "pulso_celeste",
	[Enum.KeyCode.ButtonY] = "ceu_partido", [Enum.KeyCode.ButtonB] = "esquiva", [Enum.KeyCode.DPadUp] = "vida", [Enum.KeyCode.DPadDown] = "chakra",
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not playing then
		return
	end
	if input.KeyCode == Enum.KeyCode.M then
		Hud.toggleMenu()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		if not Hud.isOpen() then
			holding = input
		end
	elseif KEYS[input.KeyCode] then
		actions[KEYS[input.KeyCode]]()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if holding == input then
		holding = nil
	end
end)
for _, holder in { Hud.gui.Acoes, Hud.gui.Pocoes } do
	for _, button in holder:GetChildren() do
		if button:IsA("TextButton") then
			button.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
					return
				end
				if button.Name == "ataque" then
					holding = input
				elseif actions[button.Name] then
					actions[button.Name]()
				end
			end)
		end
	end
end

-- Indicador do objetivo ------------------------------------------------------
local beacon = Instance.new("Part")
beacon.Name = "Objetivo"
beacon.Anchored, beacon.CanCollide, beacon.CanQuery, beacon.CanTouch, beacon.CastShadow = true, false, false, false, false
beacon.Shape = Enum.PartType.Cylinder
beacon.Material = Enum.Material.Neon
beacon.Color = Color3.fromRGB(255, 214, 120)
beacon.Transparency = 0.75
beacon.Size = Vector3.new(90, 1.4, 1.4)
local sign = Instance.new("BillboardGui")
sign.Size = UDim2.fromOffset(110, 26)
sign.AlwaysOnTop = true
sign.LightInfluence = 0
sign.StudsOffsetWorldSpace = Vector3.new(0, -36, 0)
local signText = Instance.new("TextLabel")
signText.Size = UDim2.fromScale(1, 1)
signText.BackgroundTransparency = 1
signText.Font = Enum.Font.FredokaOne
signText.TextSize = 17
signText.TextColor3 = Color3.fromRGB(255, 220, 140)
signText.TextStrokeTransparency = 0.3
signText.Parent = sign
sign.Parent = beacon
beacon.Parent = workspace

local ZONES = { { -118, "Vila de Aokiri" }, { -322, "Campos do Portão" }, { -622, "Bosque das Sombras" }, { -math.huge, "Templo Abandonado" } }
local zone = ""
local hudElapsed = 0
RunService.Heartbeat:Connect(function(dt)
	if holding then
		attack()
	end
	hudElapsed += dt
	if hudElapsed < 0.1 then
		return
	end
	hudElapsed = 0
	Hud.update()
	local root = getRoot()
	if not root then
		return
	end
	local p: Stats.Profile? = Hud.profile
	Hud.updateMap(root.Position, camera.CFrame.LookVector, if p then GameData.Marks[Stats.objective(p).mark] else nil, zone)
	if p then
		local mark = GameData.Marks[Stats.objective(p).mark]
		local distance = (mark - root.Position).Magnitude
		beacon.CFrame = CFrame.new(mark + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		beacon.Transparency = if distance < 25 then 1 else 0.75
		sign.Enabled = distance >= 25
		signText.Text = `{math.floor(distance)} passos`
	end
	for _, z in ZONES do
		if root.Position.Z > (z[1] :: number) then
			if zone ~= z[2] then
				zone = z[2] :: string
				if playing then
					Hud.title(zone)
				end
			end
			break
		end
	end
end)

-- Mensagens do servidor --------------------------------------------------------
local handlers: { [string]: (data: any) -> () } = {
	estado = Hud.setProfile,
	aviso = function(text)
		Hud.toast(text)
		Fx.sound("aviso", nil, 0.25)
	end,
	missao = function(title)
		Hud.toast("Nova missão: " .. title)
	end,
	fala = Hud.dialogue,
	grito = Hud.shout,
	loja = Hud.openShop,
	nivel = function(level)
		Hud.title("NÍVEL " .. level)
		Fx.sound("aviso", nil, 0.5)
	end,
	ganho = function(data)
		Hud.toast(`+{data.xp} XP   +{data.coins} moedas`)
	end,
	recarga = function(data)
		Hud.cooldown(data.id, data.time)
	end,
	ferido = Hud.hurt,
}
evento.OnClientEvent:Connect(function(kind: string, data: any)
	local handler: ((any) -> ())? = handlers[kind] or Fx[kind]
	if handler then
		handler(data)
	end
end)

local function layout()
	Hud.layout(UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()
Hud.start()
Animate.start()

if GameData.Sounds.musica ~= "" then
	local music = Instance.new("Sound")
	music.Name = "Musica"
	music.SoundId = GameData.Sounds.musica
	music.Looped = true
	music.Volume = 0.25
	music.Parent = SoundService
	music:Play()
end

-- Tela de abertura: a câmera passeia pela vila até o jogador tocar em JOGAR.
Hud.showGame(false)
local function orbit()
	local a = os.clock() * 0.06
	local eye = Vector3.new(math.sin(a) * 62, 34 + math.sin(a * 1.7) * 6, 8 + math.cos(a) * 62)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(0, 12, 10))
end
local orbiting = RunService.RenderStepped:Connect(orbit)
Hud.gui.Abertura.Logo.Jogar.Activated:Connect(function()
	if playing then
		return
	end
	playing = true
	orbiting:Disconnect()
	camera.CameraType = Enum.CameraType.Custom
	local _, humanoid = getRoot()
	if humanoid then
		camera.CameraSubject = humanoid
	end
	Hud.showGame(true)
	Hud.title(if zone ~= "" then zone else "Vila de Aokiri")
	acao:FireServer("pronto")
end)
-- O minimapa ocupa o lugar da lista de jogadores.
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
