--!strict
-- Ponto de partida do servidor: junta progresso, missões, loja, combate e inimigos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")
local GameData = require(ReplicatedStorage.Shared.GameData)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Profiles = require("./Profiles")
local Enemies = require("./Enemies")
local Combat = require("./Combat")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local acao = remotes:WaitForChild("Acao") :: RemoteEvent
local evento = remotes:WaitForChild("Evento") :: RemoteEvent

-- Personagens e inimigos se atravessam; inimigos também atravessam árvores para não ficarem presos.
for _, name in { "Jogadores", "Inimigos", "Cenario" } do
	PhysicsService:RegisterCollisionGroup(name)
end
PhysicsService:CollisionGroupSetCollidable("Jogadores", "Inimigos", false)
PhysicsService:CollisionGroupSetCollidable("Jogadores", "Jogadores", false)
PhysicsService:CollisionGroupSetCollidable("Inimigos", "Inimigos", false)
PhysicsService:CollisionGroupSetCollidable("Inimigos", "Cenario", false)

local function notify(player: Player, kind: string, data: any)
	evento:FireClient(player, kind, data)
end

local function sendState(player: Player)
	local s = Profiles.sessions[player]
	if s then
		notify(player, "estado", s.profile)
	end
end

local function questIntro(player: Player)
	local s = Profiles.sessions[player]
	if not s or s.profile.intro then
		return
	end
	s.profile.intro = true
	local quest = GameData.Quests[s.profile.quest]
	notify(player, "missao", quest.title)
	if quest.intro then
		notify(player, "fala", quest.intro)
	end
end

local function questEvent(player: Player, kind: string, target: string?)
	local s = Profiles.sessions[player]
	if not s then
		return
	end
	local result = Stats.questEvent(s.profile, kind, target)
	if result == "nada" then
		return
	end
	if result == "completa" then
		local quest, levels = Stats.finishQuest(s.profile)
		notify(player, "fala", quest.outro)
		notify(player, "aviso", `Missão completa: +{quest.xp} XP, +{quest.coins} moedas`)
		if quest.skill then
			notify(player, "aviso", "Nova técnica: " .. GameData.Skills[quest.skill].name)
		end
		if quest.weapon then
			notify(player, "aviso", "Nova arma: " .. GameData.Weapons[quest.weapon].name)
		end
		if levels > 0 then
			notify(player, "nivel", s.profile.level)
		end
		Profiles.refresh(player, levels > 0)
		questIntro(player)
		task.spawn(Profiles.save, player)
	end
	sendState(player)
end

Enemies.broadcast = function(kind: string, data: any)
	evento:FireAllClients(kind, data)
end
Enemies.onKilled = function(enemy: Enemies.Enemy, player: Player)
	local s = Profiles.sessions[player]
	if not s then
		return
	end
	local coins = math.random(enemy.def.coins[1], enemy.def.coins[2])
	s.profile.coins += coins
	local levels = Stats.addXp(s.profile, enemy.def.xp)
	if enemy.def.behavior ~= "dummy" then
		notify(player, "ganho", { xp = enemy.def.xp, coins = coins })
		questEvent(player, "kill", enemy.zone)
	end
	if levels > 0 then
		notify(player, "nivel", s.profile.level)
	end
	Profiles.refresh(player, levels > 0)
	sendState(player)
end
-- O chefe só aparece se alguém na partida já chegou à missão dele.
Enemies.bossWanted = function(): number
	local n = 0
	for _, s in Profiles.sessions do
		local p = s.profile
		if p.quest > 5 or (p.quest == 5 and p.stage >= 2) then
			n += 1
		end
	end
	return n
end
Combat.onEvent = questEvent
Combat.notify = notify

local function equipKatana(character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local katana = (ServerStorage:WaitForChild("Modelos"):WaitForChild("Katana") :: Model):Clone()
	local handle = katana.PrimaryPart :: BasePart
	local offset = if hand.Name == "RightHand" then CFrame.new(0, -0.1, 0) else CFrame.new(0, -1, 0)
	handle.CFrame = hand.CFrame * offset * CFrame.Angles(-math.pi / 2, 0, 0)
	local weld = Instance.new("Motor6D")
	weld.Name = "Empunhadura"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = offset * CFrame.Angles(-math.pi / 2, 0, 0)
	weld.Parent = handle
	katana.Parent = character
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	equipKatana(character)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Jogadores"
		end
	end
	character.DescendantAdded:Connect(function(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Jogadores"
		end
	end)
	Profiles.refresh(player, true)
end

local function onPlayer(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in { "Nível", "Moedas" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = leaderstats
	end
	leaderstats.Parent = player
	local session = Profiles.load(player)
	if not session then
		return
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	Profiles.refresh(player, true)
end

-- A interface avisa quando está pronta para receber mensagens.
local welcomed: { [Player]: boolean } = {}
local function welcome(player: Player)
	if welcomed[player] then
		return
	end
	welcomed[player] = true
	while player.Parent and not Profiles.sessions[player] do
		task.wait(0.1)
	end
	local s = Profiles.sessions[player]
	if not s then
		return
	end
	sendState(player)
	if not s.canSave then
		notify(player, "aviso", "O progresso não será salvo nesta partida")
	end
	questIntro(player)
end

local function menuResult(player: Player, ok: boolean, message: string)
	if message ~= "" then
		notify(player, "aviso", message)
	end
	if ok then
		Profiles.refresh(player)
		sendState(player)
	end
end

local function nearMerchant(player: Player): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - GameData.Marks.mirei).Magnitude < 30
end

-- Limite de pedidos por segundo, contra scripts de trapaça.
local budget: { [Player]: { at: number, count: number } } = {}
local function allowed(player: Player): boolean
	local now = os.clock()
	local b = budget[player]
	if not b or now - b.at > 1 then
		budget[player] = { at = now, count = 1 }
		return true
	end
	b.count += 1
	return b.count <= 40
end

acao.OnServerEvent:Connect(function(player: Player, kind: any, a: any, b: any)
	if not allowed(player) then
		return
	end
	if kind == "pronto" then
		welcome(player)
		return
	end
	local s = Profiles.sessions[player]
	if not s then
		return
	end
	if kind == "ataque" then
		Combat.attack(player, a)
	elseif kind == "tecnica" then
		Combat.useSkill(player, a, b)
	elseif kind == "esquiva" then
		Combat.dodge(player, a)
	elseif kind == "pocao" then
		Combat.drink(player, a)
		sendState(player)
	elseif kind == "ponto" then
		menuResult(player, Stats.spendPoint(s.profile, a), "")
	elseif kind == "melhorar" then
		menuResult(player, Stats.upgradeSkill(s.profile, a))
	elseif kind == "comprar" then
		if nearMerchant(player) then
			menuResult(player, Stats.buy(s.profile, a))
		end
	elseif kind == "equipar" then
		if type(a) == "string" and s.profile.owned[a] then
			s.profile.weapon = a
			menuResult(player, true, GameData.Weapons[a].name .. " equipada")
		end
	end
end)

for _, npc in workspace:WaitForChild("NPCs"):GetChildren() do
	local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		local id = npc.Name
		prompt.Triggered:Connect(function(player: Player)
			local s = Profiles.sessions[player]
			if not s then
				return
			end
			local o = Stats.objective(s.profile)
			if o.type == "talk" and o.target == id then
				questEvent(player, "talk", id)
			elseif id == "mirei" then
				notify(player, "loja", nil)
			else
				notify(player, "fala", id)
			end
		end)
	end
end

Combat.start()
Enemies.start()

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	Profiles.save(player)
	Profiles.sessions[player] = nil
	welcomed[player] = nil
	budget[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(120)
		for _, player in Players:GetPlayers() do
			task.spawn(Profiles.save, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			Profiles.save(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
