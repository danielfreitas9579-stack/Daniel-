## Regras de progressão puras (sem nós): XP, níveis, atributos e valores derivados.
## Toda alteração de nível, XP, pontos e atributos passa por aqui e é validada.
class_name Stats
extends RefCounted

const ATTRS: Array[String] = ["forca", "defesa", "vida", "chakra", "velocidade"]
const ATTR_NAMES := {
	"forca": "Força", "defesa": "Defesa", "vida": "Vida", "chakra": "Chakra", "velocidade": "Velocidade",
}
const ATTR_DESC := {
	"forca": "Aumenta o dano dos ataques físicos.",
	"defesa": "Reduz o dano recebido.",
	"vida": "Aumenta a vida máxima.",
	"chakra": "Aumenta a energia para habilidades e a regeneração.",
	"velocidade": "Melhora a movimentação e a velocidade de ataque.",
}

static func max_level() -> int:
	return int(Db.config.get("max_level", 50))

static func xp_to_next(level: int) -> int:
	if level >= max_level():
		return 0
	return int(floor(float(Db.config.get("xp_base", 100)) * pow(level, float(Db.config.get("xp_exponent", 1.45)))))

## Soma XP no perfil, subindo quantos níveis forem necessários. Retorna níveis ganhos.
static func add_xp(p: Dictionary, amount: int) -> int:
	if amount <= 0 or p.level >= max_level():
		return 0
	var gained := 0
	p.xp += amount
	while p.level < max_level() and p.xp >= xp_to_next(p.level):
		p.xp -= xp_to_next(p.level)
		p.level += 1
		p.points += int(Db.config.get("points_per_level", 5))
		gained += 1
	if p.level >= max_level():
		p.xp = 0
	return gained

## Valida e aplica uma distribuição de pontos {"forca": 2, ...}.
static func allocate(p: Dictionary, alloc: Dictionary) -> Dictionary:
	var total := 0
	for k in alloc.keys():
		if not ATTRS.has(str(k)):
			return { "ok": false, "msg": "Atributo inválido" }
		var v: Variant = alloc[k]
		if typeof(v) != TYPE_INT or int(v) < 0:
			return { "ok": false, "msg": "Valor inválido" }
		total += int(v)
	if total == 0:
		return { "ok": false, "msg": "Distribua pelo menos 1 ponto" }
	if total > int(p.points):
		return { "ok": false, "msg": "Pontos insuficientes" }
	for k in alloc.keys():
		p.attrs[k] = int(p.attrs[k]) + int(alloc[k])
	p.points -= total
	return { "ok": true, "msg": "" }

## Valores usados pelo combate, calculados a partir de nível, atributos e equipamentos.
static func derive(p: Dictionary, equip_bonus: Dictionary) -> Dictionary:
	var a: Dictionary = p.attrs
	var lv := int(p.level)
	var d := {}
	d.max_hp = int(Db.stat("hp_base") + Db.stat("hp_per_level") * (lv - 1) + Db.stat("hp_per_vida") * a.vida + equip_bonus.get("hp", 0))
	d.max_chakra = int(Db.stat("chakra_base") + Db.stat("chakra_per_point") * a.chakra + equip_bonus.get("chakra", 0))
	d.atk = int(Db.stat("atk_base") + Db.stat("atk_per_forca") * a.forca + Db.stat("atk_per_level") * (lv - 1) + equip_bonus.get("atk", 0))
	d.def = int(Db.stat("def_per_defesa") * a.defesa + equip_bonus.get("def", 0))
	d.dmg_taken_mult = 100.0 / (100.0 + d.def * Db.stat("def_k"))
	var eff: Dictionary = equip_bonus.get("effects", {})
	d.speed_mult = minf(Db.stat("speed_cap"), 1.0 + Db.stat("speed_per_point") * a.velocidade + float(eff.get("speed", 0.0)))
	d.atk_speed = minf(Db.stat("atk_speed_cap"), 1.0 + Db.stat("atk_speed_per_point") * a.velocidade)
	d.chakra_regen = Db.stat("chakra_regen_base") + Db.stat("chakra_regen_per_point") * a.chakra + float(eff.get("chakra_regen", 0.0))
	d.crit = Db.stat("crit_base") + float(equip_bonus.get("crit", 0.0))
	d.skill_dmg = 1.0 + float(eff.get("skill_dmg", 0.0))
	d.lifesteal = float(eff.get("lifesteal", 0.0))
	# Forma Desperta (Capítulo 3): evolução do chakra celeste de Kaito
	if bool(p.get("flags", {}).get("forma_desperta", false)):
		d.skill_dmg += 0.15
		d.chakra_regen += 1.5
		d.max_chakra += 30
	return d

## Confere a regra principal num perfil carregado: atributos + pontos = (nível-1) × pontos por nível.
## Se não fechar, devolve os pontos (o perfil foi alterado ou corrompido).
static func repair(p: Dictionary) -> bool:
	var expected := (int(p.level) - 1) * int(Db.config.get("points_per_level", 5))
	var used := 0
	for k in ATTRS:
		used += int(p.attrs.get(k, 0))
	if used + int(p.points) == expected:
		return false
	for k in ATTRS:
		p.attrs[k] = 0
	p.points = expected
	return true
