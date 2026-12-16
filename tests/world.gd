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
    for quality in [0,2]:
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
