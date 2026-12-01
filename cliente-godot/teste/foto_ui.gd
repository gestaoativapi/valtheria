extends SceneTree
# Fotos da interface (janela Personagem, menu sobreposto, loja) sem servidor. uso: -- --saida=/tmp/ui
const World = preload("res://scripts/world.gd")
const Character = preload("res://scripts/character.gd")
const UI = preload("res://scripts/ui.gd")
var f := 0
var saida := "/tmp/ui"
var ui
var me := {"name": "Robson", "race": "humano", "class_id": "hum_l", "level": 24, "aurum": 18450,
	"equipment": {"armadura": "pesada_d", "arma": "espada_d", "elmo": "elmo_pesada_ng", "botas": "botas_pesada_d"}}
var inv := {"espada_c": 1, "espadao_d": 1, "pesada_c": 1, "elmo_pesada_d": 1, "luvas_pesada_d": 1, "escudo_d": 1, "arco_ng": 1,
	"pocao_hp": 12, "pocao_mp": 7, "retorno": 3, "madeira_d": 40, "minerio_d": 26, "barra_d": 9, "couro_ng": 14,
	"kit_d": 1, "enc_arma_d": 2, "tr_andarilho": 5, "m_cavalo": 1, "p_raposa": 1, "a_luz": 1, "item_antigo_x": 2}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)

func _botao(nome: String) -> Control:
	for b in ui.win_list.find_children("*", "Button", true, false):
		if str((b as Button).tooltip_text).begins_with(nome):
			return b
	return null

func _foto(n: String) -> void:
	get_root().get_texture().get_image().save_png("%s_%s.png" % [saida, n])
	print("FOTO ", n)

func _process(_dt: float) -> bool:
	f += 1
	if f == 2:
		var w = World.new()
		get_root().add_child(w)
		w.build()
		Character.world_ref = w
		Character.RACES = w.info.races
		Character.HAIR_COLORS = w.info.hair_colors
		var cam := Camera3D.new()
		get_root().add_child(cam)
		var t = w.info.towns[0] if w.info.has("towns") else null
		cam.position = Vector3(0, 60, 0)
		cam.rotation_degrees = Vector3(-25, 30, 0)
		cam.make_current()
		ui = UI.new()
		ui.info = w.info
		get_root().add_child(ui)
	elif f == 6:
		ui.show_hud("Robson")
		ui.open_window("bolsa", me, inv)
	elif f == 40:
		_foto("1_personagem")
		ui._menu_item("espada_c", _botao(str(ui.info.items.espada_c.name)), "")
	elif f == 50:
		_foto("2_menu_bolsa")
		var alvo: Control = null
		for b in ui.win_list.find_children("*", "Button", true, false):
			if str((b as Button).tooltip_text).begins_with(str(ui.info.items.espada_d.name)):
				alvo = b
				break
		ui._menu_item("espada_d", alvo, "arma")
	elif f == 60:
		_foto("3_menu_encaixe")
		ui._menu_item("pocao_hp", _botao(str(ui.info.items.pocao_hp.name)), "")
	elif f == 70:
		_foto("4_menu_pocao")
		ui.bag_filtro = "material"
		ui.open_window("bolsa", me, inv)
	elif f == 90:
		_foto("5_filtro_materiais")
		ui.bag_filtro = "tudo"
		ui.shop_cat = "consumo"
		ui.open_window("loja", me, inv)
	elif f == 110:
		_foto("6_loja")
		return true
	return false
