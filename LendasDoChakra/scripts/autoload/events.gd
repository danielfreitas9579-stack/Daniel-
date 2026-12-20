## Barramento de sinais global: os sistemas conversam por aqui sem depender uns dos outros.
extends Node

signal stats_changed                       # nível, xp, moedas, atributos, equipamentos
signal vitals_changed                      # vida/chakra atuais
signal level_up(new_level: int, levels: int)
signal toast(text: String, kind: String)   # kind: info, gold, blue, red
signal inventory_changed
signal quests_changed
signal objective_changed
signal enemy_killed(type_id: String, map_id: String, tag: String)
signal npc_talked(npc_id: String)
signal marker_reached(marker_id: String)
signal map_entered(map_id: String)
signal skill_used(skill_id: String)
signal dodged
signal dummy_hit
signal boss_defeated(boss_id: String)
signal boss_bar(visible: bool, title: String, hp: float, max_hp: float)
signal cutscene_finished(id: String)
signal request_cutscene(id: String)
signal request_dialogue(id: String, on_done: Callable)
signal area_discovered(name: String)
signal player_died
signal settings_changed
signal interact_hint(text: String)          # "" esconde o botão de interação
signal chapter_completed(chapter: int)
signal attack_cinematic(title: String, subtitle: String, color: Color, duration: float)
signal open_shop(npc_id: String)
signal open_menu(tab: String)
signal awakened()                       # Forma Desperta liberada (Capítulo 3)
