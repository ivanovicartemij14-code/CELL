extends SceneTree

var gallery = Image.create(1280,720,false,Image.FORMAT_RGB8)

func _initialize():
    run.call_deferred()

func capture(scene, filename, index):
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    var image = root.get_texture().get_image()
    if image.is_empty() or image.get_width()!=640 or image.get_height()!=360:
        push_error("Unexpected screenshot dimensions")
        quit(1)
        return
    image.convert(Image.FORMAT_RGB8)
    var error = image.save_png("res://screenshots/"+filename+".png")
    if error!=OK:
        push_error("Screenshot write failed: "+str(error))
        quit(1)
        return
    var destination = Vector2i((index%2)*640,int(index/2.0)*360)
    gallery.blit_rect(image,Rect2i(0,0,640,360),destination)

func position_cell(scene,x,y):
    scene.px = x
    scene.py = y
    scene.prev_x = x
    scene.prev_y = y
    scene.ground = false

func run():
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.set_physics_process(false)
    scene.save_path = "user://screenshots.save"
    scene.saved = []
    scene.volume = 0
    scene.tick = 117
    await capture(scene,"CELL-Menu",0)
    scene.saved = [0,0,0,0,0,5233,0,1,0,0,0]
    scene.resume_run()
    position_cell(scene,1164.0,212.0)
    scene.face = 1
    scene.swing = 15
    scene.stride = 1.7
    scene.sector = 2
    scene.duration = 0
    await capture(scene,"CELL-Expedition",1)

    scene.zone = 1
    scene.checkpoint_id = 1
    scene.start_expedition()
    scene.cells = 23
    scene.pulse_rank = 1
    scene.open_shop()
    assert(scene.mode=="shop")
    await capture(scene,"CELL-Upgrades",2)

    scene.zone = 2
    scene.checkpoint_id = 3
    scene.start_expedition()
    position_cell(scene,3251.0,248.0)
    scene.expedition_objects()
    scene.sector = 6
    scene.duration = 0
    scene.energy = 69.0
    scene.launch_pulse()
    for i in range(7):
        scene.update_pulses()
    scene.phase = 2
    for enemy in scene.foes:
        if enemy.k==3:
            enemy.x = 3369.0
            enemy.y = 213.0
            enemy.ox = enemy.x
            enemy.oy = enemy.y
            enemy.hp = 14
            enemy.cool = 16
    await capture(scene,"CELL-Omega",3)
    if gallery.save_png("res://screenshots/CELL-Gallery.png")!=OK:
        quit(1)
        return
    print("CELL_SCREENSHOTS_OK")
    quit()
