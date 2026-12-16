extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.set_physics_process(false)
    scene.save_path = "user://perf-tests.save"
    scene.saved = [1,0,20,0,0,5233,0,1,1,1,0]
    scene.enter_world()
    scene.switch_to("graphics")
    for limit in [30,60,120,0]:
        scene.frame_limit = limit
        scene.apply_display()
        assert(Engine.max_fps==limit and Engine.physics_ticks_per_second==60)
    for resolution in [60,75,90,100]:
        scene.resolution = resolution
        scene.apply_display()
        await process_frame
        scene.queue_redraw()
        await RenderingServer.frame_post_draw
        var viewport_size = root.get_texture().get_image().get_size()
        assert(viewport_size==Vector2i(640*resolution/100,360*resolution/100))
        var click = InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.position = Vector2(320,74)*scene.scale
        click.pressed = true
        root.push_input(click,true)
        assert(scene.choice==0 and scene.tap("ok"))
        scene.pressed.clear()
        print("RESOLUTION_OK ",viewport_size)
    scene.change_graphics(8,1)
    scene.switch_to("play")
    for i in range(600):
        scene.monitor_frames(0.035)
    assert(not scene.auto_quality and scene.quality==0 and scene.frame_limit==30)
    scene.change_graphics(8,1)
    for i in range(240):
        scene.monitor_frames(1.0/60)
    assert(not scene.auto_quality and scene.quality==3 and scene.frame_limit==60)
    print("AUTOTUNE_OK")
    scene.frame_limit = 0
    scene.apply_display()
    scene.volume = 1
    for j in range(3):
        for i in range(100):
            scene.enter_world()
            scene.tone(332,0.08)
            scene.held = {"right":true,"hit":true,"shoot":true}
            for frame in range(60):
                scene.motion_step()
            if i%10==0:
                scene.queue_redraw()
                await RenderingServer.frame_post_draw
        await create_timer(1.4).timeout
        print("STRESS ",(j+1)*100," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," memory=",OS.get_static_memory_usage()," voices=",scene.voice_pool.size()," cache=",scene.bank.size()," orphans=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
        assert(scene.voice_pool.size()<=12 and scene.tissue_cache.size()<=3)
    print("CELL_PERF_OK")
    quit()
