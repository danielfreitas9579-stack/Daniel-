--!strict
-- Guarda o progresso de cada jogador no DataStore.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = require(ReplicatedStorage.Shared.Stats)
local GameData = require(ReplicatedStorage.Shared.GameData)

export type Session = {
	profile: Stats.Profile, stats: typeof(Stats.derive(Stats.new())), chakra: number,
	cooldowns: { [string]: number }, invulnerableUntil: number, lastHurt: number, combo: number,
	canSave: boolean,
}

local Profiles = { sessions = {} :: { [Player]: Session } }

-- Em jogo não publicado o GetDataStore falha: o jogo roda, só não salva.
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("LendasDoChakra_v1")
end)

local function key(player: Player): string
	return "jogador_" .. player.UserId
end

function Profiles.load(player: Player): Session?
	local raw: any, canSave = nil, false
	if okStore then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync(key(player))
			end)
			if ok then
				raw, canSave = result, true
				break
			end
			warn("Falha ao carregar o progresso:", result)
			task.wait(attempt)
		end
	end
	if player.Parent ~= Players then
		return nil
	end
	local profile = Stats.repair(raw)
	local stats = Stats.derive(profile)
	local session: Session = {
		profile = profile, stats = stats, chakra = stats.maxChakra, cooldowns = {},
		invulnerableUntil = 0, lastHurt = 0, combo = 0,
		-- Se a leitura falhou, não salva: gravar por cima apagaria o progresso verdadeiro.
		canSave = canSave,
	}
	Profiles.sessions[player] = session
	return session
end

function Profiles.save(player: Player)
	local s = Profiles.sessions[player]
	if not s or not s.canSave then
		return
	end
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(key(player), function()
			return s.profile :: any
		end)
	end)
	if not ok then
		warn("Falha ao salvar o progresso:", err)
	end
end

-- Recalcula os atributos derivados e aplica no personagem.
function Profiles.refresh(player: Player, heal: boolean?)
	local s = Profiles.sessions[player]
	if not s then
		return
	end
	local oldMax = s.stats.maxHp
	s.stats = Stats.derive(s.profile)
	s.chakra = if heal then s.stats.maxChakra else math.min(s.chakra, s.stats.maxChakra)
	player:SetAttribute("MaxChakra", s.stats.maxChakra)
	player:SetAttribute("Chakra", math.floor(s.chakra))
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		(leaderstats:FindFirstChild("Nível") :: IntValue).Value = s.profile.level;
		(leaderstats:FindFirstChild("Moedas") :: IntValue).Value = s.profile.coins
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.MaxHealth = s.stats.maxHp
		humanoid.WalkSpeed = s.stats.walkSpeed
		if heal then
			humanoid.Health = s.stats.maxHp
		elseif s.stats.maxHp > oldMax then
			humanoid.Health += s.stats.maxHp - oldMax
		end
	end
	local blade = character and character:FindFirstChild("Katana")
	local edge = blade and blade:FindFirstChild("Lamina")
	if edge and edge:IsA("BasePart") then
		edge.Color = GameData.Weapons[s.profile.weapon].color
	end
end

return Profiles
