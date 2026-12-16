extends SceneTree

func _initialize():
    run.call_deferred()

func check_frame():
    await RenderingServer.frame_post_draw
    var image = root.get_texture().get_image()
    var colors = {}
    for y in range(0,image.get_height(),4):
        for x in range(0,image.get_width(),4):
            colors[image.get_pixel(x,y).to_rgba32()] = true
    print("CELL_FRAME ",image.get_size()," colors=",colors.size())
    assert(colors.size()>24)
    return image.get_data().hex_encode().sha256_text()

func run():
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.save_path = "user://display-test.save"
    scene.world_write([])
    scene.has_world = false
    var menu_hash = await check_frame()
    var click = InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.position = Vector2(192,174)
    click.pressed = true
    root.push_input(click,true)
    assert(scene.tap("ok"))
    await create_timer(0.25).timeout
    assert(scene.mode=="play")
    var world_hash = await check_frame()
    assert(menu_hash!=world_hash)
    scene.set_physics_process(false)
    scene.set_process(false)
    scene.held = {"right":true,"jump":true}
    scene.pressed = {"jump":true}
    scene.motion_step()
    scene.pressed.clear()
    var start_y = scene.prev_y
    var end_y = scene.py
    assert(end_y < start_y)
    for i in range(5):
        scene.interpolate_frame(i*0.25)
        assert(abs(scene.draw_y-lerp(float(start_y),float(end_y),i*0.25))<0.001)
        assert(scene.py==end_y)
    print("CELL_INTERPOLATION_OK")
    scene.held.clear()
    scene.set_physics_process(true)
    scene.set_process(true)
    scene.px = 1602.0
    scene.py = 462.0
    scene.motion_step()
    scene.interpolate_frame(0.5)
    assert(scene.camera_x > 1000)
    var scrolling_hash = await check_frame()
    assert(scrolling_hash!=world_hash)
    scene.anchor = 6
    scene.start_expedition()
    scene.px = scene.wx(6)+600
    scene.world_tick()
    assert(scene.boss)
    await create_timer(0.2).timeout
    var boss_hash = await check_frame()
    assert(boss_hash!=world_hash)
    scene.volume = 0
    await create_timer(1.3).timeout
    print("CELL_DISPLAY_OK")
    quit()
