extends SceneTree

# Run with the graphical Godot renderer, not --headless.
# Converts the purchased rig into editable AnimatedSprite2D sheets.
const OUTPUT := "res://art/hero/frames/"
const SIZE := 128
const FPS := 16.0

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var rig = load("res://art/hero/source/character/minimal_character.tscn").instantiate()
	viewport.add_child(rig)
	for part in rig.get_all_parts_types():
		if rig.can_toggle(part):
			rig.toggle_parts(part, part in ["Skin", "Eye", "Hair", "Chest"])
	rig.equip_parts("Chest", 1)
	rig.set_color("Skin", Color("dfae8c"))
	rig.set_color("Hair", Color("222737"))
	rig.get_node("Rider/Shadow").hide()
	rig.position = Vector2(64, 96)
	rig.scale = Vector2.ONE * 0.6
	rig.set_process(false)
	var player: AnimationPlayer = rig.get_animation_player()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var animations := ["Idle", "Walk", "Run", "Jump", "Roll", "Dead1"]
	var manifest := {}
	if "--walk-only" in OS.get_cmdline_user_args():
		animations = ["Walk"]
		manifest = JSON.parse_string(FileAccess.get_file_as_string(OUTPUT + "manifest.json"))
		for entry in manifest.values():
			entry.frames = int(entry.frames)
	for animation in animations:
		rig.play_animation(animation)
		rig.position = Vector2(64, 96)
		rig.scale = Vector2.ONE * 0.6
		var length: float = player.get_animation(animation).length
		var count := maxi(2, ceili(length * FPS))
		var sheet := Image.create(SIZE * count, SIZE, false, Image.FORMAT_RGBA8)
		for frame in range(count):
			player.seek(frame * length / count, true)
			rig.get_node("Rider/Shadow").hide()
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := viewport.get_texture().get_image()
			sheet.blit_rect(rendered, Rect2i(0, 0, SIZE, SIZE), Vector2i(frame * SIZE, 0))
		var path: String = OUTPUT + animation.to_lower() + ".png"
		assert(sheet.save_png(path) == OK)
		manifest[animation.to_lower()] = {"frames": count, "fps": count / length, "source": animation}
		print("BAKED ", animation, " ", count, " frames")
	var file := FileAccess.open(OUTPUT + "manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	quit()
