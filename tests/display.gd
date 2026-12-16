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
    scene.saved = []
    var menu_hash = await check_frame()
    var key = InputEventKey.new()
    key.keycode = KEY_ENTER
    key.pressed = true
    Input.parse_input_event(key)
    await create_timer(0.25).timeout
    assert(scene.mode=="play")
    var world_hash = await check_frame()
    assert(menu_hash!=world_hash)
    scene.zone = 2
    scene.room = 9
    scene.enter_room()
    await create_timer(0.2).timeout
    var boss_hash = await check_frame()
    assert(boss_hash!=world_hash)
    print("CELL_DISPLAY_OK")
    quit()
