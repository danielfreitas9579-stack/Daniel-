--!strict
-- Todos os números, textos e preços do jogo. Para ajustar o equilíbrio, mude só aqui.
local GameData = {}

GameData.MAX_LEVEL = 50
GameData.POINTS_PER_LEVEL = 5
GameData.XP_BASE = 100
GameData.XP_EXPONENT = 1.45
GameData.WALK_SPEED = 20
GameData.MAX_POTIONS = 20

export type Skill = {
	name: string, desc: string, cost: number, cooldown: number, power: number,
	perLevel: number, upgradeCost: number, color: Color3, secret: boolean?,
}

GameData.SKILL_MAX_LEVEL = 5
GameData.SkillOrder = { "lamina_vento", "esfera_chakra", "passo_relampago", "pulso_celeste", "ceu_partido" }
GameData.Skills = {
	lamina_vento = { name = "Lâmina de Vento", desc = "Atravessa os inimigos. No nível 3, vira um leque.", cost = 15, cooldown = 3, power = 2.4, perLevel = 0.35, upgradeCost = 120, color = Color3.fromRGB(140, 240, 215) },
	esfera_chakra = { name = "Esfera de Chakra", desc = "Persegue um inimigo e explode em área.", cost = 22, cooldown = 5, power = 3.4, perLevel = 0.45, upgradeCost = 160, color = Color3.fromRGB(90, 175, 255) },
	passo_relampago = { name = "Passo Relâmpago", desc = "A esquiva passa a ferir quem estiver no caminho.", cost = 10, cooldown = 1.2, power = 1.6, perLevel = 0.25, upgradeCost = 200, color = Color3.fromRGB(255, 226, 110) },
	pulso_celeste = { name = "Pulso Celeste", desc = "Três ondas de choque que lançam os inimigos para o alto.", cost = 40, cooldown = 12, power = 4.8, perLevel = 0.6, upgradeCost = 260, color = Color3.fromRGB(170, 215, 255) },
	ceu_partido = { name = "Lâmina do Céu Partido", desc = "Corte gigante. Exige o chakra cheio e gasta tudo.", cost = 0, cooldown = 25, power = 8.5, perLevel = 1, upgradeCost = 400, color = Color3.fromRGB(205, 165, 255), secret = true },
} :: { [string]: Skill }

GameData.DODGE_COOLDOWN = 1.2
GameData.DODGE_DISTANCE = 26
GameData.DODGE_TIME = 0.18

GameData.AttrOrder = { "forca", "defesa", "vida", "chakra", "velocidade" }
GameData.Attrs = {
	forca = { name = "Força", desc = "Aumenta o dano de todos os golpes" },
	defesa = { name = "Defesa", desc = "Reduz o dano recebido" },
	vida = { name = "Vida", desc = "Aumenta a vida máxima" },
	chakra = { name = "Chakra", desc = "Mais energia e regeneração" },
	velocidade = { name = "Velocidade", desc = "Corre e ataca mais rápido" },
} :: { [string]: { name: string, desc: string } }

export type Weapon = { name: string, desc: string, price: number, atk: number, crit: number, skillDmg: number, lifesteal: number, color: Color3 }
GameData.WeaponOrder = { "katana_treino", "katana_aco_azul", "presa_do_vento", "lamina_aurora" }
-- price 0 = não está à venda (vem de missão ou de chefe)
GameData.Weapons = {
	katana_treino = { name = "Katana de Treino", desc = "Ataque +4", price = 0, atk = 4, crit = 0, skillDmg = 0, lifesteal = 0, color = Color3.fromRGB(205, 210, 220) },
	katana_aco_azul = { name = "Lâmina de Aço Azul", desc = "Ataque +10, crítico +3%", price = 320, atk = 10, crit = 0.03, skillDmg = 0, lifesteal = 0, color = Color3.fromRGB(95, 160, 255) },
	presa_do_vento = { name = "Presa do Vento", desc = "Ataque +17, técnicas +10%", price = 900, atk = 17, crit = 0, skillDmg = 0.1, lifesteal = 0, color = Color3.fromRGB(120, 240, 200) },
	lamina_aurora = { name = "Lâmina da Aurora", desc = "Ataque +26, crítico +6%, rouba 4% de vida", price = 0, atk = 26, crit = 0.06, skillDmg = 0, lifesteal = 0.04, color = Color3.fromRGB(255, 205, 120) },
} :: { [string]: Weapon }

GameData.Potions = {
	vida = { name = "Poção de Vida", desc = "Recupera 40% da vida", price = 30, pct = 0.4 },
	chakra = { name = "Poção de Chakra", desc = "Recupera 60% do chakra", price = 30, pct = 0.6 },
} :: { [string]: { name: string, desc: string, price: number, pct: number } }

export type Enemy = {
	name: string, behavior: string, hp: number, atk: number, def: number, speed: number, xp: number,
	coins: { number }, range: number, cd: number, aggro: number, respawn: number, scale: number,
}
GameData.Enemies = {
	boneco = { name = "Boneco de Treino", behavior = "dummy", hp = 90, atk = 0, def = 0, speed = 0, xp = 2, coins = { 0, 0 }, range = 0, cd = 1, aggro = 0, respawn = 3, scale = 1 },
	ladrao = { name = "Ladrão da Cinza", behavior = "melee", hp = 55, atk = 9, def = 1, speed = 15, xp = 22, coins = { 4, 9 }, range = 6, cd = 1.5, aggro = 42, respawn = 10, scale = 1 },
	guerreiro_cinza = { name = "Guerreiro da Cinza", behavior = "melee", hp = 95, atk = 13, def = 5, speed = 12, xp = 35, coins = { 6, 12 }, range = 7, cd = 1.7, aggro = 45, respawn = 14, scale = 1.1 },
	arqueiro = { name = "Arqueiro Sombrio", behavior = "archer", hp = 60, atk = 11, def = 2, speed = 12, xp = 32, coins = { 5, 11 }, range = 46, cd = 2.3, aggro = 58, respawn = 14, scale = 1 },
	renegado = { name = "Ninja Renegado", behavior = "melee", hp = 85, atk = 15, def = 3, speed = 18, xp = 45, coins = { 8, 15 }, range = 7, cd = 1.3, aggro = 50, respawn = 14, scale = 1 },
	guardiao = { name = "Guardião de Elite", behavior = "melee", hp = 260, atk = 22, def = 10, speed = 10, xp = 90, coins = { 18, 30 }, range = 9, cd = 2.2, aggro = 45, respawn = 25, scale = 1.35 },
	varkun = { name = "Varkun, o Carrasco Cinzento", behavior = "boss", hp = 4200, atk = 26, def = 12, speed = 14, xp = 900, coins = { 250, 250 }, range = 13, cd = 1.7, aggro = 120, respawn = 40, scale = 1.9 },
} :: { [string]: Enemy }

-- Pontos do mapa usados pelas missões. O norte é -Z.
GameData.Marks = {
	nascer = Vector3.new(0, 1, 62),
	hoshin = Vector3.new(-16, 0, 12),
	mirei = Vector3.new(34, 0, 22),
	aya = Vector3.new(-42, 0, 52),
	tomo = Vector3.new(24, 0, -52),
	treino = Vector3.new(-52, 0, -30),
	campo = Vector3.new(0, 0, -215),
	bosque = Vector3.new(-12, 0, -420),
	ryo = Vector3.new(84, 6, -556),
	arena = Vector3.new(0, 28.5, -775),
} :: { [string]: Vector3 }
GameData.ARENA_RADIUS = 58
GameData.BOUNDS = { x = 125, zMin = -850, zMax = 115 }

-- { inimigo, zona, x, z }
GameData.Spawns = {
	{ "boneco", "treino", -58, -36 }, { "boneco", "treino", -50, -40 }, { "boneco", "treino", -42, -36 }, { "boneco", "treino", -60, -24 },
	{ "ladrao", "campo", -26, -196 }, { "ladrao", "campo", 28, -200 }, { "ladrao", "campo", 8, -222 }, { "ladrao", "campo", 48, -235 },
	{ "ladrao", "campo", -52, -240 }, { "ladrao", "campo", 12, -262 }, { "guerreiro_cinza", "campo", -24, -280 },
	{ "guerreiro_cinza", "bosque", -40, -365 }, { "guerreiro_cinza", "bosque", 26, -385 }, { "guerreiro_cinza", "bosque", -8, -430 },
	{ "guerreiro_cinza", "bosque", -50, -480 }, { "arqueiro", "bosque", 50, -420 }, { "arqueiro", "bosque", -30, -500 },
	{ "arqueiro", "bosque", 12, -525 }, { "ladrao", "bosque", -70, -400 },
	{ "renegado", "clareira", 66, -545 }, { "renegado", "clareira", 94, -536 }, { "renegado", "clareira", 78, -576 }, { "renegado", "clareira", 102, -568 },
	{ "guardiao", "templo", -17, -682 }, { "guardiao", "templo", 17, -682 },
} :: { { any } }

export type Objective = { type: string, target: string?, count: number, text: string, mark: string }
export type Quest = {
	title: string, intro: string?, outro: string, objectives: { Objective },
	xp: number, coins: number, potions: number?, skill: string?, weapon: string?,
}
GameData.Quests = {
	{
		title = "O Primeiro Treinamento", intro = "m1_start", outro = "m1_end",
		objectives = {
			{ type = "train", count = 6, text = "Golpeie os bonecos de treino", mark = "treino" },
			{ type = "skill", target = "lamina_vento", count = 2, text = "Use a Lâmina de Vento", mark = "treino" },
			{ type = "dodge", count = 3, text = "Esquive", mark = "treino" },
			{ type = "talk", target = "hoshin", count = 1, text = "Fale com o Mestre Hoshin", mark = "hoshin" },
		},
		xp = 120, coins = 50, potions = 3, skill = "esfera_chakra",
	},
	{
		title = "A Vila em Perigo", intro = "m2_start", outro = "m2_end",
		objectives = {
			{ type = "kill", target = "campo", count = 6, text = "Derrote invasores além do portão norte", mark = "campo" },
			{ type = "talk", target = "hoshin", count = 1, text = "Fale com o Mestre Hoshin", mark = "hoshin" },
		},
		xp = 260, coins = 80, potions = 2, skill = "pulso_celeste",
	},
	{
		title = "O Bosque das Sombras", outro = "m3_end",
		objectives = {
			{ type = "kill", target = "bosque", count = 7, text = "Derrote inimigos no bosque", mark = "bosque" },
		},
		xp = 300, coins = 100, weapon = "katana_aco_azul",
	},
	{
		title = "O Ninja Desaparecido", outro = "m4_end",
		objectives = {
			{ type = "kill", target = "clareira", count = 4, text = "Derrote os renegados da clareira leste", mark = "ryo" },
			{ type = "talk", target = "ryo", count = 1, text = "Fale com Ryo", mark = "ryo" },
		},
		xp = 360, coins = 120, potions = 2, skill = "passo_relampago",
	},
	{
		title = "O Carrasco Cinzento", outro = "m5_end",
		objectives = {
			{ type = "kill", target = "templo", count = 2, text = "Vença os guardiões do templo", mark = "arena" },
			{ type = "kill", target = "arena", count = 1, text = "Derrote Varkun na arena", mark = "arena" },
		},
		xp = 600, coins = 300, skill = "ceu_partido", weapon = "lamina_aurora",
	},
	-- A última missão se repete para sempre.
	{
		title = "Patrulha de Aokiri", outro = "patrulha",
		objectives = {
			{ type = "kill", target = "any", count = 15, text = "Derrote homens da Ordem da Cinza", mark = "bosque" },
		},
		xp = 350, coins = 200, potions = 1,
	},
} :: { Quest }

GameData.Speakers = {
	voce = { name = "Você", color = Color3.fromRGB(123, 196, 255) },
	hoshin = { name = "Mestre Hoshin", color = Color3.fromRGB(159, 224, 176) },
	mirei = { name = "Mirei", color = Color3.fromRGB(255, 176, 138) },
	ryo = { name = "Ryo", color = Color3.fromRGB(255, 214, 107) },
	aya = { name = "Aya", color = Color3.fromRGB(224, 168, 255) },
	tomo = { name = "Velho Tomo", color = Color3.fromRGB(201, 192, 168) },
	varkun = { name = "Varkun", color = Color3.fromRGB(255, 122, 69) },
	sairen = { name = "???", color = Color3.fromRGB(185, 163, 255) },
	narrador = { name = "", color = Color3.fromRGB(207, 214, 255) },
} :: { [string]: { name: string, color: Color3 } }

GameData.Dialogues = {
	m1_start = {
		{ "narrador", "Entre montanhas cobertas de névoa fica Aokiri, uma vila de guerreiros que guardam o Núcleo do Chakra." },
		{ "hoshin", "Atrasado de novo. A névoa acordou antes de você." },
		{ "hoshin", "Golpeie os bonecos de treino. Depois concentre o chakra e solte uma Lâmina de Vento." },
		{ "hoshin", "E aprenda a esquivar. Quem não foge de um golpe não vive o bastante para dar o segundo." },
	},
	m1_end = {
		{ "hoshin", "Nada mal. Sua lâmina ainda treme, mas o seu chakra... é mais claro do que deveria." },
		{ "hoshin", "Tome: uma técnica nova, a Esfera de Chakra. E estas poções." },
	},
	m2_start = {
		{ "aya", "Fogo no portão! São homens de capa cinza!" },
		{ "hoshin", "A Ordem da Cinza... depois de vinte anos. Proteja os aldeões. Eu vou ao templo!" },
	},
	m2_end = {
		{ "hoshin", "Eles levaram o Núcleo para o Templo Abandonado, além do Bosque das Sombras." },
		{ "hoshin", "Aquela luz ao seu redor era o Pulso Celeste. Um poder que não aparece há gerações." },
		{ "hoshin", "E o Ryo foi atrás deles sozinho, aquele teimoso. Atravesse o bosque e volte vivo." },
	},
	m3_end = {
		{ "voce", "Pegadas de sandália... É o Ryo! Os rastros vão para a clareira a leste." },
	},
	m4_end = {
		{ "ryo", "Eu achei que dava conta deles sozinho... Valeu." },
		{ "ryo", "Aprende este truque, o Passo Relâmpago. Seu chakra é forte demais para ficar parado." },
		{ "ryo", "O Varkun está te esperando no templo, ao norte. Não morre, idiota." },
	},
	varkun_inicio = { { "varkun", "Você veio. Corajoso... ou tolo. O Carrasco Cinzento nunca perdeu um duelo!" } },
	varkun_fase2 = { { "varkun", "Chega de brincadeira! Sinta as cinzas do meu clã queimado!" } },
	m5_end = {
		{ "varkun", "Impossível... A Ordem não quer o Núcleo. Quer o que ele desperta. Quer você." },
		{ "sairen", "Você falhou, Varkun." },
		{ "narrador", "Uma figura encapuzada toma o Núcleo e desaparece num redemoinho de cinzas." },
		{ "voce", "...Isso não acabou. Nem de longe." },
		{ "narrador", "FIM DO CAPÍTULO 1. Você aprendeu a Lâmina do Céu Partido." },
	},
	patrulha = { { "narrador", "Patrulha concluída. Aokiri dorme mais tranquila. Uma nova patrulha já começou." } },
	hoshin = { { "hoshin", "Treine sempre. O chakra obedece a quem tem disciplina." } },
	aya = { { "aya", "Dizem que as cerejeiras de Aokiri florescem o ano inteiro por causa do Núcleo." } },
	tomo = { { "tomo", "No meu tempo a névoa era tão densa que nem os corvos achavam a vila." } },
	ryo = { { "ryo", "Da próxima vez quem salva você sou eu. Anota aí." } },
} :: { [string]: { { string } } }

-- Sons que já vêm com o Roblox. Para usar os seus, envie o áudio no Studio e troque pelo rbxassetid://.
GameData.Sounds = {
	golpe = "rbxasset://sounds/swordslash.wav",
	tecnica = "rbxasset://sounds/swordlunge.wav",
	explosao = "rbxasset://sounds/bass.wav",
	aviso = "rbxasset://sounds/electronicpingshort.wav",
	musica = "", -- por exemplo "rbxassetid://123456"
} :: { [string]: string }

return GameData
