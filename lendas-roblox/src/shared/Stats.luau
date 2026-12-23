--!strict
-- Regras puras de progressão (sem Instances), usadas pelo servidor, pela interface e pelos testes.
local GameData = require("./GameData")
local Stats = {}

export type Profile = {
	version: number, level: number, xp: number, points: number, coins: number,
	attrs: { [string]: number }, skills: { [string]: number }, weapon: string, owned: { [string]: boolean },
	potions: { [string]: number }, quest: number, stage: number, count: number, intro: boolean,
}

function Stats.new(): Profile
	return {
		version = 1, level = 1, xp = 0, points = 0, coins = 100,
		attrs = { forca = 0, defesa = 0, vida = 0, chakra = 0, velocidade = 0 },
		skills = { lamina_vento = 1 }, weapon = "katana_treino", owned = { katana_treino = true },
		potions = { vida = 2, chakra = 1 }, quest = 1, stage = 1, count = 0, intro = false,
	}
end

-- Completa campos que faltam num save antigo e corrige valores impossíveis.
function Stats.repair(raw: any): Profile
	local p = Stats.new()
	if type(raw) ~= "table" then
		return p
	end
	local function int(v: any, default: number, lo: number, hi: number): number
		if type(v) ~= "number" or v ~= v then
			return default
		end
		return math.clamp(math.floor(v), lo, hi)
	end
	p.level = int(raw.level, 1, 1, GameData.MAX_LEVEL)
	p.xp = int(raw.xp, 0, 0, math.max(0, Stats.xpToNext(p.level) - 1))
	p.coins = int(raw.coins, 0, 0, 1e9)
	local expected = (p.level - 1) * GameData.POINTS_PER_LEVEL
	local used = 0
	for _, k in GameData.AttrOrder do
		p.attrs[k] = int(type(raw.attrs) == "table" and raw.attrs[k], 0, 0, expected)
		used += p.attrs[k]
	end
	if used > expected then
		for _, k in GameData.AttrOrder do
			p.attrs[k] = 0
		end
		used = 0
	end
	p.points = expected - used
	for id in GameData.Skills do
		local lv = type(raw.skills) == "table" and raw.skills[id]
		if type(lv) == "number" then
			p.skills[id] = int(lv, 1, 1, GameData.SKILL_MAX_LEVEL)
		end
	end
	for id in GameData.Weapons do
		if type(raw.owned) == "table" and raw.owned[id] == true then
			p.owned[id] = true
		end
	end
	if type(raw.weapon) == "string" and p.owned[raw.weapon] then
		p.weapon = raw.weapon
	end
	for id in GameData.Potions do
		p.potions[id] = int(type(raw.potions) == "table" and raw.potions[id], 0, 0, GameData.MAX_POTIONS)
	end
	p.quest = int(raw.quest, 1, 1, #GameData.Quests)
	p.stage = int(raw.stage, 1, 1, #GameData.Quests[p.quest].objectives)
	p.count = int(raw.count, 0, 0, GameData.Quests[p.quest].objectives[p.stage].count - 1)
	p.intro = raw.intro == true
	return p
end

function Stats.xpToNext(level: number): number
	if level >= GameData.MAX_LEVEL then
		return 0
	end
	return math.floor(GameData.XP_BASE * level ^ GameData.XP_EXPONENT)
end

function Stats.addXp(p: Profile, amount: number): number
	if amount <= 0 or p.level >= GameData.MAX_LEVEL then
		return 0
	end
	local gained = 0
	p.xp += math.floor(amount)
	while p.level < GameData.MAX_LEVEL and p.xp >= Stats.xpToNext(p.level) do
		p.xp -= Stats.xpToNext(p.level)
		p.level += 1
		p.points += GameData.POINTS_PER_LEVEL
		gained += 1
	end
	if p.level >= GameData.MAX_LEVEL then
		p.xp = 0
	end
	return gained
end

function Stats.derive(p: Profile)
	local a, w = p.attrs, GameData.Weapons[p.weapon]
	local def = 2 * a.defesa
	return {
		maxHp = 120 + 12 * (p.level - 1) + 15 * a.vida,
		maxChakra = 60 + 10 * a.chakra,
		atk = 12 + 3 * a.forca + (p.level - 1) + w.atk,
		takenMult = 100 / (100 + def * 4),
		walkSpeed = GameData.WALK_SPEED * math.min(1.6, 1 + 0.03 * a.velocidade),
		atkSpeed = math.min(1.5, 1 + 0.02 * a.velocidade),
		chakraRegen = 2.5 + 0.25 * a.chakra,
		crit = 0.08 + w.crit,
		skillMult = 1 + w.skillDmg,
		lifesteal = w.lifesteal,
	}
end

function Stats.skillPower(id: string, level: number): number
	local s = GameData.Skills[id]
	return s.power + s.perLevel * (level - 1)
end

function Stats.upgradeCost(id: string, level: number): number
	return GameData.Skills[id].upgradeCost * level
end

-- Gasta 1 ponto. Devolve true se deu certo.
function Stats.spendPoint(p: Profile, attr: any): boolean
	if type(attr) ~= "string" or not GameData.Attrs[attr] or p.points < 1 then
		return false
	end
	p.points -= 1
	p.attrs[attr] += 1
	return true
end

function Stats.upgradeSkill(p: Profile, id: any): (boolean, string)
	if type(id) ~= "string" or not GameData.Skills[id] or not p.skills[id] then
		return false, "Técnica ainda bloqueada"
	end
	local lv = p.skills[id]
	if lv >= GameData.SKILL_MAX_LEVEL then
		return false, "Já está no nível máximo"
	end
	local cost = Stats.upgradeCost(id, lv)
	if p.coins < cost then
		return false, "Moedas insuficientes"
	end
	p.coins -= cost
	p.skills[id] = lv + 1
	return true, GameData.Skills[id].name .. " subiu para o nível " .. (lv + 1)
end

function Stats.buy(p: Profile, id: any): (boolean, string)
	if type(id) ~= "string" then
		return false, "Item inválido"
	end
	local potion, weapon = GameData.Potions[id], GameData.Weapons[id]
	local price = if potion then potion.price elseif weapon then weapon.price else 0
	if price <= 0 then
		return false, "Este item não está à venda"
	end
	if weapon and p.owned[id] then
		return false, "Você já tem esta arma"
	end
	if potion and p.potions[id] >= GameData.MAX_POTIONS then
		return false, "Bolsa cheia"
	end
	if p.coins < price then
		return false, "Moedas insuficientes"
	end
	p.coins -= price
	if potion then
		p.potions[id] += 1
		return true, potion.name .. " comprada"
	end
	p.owned[id] = true
	p.weapon = id
	return true, weapon.name .. " equipada"
end

function Stats.objective(p: Profile): GameData.Objective
	return GameData.Quests[p.quest].objectives[p.stage]
end

-- Registra um acontecimento na missão atual.
-- Devolve "nada", "progresso", "etapa" ou "completa".
function Stats.questEvent(p: Profile, kind: string, target: string?): string
	local o = Stats.objective(p)
	if o.type ~= kind or (o.target and o.target ~= "any" and o.target ~= target) then
		return "nada"
	end
	p.count += 1
	if p.count < o.count then
		return "progresso"
	end
	p.count = 0
	if p.stage < #GameData.Quests[p.quest].objectives then
		p.stage += 1
		return "etapa"
	end
	return "completa"
end

-- Entrega a recompensa e passa para a próxima missão (a última se repete).
function Stats.finishQuest(p: Profile): (GameData.Quest, number)
	local q = GameData.Quests[p.quest]
	p.coins += q.coins
	for id in GameData.Potions do
		p.potions[id] = math.min(GameData.MAX_POTIONS, p.potions[id] + (q.potions or 0))
	end
	if q.skill and not p.skills[q.skill] then
		p.skills[q.skill] = 1
	end
	if q.weapon then
		p.owned[q.weapon] = true
		if GameData.Weapons[q.weapon].atk > GameData.Weapons[p.weapon].atk then
			p.weapon = q.weapon
		end
	end
	p.quest = math.min(p.quest + 1, #GameData.Quests)
	p.stage, p.count, p.intro = 1, 0, false
	return q, Stats.addXp(p, q.xp)
end

return Stats
