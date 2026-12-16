extends SceneTree

var gallery = Image.create(1920,1440,false,Image.FORMAT_RGB8)
var frames = {}
var scene

func _initialize():
    run.call_deferred()

func capture(filename):
    scene.ui_tick(0.7)
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    var image = root.get_texture().get_image()
    assert(image.get_size()==Vector2i(640,360))
    image.convert(Image.FORMAT_RGB8)
    var digest = image.get_data().hex_encode().sha256_text()
    assert(not frames.has(digest))
    var index = frames.size()
    frames[digest] = filename
    var pos = Vector2i((index%3)*640,int(index/3.0)*360)
    gallery.blit_rect(image,Rect2i(0,0,640,360),pos)
    assert(image.save_png("res://screenshots/"+filename+".png")==OK)
    print("CAPTURE ",filename," ",image.get_size())

func step(action):
    scene.pressed = {action:true}
    scene.motion_step()
    scene.pressed.clear()

func click_at(x,y):
    var click = InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.position = Vector2(x,y)
    click.pressed = true
    root.push_input(click,true)
    scene.motion_step()
    scene.pressed.clear()

func run():
    scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.set_physics_process(false)
    scene.volume = 0
    scene.save_path = "user://ui-test.save"
    scene.world_write([1,0,23,1,5800,1,0,0,[0],[],[],[]])
    scene.has_world = true
    scene.tick = 120
    await capture("01-Menu")
    click_at(162,171)
    assert(scene.mode=="play" and scene.expedition)
    scene.tick = 201
    scene.hp = 5
    scene.energy = 73.0
    scene.duration = 0
    scene.px = 1153
    scene.py = 193
    scene.prev_x = scene.px
    scene.prev_y = scene.py
    scene.ground = false
    scene.swing = 15
    await capture("02-HUD")
    click_at(615,20)
    assert(scene.mode=="pause")
    await capture("03-Pause")
    step("down")
    step("ok")
    assert(scene.mode=="inventory")
    await capture("04-Inventory")
    step("esc")
    step("esc")
    assert(scene.mode=="play")
    click_at(475,20)
    assert(scene.mode=="map")
    await capture("05-Map")
    step("map")
    scene.px = 130
    scene.py = 462
    scene.prev_x = scene.px
    scene.prev_y = scene.py
    scene.ground = true
    click_at(545,20)
    assert(scene.mode=="shop")
    await capture("06-Shop")
    click_at(400,165)
    assert(scene.sprint_rank==1 and scene.cells==13)
    step("esc")
    step("book")
    await capture("07-Atlas")
    step("book")
    step("esc")
    click_at(320,207)
    assert(scene.mode=="settings")
    await capture("08-Settings")
    click_at(295,163)
    scene.ui_tick(0.01)
    assert(scene.detail==0 and scene.ui_enter==1.0)
    step("ok")
    assert(scene.detail==1)
    step("esc")
    step("esc")
    scene.hp = 1
    scene.damage(true)
    for i in range(50):
        step("idle")
    assert(scene.mode=="dead")
    await capture("09-Death")
    step("ok")
    scene.anchor = 1
    scene.start_expedition()
    await capture("10-Lab")
    scene.anchor = 6
    scene.start_expedition()
    scene.px = scene.wx(6)+710
    scene.prev_x = scene.px
    scene.world_tick()
    scene.duration = 0
    await capture("11-Omega")
    scene.switch_to("win")
    await capture("12-Final")
    assert(gallery.save_png("res://screenshots/CELL-UI.png")==OK)
    step("ok")
    step("down")
    step("ok")
    assert(scene.mode=="confirm")
    scene.ui_tick(0.5)
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    var confirm = root.get_texture().get_image()
    assert(confirm.save_png("res://screenshots/13-Confirm.png")==OK)
    scene.anchor = 6
    scene.roaming = true
    scene.start_expedition()
    scene.px = scene.wx(6)+610
    scene.prev_x = scene.px
    scene.world_tick()
    step("parry")
    assert(scene.boss and scene.parry>0)
    scene.interpolate_frame(1.0)
    scene.ui_tick(0.7)
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/14-OMEGA.png")==OK)
    scene.theme_id = 4
    scene.pointer_move(440,145)
    scene.pulse_cd = 0
    scene.energy = 100
    scene.launch_pulse()
    assert(scene.pulse_shots.back()[4]<0)
    scene.dissolving = [[scene.px+110,scene.py-65,1,13,35]]
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/15-Aim.png")==OK)
    scene.theme_id = 5
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/16-Green.png")==OK)
    for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1280,600)]:
        root.size = size
        await process_frame
        await RenderingServer.frame_post_draw
        assert(root.get_texture().get_image().get_size()==Vector2i(640,360))
        print("CELL_VIEWPORT ",root.size)
    print("CELL_UI_OK")
    quit()
