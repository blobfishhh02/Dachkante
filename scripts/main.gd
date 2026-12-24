extends Node3D
## Baut die Welt auf: Stadt, Licht, Spieler und Anzeige.

const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Menu := preload("res://scripts/menu.gd")
const Settings := preload("res://scripts/settings.gd")
const Crowd := preload("res://scripts/crowd.gd")
# Neue Stadtabschnitte hier eintragen.
const SECTIONS := ["res://models/section_01.glb"]

var player: Player
var menu: Menu
var crowd: Crowd


func _ready() -> void:
	Settings.load_settings()
	for path in SECTIONS:
		add_child((load(path) as PackedScene).instantiate())
	_setup_sky()
	player = Player.new()
	player.position = Vector3(-4, 1.3, 20)
	add_child(player)
	crowd = Crowd.new()
	crowd.player = player
	add_child(crowd)
	var hud := Hud.new()
	hud.player = player
	add_child(hud)
	menu = Menu.new()
	menu.player = player
	menu.playing_changed.connect(func(playing): hud.visible = playing)
	menu.restart_requested.connect(player.respawn)
	add_child(menu)
	hud.visible = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--foto="):
			_take_photo(arg.trim_prefix("--foto="))
		elif arg == "--spiel":
			menu.start_game()


func _take_photo(path: String) -> void:
	for i in 600:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("Foto gespeichert, FPS: ", Engine.get_frames_per_second())
	get_tree().quit()


func _setup_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.48, 0.86)
	sky_mat.sky_horizon_color = Color(0.78, 0.84, 0.92)
	sky_mat.ground_horizon_color = Color(0.70, 0.72, 0.76)
	sky_mat.ground_bottom_color = Color(0.25, 0.26, 0.30)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.80, 0.92)
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

