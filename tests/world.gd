extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.set_physics_process(false)
    scene.save_path = "user://world-test.save"
    scene.world_write([])
    scene.enter_world()
    scene.volume = 0
    scene.held = {"right":true}
    for i in range(350):
        scene.motion_step()
    assert(scene.region==1 and scene.anchor==1)
    scene.held.clear()
    scene.enter_world()
    assert(scene.region==1 and scene.near_node())
    scene.hurt = 0
    scene.damage(false)
    scene.motion_step()
    assert(scene.pose=="stun" and scene.hp==6)
    scene.frame_limit = 0
    scene.apply_display()
    scene.enter_world()
    scene.anchor = 0
    scene.start_expedition()
    scene.pressed = {"down":true}
    scene.motion_step()
    scene.pressed.clear()
    for i in range(81):
        scene.motion_step()
    assert(scene.region==3 and scene.near_node())
    for i in range(7):
        scene.anchor = i
        scene.start_expedition()
        scene.px = scene.wx(i)+675
        scene.prev_x = scene.px
        scene.world_tick()
        scene.interpolate_frame(1)
        scene.ui_tick(0.7)
        scene.duration = 0
        scene.queue_redraw()
        await RenderingServer.frame_post_draw
        var image = root.get_texture().get_image()
        assert(image.save_png("res://screenshots/World-"+str(i+1)+".png")==OK)
        if i>=4:
            assert(scene.boss)
            scene.foes.back().hp = 0
            scene.combat()
            assert(not scene.boss and scene.genes.has(i))
    assert(scene.mode=="win")
    scene.anchor = 0
    scene.start_expedition()
    scene.open_panel("map")
    scene.ui_tick(0.7)
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/World-map.png")==OK)
    for quality in [0,2]:
        scene.anchor = 0
        scene.start_expedition()
        scene.px = 710
        scene.prev_x = 710
        scene.age = 0
        scene.ui_tick(0.7)
        scene.set_quality(quality)
        scene.held = {"right":true,"shoot":true}
        var frames = []
        var peak = 0
        for i in range(150):
            var start = Time.get_ticks_usec()
            scene.motion_step()
            peak = max(peak,scene.active_chunks.size())
            scene.queue_redraw()
            await RenderingServer.frame_post_draw
            if i>=30:
                frames.append(Time.get_ticks_usec()-start)
        frames.sort()
        print("WORLD_FRAME quality=",quality," p50_us=",frames[60]," p95_us=",frames[113]," peak_chunks=",peak)
    print("WORLD_OK")
    quit()
