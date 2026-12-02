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
var inv := {"madeira_ng": 10, "tabua_ng": 11, "minerio_ng": 12, "barra_ng": 13, "fibra_ng": 14, "tecido_ng": 15, "pele_ng": 16, "couro_ng": 17, "espada_ng": 1, "lanca_ng": 1, "machado_ng": 1, "espadao_ng": 1, "arco_ng": 1, "adaga_ng": 1, "cajado_ng": 1, "punhos_ng": 1, "martelo_ng": 1, "cetro_ng": 1, "punhal_ng": 1, "duplas_ng": 1, "garras_ng": 1, "pesada_ng": 1, "leve_ng": 1, "robe_ng": 1, "elmo_pesada_ng": 1, "elmo_leve_ng": 1, "elmo_robe_ng": 1, "luvas_pesada_ng": 1, "luvas_leve_ng": 1, "luvas_robe_ng": 1, "botas_pesada_ng": 1, "botas_leve_ng": 1, "botas_robe_ng": 1, "escudo_ng": 1, "egide_ng": 1, "kit_ng": 10, "madeira_d": 46, "tabua_d": 47, "minerio_d": 48, "barra_d": 49, "fibra_d": 50, "tecido_d": 51, "espada_d": 1, "lanca_d": 1, "machado_d": 1, "pesada_d": 1, "leve_d": 1, "kit_d": 4, "kit_c": 5, "kit_b": 6, "gema": 7, "fragmento": 8, "pocao_hp": 12, "pocao_hp2": 10, "pocao_mp": 2, "retorno": 3, "tr_drone_sent": 4, "tr_andarilho": 5, "tr_vigia": 6, "tr_plasmoide": 7, "enc_arma_ng": 8, "enc_arm_ng": 9, "enc_arma_d": 10, "enc_arm_d": 2, "m_cavalo": 1, "p_raposa": 1, "a_luz": 1, "espada_c": 1}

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
		ui.stats_view = {"Vida": "1840 / 1840", "Mana": "620 / 620", "Ataque físico": "214", "Ataque mágico": "38", "Defesa": "176", "Velocidade": "5.2 m/s", "Alcance": "2.0 m"}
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
		ui._fechar_menu()
		ui.doll_char.rotation.y = 2.2
		# arrasto de verdade pelo evento de entrada: tem de girar
		var svc: Control = ui.doll_char.get_parent().get_parent()
		var antes: float = ui.doll_char.rotation.y
		var ev := InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.relative = Vector2(40, 0)
		svc.gui_input.emit(ev)
		var rd := InputEventMouseButton.new()
		rd.button_index = MOUSE_BUTTON_WHEEL_UP
		rd.pressed = true
		svc.gui_input.emit(rd)
		print("GIRO ", "ok" if absf(ui.doll_char.rotation.y - antes - 0.48) < 0.01 else "FALHOU", " ZOOM ", "ok" if ui.doll_zoom < 1.0 else "FALHOU")
		ui.doll_zoom = 1.0
	elif f == 78:
		_foto("5_girado")
		ui.doll_char.rotation.y = -0.5
		ui.doll_zoom = 0.4
		ui.doll_foco = 0.88
		ui._doll_cam_atualiza()
	elif f == 90:
		_foto("6_rosto_perto")
		ui.bag_filtro = "tudo"
		ui.shop_cat = "consumo"
		ui.open_window("loja", me, inv)
	elif f == 110:
		_foto("7_loja")
		return true
	return false
