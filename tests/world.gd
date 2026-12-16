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
        scene.blend_zones(scene.px,scene.py)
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
    scene.anchor = 0
    scene.start_expedition()
    scene.px = 1279
    scene.prev_x = 1279
    scene.blend_zones(scene.px,scene.py)
    assert(abs(scene.biome_weight-0.5)<0.02 and scene.biome_b==1)
    scene.stream_chunks()
    scene.interpolate_frame(1.0)
    scene.ui_tick(0.7)
    scene.duration = 0
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/World-gate.png")==OK)
    scene.switch_to("fx")
    scene.ui_tick(0.7)
    scene.queue_redraw()
    await RenderingServer.frame_post_draw
    assert(root.get_texture().get_image().save_png("res://screenshots/World-fx.png")==OK)
    for quality in [0,1,2,3,4]:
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
    scene.set_quality(2)
    replay(scene)
    scene.enter_world()
    assert(scene.genes.size()==7 and scene.region==6)
    scene.tell("Ёж идёт по шлюзу. ".repeat(6))
    assert(scene.message.length()<=78 and not scene.notice_tail.is_empty())
    print("WORLD_RELOAD_OK")
    print("WORLD_OK")
    quit()

func replay(s):
    s.switch_to("menu")
    s.world_write([])
    s.held.clear()
    s.choice = 0
    s.pressed = {"ok":true}
    s.motion_step()
    var i = 0
    var step = 0
    for frame in range(14500):
        if s.mode=="win":
            assert(s.genes.size()==7)
            print("WORLD_NATIVE_WIN ticks=",frame," deaths=",s.lost)
            return
        if s.mode=="dead":
            s.pressed = {"ok":true}
            s.motion_step()
            step = 0
            continue
        if s.genes.has(i):
            print("WORLD_UNLOCK ",i," ",frame)
            i += 1
            step = 0
            continue
        var x = s.wx(i)+130
        var y = s.wy(i)+462
        s.pressed = {}
        s.held = {}
        if i==3 and s.region<3:
            x = 130
            if (s.region==0 and s.near_node()) or s.lift_to>=0:
                s.pressed = {"down":true}
                s.motion_step()
                continue
        if i==s.region and i<4:
            var t = s.ledges[i][step]
            x = s.wx(i)+t[0]+36
            y = s.wy(i)+t[1]
            if s.ground and abs(s.py-y)<1 and abs(s.px-x)<33 and step<2:
                step += 1
                continue
            if s.ground and s.py-y>92:
                step = maxi(0,step-1)
                continue
        if i>=4:
            x = s.wx(i)+735
        var dx = x-s.px
        var distance = 99999
        for e in s.foes:
            if abs(e.x-s.px)<350 and abs(e.y-s.py)<290 and (not s.boss or e.k==3):
                var d = Vector2(e.x-s.px,e.y-s.py).length()
                if d<distance:
                    distance = d
                    s.pointer_move(e.x-s.camera_x,e.y-s.camera_y)
        var jump = (i==s.region and i<4 and s.py>y+1 and abs(dx)<160) or (s.boss and frame%65<9)
        if s.ground and abs(dx)>32 and abs(s.vx)<0.01 and frame>5:
            jump = true
        s.held = {"right":dx>12,"left":dx< -12,"jump":true,"mouse_hit":distance<99999,"shoot":distance<99999}
        s.pressed = {"jump":s.ground and jump,"eat":true}
        for b in s.shots:
            if abs(s.px-b[0])<30 and abs(s.py-13-b[1])<28:
                s.pressed["parry"] = true
        s.motion_step()
        s.interpolate_frame(1)
    print("WORLD_STUCK ",s.region," ",s.px," ",s.py," ",s.genes)
    assert(false)
