-- Joga o Capítulo 1 inteiro fora do Roblox, com o servidor e a interface de verdade
-- e uma imitação simples do motor (tempo, eventos, movimento em linha reta).
-- Uso: lune run tools/build && lune run tests/simulacao
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance

local game = roblox.deserializePlace(fs.readFile("LendasDoChakra.rbxl"))
local workspace = game:GetService("Workspace")
local passed = 0
local function check(ok, message)
	if not ok then
		error("FALHOU: " .. message, 2)
	end
	passed += 1
end

-- Tempo simulado ---------------------------------------------------------------
local clock, sleeping = 0, {}
local function resume(thread, ...)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		error(debug.traceback(thread, tostring(err)))
	end
end
local task = {}
function task.wait(t)
	local from = clock
	table.insert(sleeping, { at = clock + math.max(t or 0, 1 / 60), thread = coroutine.running() })
	coroutine.yield()
	return clock - from
end
function task.spawn(f, ...)
	local thread = if type(f) == "thread" then f else coroutine.create(f)
	resume(thread, ...)
	return thread
end
function task.delay(t, f, ...)
	table.insert(sleeping, { at = clock + math.max(t, 1 / 60), thread = coroutine.create(f), args = { ... } })
end

local function signal()
	local s = { list = {} }
	function s:Connect(f)
		local c = { Connected = true }
		function c:Disconnect()
			self.Connected = false
		end
		table.insert(s.list, { f = f, c = c })
		return c
	end
	function s:Fire(...)
		for _, item in table.clone(s.list) do
			if item.c.Connected then
				task.spawn(item.f, ...)
			end
		end
	end
	function s:Wait()
		local thread = coroutine.running()
		local c
		c = s:Connect(function(...)
			c:Disconnect()
			resume(thread, ...)
		end)
		return coroutine.yield()
	end
	return s
end

-- Estado extra das instâncias (o que o Lune não guarda) ---------------------------
-- O Lune devolve um objeto novo a cada acesso, então a identidade fica num atributo.
local extra, nextId = {}, 0
local function idOf(inst)
	local id = inst:GetAttribute("_id")
	if not id then
		nextId += 1
		id = nextId
		inst:SetAttribute("_id", id)
	end
	return id
end
local function store(inst)
	local id = idOf(inst)
	extra[id] = extra[id] or {}
	return extra[id]
end
local cache = {}
local function eventProperty(class, name)
	roblox.implementProperty(class, name, function(inst)
		local d = store(inst)
		d[name] = d[name] or signal()
		return d[name]
	end, function() end)
end
for _, e in { { "Instance", "ChildAdded" }, { "Instance", "ChildRemoved" }, { "Instance", "DescendantAdded" }, { "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" },
	{ "Player", "CharacterAdded" }, { "RunService", "Heartbeat" }, { "RunService", "RenderStepped" }, { "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" },
	{ "ProximityPrompt", "Triggered" }, { "GuiButton", "Activated" }, { "GuiObject", "InputBegan" }, { "UserInputService", "InputBegan" }, { "UserInputService", "InputEnded" } } do
	eventProperty(e[1], e[2])
end
-- O Lune guarda Position e CFrame separados; no Roblox são a mesma coisa.
local function place(part, cf)
	part.CFrame = cf
	part.Position = cf.Position
end
roblox.implementMethod("Model", "PivotTo", function(m, cf)
	place(m:FindFirstChild("HumanoidRootPart"), cf)
end)
roblox.implementMethod("Model", "GetPivot", function(m)
	return m:FindFirstChild("HumanoidRootPart").CFrame
end)
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
roblox.implementMethod("Humanoid", "SetStateEnabled", function() end)
roblox.implementMethod("Humanoid", "MoveTo", function(h, at)
	store(h).goal = at
end)
roblox.implementMethod("Instance", "WaitForChild", function(inst, name)
	return inst:FindFirstChild(name) or (name ~= "RightHand" and error("não existe: " .. inst:GetFullName() .. "." .. name) or nil)
end)
roblox.implementMethod("Instance", "FindFirstChildWhichIsA", function(inst, class)
	for _, d in inst:GetDescendants() do
		if d:IsA(class) then
			return d
		end
	end
	return nil
end)
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(inst, name)
	local d = store(inst)
	d["@" .. name] = d["@" .. name] or signal()
	return d["@" .. name]
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function()
	return signal()
end)
roblox.implementMethod("PhysicsService", "RegisterCollisionGroup", function() end)
roblox.implementMethod("PhysicsService", "CollisionGroupSetCollidable", function() end)
roblox.implementMethod("Debris", "AddItem", function(_, item, t)
	task.delay(t, function()
		item:Destroy()
	end)
end)
roblox.implementMethod("Players", "GetUserThumbnailAsync", function()
	return "rbxthumb://teste"
end)
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
roblox.implementMethod("Sound", "Play", function() end)
roblox.implementMethod("TweenService", "Create", function(_, object, _, goal)
	local done = signal()
	return { Completed = done, Play = function()
		for k, v in goal do
			object[k] = v
		end
		task.delay(0.1, function()
			done:Fire()
		end)
	end }
end)
-- Raio para baixo acha o relevo de verdade (ou o piso da arena); os outros passam direto.
local relief = require("../tools/relief")
roblox.implementMethod("Workspace", "Raycast", function(_, from, direction)
	if direction.Y > -100 then
		return nil
	end
	local arena = (from.X ^ 2 + (from.Z + 775) ^ 2) < 64 ^ 2
	return { Position = V3.new(from.X, arena and 28.4 or relief.height(from.X, from.Z), from.Z), Normal = V3.new(0, 1, 0) }
end)

-- Save em memória
local saves = {}
local dataStore = {}
function dataStore:GetAsync(key)
	return saves[key]
end
function dataStore:UpdateAsync(key, f)
	saves[key] = f(saves[key])
end
roblox.implementMethod("DataStoreService", "GetDataStore", function()
	return dataStore
end)
roblox.implementMethod("DataModel", "BindToClose", function() end)

local Players = game:GetService("Players")
local remotes = game:GetService("ReplicatedStorage").Remotes
local player
roblox.implementMethod("Players", "GetPlayers", function()
	return if player and player.Parent then { player } else {}
end)
roblox.implementMethod("Players", "GetPlayerFromCharacter", function()
	return player
end)
local received = {}
-- Valores que o Roblox preenche sozinho
local input = game:GetService("UserInputService")
input.TouchEnabled, input.MouseEnabled = false, true
workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(1280, 720)
for _, d in game:GetDescendants() do
	if d:IsA("BasePart") and d.ClassName ~= "Terrain" then
		d.AssemblyLinearVelocity = V3.new()
		d.Position = d.CFrame.Position
	elseif d:IsA("Humanoid") then
		d.Health = 100
		d.MoveDirection = V3.new()
	end
end
local function toClient(kind, data)
	received[kind] = (received[kind] or 0) + 1
	remotes.Evento.OnClientEvent:Fire(kind, data)
end
roblox.implementMethod("RemoteEvent", "FireClient", function(_, _, kind, data)
	toClient(kind, data)
end)
roblox.implementMethod("RemoteEvent", "FireAllClients", function(_, kind, data)
	toClient(kind, data)
end)
roblox.implementMethod("RemoteEvent", "FireServer", function(_, ...)
	remotes.Acao.OnServerEvent:Fire(player, ...)
end)

-- Carrega scripts a partir do próprio arquivo do jogo -------------------------------
-- Enums memorizados, para poderem ser chave de tabela como no Roblox
local Enum = setmetatable({}, { __index = function(all, kind)
	all[kind] = setmetatable({}, { __index = function(items, name)
		items[name] = roblox.Enum[kind][name]
		return items[name]
	end })
	return all[kind]
end })
local env
local function run(inst)
	local path = inst:GetFullName()
	if cache[path] then
		return cache[path]
	end
	local e = table.clone(env)
	e.script = inst
	e.require = function(target)
		if type(target) == "string" then
			target = inst.Parent:FindFirstChild((string.gsub(target, "^%./", "")))
		end
		return run(target)
	end
	local result = luau.load(inst.Source, { debugName = path, environment = e })()
	cache[path] = result
	return result
end
env = {
	game = game, workspace = workspace, task = task, warn = function(...)
		local parts = {}
		for i, v in { ... } do
			parts[i] = tostring(v)
		end
		error("warn: " .. table.concat(parts, " "))
	end,
	os = { clock = function()
		return clock
	end },
	typeof = function(v)
		return typeof(v)
	end,
	Instance = Instance, Enum = Enum, RaycastParams = { new = function()
		return {}
	end },
	TweenInfo = { new = function()
		return {}
	end },
}
for _, name in { "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim" } do
	env[name] = roblox[name]
end
env.CFrame = setmetatable({ lookAlong = function(at, direction)
	return CF.lookAt(at, at + direction)
end }, { __index = CF })

-- Entra um jogador R6
player = Instance.new("Player")
player.Name = "Teste"
player.UserId = 1
Instance.new("Folder").Parent = player
local pg = Instance.new("PlayerGui")
pg.Name = "PlayerGui"
pg.Parent = player
local interface = game:GetService("StarterGui").Interface:Clone()
interface.Parent = pg
player.Parent = Players
Players.LocalPlayer = player
local character = game:GetService("ServerStorage").Modelos.ladrao:Clone()
character.Name = "Teste"
character.Parent = workspace
local root, humanoid = character.HumanoidRootPart, character:FindFirstChildOfClass("Humanoid")
place(root, CF.new(0, 3, 62))
player.Character = character

local RunService = game:GetService("RunService")
local enemiesFolder = workspace.Inimigos
local seen = {}
local function step(dt)
	clock += dt
	local due, rest = {}, {}
	for _, s in sleeping do
		table.insert(if s.at <= clock then due else rest, s)
	end
	sleeping = rest
	for _, s in due do
		resume(s.thread, table.unpack(s.args or {}))
	end
	local now = {}
	for _, m in enemiesFolder:GetChildren() do
		local id = idOf(m)
		now[id] = true
		local h = m:FindFirstChildOfClass("Humanoid")
		local r, goal = m.HumanoidRootPart, store(h).goal
		if goal then
			local delta = V3.new(goal.X - r.Position.X, 0, goal.Z - r.Position.Z)
			local d = math.min(delta.Magnitude, h.WalkSpeed * dt)
			if delta.Magnitude > 0.2 then
				place(r, r.CFrame + delta.Unit * d)
			end
		end
		if not seen[id] then
			seen[id] = m
			enemiesFolder.ChildAdded:Fire(m)
		end
	end
	for id, m in seen do
		if not now[id] then
			seen[id] = nil
			enemiesFolder.ChildRemoved:Fire(m)
		end
	end
	RunService.RenderStepped:Fire(dt)
	RunService.Heartbeat:Fire(dt)
end
local function run_for(seconds)
	for _ = 1, math.ceil(seconds * 30) do
		step(1 / 30)
	end
end

-- O cliente entra antes dos inimigos nascerem, para todos passarem por ChildAdded.
local client = game:GetService("StarterPlayer").StarterPlayerScripts.Cliente
run(client)
run(game:GetService("ServerScriptService").Servidor.Main)
check(interface.Abertura.Visible and not interface.Status.Visible, "tela de abertura")
interface.Abertura.Logo.Jogar.Activated:Fire()
check(interface.Status.Visible and not interface.Abertura.Visible, "JOGAR mostra o jogo")
check(#enemiesFolder:GetChildren() == 25, "25 inimigos no mapa")
run_for(1)

local Profiles = run(game:GetService("ServerScriptService").Servidor.Profiles)
local Stats = run(game:GetService("ReplicatedStorage").Shared.Stats)
local GameData = run(game:GetService("ReplicatedStorage").Shared.GameData)
local session = Profiles.sessions[player]
check(session, "sessão criada")
check(character:FindFirstChild("Katana"), "katana na mão")
check(humanoid.MaxHealth == 120, "vida inicial 120")
local p = session.profile
local gui = interface
local ui = game:GetService("UserInputService")
local function press(key)
	ui.InputBegan:Fire({ KeyCode = Enum.KeyCode[key], UserInputType = Enum.UserInputType.Keyboard }, false)
end
local deaths, damageTaken = 0, 0
-- Só imita dano recebido: ao "morrer", volta com a vida cheia, como no renascimento.
local function survive()
	if humanoid.Health <= 0 then
		deaths += 1
		humanoid.Health = humanoid.MaxHealth
	end
end

local mouse = { KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType.MouseButton1 }
local function hunt(zone, done, limit)
	local start = clock
	ui.InputBegan:Fire(mouse, false)
	while not done() do
		check(clock - start < limit, "tempo esgotado em " .. zone .. " (" .. p.stage .. "/" .. p.count .. ")")
		local Enemies = run(game:GetService("ServerScriptService").Servidor.Enemies)
		local best, distance
		for e in Enemies.alive do
			local d = (e.root.Position - root.Position).Magnitude
			if e.zone == zone and (not best or d < distance) then
				best, distance = e, d
			end
		end
		if best then
			local at = best.root.Position
			local away = root.Position - at
			away = if away.Magnitude > 0.1 then away.Unit else V3.new(0, 0, 1)
			local goal = at + V3.new(away.X, 0, away.Z) * 5
			local delta = goal - root.Position
			-- anda a 20 passos por segundo; longe demais, teletransporta para poupar tempo
			local move = if delta.Magnitude > 60 then delta else delta * math.min(1, 20 / 30 / math.max(delta.Magnitude, 0.01))
			place(root, CF.new(root.Position.X + move.X, at.Y, root.Position.Z + move.Z))
		end
		local hp = humanoid.Health
		if session.chakra > 45 then
			press("Q")
			press("E")
			press("R")
		end
		step(1 / 30)
		damageTaken += math.max(0, hp - humanoid.Health)
		survive()
	end
	ui.InputEnded:Fire(mouse)
end
local function talk(id)
	local mark = GameData.Marks[id]
	place(root, CF.new(mark.X, 3, mark.Z + 5))
	workspace.NPCs[id].HumanoidRootPart.ProximityPrompt.Triggered:Fire(player)
	run_for(0.5)
end
local function spend()
	while p.points > 0 do
		local attr = GameData.AttrOrder[p.level % 2 == 0 and 1 or 3]
		gui.Menu.Atributos[attr].Botao.Activated:Fire()
	end
end

-- Missão 1
check(gui.Missao.Titulo.Text == GameData.Quests[1].title, "missão na tela")
check(gui.Dialogo.Visible, "diálogo inicial na tela")
hunt("treino", function()
	return p.stage == 2
end, 30)
run_for(20)
for _ = 1, 2 do
	press("Q")
	run_for(3.2)
end
check(p.stage == 3, "usou a Lâmina de Vento")
for _ = 1, 3 do
	press("LeftShift")
	run_for(1.5)
end
check(p.stage == 4, "esquivou")
talk("hoshin")
check(p.quest == 2 and p.skills.esfera_chakra == 1, "missão 1 completa")
check(gui.Acoes.esfera_chakra.Visible and not gui.Acoes.pulso_celeste.Visible, "botões seguem as técnicas")
spend()
hunt("campo", function()
	return p.stage == 2
end, 200)
talk("hoshin")
check(p.quest == 3, "missão 2 completa")
spend()
hunt("bosque", function()
	return p.quest == 4
end, 250)
check(p.weapon == "katana_aco_azul", "ganhou a Lâmina de Aço Azul")
spend()
hunt("clareira", function()
	return p.stage == 2
end, 200)
talk("ryo")
check(p.quest == 5, "missão 4 completa")
spend()
hunt("templo", function()
	return p.stage == 2
end, 200)
spend()
print(`Chega ao chefe: nível {p.level}, ataque {session.stats.atk}, vida {session.stats.maxHp}, {deaths} derrotas em {math.floor(clock)} s`)
local bossStart = clock
deaths = 0
place(root, CF.new(0, 31.5, -760))
run_for(1)
check(enemiesFolder:FindFirstChild("varkun"), "Varkun apareceu")
check(gui.Chefe.Visible, "barra do chefe na tela")
check(received.grito == 1, "chefe fala ao aparecer")
hunt("arena", function()
	return p.quest == 6
end, 400)
print(`Varkun derrotado em {math.floor(clock - bossStart)} s, com {deaths} derrotas (sem esquivar)`)
check(p.weapon == "lamina_aurora" and p.skills.ceu_partido == 1, "recompensas do capítulo")
check(damageTaken > 50, "inimigos causam dano")
check((received.aviso_area or 0) > 3, "chefe avisa os ataques no chão")
check(not enemiesFolder:FindFirstChild("varkun"), "chefe sumiu")

-- Técnica secreta exige chakra cheio
run_for(30)
session.chakra = session.stats.maxChakra
press("F")
check(session.chakra == 0, "Céu Partido gasta o chakra")

-- Loja
p.coins = 1000
local acao = remotes.Acao.OnServerEvent
place(root, CF.new(0, 3, -300))
acao:Fire(player, "comprar", "vida")
check(p.coins == 1000, "não compra longe da loja")
talk("mirei")
check(gui.Loja.Visible, "loja abre")
gui.Loja.Itens.presa_do_vento.Botao.Activated:Fire()
check(p.owned.presa_do_vento and p.coins == 100, "comprou a Presa do Vento")
gui.Loja.Fechar.Activated:Fire()
gui.Menu.Armas.lamina_aurora.Botao.Activated:Fire()
check(p.weapon == "lamina_aurora", "trocou de arma no menu")
p.potions.vida = 1
humanoid.Health = 10
press("One")
check(p.potions.vida == 0 and humanoid.Health > 60, "poção cura")

-- Pedidos inválidos não derrubam o servidor nem mudam nada
run_for(2)
local coins = p.coins
for _, bad in { { "ponto", "x" }, { "ponto", 5 }, { "comprar", "lamina_aurora" }, { "comprar" }, { "melhorar", {} }, { "tecnica", 1, 2 }, { "tecnica", "x" }, { "ataque", V3.new(0 / 0, 0, 0) }, { "equipar", "nada" }, { "pocao", {} }, { "???" } } do
	acao:Fire(player, table.unpack(bad))
end
check(p.coins == coins and p.points >= 0, "pedidos inválidos ignorados")

-- Save
Profiles.save(player)
local copy = Stats.repair(saves.jogador_1)
check(copy.level == p.level and copy.quest == p.quest and copy.weapon == p.weapon and copy.points == p.points, "save volta igual")
local hacked = table.clone(copy)
hacked.attrs = { forca = 9999 }
check(Stats.derive(Stats.repair(hacked)).atk < 200, "atributo impossível é corrigido")
check(Stats.repair("lixo").level == 1, "save corrompido vira jogo novo")
-- Interface em todos os formatos
local Hud = run(client.Hud)
for _, touch in { true, false } do
	Hud.layout(touch)
end
print(`SIMULAÇÃO OK: {passed} verificações`)
