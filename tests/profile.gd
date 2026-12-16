extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.set_physics_process(false)
    scene.save_path = "user://bench-test.save"
    scene.volume = 0
    var args = OS.get_cmdline_user_args()
    if scene.has_method("set_quality"):
        scene.set_quality(int(args[0]))
    Engine.max_fps = 0
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    var samples = []
    var logic = 0
    var calls = 0
    var start_mem = 0
    var start_objects = 0
    var start = Time.get_ticks_usec()
    for i in range(420):
        if i%140==0:
            scene.saved = [1,0,20,0,0,5233,0,1,1,1,0]
            scene.enter_world()
        scene.held = {"right":true,"hit":true,"shoot":true,"jump":true}
        scene.pressed = {"jump":i%42==5,"dash":i%66==12}
        var before = Time.get_ticks_usec()
        scene.motion_step()
        scene.ui_tick(1.0/60)
        if i>=140:
            logic += Time.get_ticks_usec()-before
        scene.queue_redraw()
        await RenderingServer.frame_post_draw
        var now = Time.get_ticks_usec()
        if i==139:
            start_mem = OS.get_static_memory_usage()
            start_objects = Performance.get_monitor(Performance.OBJECT_COUNT)
        if i>=140:
            samples.append(now-start)
            calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
        start = now
    samples.sort()
    print("PROFILE ",args," median_us=",samples[140]," p95_us=",samples[266]," logic_us=",logic/280," calls=",int(calls/280)," mem_start=",start_mem," mem_end=",OS.get_static_memory_usage()," objects_delta=",Performance.get_monitor(Performance.OBJECT_COUNT)-start_objects)
    quit()
