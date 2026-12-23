--!strict
-- Inimigos: nascimento, inteligência, ataques e o chefe Varkun.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local GameData = require(ReplicatedStorage.Shared.GameData)

export type Enemy = {
	id: string, def: GameData.Enemy, zone: string, model: Model, root: BasePart, humanoid: Humanoid,
	hp: number, maxHp: number, home: Vector3, nextAttack: number, busyUntil: number, dead: boolean,
	damagers: { [Player]: boolean }, phase2: boolean, minion: boolean, pattern: number,
}

local Enemies = {
	alive = {} :: { [Enemy]: boolean },
	-- Preenchidos pelo Main.
	onKilled = function(_enemy: Enemy, _player: Player) end,
	hurtPlayer = function(_player: Player, _amount: number) end,
	broadcast = function(_kind: string, _data: any) end,
	bossWanted = function(): number
		return 0
	end,
}

local folder: Folder = workspace:WaitForChild("Inimigos") :: Folder
local boss: Enemy? = nil
local nextBoss = 0

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Altura do chão num ponto (terreno ou piso do templo).
local map = workspace:WaitForChild("Mapa")
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain, map:WaitForChild("Templo"), map:WaitForChild("PatioDeTreino") }
groundParams.IgnoreWater = true
local function grounded(p: Vector3): Vector3
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 90, p.Z), Vector3.new(0, -200, 0), groundParams)
	return if hit then hit.Position else p
end

local function livingPlayers(): { { player: Player, root: BasePart } }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(list, { player = player, root = root })
		end
	end
	return list
end

local function hurtInRadius(center: Vector3, radius: number, amount: number)
	for _, p in livingPlayers() do
		local delta = p.root.Position - center
		if flat(delta).Magnitude <= radius and math.abs(delta.Y) < 14 then
			Enemies.hurtPlayer(p.player, amount)
		end
	end
end

function Enemies.spawn(id: string, zone: string, at: Vector3, hpMult: number?, minion: boolean?): Enemy
	local position = grounded(at)
	local def = GameData.Enemies[id]
	local model = (ServerStorage:WaitForChild("Modelos"):WaitForChild(id) :: Model):Clone()
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local maxHp = math.floor(def.hp * (hpMult or 1))
	model:SetAttribute("Hp", maxHp)
	model:SetAttribute("MaxHp", maxHp)
	humanoid.WalkSpeed = def.speed
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	model:PivotTo(CFrame.new(position + Vector3.new(0, 3 * def.scale + 0.1, 0)))
	model.Parent = folder
	if def.behavior ~= "dummy" then
		root:SetNetworkOwner(nil)
	end
	local enemy: Enemy = {
		id = id, def = def, zone = zone, model = model, root = root, humanoid = humanoid, hp = maxHp, maxHp = maxHp,
		home = position, nextAttack = 0, busyUntil = 0, dead = false, damagers = {}, phase2 = false,
		minion = minion == true, pattern = 0,
	}
	Enemies.alive[enemy] = true
	return enemy
end

local function remove(enemy: Enemy)
	enemy.dead = true
	Enemies.alive[enemy] = nil
	enemy.model:Destroy()
end

function Enemies.damage(enemy: Enemy, player: Player, amount: number, crit: boolean, push: Vector3?): number
	if enemy.dead then
		return 0
	end
	local dealt = math.max(1, math.floor(amount * 100 / (100 + enemy.def.def * 4)))
	enemy.hp -= dealt
	enemy.damagers[player] = true
	enemy.model:SetAttribute("Hp", math.max(0, enemy.hp))
	Enemies.broadcast("dano", { model = enemy.model, position = enemy.root.Position, amount = dealt, crit = crit })
	if enemy.hp <= 0 then
		local position, spawnPoint = enemy.root.Position, enemy.home
		Enemies.broadcast("morte", { position = position, scale = enemy.def.scale })
		remove(enemy)
		if enemy == boss then
			boss = nil
			nextBoss = os.clock() + enemy.def.respawn
			for other in table.clone(Enemies.alive) do
				if other.minion then
					remove(other)
				end
			end
		elseif not enemy.minion then
			task.delay(enemy.def.respawn, function()
				Enemies.spawn(enemy.id, enemy.zone, spawnPoint)
			end)
		end
		for damager in enemy.damagers do
			if damager.Parent then
				Enemies.onKilled(enemy, damager)
			end
		end
	elseif push and enemy.def.behavior ~= "dummy" and enemy.def.behavior ~= "boss" then
		enemy.root.AssemblyLinearVelocity = push / enemy.def.scale
		enemy.busyUntil = math.max(enemy.busyUntil, os.clock() + 0.25)
	end
	return dealt
end

-- Marca o chão de vermelho e só depois causa o dano, para dar tempo de esquivar.
local function telegraph(enemy: Enemy, center: Vector3, radius: number, delay: number, amount: number)
	Enemies.broadcast("aviso_area", { position = center, radius = radius, time = delay })
	task.delay(delay, function()
		if not enemy.dead then
			Enemies.broadcast("explosao", { position = center, radius = radius, color = Color3.fromRGB(255, 110, 60) })
			hurtInRadius(center, radius, amount)
		end
	end)
end

local function shoot(enemy: Enemy, direction: Vector3, speed: number, distance: number, amount: number)
	local origin = enemy.root.Position
	Enemies.broadcast("flecha", { position = origin, direction = direction, speed = speed, distance = distance })
	task.spawn(function()
		local travelled, hit = 0, {} :: { [Player]: boolean }
		while travelled < distance do
			travelled += speed * task.wait()
			local at = origin + direction * travelled
			for _, p in livingPlayers() do
				if not hit[p.player] and (p.root.Position - at).Magnitude < 3.6 then
					hit[p.player] = true
					Enemies.hurtPlayer(p.player, amount)
					return
				end
			end
		end
	end)
end

local function swing(enemy: Enemy)
	enemy.model:SetAttribute("Golpe", ((enemy.model:GetAttribute("Golpe") :: number?) or 0) + 1)
end

local function face(enemy: Enemy, target: Vector3)
	local from = enemy.root.Position
	local goal = Vector3.new(target.X, from.Y, target.Z)
	if (goal - from).Magnitude > 0.5 then
		enemy.root.CFrame = CFrame.lookAt(from, goal)
	end
end

local function bossAttack(enemy: Enemy, target: BasePart, distance: number, now: number)
	local def = enemy.def
	local ground = Vector3.new(0, enemy.home.Y, 0)
	enemy.pattern += 1
	local rage = if enemy.phase2 then 0.75 else 1
	local step = enemy.pattern % 4
	swing(enemy)
	face(enemy, target.Position)
	if step == 0 then
		-- Anel de projéteis
		local n = if enemy.phase2 then 16 else 10
		enemy.busyUntil = now + 0.9
		task.delay(0.5, function()
			for i = 1, n do
				if enemy.dead then
					return
				end
				local a = math.pi * 2 * i / n
				shoot(enemy, Vector3.new(math.cos(a), 0, math.sin(a)), 42, 60, def.atk * 0.9)
			end
		end)
	elseif step == 2 then
		-- Investida em linha até onde o alvo estava
		local from, to = flat(enemy.root.Position), flat(target.Position)
		local dir = if (to - from).Magnitude > 1 then (to - from).Unit else Vector3.zAxis
		for i = 1, 4 do
			telegraph(enemy, from + dir * i * 11 + ground, 7, (0.7 + i * 0.12) * rage, def.atk * 1.4)
		end
		enemy.busyUntil = now + 1.3 * rage
	elseif distance <= def.range + 4 then
		telegraph(enemy, flat(enemy.root.Position) + ground, 17, 0.95 * rage, def.atk * 1.6)
		enemy.busyUntil = now + 1.1 * rage
	else
		-- Chuva de cinzas sobre todos na arena
		for _, p in livingPlayers() do
			if (flat(p.root.Position) - flat(enemy.home)).Magnitude < GameData.ARENA_RADIUS + 6 then
				telegraph(enemy, flat(p.root.Position) + ground, 9, 1 * rage, def.atk * 1.3)
			end
		end
		enemy.busyUntil = now + 0.8
	end
	enemy.nextAttack = now + def.cd * rage + 0.6
	if not enemy.phase2 and enemy.hp < enemy.maxHp / 2 then
		enemy.phase2 = true
		enemy.humanoid.WalkSpeed = def.speed * 1.25
		Enemies.broadcast("grito", "varkun_fase2")
		for _, x in { -18, 18 } do
			Enemies.spawn("guerreiro_cinza", "arena_ajuda", enemy.home + Vector3.new(x, 0, 8), 1, true)
		end
	end
end

local function think(enemy: Enemy, players: { { player: Player, root: BasePart } }, now: number)
	local def, root = enemy.def, enemy.root
	if def.behavior == "dummy" then
		return
	end
	if not root.Parent or root.Position.Y < -40 then
		enemy.model:PivotTo(CFrame.new(enemy.home + Vector3.new(0, 3 * def.scale + 0.1, 0)))
		return
	end
	local best: BasePart?, bestDistance: number = nil, math.huge
	for _, p in players do
		local d = flat(p.root.Position - root.Position).Magnitude
		-- Não persegue para longe de casa.
		local fromHome = flat(p.root.Position - enemy.home).Magnitude
		if d < bestDistance and d < def.aggro and fromHome < def.aggro + 25 then
			best, bestDistance = p.root, d
		end
	end
	if now < enemy.busyUntil then
		if def.behavior == "boss" then
			enemy.humanoid:MoveTo(root.Position)
		end
		return
	end
	if not best then
		if flat(root.Position - enemy.home).Magnitude > 6 then
			enemy.humanoid:MoveTo(enemy.home)
		elseif enemy.hp < enemy.maxHp then
			enemy.hp = math.min(enemy.maxHp, enemy.hp + enemy.maxHp * 0.02)
			enemy.model:SetAttribute("Hp", math.floor(enemy.hp))
		end
		return
	end
	local away = flat(root.Position - best.Position)
	local outward = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
	if def.behavior == "archer" then
		if bestDistance < 18 then
			enemy.humanoid:MoveTo(root.Position + outward * 12)
		elseif bestDistance > def.range then
			enemy.humanoid:MoveTo(best.Position)
		else
			enemy.humanoid:MoveTo(root.Position)
			face(enemy, best.Position)
		end
	elseif bestDistance > def.range * 0.7 then
		enemy.humanoid:MoveTo(best.Position + outward * def.range * 0.5)
	else
		enemy.humanoid:MoveTo(root.Position)
		face(enemy, best.Position)
	end
	if now < enemy.nextAttack then
		return
	end
	if def.behavior == "boss" then
		bossAttack(enemy, best, bestDistance, now)
	elseif bestDistance <= def.range then
		enemy.nextAttack = now + def.cd * (0.85 + math.random() * 0.3)
		enemy.busyUntil = now + 0.45
		swing(enemy)
		local target = best
		task.delay(0.35, function()
			if enemy.dead or not target.Parent then
				return
			end
			local delta = target.Position - root.Position
			if def.behavior == "archer" then
				if delta.Magnitude > 0.1 then
					shoot(enemy, delta.Unit, 62, def.range + 20, def.atk)
				end
			elseif delta.Magnitude <= def.range + 1.5 then
				local player = Players:GetPlayerFromCharacter(target.Parent :: Model)
				if player then
					Enemies.hurtPlayer(player, def.atk)
				end
			end
		end)
	end
end

local function updateBoss(players: { { player: Player, root: BasePart } }, now: number)
	local arena = GameData.Marks.arena
	local inside = 0
	for _, p in players do
		if flat(p.root.Position - arena).Magnitude < GameData.ARENA_RADIUS + 8 then
			inside += 1
		end
	end
	if boss then
		if inside == 0 and boss.hp < boss.maxHp and flat(boss.root.Position - boss.home).Magnitude < 8 and boss.phase2 then
			boss.phase2 = false
			boss.humanoid.WalkSpeed = boss.def.speed
		end
	elseif inside > 0 and now >= nextBoss and Enemies.bossWanted() > 0 then
		-- Mais gente na arena, mais vida para o chefe.
		boss = Enemies.spawn("varkun", "arena", arena + Vector3.new(0, 0, -25), 1 + 0.6 * (inside - 1))
		Enemies.broadcast("grito", "varkun_inicio")
	end
end

function Enemies.start()
	for _, s in GameData.Spawns do
		Enemies.spawn(s[1], s[2], Vector3.new(s[3], 20, s[4]))
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local now, players = os.clock(), livingPlayers()
		updateBoss(players, now)
		for enemy in table.clone(Enemies.alive) do
			if not enemy.dead then
				think(enemy, players, now)
			end
		end
	end)
end

return Enemies
