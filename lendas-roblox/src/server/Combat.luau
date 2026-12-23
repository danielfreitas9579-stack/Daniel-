--!strict
-- Golpes e técnicas do jogador. O dano é sempre calculado aqui, no servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GameData = require(ReplicatedStorage.Shared.GameData)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Enemies = require("./Enemies")
local Profiles = require("./Profiles")

local Combat = {
	onEvent = function(_player: Player, _kind: string, _target: string?) end,
	notify = function(_player: Player, _kind: string, _data: any) end,
}

local function getRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

local function aim(direction: any, root: BasePart): Vector3
	if typeof(direction) == "Vector3" then
		local v = Vector3.new(direction.X, 0, direction.Z)
		if v.Magnitude == v.Magnitude and v.Magnitude > 0.01 and v.Magnitude < 1e4 then
			return v.Unit
		end
	end
	local look = root.CFrame.LookVector
	local v = Vector3.new(look.X, 0, look.Z)
	return if v.Magnitude > 0.01 then v.Unit else -Vector3.zAxis
end

local function ready(s: Profiles.Session, id: string, seconds: number): boolean
	local now = os.clock()
	if now < (s.cooldowns[id] or 0) then
		return false
	end
	s.cooldowns[id] = now + seconds
	return true
end

local function strike(player: Player, enemy: Enemies.Enemy, power: number, push: Vector3?)
	local s = Profiles.sessions[player]
	if not s or enemy.dead then
		return
	end
	local crit = math.random() < s.stats.crit
	local amount = s.stats.atk * power * (0.92 + math.random() * 0.16) * (if crit then 1.6 else 1)
	local dealt = Enemies.damage(enemy, player, amount, crit, push)
	if enemy.def.behavior == "dummy" then
		Combat.onEvent(player, "train")
	elseif s.stats.lifesteal > 0 then
		local _, humanoid = getRoot(player)
		if humanoid then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + dealt * s.stats.lifesteal)
		end
	end
end

local function inRadius(center: Vector3, radius: number): { Enemies.Enemy }
	local list = {}
	for enemy in Enemies.alive do
		-- Mede na horizontal, para funcionar em ladeiras.
		local delta = enemy.root.Position - center
		if math.abs(delta.Y) < 16 and Vector3.new(delta.X, 0, delta.Z).Magnitude <= radius + 1.5 * enemy.def.scale then
			table.insert(list, enemy)
		end
	end
	return list
end

-- Acerta tudo que o corte encontra enquanto avança.
local function wave(player: Player, origin: Vector3, dir: Vector3, speed: number, distance: number, width: number, power: number)
	task.spawn(function()
		local travelled, hit = 0, {} :: { [Enemies.Enemy]: boolean }
		while travelled < distance do
			travelled = math.min(distance, travelled + speed * task.wait())
			for _, enemy in inRadius(origin + dir * travelled, width) do
				if not hit[enemy] then
					hit[enemy] = true
					strike(player, enemy, power, dir * 30 + Vector3.new(0, 12, 0))
				end
			end
		end
	end)
end

local Skills = {} :: { [string]: (player: Player, root: BasePart, dir: Vector3, power: number, level: number) -> () }

function Skills.lamina_vento(player, root, dir, power, level)
	local angles = if level >= 3 then { -0.3, 0, 0.3 } else { 0 }
	for _, a in angles do
		local d = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
		Enemies.broadcast("lamina", { position = root.Position, direction = d, speed = 105, distance = 62, size = 1, color = GameData.Skills.lamina_vento.color })
		wave(player, root.Position, d, 105, 62, 5, power)
	end
end

function Skills.esfera_chakra(player, root, dir, power)
	local target: Enemies.Enemy?, best = nil, 85
	for enemy in Enemies.alive do
		local delta = enemy.root.Position - root.Position
		local d = delta.Magnitude
		if d < best and (d < 10 or delta.Unit:Dot(dir) > 0.35) then
			target, best = enemy, d
		end
	end
	local distance = if target then best else 45
	local time = math.max(0.15, distance / 95)
	local fallback = root.Position + dir * distance
	Enemies.broadcast("esfera", { position = root.Position, target = if target then target.root else nil, goal = fallback, time = time })
	task.delay(time, function()
		local at = if target and not target.dead then target.root.Position else fallback
		Enemies.broadcast("explosao", { position = at, radius = 14, color = GameData.Skills.esfera_chakra.color })
		for _, enemy in inRadius(at, 14) do
			local pull = at - enemy.root.Position
			strike(player, enemy, power, pull * 2 + Vector3.new(0, 18, 0))
		end
	end)
end

function Skills.pulso_celeste(player, root, _dir, power)
	local s = Profiles.sessions[player]
	s.invulnerableUntil = os.clock() + 0.8
	Enemies.broadcast("pilar", { position = root.Position, color = GameData.Skills.pulso_celeste.color })
	for i = 0, 2 do
		task.delay(i * 0.25, function()
			local at = getRoot(player)
			if not at then
				return
			end
			local radius = 14 + i * 6
			Enemies.broadcast("explosao", { position = at.Position, radius = radius, color = GameData.Skills.pulso_celeste.color })
			for _, enemy in inRadius(at.Position, radius) do
				strike(player, enemy, power / 3, Vector3.new(0, 42, 0))
			end
		end)
	end
end

function Skills.ceu_partido(player, root, dir, power)
	local s = Profiles.sessions[player]
	s.invulnerableUntil = os.clock() + 0.7
	Enemies.broadcast("lamina", { position = root.Position, direction = dir, speed = 130, distance = 95, size = 3.2, color = GameData.Skills.ceu_partido.color })
	wave(player, root.Position, dir, 130, 95, 14, power)
end

function Combat.useSkill(player: Player, id: any, direction: any)
	local s, root = Profiles.sessions[player], (getRoot(player))
	if not s or not root or type(id) ~= "string" then
		return
	end
	local skill, level, cast = GameData.Skills[id], s.profile.skills[id], Skills[id]
	if not skill or not level or not cast then
		return
	end
	if skill.secret then
		if s.chakra < s.stats.maxChakra - 1 then
			Combat.notify(player, "aviso", "O Céu Partido exige o chakra cheio")
			return
		end
	elseif s.chakra < skill.cost then
		Combat.notify(player, "aviso", "Chakra insuficiente")
		return
	end
	if not ready(s, id, skill.cooldown) then
		return
	end
	s.chakra = if skill.secret then 0 else s.chakra - skill.cost
	player:SetAttribute("Chakra", math.floor(s.chakra))
	Combat.notify(player, "recarga", { id = id, time = skill.cooldown })
	cast(player, root, aim(direction, root), Stats.skillPower(id, level) * s.stats.skillMult, level)
	Combat.onEvent(player, "skill", id)
end

local COMBO = { 1, 1, 1.15, 1.7 }
function Combat.attack(player: Player, direction: any)
	local s, root = Profiles.sessions[player], (getRoot(player))
	if not s or not root or not ready(s, "ataque", 0.36 / s.stats.atkSpeed) then
		return
	end
	s.combo = if os.clock() - (s.cooldowns.ultimoGolpe or 0) > 1 then 1 else s.combo % #COMBO + 1
	s.cooldowns.ultimoGolpe = os.clock()
	local dir, last = aim(direction, root), s.combo == #COMBO
	Enemies.broadcast("corte", { player = player, position = root.Position, direction = dir, combo = s.combo, color = GameData.Weapons[s.profile.weapon].color })
	for _, enemy in inRadius(root.Position, if last then 11.5 else 9.5) do
		local delta = enemy.root.Position - root.Position
		local side = Vector3.new(delta.X, 0, delta.Z)
		if side.Magnitude < 3 or side.Unit:Dot(dir) > 0.1 then
			strike(player, enemy, COMBO[s.combo], dir * (if last then 45 else 14) + Vector3.new(0, if last then 14 else 0, 0))
		end
	end
end

function Combat.dodge(player: Player, direction: any)
	local s, root = Profiles.sessions[player], (getRoot(player))
	if not s or not root or not ready(s, "esquiva", GameData.DODGE_COOLDOWN) then
		return
	end
	s.invulnerableUntil = math.max(s.invulnerableUntil, os.clock() + 0.45)
	local dir, id = aim(direction, root), "passo_relampago"
	local level, cost = s.profile.skills[id], GameData.Skills[id].cost
	local empowered = level ~= nil and s.chakra >= cost
	Combat.notify(player, "recarga", { id = "esquiva", time = GameData.DODGE_COOLDOWN })
	Enemies.broadcast("esquiva", { player = player, position = root.Position, direction = dir, lightning = empowered })
	if empowered then
		s.chakra -= cost
		player:SetAttribute("Chakra", math.floor(s.chakra))
		wave(player, root.Position, dir, GameData.DODGE_DISTANCE / GameData.DODGE_TIME, GameData.DODGE_DISTANCE, 5, Stats.skillPower(id, level) * s.stats.skillMult)
	end
	Combat.onEvent(player, "dodge")
end

function Combat.hurt(player: Player, amount: number)
	local s = Profiles.sessions[player]
	local root, humanoid = getRoot(player)
	if not s or not root or not humanoid or os.clock() < s.invulnerableUntil then
		return
	end
	local taken = math.max(1, math.floor(amount * s.stats.takenMult * (0.92 + math.random() * 0.16)))
	s.lastHurt = os.clock()
	humanoid.Health -= taken
	Combat.notify(player, "ferido", taken)
end

function Combat.drink(player: Player, id: any)
	local s = Profiles.sessions[player]
	local _, humanoid = getRoot(player)
	local potion = if type(id) == "string" then GameData.Potions[id] else nil
	if not s or not humanoid or not potion then
		return
	end
	if s.profile.potions[id] < 1 then
		Combat.notify(player, "aviso", "Sem poções. A Mirei vende na vila")
		return
	end
	local full = if id == "vida" then humanoid.Health >= humanoid.MaxHealth else s.chakra >= s.stats.maxChakra
	if full or not ready(s, "pocao", 1.5) then
		return
	end
	s.profile.potions[id] -= 1
	if id == "vida" then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + s.stats.maxHp * potion.pct)
	else
		s.chakra = math.min(s.stats.maxChakra, s.chakra + s.stats.maxChakra * potion.pct)
	end
end

-- Regeneração de chakra (sempre) e de vida (5 s sem levar dano).
function Combat.start()
	Enemies.hurtPlayer = Combat.hurt
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.25 then
			return
		end
		local step = elapsed
		elapsed = 0
		for _, player in Players:GetPlayers() do
			local s = Profiles.sessions[player]
			local _, humanoid = getRoot(player)
			if s and humanoid then
				s.chakra = math.min(s.stats.maxChakra, s.chakra + s.stats.chakraRegen * step)
				player:SetAttribute("Chakra", math.floor(s.chakra))
				if os.clock() - s.lastHurt > 5 and humanoid.Health < humanoid.MaxHealth then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + s.stats.maxHp * 0.04 * step)
				end
			end
		end
	end)
end

return Combat
