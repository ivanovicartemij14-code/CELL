extends Node2D

var keys = {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],"charge":[KEY_E],"parry":[KEY_F],"hit":[KEY_J],"eat":[KEY_K],"dash":[KEY_SHIFT],"esc":[KEY_ESCAPE],"book":[KEY_TAB],"full":[KEY_F11],"ok":[KEY_ENTER,KEY_KP_ENTER],"map":[KEY_M],"inventory":[KEY_I],"shoot":[KEY_Q],"key_shoot":[KEY_Q],"shop":[KEY_B]}
var pressed = {}
var held = {}
var bank = {}
var save_path = "user://cell01.save"
var testing = false
var mouse_held = {}
var mouse_buttons = {}

var quality = 2
var frame_limit = 60
var resolution = 100
var glow_enabled = true
var shadows_enabled = true
var particles_enabled = true
var post_enabled = false
var fps_enabled = false
var auto_quality = false
var sample_time = 0.0
var sample_frames = 0
var sample_skip = 0.5
var fps_time = 0.0
var fps_count = 0
var fps_value = 0
var quality_names = ["Очень низкие","Низкие","Средние","Высокие"]
var frame_choices = [30,60,120,0]
var scale_choices = [60,75,90,100]
var graphics_labels = ["Профиль","Лимит FPS","Масштаб","Свечение","Тени","Частицы","Постэффекты","Счётчик FPS","Автоподбор","Назад"]
var palette_cache = {}
var tissue_cache = {}
var sky_cache = {}
var voice_pool = []
var circle_stamp: ImageTexture
var raster: Image

func set_quality(q):
    quality = clampi(q,0,3)
    detail = int(quality>0)
    glow_enabled = quality>=2
    shadows_enabled = quality>=2
    particles_enabled = quality>0
    post_enabled = quality==3

func apply_display():
    Engine.max_fps = frame_limit
    if DisplayServer.get_name()!="headless":
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if frame_limit in [30,60] else DisplayServer.VSYNC_DISABLED)
    var factor = resolution/100.0
    get_window().content_scale_size = Vector2i(roundi(640*factor),roundi(360*factor))
    scale = Vector2.ONE*factor
    queue_redraw()

func graphics_value(i):
    match i:
        0: return quality_names[quality]
        1: return "Без лимита" if frame_limit==0 else str(frame_limit)
        2: return str(resolution)+" %"
        8: return "В игре…" if auto_quality else "Запустить"
        9: return ""
    return "Вкл" if [glow_enabled,shadows_enabled,particles_enabled,post_enabled,fps_enabled][i-3] else "Выкл"

func change_graphics(i,direction):
    match i:
        0: set_quality(posmod(quality+direction,4))
        1: frame_limit = frame_choices[posmod(frame_choices.find(frame_limit)+direction,4)]
        2: resolution = scale_choices[posmod(scale_choices.find(resolution)+direction,4)]
        3: glow_enabled = not glow_enabled
        4: shadows_enabled = not shadows_enabled
        5: particles_enabled = not particles_enabled
        6: post_enabled = not post_enabled
        7: fps_enabled = not fps_enabled
        8:
            auto_quality = true
            sample_skip = 0.6
            sample_frames = 0
            sample_time = 0.0
            set_quality(3)
            resolution = 100
            frame_limit = 60
        9:
            switch_to("settings")
            return
    if i<7:
        auto_quality = false
    apply_display()
    if not auto_quality:
        save_preferences()

func monitor_frames(dt):
    if fps_enabled or auto_quality:
        fps_time += dt
        fps_count += 1
        if fps_time>=0.5:
            fps_value = roundi(fps_count/fps_time)
            fps_count = 0
            fps_time = 0.0
            queue_redraw()
    if not auto_quality or mode!="play":
        return
    if sample_skip>0:
        sample_skip -= dt
        return
    sample_time += dt
    sample_frames += 1
    if sample_time<2.5:
        return
    var rate = sample_frames/sample_time
    if rate<56 and quality>0:
        set_quality(quality-1)
        resolution = [60,75,90,100][quality]
        sample_skip = 0.45
        sample_time = 0
        sample_frames = 0
    else:
        auto_quality = false
        frame_limit = 30 if rate<50 else 60
        save_preferences()
        tell("Тест • "+quality_names[quality]+" • "+str(roundi(rate))+" FPS • Лимит "+str(frame_limit))
    apply_display()

func graphics_screen():
    stage_frame(96,10,448,340,"Графика","bolt")
    for i in range(graphics_labels.size()):
        var r = ui_rect(i)
        var active = i==choice
        plate(r[0],r[1],r[2],r[3],"10434b" if active else "102436",ui_tint if active else ui_line)
        label_at(246,r[1]+16,graphics_labels[i],ui_light,12)
        label_at(425,r[1]+16,graphics_value(i),ui_tint,12)
    label_at(320,335,"Автоподбор измеряет FPS во время игры",ui_muted,11)

func prepare_circle():
    var img = Image.create(128,128,false,Image.FORMAT_RGBA8)
    for y in range(128):
        var span = roundi(sqrt(4096.0-pow(y-63.5,2)))
        img.fill_rect(Rect2i(64-span,y,span*2,1),Color.WHITE)
    circle_stamp = ImageTexture.create_from_image(img)

func draw_sky(sky,mid,shift):
    if not sky_cache.has(sky):
        var gradient = Gradient.new()
        var colors = PackedColorArray()
        var current = Color(sky)
        colors.append(current)
        for i in range(10):
            current = current.blend(Color(mid+"32"))
            colors.append(current)
        colors.reverse()
        var offsets = PackedFloat32Array()
        for i in range(11):
            offsets.append(i/10.0)
        gradient.offsets = offsets
        gradient.colors = colors
        var tex = GradientTexture2D.new()
        tex.width = 256
        tex.height = 256
        tex.fill = GradientTexture2D.FILL_RADIAL
        tex.fill_from = Vector2(0.5,0.5)
        tex.fill_to = Vector2(1.0,0.5)
        tex.gradient = gradient
        sky_cache[sky] = tex
    draw_texture_rect(sky_cache[sky],Rect2(-55-shift,-325,840,840),false)

func cached_tissue(t):
    var x = int(t[0])
    var y = int(t[1])
    var w = int(t[2])
    if not tissue_cache.has(zone):
        raster = Image.create(768,48,false,Image.FORMAT_RGBA8)
        bake_tissue([0,0,768])
        tissue_cache[zone] = ImageTexture.create_from_image(raster)
        raster = null
    var begin = max(0,int(camera_x)-x-5)
    var end = min(w,int(camera_x)+646-x)
    if end<=begin:
        return
    var source_x = (x%180)+begin
    draw_texture_rect_region(tissue_cache[zone],Rect2(x+begin-draw_offset,y-6,end-begin,48),Rect2(source_x,0,end-begin,48))
    if quality>=2:
        var shade = ["461d44","0c314d","501337"][zone]
        for i in range(5,w,30):
            if i<begin or i>end:
                continue
            var end_x = x+i+sin(i+clock_fx*0.038)*3
            ribbon([point(x+i-draw_offset,y+13),point(end_x-draw_offset,y+26)],2,shade)
            disc(end_x,y+26,2,shade)


func _ready():
    prepare_circle()
    testing = "--verify" in OS.get_cmdline_user_args()
    if testing:
        save_path = "user://verify.save"
    elif FileAccess.file_exists(save_path):
        var f = FileAccess.open(save_path,FileAccess.READ)
        if f:
            var a = f.get_var()
            if a is Array and (a.size()==5 or (a.size()==11 and a[7]==1 and a[5] is int and a[5]>=1 and a[5]<=65520 and a[8] is int and a[8]>=0 and a[8]<3+int(a[0]==2) and a[9] in [0,1,2] and a[10] in [0,1,2]) or (a.size()==7 and a[5] is int and a[5]>=0 and a[5]<=65520 and a[6] in [0,1])) and a[0] is int and a[0]>=0 and a[0]<3 and a[1] is int and a[1]>=0 and a[1]<routes[a[0]].size() and a[2] is int and a[3] is int and a[4] is int:
                saved = a
    if testing:
        check_run()
    else:
        var prefs = ConfigFile.new()
        if prefs.load("user://display.cfg")==OK:
            theme_id = clampi(int(prefs.get_value("display","theme",0)),0,5)
            volume = clampi(int(prefs.get_value("audio","volume",3)),0,5)
            detail = clampi(int(prefs.get_value("display","effects",1)),0,1)
            quality = clampi(int(prefs.get_value("perf","quality",2 if detail else 0)),0,3)
            glow_enabled = prefs.get_value("perf","glow",detail>0)
            shadows_enabled = prefs.get_value("perf","shadows",detail>0)
            particles_enabled = prefs.get_value("perf","particles",detail>0)
            post_enabled = prefs.get_value("perf","post",false)
            fps_enabled = prefs.get_value("perf","counter",false)
            frame_limit = prefs.get_value("perf","limit",60)
            resolution = prefs.get_value("perf","scale",100)
            if frame_limit not in frame_choices:
                frame_limit = 60
            if resolution not in scale_choices:
                resolution = 100
            if prefs.get_value("display","fullscreen",false):
                screen()
        apply_display()
        if DisplayServer.get_name()!="headless":
            for root_note in [110.0,82.407,130.81,98.0]:
                cached_sound(root_note,1.14)
                for multiplier in [2,3,4,6,4.7568]:
                    cached_sound(root_note*multiplier,0.48)

func save_preferences():
    if testing or save_path!="user://cell01.save":
        return
    var prefs = ConfigFile.new()
    prefs.set_value("audio","volume",volume)
    prefs.set_value("display","effects",detail)
    prefs.set_value("display","fullscreen",fullscreen)
    prefs.set_value("perf","quality",quality)
    prefs.set_value("perf","glow",glow_enabled)
    prefs.set_value("perf","shadows",shadows_enabled)
    prefs.set_value("perf","particles",particles_enabled)
    prefs.set_value("perf","post",post_enabled)
    prefs.set_value("perf","counter",fps_enabled)
    prefs.set_value("display","theme",theme_id)
    prefs.set_value("perf","limit",frame_limit)
    prefs.set_value("perf","scale",resolution)
    prefs.save("user://display.cfg")

var ui_opacity = 1.0

func layer(zoom,dy,opacity):
    ui_opacity = clampf(opacity,0.0,1.0)
    draw_set_transform(Vector2(320*(1-zoom),180*(1-zoom)+dy),0.0,Vector2(zoom,zoom))

func ink_color(c):
    if not palette_cache.has(c):
        palette_cache[c] = Color(c)
    var col: Color = palette_cache[c]
    col.a *= ui_opacity
    return col

func world_read():
    var file = FileAccess.open(save_path+".world",FileAccess.READ)
    if file:
        var a = file.get_var()
        if a is Array and a.size()==12:
            for i in range(12):
                if (i<8 and not a[i] is int) or (i>=8 and not a[i] is Array):
                    return []
            return a
    return []

func world_write(a):
    var file = FileAccess.open(save_path+".world",FileAccess.WRITE)
    if not file:
        return false
    file.store_var(a)
    file.close()
    return true

func persist(a):
    var f = FileAccess.open(save_path,FileAccess.WRITE)
    if f:
        f.store_var(a)
        f.close()
        return true
    return false

func _input(event):
    if event is InputEventMouseMotion:
        var hit = pointer_move(event.position.x/scale.x,event.position.y/scale.y)
        Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)
    if event is InputEventMouseButton:
        var button = event.button_index
        if button==MOUSE_BUTTON_XBUTTON2:
            button = 6
        elif button==MOUSE_BUTTON_XBUTTON1:
            button = 5
        elif button==MOUSE_BUTTON_WHEEL_UP or button==MOUSE_BUTTON_WHEEL_DOWN:
            button = 4
        elif button>=4:
            return
        if event.pressed:
            var action = pointer_click(button,event.position.x/scale.x,event.position.y/scale.y)
            if action!="":
                if button!=4:
                    mouse_buttons[button] = action
                    mouse_held[action] = true
                pressed[action] = true
        elif mouse_buttons.has(button):
            mouse_held.erase(mouse_buttons[button])
            mouse_buttons.erase(button)
    if event is InputEventKey and not event.echo:
        for k in keys:
            if event.keycode in keys[k] or event.physical_keycode in keys[k]:
                held[k] = event.pressed
                if event.pressed:
                    pressed[k] = true

func _notification(what):
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        held = {}
        mouse_held.clear()
        mouse_buttons.clear()
        pressed = {}
        if mode == "play":
            switch_to("pause")

func down(k):
    return held.get(k,false) or mouse_held.get(k,false)

func tap(k):
    return pressed.get(k,false)

func new_seed():
    if testing:
        return 0
    return randi_range(1,65520)

func ribbon(points,width,c):
    draw_polyline(PackedVector2Array(points),ink_color(c),width,false)

func point(x,y):
    return Vector2(x,y)

func screen():
    fullscreen = not fullscreen
    if fullscreen:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func tone(freq,seconds):
    if testing or volume==0 or DisplayServer.get_name()=="headless":
        return
    var wav = cached_sound(freq,seconds)
    play_voice(wav)

func cached_sound(freq,seconds):
    var key = str(freq)+"/"+str(seconds)
    if not bank.has(key):
        var wav = AudioStreamWAV.new()
        wav.mix_rate = 22050
        wav.format = AudioStreamWAV.FORMAT_16_BITS
        var data = PackedByteArray()
        var n = int(seconds*22050)
        data.resize(n*2)
        for i in range(n):
            var a = TAU*freq*i/22050.0
            var env = min(1.0,i/180.0)*pow(1.0-float(i)/n,2)
            data.encode_s16(i*2,int(6500*env*(sin(a)+0.26*sin(2.01*a)+0.12*sin(3*a))))
        wav.data = data
        bank[key] = wav
    return bank[key]

func play_voice(wav):
    var player: AudioStreamPlayer
    for voice in voice_pool:
        if not voice.playing:
            player = voice
            break
    if player==null:
        if voice_pool.size()>=12:
            return
        player = AudioStreamPlayer.new()
        add_child(player)
        voice_pool.append(player)
    player.volume_db = linear_to_db(volume*0.16)
    player.stream = wav
    player.play()

func _exit_tree():
    for child in get_children():
        if child is AudioStreamPlayer:
            child.stop()
            child.stream = null
    bank.clear()

func box(x,y,w,h,c):
    if raster!=null:
        var col = ink_color(c)
        if col.a>=1.0:
            raster.fill_rect(Rect2i(floori(x),floori(y)+6,ceili(w),ceili(h)),col)
        return
    var sx = x-draw_offset
    if sx>=640 or sx+w<0 or y>=360+clip_y or y+h<clip_y or w<=0 or h<=0:
        return
    draw_rect(Rect2(floor(sx),floor(y),ceil(w),ceil(h)),ink_color(c))

func disc(x,y,r,c):
    var radius = maxi(1,floori(r))
    if raster!=null:
        var col = ink_color(c)
        for row in range(-radius,radius+1):
            var span = floori(sqrt(radius*radius-row*row))
            raster.fill_rect(Rect2i(floori(x)-span,floori(y)+6+row,2*span+1,1),col)
        return
    var sx = floori(x-draw_offset)
    if sx+radius<0 or sx-radius>=640 or y+radius<clip_y or y-radius>=360+clip_y:
        return
    draw_texture_rect(circle_stamp,Rect2(sx-radius,floor(y)-radius,2*radius,2*radius),false,ink_color(c))

func label_at(x,y,s,c,n):
    draw_string(ThemeDB.fallback_font,Vector2(x-draw_offset-320,y),s,HORIZONTAL_ALIGNMENT_CENTER,640,n,ink_color(c))

func _physics_process(_dt):
    if not testing:
        motion_step()
        pressed.clear()

func _process(dt):
    if not testing:
        var cursor_mode = Input.MOUSE_MODE_VISIBLE
        if mode=="play" and cursor_aim and expedition:
            cursor_mode = Input.MOUSE_MODE_HIDDEN
        if Input.mouse_mode!=cursor_mode:
            Input.mouse_mode = cursor_mode
        monitor_frames(dt)
        ui_tick(dt)
        if ui_draw_needed(dt):
            queue_redraw()

func _draw():
    interpolate_frame(Engine.get_physics_interpolation_fraction())
    render_game()
    if fps_enabled or auto_quality:
        box(5,337,104,19,ink+"f0")
        label_at(57,351,("Тест " if auto_quality else "")+str(fps_value)+" FPS",aqua,11)

func check_run():
    pressed = {"ok":true}
    update_game()
    pressed.clear()
    assert(mode=="play")
    held = {"jump":true}
    pressed = {"jump":true}
    update_game()
    pressed.clear()
    assert(vy<0)
    held.clear()
    for z in range(3):
        for r in range(routes[z].size()):
            zone = z
            room = r
            enter_room()
            for i in range(120):
                update_game()
            assert(mode=="play")
    assert(boss)
    var f = FileAccess.open(save_path,FileAccess.READ)
    assert(f.get_var()==saved)
    f.close()
    hp = 1
    damage(true)
    assert(mode=="dead")
    resume_run()
    assert(hp==7)
    foes[0].hp = 1
    age = 0
    px = 475
    py = 267
    held = {"hit":true}
    update_game()
    assert(mode=="win")
    check_generated()
    if not replay():
        get_tree().quit(1)
        return
    check_expedition()
    print("CELL_TEST_OK")
    get_tree().quit()

func replay():
    saved = []
    switch_to("menu")
    held = {}
    pressed = {"ok":true}
    update_game()
    var seen = {}
    for step in range(65000):
        if mode=="win":
            print("CELL_ROUTE ",seen.size()," rooms, ",step," ticks, ",lost," losses")
            return seen.size()==30
        if mode=="dead":
            pressed = {"ok":true}
            update_game()
            continue
        seen[zone*100+room] = true
        var x = 613.0
        var y = 285.0
        if foes.size()>0:
            x = foes[0].x
            y = foes[0].y+12
        if zone==0 and room<5 and ground:
            for i in range(2,tiles.size()):
                var t = tiles[i]
                if t[0]>px+10 and t[0]<x-35:
                    x = t[0]+t[2]*0.5
                    y = t[1]
                    break
        if ground and x-px>95:
            for t in tiles:
                if t[1]==py and t[0]+t[2]-px>5 and t[0]<px:
                    y = 999
        var dx = x-px
        var dy = py-y
        var jump = ground and y!=999 and (dy>24 or abs(dx)>60)
        if (zone>0 or room>=5) and not ground and jumps<2 and vy>=-0.8 and (dy>13 or abs(dx)>59):
            jump = true
        if boss:
            jump = ground and dy>44
        held = {"jump":not boss or jump,"hit":true,"left":dx< -8 or (face==1 and dx< -2),"right":dx>8 or (face==-1 and dx>2)}
        pressed = {"jump":jump,"eat":true,"dash":not ground and jumps==2 and vy>=-1 and abs(dx)>93 and not boss}
        motion_step()
    print("CELL_ROUTE_FAILED ",zone," ",room)
    return false

func check_generated():
    run_seed = 47211
    for route in range(2):
        branch = route
        var widths = []
        for z in range(3):
            zone = z
            for r in range(routes[z].size()):
                room = r
                if z==2 and r==9:
                    continue
                var layout = generated_room()
                assert(not (layout[0][2] in widths))
                widths.append(layout[0][2])
                var previous = [0,285,143]
                for i in range(3):
                    var platform = layout[i]
                    assert(platform[0]-previous[0]-previous[2]<55)
                    assert(previous[1]-platform[1]<=82)
                    previous = platform
    zone = 1
    room = 3
    branch = 0
    enter_room()
    foes.clear()
    px = 605
    py = 217
    play()
    assert(room==4 and branch==1 and wave_pending)
    var layout_before = str(tiles)
    resume_run()
    assert(str(tiles)==layout_before and branch==1 and run_seed==47211)
    foes = []
    spawn(0,tiles[2])
    foes[0].hp = 1
    pressed = {}
    px = foes[0].x
    py = foes[0].y+10
    assert(pointer_click(2,px,py)=="eat")
    pressed["eat"] = true
    combat()
    assert(foes.size()==2 and not wave_pending)
    switch_to("menu")
    pressed.clear()
    assert(pointer_click(1,192,171)=="")
    assert(tap("ok") and choice==0)
    print("CELL_GENERATION_OK")

func check_expedition():
    saved = [0,0,20,0,0,5233,0,1,0,0,0]
    resume_run()
    assert(expedition and zone_length==3000 and tiles.size()==36)
    assert(station_near())
    open_shop()
    assert(mode=="shop")
    buy_upgrade()
    assert(pulse_rank==1 and cells==12)
    var save_file = FileAccess.open(save_path,FileAccess.READ)
    assert(save_file.get_var()==saved)
    save_file.close()
    resume_run()
    assert(pulse_rank==1 and cells==12)
    assert(pointer_click(2,200,200)=="shoot")
    launch_pulse()
    assert(energy==89.0 and pulse_shots.size()==1)
    var stock = [0,0,0,0,0,5233,0,1,0,0,0]
    saved = stock
    resume_run()
    var visited = []
    for step in range(15000):
        if mode=="complete":
            pressed = {"ok":true}
            motion_step()
            continue
        if mode=="win":
            assert(visited.size()==19)
            print("CELL_EXPEDITION_OK ",visited.size()," sectors, ",step," ticks, ",lost," losses")
            return
        if mode=="dead":
            pressed = {"ok":true}
            update_game()
            continue
        var position_id = zone*10+sector
        if not (position_id in visited):
            visited.append(position_id)
        var target = {}
        var guard_wall = 0
        for barrier in locks:
            if barrier[3]==1 and barrier[0]>=px and barrier[0]-px<145:
                guard_wall = barrier[0]
        for enemy in foes:
            if (boss and enemy.k==3) or (guard_wall>0 and enemy.guard==guard_wall and enemy.hp>0):
                target = enemy
                break
        var axis = 1
        var jump_now = false
        var heal = false
        if not target.is_empty():
            var dx = target.x-px
            var dy = py-12-target.y
            axis = int(sign(dx))
            if abs(dx)<13:
                axis = 0
                if dx!=0:
                    face = int(sign(dx))
            jump_now = (ground and dy>27) or (not ground and jumps<2 and vy>=-1 and dy>40)
            heal = target.hp==1 and abs(dx)<47 and abs(dy)<42
        else:
            if ground:
                for t in tiles:
                    if t[1]==py and px>=t[0]-5 and px<=t[0]+t[2]+5:
                        jump_now = t[0]+t[2]-px<22
                        break
                for v in vents:
                    if v[0]-px>=8 and v[0]-px<40:
                        jump_now = true
            for e in foes:
                if e.hp==1 and abs(e.x-px)<48 and abs(e.y-py+12)<42:
                    heal = true
                    break
        held = {"right":axis>0,"left":axis<0,"hit":true,"jump":target.is_empty() or jump_now,"shoot":not target.is_empty()}
        pressed = {"jump":jump_now,"eat":heal}
        motion_step()
        interpolate_frame(0.5)
    assert(false,"Expedition replay failed")

var zone = 0
var room = 0
var tick = 0
var age = 0
var mode = "menu"
var choice = 0
var volume = 3
var detail = 1
var muted = false
var fullscreen = false
var prior = "menu"
var cells = 0
var lost = 0
var stamp = 0
var hp = 7
var energy = 100.0
var px = 52.0
var py = 285.0
var vx = 0.0
var vy = 0.0
var face = 1
var ground = true
var grace = 6
var buffer = 0
var jumps = 0
var burst = 0
var delay = 0
var parry = 0
var recovery = 0
var swing = 0
var hurt = 0
var death = 0
var tiles = []
var foes = []
var shots = []
var sparks = []
var gems = []
var notes = []
var message = ""
var duration = 0
var saved = []
var lastx = 52.0
var lasty = 285.0
var boss = false
var phase = 0
var code = 0
var level_names = ["Пробуждение","Заражение","Первый очаг"]
var routes = [[0,1,2,3,4,5,6,7,8],[3,9,10,6,11,12,13,7,14,15,16],[11,14,17,13,18,16,19,20,21,22]]
var layouts = [[[175,248,112],[343,218,100]],[[166,230,92],[305,173,88],[443,225,75]],[[172,267,130],[361,254,123]],[[171,225,84],[279,166,96],[424,224,70]],[[154,252,95],[264,193,85],[378,140,96],[447,244,56]],[[187,189,90],[342,126,97],[430,228,70]],[[194,262,93],[320,155,102],[458,229,64]],[[171,182,89],[300,247,94],[404,138,88]],[[158,238,335],[269,130,94]],[[201,171,89],[373,174,90]],[[158,261,88],[287,142,91],[438,248,65]],[[179,211,79],[304,110,84],[433,216,72]],[[192,176,77],[380,244,80],[429,124,80]],[[170,258,65],[319,143,84],[442,203,62]],[[193,159,84],[382,166,92],[283,254,72]],[[178,251,90],[407,245,80],[318,120,68]],[[187,181,70],[400,144,74],[289,249,84]],[[182,246,66],[333,128,62],[455,240,54]],[[169,165,65],[375,243,68],[441,133,67]],[[167,245,80],[325,142,73],[463,228,56]],[[200,164,70],[415,166,64],[285,253,75]],[[174,248,81],[308,116,79],[445,241,65]],[[140,285,360],[155,193,94],[392,193,94]]]
var hints = ["CELL-01, очнись. Иди вправо [D] и прыгай [Пробел].","Удерживай прыжок дольше, чтобы подняться выше.","Удар [ЛКМ / J] отбивает споры. Очисти комнату.","Золотая цель ослабла. [ПКМ / K] Поглотить и вернуть HP.","Собери молекулы. Каждые 8 дают единицу здоровья.","Открыт второй прыжок. Нажми пробел ещё раз в воздухе.","Синие споры летят по прямой. Перепрыгни их.","[Tab] Атлас клетки. Возвращайся той же клавишей.","Сигнал OMEGA пробился в ткани. Очисти переход."]
var atlas = ["Костный мозг образует клетки крови из стволовых клеток.","Лейкоциты участвуют в защите организма от инфекций.","Фагоцитоз — захват и переваривание частиц клеткой.","АТФ переносит энергию для клеточных процессов.","Антиген — структура, которую распознаёт иммунная система.","Клетки памяти ускоряют повторный иммунный ответ.","CELL-01 и инфекция OMEGA вымышлены."]

var run_seed = 0
var branch = 0
var chain = 0
var combo_time = 0
var wave_pending = false
var mouse_y = 0.0
var cursor_aim = false
var slash_x = 1.0
var slash_y = 0.0
var dissolving = []
var theme_id = 0
var mouse_x = -1.0

var expedition = false
var checkpoint_id = 0
var zone_length = 3000
var camera_x = 0.0
var draw_offset = 0.0
var pulse_rank = 0
var sprint_rank = 0
var pulse_cd = 0
var pulse_shots = []
var springs = []
var vents = []
var caches = []
var locks = []
var stations = []
var sector = 0
var spring_lift = 0
var furthest_x = 0.0
var arena_x = 3000
var sector_names = [["Капсула","Ниши костного мозга","Мембранная шахта","Камера созревания","Лестница капилляров","Выход в ткани"],["Окраина отёка","Сеть капилляров","Кислотный тоннель","Споровой карман","Клапанная галерея","Разрыв оболочки"],["Наружный барьер","Узлы некроза","Камера давления","Перешеек","Защитная оболочка","Подход к ядру","Ядро OMEGA"]]
var shelf_profiles = [[[246,199,154,223,248],[240,185,126,180,238],[251,203,156,111,225],[220,161,205,149,232],[249,193,148,185,248],[230,179,128,171,226]],[[241,188,140,196,243],[217,167,123,185,238],[254,206,156,108,224],[227,181,137,116,249],[234,180,130,182,237],[250,200,149,99,235]],[[230,181,132,180,216],[244,192,144,105,227],[217,169,123,175,229],[247,196,147,193,244],[226,177,128,173,218],[246,197,148,103,236]]]

func station_near():
    if roaming:
        return not vault and near_node() and not boss
    return expedition and checkpoint_id<stations.size() and abs(px-stations[checkpoint_id])<75 and py>=249 and not boss

func set_sector():
    if mode!="play":
        return
    if zone==0 and furthest_x<500 and px>=500:
        tell("Второй прыжок открыт • Нажми пробел в воздухе")
    if zone==0 and furthest_x<1500 and px>=1500:
        tell("Рывок открыт • Shift или колёсико")
    furthest_x = max(px,furthest_x)
    var next_sector = min(sector_names[zone].size()-1,int(px/500))
    if sector!=next_sector:
        sector = next_sector
        if duration<160:
            tell(sector_names[zone][sector])
    for i in range(checkpoint_id+1,stations.size()):
        if px>=stations[i]-12 and py>=250:
            checkpoint_id = i
            hp = 7
            energy = 100.0
            checkpoint()
            tell("Контрольная точка • [B] Улучшения")
            cloud(stations[i],264,aqua,28)
            tone(780,0.22)
    if zone==2 and px>=arena_x+16 and not boss:
        boss = true
        lastx = arena_x+24
        lasty = 285
        age = 0
        shots = []
        spawn(3,[arena_x+230,285,240])
        tell("Ядро OMEGA • Рывок, выстрел и ближний бой")
    if zone<2 and px>=zone_length-32 and py>=230:
        switch_to("complete")

func start_expedition():
    mode = "play"
    room = 0
    age = 0
    boss = false
    phase = 1
    zone_length = 3000
    if zone==2:
        zone_length = 3500
    stations = [52,1052,2052]
    if zone==2:
        stations.append(2952)
    px = stations[checkpoint_id]*1.0
    py = 285.0
    furthest_x = px
    spring_lift = 0
    prev_x = px
    prev_y = py
    lastx = px
    lasty = py
    vx = 0.0
    vy = 0.0
    ground = true
    grace = 6
    buffer = 0
    jumps = 0
    face = 1
    burst = 0
    delay = 0
    parry = 0
    recovery = 0
    swing = 0
    heavy = false
    hurt = 0
    chain = 0
    combo_time = 0
    hp = 7
    energy = 100.0
    pulse_cd = 0
    sector = int(px/500)
    foes = []
    shots = []
    pulse_shots = []
    sparks = []
    dissolving = []
    cursor_aim = false
    trail = []
    gems = []
    tiles = []
    springs = []
    vents = []
    caches = []
    locks = []
    if roaming:
        land_world()
        return
    build_expedition()
    if zone==0 and checkpoint_id==0:
        tell("A / D + пробел   •   ЛКМ / J удар   •   Q выстрел   •   B улучшения")
    elif zone==1 and checkpoint_id==0:
        tell("Сеть капилляров • Гейзеры предупреждают свечением")
    elif zone==2 and checkpoint_id==0:
        tell("Найди ядро. Верхний маршрут ведёт к тайникам.")
    else:
        tell("Мембрана восстановлена • B улучшения")
    checkpoint()

func build_expedition():
    for part in range(6):
        var start = part*500
        var floor_width = 423+(zone*7+part*11)%34
        if part==5:
            floor_width = 500
        tiles.append([start,285,floor_width])
        var profile = shelf_profiles[zone][part]
        var layout = (part+zone*2+run_seed%5)%5
        var x_positions = [[84,164,246,326,422],[27,117,246,353,414],[108,183,246,321,403],[43,157,246,340,425],[70,147,246,311,392]][layout]
        for j in range(5):
            var x = start+x_positions[j]+((run_seed+part*11+j*7)%13)-6
            var y = profile[j]
            if j==1 and layout==1:
                y = 116
            if j==3 and layout==3:
                y = 238
            if j==4 and layout==4:
                y = 144
            var platform = [x,y,72+(part*17+j*9+zone*7)%26]
            tiles.append(platform)
            if j%2==0:
                gems.append([x+platform[2]*0.5,y-25])
            if (part>0 or zone>0) and (j==0 or j==3):
                spawn((zone+part+j+run_seed%3)%3,platform)
        if zone>0 and part%2==1:
            var ridge = start+36
            if zone==2:
                ridge = start+342
            tiles.append([ridge,90,90])
            tiles.append([ridge+55,154,58])
            gems.append([ridge+42,68])
            caches.append([ridge+68,74,1])
        if part%2==0 or zone>0:
            springs.append([start+156+part*10,285])
        if zone>0 and part%2==0:
            vents.append([start+276,285,part*41+zone*21])
        var cache_x = start+284
        if part%2==1:
            caches.append([cache_x,profile[2]-16,1])
        if part>0:
            spawn(0,[start+329,285,87])
        if zone>0 and part%2==1:
            var low = [start+125,285,90]
            spawn(2,low)
    for part in [2,4]:
        var wall = part*500+395
        var relay_x = part*500+277
        var relay_y = shelf_profiles[zone][part][2]-17
        var sealed = 1
        if wall<px:
            sealed = 0
        locks.append([wall,relay_x,relay_y,sealed])
        if sealed==1:
            spawn(0,[wall-76,285,70])
            foes[foes.size()-1].guard = wall
            spawn(1,[wall-153,241,86])
            foes[foes.size()-1].guard = wall
    if zone==2:
        tiles.append([arena_x,285,500])
        tiles.append([arena_x+55,218,101])
        tiles.append([arena_x+196,176,112])
        tiles.append([arena_x+344,221,111])

func open_shop():
    if station_near():
        switch_to("shop")
    else:
        tell("Улучшения доступны у светящихся контрольных точек")

func buy_upgrade():
    var cost = 8+pulse_rank*6
    if choice==1:
        cost = 10+sprint_rank*6
    if choice==2:
        switch_to("play")
        return
    if (choice==0 and pulse_rank>=2) or (choice==1 and sprint_rank>=2):
        shop_note = "Достигнут максимальный ранг"
        shop_time = 1.8
        tone(155,0.12)
        return
    if cells<cost:
        shop_note = "Недостаточно молекул"
        shop_time = 1.8
        tone(155,0.12)
        return
    shop_note = "Улучшение установлено"
    shop_time = 1.8
    cells -= cost
    if choice==0:
        pulse_rank += 1
    else:
        sprint_rank += 1
    checkpoint()
    tone(920,0.18)

func aim_vector(use_pointer):
    if use_pointer and cursor_aim:
        var dx = mouse_x+camera_x-px
        var dy = mouse_y+camera_y-py+13
        if dx*dx+dy*dy>16:
            var a = atan2(dy,dx)
            return [cos(a),sin(a)]
    var vertical = int(down("down"))-int(down("up"))
    if vertical!=0:
        if down("left") or down("right"):
            return [face*0.707107,vertical*0.707107]
        return [0.0,vertical*1.0]
    return [face*1.0,0.0]

func in_slash(dx,dy,reach,width,back):
    var along = dx*slash_x+dy*slash_y
    return along<reach and along> -back and abs(dy*slash_x-dx*slash_y)<width

func launch_pulse():
    var cost = 13-pulse_rank*2
    if pulse_cd>0 or energy<cost:
        return
    energy -= cost
    pulse_cd = 19-pulse_rank*2
    var aim = aim_vector(not down("key_shoot") and not tap("key_shoot"))
    var muzzle_x = px+aim[0]*13
    var muzzle_y = py-13+aim[1]*13
    pulse_shots.append([muzzle_x,muzzle_y,aim[0]*10.0,41,aim[1]*10.0])
    cloud(muzzle_x,muzzle_y,"9adbff",5)
    tone(475,0.09)

func update_pulses():
    for i in range(pulse_shots.size()-1,-1,-1):
        var pulse = pulse_shots[i]
        pulse[0] += pulse[2]
        pulse[1] += pulse[4]
        pulse[3] -= 1
        for e in foes:
            if abs(e.x-pulse[0])>33:
                continue
            var radius = 17
            if e.k==3:
                radius = 33
            if e.hp>0 and abs(e.x-pulse[0])<radius and abs(e.y-pulse[1])<radius:
                var before = e.hp
                e.hp -= 1+int(pulse_rank==2)
                if e.k==3 and ((before>16 and e.hp<=16) or (before>8 and e.hp<=8)):
                    hp = min(7,hp+3)
                    shots = []
                    tell("Оболочка сброшена • Восстановлено 3 HP")
                e.flash = 9
                energy = min(100.0,energy+2)
                cloud(e.x,e.y,"83e5ff",10)
                pulse[3] = 0
                break
        if pulse[3]<=0:
            pulse_shots.remove_at(i)

func vent_phase(v):
    return (age+v[2])%160

func expedition_objects():
    for p in springs:
        if ground and abs(px-p[0])<12 and abs(py-p[1])<1:
            vy = -12.1
            spring_lift = 19
            grace = 0
            jumps = 1
            ground = false
            cloud(p[0],p[1]-3,aqua,16)
            tone(782,0.13)
    for v in vents:
        if vent_phase(v)>=112 and abs(px-v[0])<19 and py>v[1]-89 and burst<=0:
            damage(false)
    for c in caches:
        if c[2]==1 and in_slash(c[0]-px,c[1]-py+12,36,32,17) and swing>=11:
            c[2] = 0
            if roaming:
                depleted.append(c[3])
            cells += 4
            energy = 100.0
            tell("Тайник вскрыт • +4 молекулы")
            cloud(c[0],c[1],gold,22)
            tone(950,0.16)
    for lock in locks:
        if lock[3]==0 or abs(px-lock[0])>230:
            continue
        var guards = 0
        for e in foes:
            if e.guard==lock[0] and e.hp>0:
                guards += 1
        var relay_hit = swing>=11 and in_slash(lock[1]-px,lock[2]-py+13,42,33,17)
        if guards==0 or relay_hit:
            lock[3] = 0
            cells += 3
            cloud(lock[1],lock[2],aqua,19)
            tell("Барьер открыт • +3 молекулы")
            tone(975,0.17)
        elif duration<=0 and abs(px-lock[0])<35:
            tell("Убери двух стражей или разбей верхнее реле")
    if roaming:
        world_tick()
    else:
        set_sector()

func room_roll(slot, limit):
    var n = (run_seed+9733*(zone*11+room+1)+6197*(branch+1)+1499*slot)%65521
    return ((n*n+1013*slot+127)%65521)%limit

func generated_room():
    var width = 72+((zone*11+room)*11+run_seed%37)%37
    var style = (room_roll(1,3)+branch)%3
    var rise = [[56,101,62],[31,74,114],[67,61,97]][style]
    var platforms = []
    for i in range(3):
        var x = 151+i*113+room_roll(2+i,11)
        var y = 285-rise[i]-room_roll(5+i,15)
        var w = 79+room_roll(9+i,24)
        if i==0:
            w = width
        platforms.append([x,y,w])
    if room_roll(8,3)==0 or branch==1:
        platforms.append([295+room_roll(12,28),111-room_roll(13,20),63+room_roll(14,32)])
    return platforms

func has_fork():
    return run_seed>0 and (room==3 or room==6)

func exit_room(next_branch):
    if has_fork():
        branch = next_branch
    room += 1
    if room >= routes[zone].size():
        zone += 1
        room = 0
        branch = 0
    enter_room()
    tone(740,0.34)

var ui_mode = ""
var ui_age = 0.0
var ui_clock = 0.0
var ui_enter = 1.0
var ui_click = 0.0
var ui_hover = -1
var ui_focus = [0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var ui_hp = 7.0
var ui_atp = 100.0
var ui_cash = 0.0
var ui_ammo = 0.0
var ui_cash_flash = 0.0
var ui_ammo_flash = 0.0
var ui_hit = 0.0
var ui_previous_cash = 0
var ui_previous_ammo = 0
var ui_previous_hp = 7
var ui_notice_age = 0.0
var shop_note = ""
var shop_time = 0.0
var ui_tint = "66ffe3"
var ui_muted = "99bac8"
var ui_light = "eafaff"
var ui_deep = "06131f"
var ui_line = "264555"
var ui_actions = ["map","inventory","shop","book","esc"]
var ui_shortcuts = ["M","I","B","Tab","Esc"]
var ui_symbols = ["map","bag","plus","book","pause"]
var ui_headings = ["Карта","Инвентарь","Узел","Атлас","Пауза"]
var brand = [["011111","110000","110000","110000","110000","110000","011111"],["111111","110000","110000","111110","110000","110000","111111"],["110000","110000","110000","110000","110000","110000","111111"]]

func ease_out(t):
    var left = 1.0-clamp(t,0.0,1.0)
    return 1.0-left*left*left

var ui_last_choice = -1
var ui_idle = 0.0

func ui_draw_needed(dt):
    if mode=="play" or (mode=="menu" and detail>0) or (mode=="dead" and death<48):
        ui_idle = 0.0
        return true
    if ui_last_choice!=choice or ui_age<0.44 or ui_click>0.0 or shop_time>0.0:
        ui_idle = 0.0
        ui_last_choice = choice
    ui_idle += dt
    return ui_idle<0.48

func ui_tick(dt):
    var ammo = int(energy/(13-pulse_rank*2))
    if mode!=ui_mode:
        ui_mode = mode
        ui_age = 0.0
        ui_hover = -1
        ui_click = 0.0
        for i in range(7):
            ui_focus[i] = 0.0
        if mode=="menu" or mode=="play":
            ui_previous_hp = hp
        if mode=="shop":
            shop_time = 0.0
    ui_age += dt
    ui_clock += dt
    ui_notice_age += dt
    ui_enter = ease_out(ui_age/0.26)
    ui_click = max(0.0,ui_click-dt*6.0)
    shop_time = max(0.0,shop_time-dt)
    var weight = 1.0-exp(-16.0*dt)
    var focus_weight = 1.0-exp(-23.0*dt)
    if detail==0:
        ui_enter = 1.0
        weight = 1.0
        focus_weight = 1.0
    for i in range(7):
        var target = 0.0
        if (mode=="play" and i==ui_hover) or (mode!="play" and choice==i):
            target = 1.0
        ui_focus[i] += (target-ui_focus[i])*focus_weight
    ui_hp += (hp-ui_hp)*weight
    ui_atp += (energy-ui_atp)*weight
    ui_cash += (cells-ui_cash)*weight
    ui_ammo += (ammo-ui_ammo)*weight
    ui_cash_flash = max(0.0,ui_cash_flash-dt*3.0)
    ui_ammo_flash = max(0.0,ui_ammo_flash-dt*5.0)
    ui_hit = max(0.0,ui_hit-dt*4.0)
    if ui_previous_cash!=cells:
        ui_cash_flash = 1.0
    if ui_previous_ammo!=ammo:
        ui_ammo_flash = 1.0
    if ui_previous_hp>hp:
        ui_hit = 1.0
    ui_previous_hp = hp
    ui_previous_cash = cells
    ui_previous_ammo = ammo

func options():
    if mode=="menu":
        if saved.size()>0:
            return ["Продолжить","Новая игра","Настройки","Атлас","Открытый мир"]
        return ["Новая игра","Настройки","Атлас","Открытый мир"]
    if mode=="pause":
        return ["Вернуться","Инвентарь","Карта","Настройки","Атлас","В главное меню"]
    if mode=="settings":
        return ["Звук","Эффекты","Режим экрана","Графика","Фон","Назад"]
    if mode=="graphics":
        return graphics_labels
    if mode=="shop":
        return ["Импульс","Подвижность","Вернуться"]
    if mode=="confirm":
        return ["Отмена","Начать заново"]
    if mode=="dead":
        return ["Возродиться"]
    if mode=="win":
        return ["В главное меню"]
    if mode=="complete":
        return ["Продолжить"]
    if mode=="atlas" or mode=="map" or mode=="inventory":
        return ["Назад"]
    return []

func ui_rect(i):
    if mode=="menu":
        return [64,158+34*i,208,29]
    if mode=="pause":
        return [203,98+32*i,234,27]
    if mode=="graphics":
        return [119,63+i*26,402,23]
    if mode=="settings":
        return [162,105+32*i,316,30]
    if mode=="confirm":
        return [204,177+37*i,232,31]
    if mode=="shop" and i<2:
        return [91+233*i,111,225,129]
    if mode=="shop":
        return [216,277,208,30]
    if mode=="win" or mode=="complete" or mode=="dead":
        return [208,238,224,32]
    return [216,280,208,30]

func inside(rect,x,y):
    return x>=rect[0] and x<rect[0]+rect[2] and y>=rect[1] and y<rect[1]+rect[3]

func pointer_move(x,y):
    mouse_x = x
    mouse_y = y
    cursor_aim = false
    ui_hover = -1
    if mode=="play":
        if x>=174 and x<367 and y>=6 and y<=45:
            ui_hover = 0
            return true
        if y>=6 and y<38 and x>=462 and x<632:
            ui_hover = int((x-462)/34)
            return true
        cursor_aim = true
        return false
    for i in range(options().size()):
        if inside(ui_rect(i),x,y):
            choice = i
            ui_hover = i
            return true
    return false

func pointer_click(button,x,y):
    if roaming and mode=="map" and button==1:
        for i in range(coords.size()):
            if abs(x-116-136*coords[i][0])<64 and abs(y-125-61*coords[i][1])<24:
                destination = i
                pressed["ok"] = true
                return ""
        if inside(ui_rect(0),x,y):
            pressed["esc"] = true
        return ""
    var on_menu = pointer_move(x,y)
    if button==1 and on_menu:
        ui_click = 1.0
        if mode=="play":
            pressed[ui_actions[ui_hover]] = true
        else:
            pressed["ok"] = true
        return ""
    if mode=="play":
        if button==1:
            return "mouse_hit"
        if button==2:
            if expedition:
                for e in foes:
                    if e.k!=3 and e.hp==1 and abs(e.x-px)<61 and abs(e.y-py+12)<48:
                        return "eat"
                return "shoot"
            return "eat"
        if button==3 or button==4:
            return "dash"
        if button==6 and expedition:
            return "parry"
        if button==5:
            return "jump"
    return ""

func open_panel(panel):
    destination = region
    prior = mode
    switch_to(panel)

func panel_input():
    if mode=="play":
        if roaming and tap("up") and not boss and (vault or at_secret()):
            toggle_vault()
            return
        if roaming and lift_to>=0:
            ride_lift()
            return
        if roaming and not vault and near_node() and (tap("up") or tap("down")):
            var other = region_at(px,py+chunk_h*(1-2*int(tap("up"))))
            if other>=0:
                if accessible(other):
                    lift_to = other
                    shots = []
                    pulse_shots = []
                    vy = 0
                    vx = 0
                    ground = false
                    tone(423,0.28)
                else:
                    tell(gate_note(other))
                return
        if tap("shop"):
            if expedition:
                open_shop()
            else:
                tell("Магазин доступен в экспедиции")
        elif tap("esc"):
            switch_to("pause")
        elif tap("book"):
            open_panel("atlas")
        elif tap("inventory"):
            open_panel("inventory")
        elif tap("map"):
            open_panel("map")
        else:
            play()
        return
    if mode=="dead":
        death += 1
        if death>28 and tap("ok"):
            if roaming:
                enter_world()
            else:
                resume_run()
        return
    if mode=="complete":
        if tap("ok"):
            zone += 1
            checkpoint_id = 0
            start_expedition()
        return
    if mode=="win":
        if tap("ok"):
            switch_to("menu")
        return
    if mode=="map" and roaming:
        if tap("esc") or tap("map"):
            switch_to(prior)
        elif tap("right") or tap("down"):
            destination = (destination+1)%coords.size()
        elif tap("left") or tap("up"):
            destination = (destination+coords.size()-1)%coords.size()
        elif tap("ok"):
            if destination==region:
                switch_to(prior)
            elif discovered.find(destination)>=0 and not boss:
                anchor = destination
                save_world()
                enter_world()
            else:
                tone(135,0.12)
        return
    if mode=="atlas" or mode=="inventory" or mode=="map":
        if tap("ok") or tap("esc") or (mode=="atlas" and tap("book")) or tap(mode):
            switch_to(prior)
        return
    if tap("esc"):
        if mode=="pause" or mode=="shop":
            switch_to("play")
        elif mode=="graphics":
            switch_to("settings")
        elif mode=="settings":
            switch_to(prior)
        else:
            switch_to("menu")
        return
    var items = options()
    if tap("up") or (mode=="shop" and tap("left")):
        choice = (choice+items.size()-1)%items.size()
    if tap("down") or (mode=="shop" and tap("right")):
        choice = (choice+1)%items.size()
    if mode=="graphics":
        if tap("ok") or tap("left") or tap("right"):
            ui_idle = 0.0
            change_graphics(choice,-1 if tap("left") else 1)
        return
    var adjust = mode=="settings" and (choice<3 or choice==4) and (tap("left") or tap("right"))
    if not tap("ok") and not adjust:
        return
    ui_click = 1.0
    var item = items[choice]
    if mode=="shop":
        buy_upgrade()
        return
    if mode=="settings":
        if choice==0:
            volume = (volume+1+4*int(tap("left")))%6
        elif choice==1:
            set_quality(0 if detail else 3)
            auto_quality = false
        elif choice==2:
            screen()
        elif choice==3:
            switch_to("graphics")
        elif choice==4:
            theme_id = (theme_id+1+4*int(tap("left")))%6
        else:
            switch_to(prior)
        save_preferences()
    elif item=="Открытый мир":
        enter_world()
    elif item=="Новая игра" and saved.size()>0:
        switch_to("confirm")
    elif item=="Новая игра" or item=="Начать заново":
        var seed = new_seed()
        if seed==0:
            saved = [0,0,0,0,0,0,0]
        else:
            saved = [0,0,0,0,0,seed,0,1,0,0,0]
        resume_run()
    elif item=="Продолжить":
        resume_run()
    elif item=="Вернуться":
        switch_to("play")
    elif item=="Атлас":
        open_panel("atlas")
    elif item=="Карта":
        open_panel("map")
    elif item=="Инвентарь":
        open_panel("inventory")
    elif item=="Настройки":
        open_panel("settings")
    else:
        switch_to("menu")
    tone(660,0.12)

func tell(s):
    message = s
    duration = 215
    ui_notice_age = 0.0

func cloud(x,y,c,n):
    if not particles_enabled or not visible_x(x,70):
        return
    for i in range(min(n,max(0,[24,48,96,160][quality]-sparks.size()))):
        sparks.append([x,y,sin(i*7.7)*2.1,cos(i*7.7)*2.1-0.8,24,c])

func spawn(k,t):
    var life = [3,3,4,24][k]
    var x = t[0]+t[2]*0.5
    var y = t[1]-11
    if k == 3:
        x = 440
        if expedition:
            x += arena_x
        y = 243
    foes.append({"k":k,"x":x,"y":y,"ox":x,"oy":y,"home":x,"base":y,"guard":0,"span":t[2]*0.5-11,"hp":life,"cool":75+room_roll(int(x)%13,31)*int(run_seed>0),"flash":0,"dir":1})

func checkpoint():
    if roaming:
        save_world()
        return
    saved = [zone,room,cells,lost,stamp,run_seed,branch]
    if expedition:
        saved = [zone,0,cells,lost,stamp,run_seed,0,1,checkpoint_id,pulse_rank,sprint_rank]
    if not persist(saved):
        if duration<=0:
            tell("Сохранение доступно только до закрытия игры.")

func enter_room():
    mode = "play"
    age = 0
    px = 52.0
    py = 285.0
    lastx = px
    lasty = py
    vx = 0.0
    vy = 0.0
    face = 1
    ground = true
    grace = 6
    buffer = 0
    jumps = 0
    burst = 0
    delay = 0
    parry = 0
    recovery = 0
    swing = 0
    hurt = 0
    tiles = [[0,285,143],[500,285,140]]
    foes = []
    shots = []
    sparks = []
    dissolving = []
    cursor_aim = false
    gems = []
    code = routes[zone][room]
    boss = code == 22
    phase = 1
    wave_pending = run_seed>0 and branch==1 and not boss and (room==4 or room==7)
    chain = 0
    combo_time = 0
    var room_layout = layouts[code]
    if run_seed>0 and not boss:
        room_layout = generated_room()
    for t in room_layout:
        tiles.append(t)
        if not boss:
            gems.append([t[0]+t[2]*0.5,t[1]-38])
    if has_fork():
        tiles.append([544,217,96])
    duration = 0
    if wave_pending:
        tell("Инфицированный ход • Приготовься к подкреплению")
    elif zone == 0:
        tell(hints[room])
    elif room == 0:
        tell(["","Ткани повреждены. Найди источник спор.","Сердечный ритм падает. Отыщи ядро OMEGA."][zone])
    elif zone == 1 and room == 5:
        tell("Открыт рывок [Shift]. Расход 25 ATP. Проходи сквозь споры.")
    elif boss:
        tell("OMEGA • Уклоняйся от импульсов. Бей ядро между залпами.")
    elif room % 3 == 0:
        tell("Контрольная точка • Мембрана восстановлена")
    if boss:
        spawn(3,tiles[2])
    elif zone > 0 or room >= 2:
        var k = 0
        if zone > 0 or room >= 6:
            k = (room+zone+1)%3
        spawn(k,tiles[2])
        if zone > 0 or room >= 7:
            spawn((k+1)%3,tiles[3])
        if zone == 2 or (zone == 1 and room >= 6):
            spawn((k+2)%3,tiles[4])
    if room%3 == 0 or boss or (room == 5 and zone < 2) or (run_seed>0 and (room==4 or room==7)):
        hp = 7
        energy = 100.0
        checkpoint()

func resume_run():
    roaming = false
    camera_y = 0.0
    zone = saved[0]
    room = saved[1]
    cells = saved[2]
    lost = saved[3]
    stamp = saved[4]
    run_seed = 0
    branch = 0
    expedition = saved.size()==11
    if expedition:
        run_seed = saved[5]
        checkpoint_id = saved[8]
        pulse_rank = saved[9]
        sprint_rank = saved[10]
        start_expedition()
        return
    if saved.size()==7:
        run_seed = saved[5]
        branch = saved[6]
    enter_room()

func damage(fall):
    if hurt <= 0 or fall:
        hp -= 1
        if roaming:
            impact = 11+5*int(boss or fall)
            charging = 0
            if not fall:
                vx = -face*(2.5+int(boss))
                vy = -2.7
                burst = 0
                ground = false
        chain = 0
        hurt = 68
        tone(108,0.25)
        cloud(px,py-10,"ff5079",16)
        if hp <= 0:
            mode = "dead"
            death = 0
            lost += 1
            if roaming:
                save_world()
                return
            saved[3] = lost
            saved[4] = stamp
            persist(saved)
    if fall:
        px = lastx
        py = lasty
        vx = 0
        vy = 0
        burst = 0
        ground = true
        jumps = 0

func collect():
    feeding = 12
    cells += 1
    energy = min(100.0,energy+12)
    if not expedition and cells%8 == 0:
        hp = min(7,hp+1)
    tone(986,0.1)

func fire(e,a,s):
    shots.append([e.x,e.y,cos(a)*s,sin(a)*s])

func counter():
    parry = 0
    hurt = max(hurt,22)
    energy = min(100.0,energy+20)
    delay = 0
    jumps = 0
    cloud(px,py-12,aqua,14)
    tone(1140,0.12)
    tell("Парирование  •  +20 ATP")

func combat():
    var eat = tap("eat")
    var unleash = false
    if roaming:
        if down("charge") and energy>=25 and burst<=0:
            charging = min(45,charging+1)
        elif charging>0:
            unleash = charging>=24 and energy>=25 and burst<=0
            charging = 0
            if unleash:
                swing = 0
                energy -= 25
                cloud(px,py-14,gold,16)
    if (unleash or down("hit") or down("mouse_hit") or tap("mouse_hit")) and swing <= 0 and burst <= 0:
        heavy = unleash
        sequence_step = (sequence_step+1)%3
        var aim = aim_vector(unleash or down("mouse_hit") or tap("mouse_hit"))
        slash_x = aim[0]
        slash_y = aim[1]
        if abs(slash_x)>0.01:
            face = 1
            if slash_x<0:
                face = -1
        swing = 21
        if expedition:
            swing = 18
        tone(216,0.09)
    for i in range(foes.size()-1,-1,-1):
        var e = foes[i]
        if roaming and abs(e.base-py)>390 and e.k!=3:
            continue
        if expedition and abs(e.home-px)>460 and e.k!=3:
            continue
        if expedition and boss and e.k!=3:
            continue
        e.flash -= 1
        e.cool -= 1
        if e.k == 0:
            var speed = 0.88
            if run_seed>0 and zone+room>=4 and abs(px-e.x)<112 and abs(py-12-e.y)<30:
                var cycle = (age+int(e.home))%100
                if cycle<23:
                    speed = 2.85
                elif cycle>=83:
                    speed = 0.12
            e.x += e.dir*speed
            if abs(e.x-e.home) >= e.span:
                e.dir *= -1
        elif e.k == 1:
            e.x = e.home+sin(age*0.032)*43
            e.y = e.base-18+sin(age*0.053)*25
        elif e.k == 2:
            e.y = e.base-abs(sin(age*0.042))*31
        else:
            phase = 1
            if e.hp <= 16:
                phase = 2
            if e.hp <= 8:
                phase = 3
            e.x = 320+cos(age*(0.012+phase*0.004))*167
            if expedition:
                e.x += arena_x-42
            e.y = 222+cos(age*0.04)*32
            if roaming:
                e.x = wx(region)+906+sin(age*0.018)*184
                e.y = wy(region)+336+cos(age*0.04)*84
                if region==4:
                    e.y = wy(region)+419-abs(sin(age*0.025))*72
                elif region==5:
                    e.x = wx(region)+893+sin(age*0.032)*223
                    e.y = wy(region)+245+sin(age*0.064)*152
        var dx = e.x-px
        var dy = e.y-py+12
        if roaming and e.k!=3:
            var habitat = int(e.uid/100)
            if habitat==1 and e.k==1:
                e.y += sin(age*0.02)*33
            elif habitat==2 and e.k==2:
                e.y -= abs(sin(age*0.042))*31
            elif habitat==3 and e.k==0 and age%110<24:
                e.x = e.home+sin(age*0.12)*e.span
            elif habitat==4 and e.k==1:
                e.x = e.home+cos(age*0.067)*56
            elif habitat==5 and e.k==2:
                e.y = e.base-60+sin(age*0.034)*59
            elif habitat==6 and e.k==0:
                e.y = e.base-abs(sin(age*0.055))*28
            dx = e.x-px
            dy = e.y-py+12
        if e.k > 0 and e.cool <= 0:
            var a = atan2(-dy,-dx)
            fire(e,a,2.1+branch*0.38)
            e.cool = 141-branch*32
            if run_seed>0 and e.k==1 and zone>=1 and branch==1:
                fire(e,a-0.18,2.4)
            if e.k >= 2:
                fire(e,a+0.36,1.9)
                fire(e,a-0.36,1.9)
                e.cool = 115-branch*23
            if e.k == 3:
                e.cool = 115-16*phase
                if roaming and region==4:
                    for side in [-1,1]:
                        shots.append([e.x,wy(region)+447,side*3.1,0])
                    e.cool = 99
                elif roaming and region==5:
                    for n in range(5):
                        shots.append([wx(region)+600+n*134,wy(region)+107,0,2.4])
                    e.cool = 112
                elif phase > 1:
                    for j in range(phase*3):
                        fire(e,age*0.05+j*6.283185/(phase*3),1.45)
                if not roaming and phase == 3 and (not expedition or age%3==0):
                    gems.append([e.x,265])
        var extra = 0
        if e.k == 3:
            extra = 20
        if eat and e.hp == 1 and e.k != 3 and abs(dx)<61 and abs(dy)<48:
            feeding = 23
            hp = min(7,hp+2)
            energy = 100.0
            hurt = 40
            e.hp = 0
            eat = false
            cloud(e.x,e.y,"83ffe5",20)
        elif parry>0 and e.hp>0 and abs(dx)<26+extra and abs(dy)<27+extra and e.flash<=0:
            counter()
            e.flash = 7
            e.cool = max(28,e.cool)
            if not ground:
                vy = -6.5
                spring_lift = 9
        elif swing >= 14-3*int(expedition) and e.flash <= 0 and in_slash(dx,dy,51+extra,35+extra,17+extra):
            var previous_health = e.hp
            e.hp -= 1+2*int(heavy)
            if e.k==3 and ((previous_health>16 and e.hp<=16) or (previous_health>8 and e.hp<=8)):
                hp = min(7,hp+3)
                shots = []
                cloud(px,py-12,aqua,20)
                tell("Оболочка сброшена • Восстановлено 3 HP")
            e.flash = 13
            energy = min(100.0,energy+6)
            cloud(e.x,e.y,"ff98a0",8)
            tone(332,0.08)
        if e.hp <= 0:
            if e.k!=3:
                dissolving.append([e.x,e.y,e.k,0,e.x-px])
            if roaming and e.k!=3:
                slain.append(e.uid)
            foes.remove_at(i)
            collect()
            if run_seed>0:
                chain += 1
                combo_time = 210
                if chain==2:
                    energy = 100.0
                    hp = min(7,hp+1)
                    tell("Серия ×2 • +1 HP и полный ATP")
            if e.k==3:
                if roaming:
                    boss = false
                    shots = []
                    evolve(region)
                    if region!=6:
                        return
                mode = "win"
                tone(1245,0.7)
                return
            if not expedition and foes.size() == 0:
                if wave_pending:
                    wave_pending = false
                    spawn((room+zone)%3,tiles[3])
                    spawn((room+zone+1)%3,tiles[4])
                    tell("ПОДКРЕПЛЕНИЕ • Вторая волна")
                    tone(95,0.32)
                elif has_fork():
                    tell("Справа: верхний ход с боем и наградой • Нижний ход безопаснее")
                elif branch==1 and (room==4 or room==7):
                    cells += 5
                    hp = min(7,hp+2)
                    tell("Ход очищен • +5 молекул и +2 HP")
                else:
                    tell("Мембрана открыта • Иди к свету справа")
        elif (e.k!=0 or run_seed==0 or age>28) and abs(dx)<17+extra and abs(dy)<19+extra and burst <= 0 and e.flash <= 0:
            damage(false)
    for i in range(shots.size()-1,-1,-1):
        var b = shots[i]
        b[0] += b[2]
        b[1] += b[3]
        var shot_dx = b[0]-px
        if parry>0 and abs(shot_dx)<25 and abs(b[1]-py+13)<25:
            counter()
            var reflect_dir = face
            if abs(b[2])>0.1:
                reflect_dir = 1
                if b[2]>0:
                    reflect_dir = -1
            pulse_shots.append([b[0],b[1],reflect_dir*10.0,41,0.0])
            shots.remove_at(i)
        elif abs(b[0]-px)<11 and abs(b[1]-py+12)<14 and burst <= 0:
            damage(false)
            shots.remove_at(i)
        elif abs(b[0]-px)>720 or b[0]<0 or (not expedition and b[0]>640) or b[1]<0 or abs(b[1]-py)>370:
            shots.remove_at(i)

func play():
    age += 1
    stamp += 1
    combo_time -= 1
    if combo_time<=0:
        chain = 0
    hurt -= 1
    duration -= 1
    delay -= 1
    parry -= 1
    recovery -= 1
    if expedition and tap("parry") and recovery<=0 and burst<=0:
        parry = 10
        recovery = 42
        tone(615,0.05)
    swing -= 1
    burst -= 1
    buffer -= 1
    grace -= 1
    energy = min(100.0,energy+0.19)
    var axis = 0
    pulse_cd -= 1
    spring_lift -= 1
    if down("left"):
        axis -= 1
    if down("right"):
        axis += 1
    if tap("jump"):
        buffer = 8
    if ground:
        jumps = 0
        grace = 6
    if burst <= 0:
        if axis != 0 and (swing<=0 or not down("mouse_hit")):
            face = axis
        var speed = 3.1
        if expedition:
            speed = 4.25+sprint_rank*0.32
        vx = move_toward(vx,axis*speed,0.64-0.10*int(not expedition))
        if buffer>0 and (grace>0 or (jumps<2 and (can_double()))):
            if grace>0:
                jumps = 1
            else:
                jumps = 2
            ground = false
            buffer = 0
            grace = 0
            vy = -9.1
            cloud(px,py,"7ffff2",7)
            tone(551,0.13)
        if not down("jump") and spring_lift<=0 and vy < -4:
            vy = -4
        vy = min(10.0,vy+0.48)
        if tap("dash") and delay<=0 and energy>=25 and (can_dash()):
            energy -= 25
            burst = 10
            delay = 32
            if expedition:
                delay = 27-sprint_rank*3
            vx = face*10.0
            vy = 0
            tone(145,0.19)
    if burst > 0:
        cloud(px,py-10,"5ffff0",3)
    elif delay == 22 and not expedition:
        vx = face*3
    if expedition:
        var next_x = clamp(px+vx,10,zone_length-12)
        if roaming:
            var cross = region_at(next_x,wy(region)+460)
            if cross<0 or (cross!=region and not accessible(cross)):
                next_x = clamp(next_x,wx(region)+10,wx(region)+chunk_w-10)
                if cross>=0 and duration<65:
                    tell(gate_note(cross))
        for lock in locks:
            if lock[3]==1 and px<=lock[0]-12 and next_x>lock[0]-12:
                next_x = lock[0]-12
                vx = 0
        px = next_x
        if roaming and vault:
            px = clamp(px,wx(region)+320,wx(region)+930)
        elif roaming and boss:
            px = clamp(px,wx(region)+534,wx(region)+1256)
        elif boss:
            px = max(px,arena_x+12)
    else:
        px = clamp(px+vx,10,627)
    var old = py
    py += vy
    if roaming:
        py = max(wy(region)+24,py)
    ground = false
    for t in tiles:
        if t[1]<old or t[1]>py:
            continue
        if px>=t[0]-5 and px<=t[0]+t[2]+5 and old<=t[1] and py>=t[1] and vy>=0:
            py = t[1]
            vy = 0
            ground = true
            lastx = clamp(px,t[0]+9,t[0]+t[2]-9)
            lasty = py
    if not roaming and py>350:
        damage(true)
        return
    for i in range(gems.size()-1,-1,-1):
        var g = gems[i]
        if abs(px-g[0])<17 and abs(py-12-g[1])<24:
            if roaming:
                depleted.append(g[2])
            gems.remove_at(i)
            collect()
    if expedition:
        if down("shoot") or tap("shoot"):
            launch_pulse()
        update_pulses()
    combat()
    if expedition:
        if mode=="play":
            expedition_objects()
        return
    if mode=="play" and foes.size()==0 and px>=597:
        if has_fork() and ground and abs(py-217)<2:
            exit_room(1)
        elif py>=237:
            exit_room(0)

func switch_to(s):
    if s=="menu" and roaming:
        save_world()
        roaming = false
        camera_y = 0.0
    mode = s
    choice = 0

func update_game():
    tick += 1
    if tap("full"):
        screen()
        save_preferences()
    if tick%18 == 1 and mode != "pause":
        var beat = int((tick-1)/18)%32
        var root_note = [110.0,82.407,130.81,98.0][int(beat/8)]
        if beat%4 == 0:
            tone(root_note,1.14)
        if beat%2 == 0 or boss:
            tone(root_note*[2,3,4,6,4,3,4.7568,3][beat%8],0.48)
    if mode=="play" or mode=="dead":
        for i in range(dissolving.size()-1,-1,-1):
            dissolving[i][3] += 1
            if dissolving[i][3]>=28:
                dissolving.remove_at(i)
        for i in range(sparks.size()-1,-1,-1):
            var p = sparks[i]
            p[0] += p[2]
            p[1] += p[3]
            p[3] += 0.06
            p[4] -= 1
            if p[4]<=0:
                sparks.remove_at(i)
    panel_input()

var crawler = [" a  a   a  a "," ba acaca ab ","  abbbbbcba  "," abdddddddca ","abddbdbdbddca"," accddddccca ","  aacccccaa  "," aa a   a aa "]
var wing = ["a    a a    a","ab  abbba  ba","acbabbbbabcca"," accbdddcbca ","  acbdbdccca ","   acdddcca  ","   aacccaa   ","  a  aca  a  "]
var pod = ["     aaa     ","    abbba    ","  aabbcbbaa  "," abbccccc b a"," abdddbddcca "," acdddddddca ","  accbbbcca  ","  aacccccaa  "," aa  aca  aa "]
var aqua = "66ffe3"
var milk = "ecfff6"
var gold = "ffda79"
var red = "ff527c"
var ink = "070f22"

func sprite(rows,x,y,s,f,palette):
    for j in range(rows.size()):
        var row = rows[j]
        for i in range(row.length()):
            var v = "abcde".find(row[i])
            if v>=0:
                box(x+((i-int(row.length()/2))*f)*s,y+j*s,s,s,palette[v])

var prev_x = 52.0
var prev_y = 285.0
var stride = 0.0
var compression = 0.0
var blend = 1.0
var clock_fx = 0.0
var draw_x = 52.0
var draw_y = 285.0
var trail = []
var hero_shell = ["     bbbbb     ","   bbcccccbba  ","  bccddcccccae "," bcddcccccccabe"," bccaaaaaaaaabe","bcaafffffffffae","bcaafffffffffae","bcaafffffffffae","ebcaafffffffaee"," ebbaaaaaaabee ","  eeabbbbbbee  ","    eeeeeee    "]

func motion_step():
    var old_zone = zone
    var old_room = room
    var was_grounded = ground
    var old_mode = mode
    var fall_speed = vy
    var facing_before = face
    prev_x = px
    prev_y = py
    for e in foes:
        if roaming and abs(e.base-py)>390 and e.k!=3:
            continue
        if expedition and abs(e.home-px)>475 and e.k!=3:
            continue
        e.ox = e.x
        e.oy = e.y
    update_game()
    if roaming and mode=="play":
        animate_cell(was_grounded,fall_speed,facing_before)
    if old_room!=room or (old_zone!=zone and not roaming) or old_mode!=mode or abs(px-prev_x)>14 or abs(py-prev_y)>16:
        prev_x = px
        prev_y = py
        trail = []
        compression = 0
    if mode=="play":
        compression *= 0.78
        if not was_grounded and ground:
            compression = 1.0
        if ground:
            stride += abs(px-prev_x)*0.13
        if burst>0:
            trail.append([px,py,8])
        for i in range(trail.size()-1,-1,-1):
            trail[i][2] -= 1
            if trail[i][2]<=0:
                trail.remove_at(i)

func interpolate_frame(fraction):
    blend = clamp(fraction,0.0,1.0)
    if mode!="play":
        blend = 1.0
    draw_x = prev_x+(px-prev_x)*blend
    draw_y = prev_y+(py-prev_y)*blend
    clock_fx = tick+fraction
    if mode!="play" and (mode!="menu" or detail==0):
        clock_fx = 75.0
    camera_x = 0.0
    camera_y = 0.0
    if roaming and mode!="menu":
        camera_x = max(0,int(draw_x)-290)
        camera_y = max(0,int(draw_y)-235)
        if impact>4 and post_enabled and detail>0:
            camera_y += int(sin(impact*2)*impact*0.19)
        return
    if expedition and mode!="menu":
        camera_x = clamp(int(draw_x)-280.0,0.0,zone_length-640.0)

func fleck(x,y,r,c):
    box(x-r,y,r*2+1,1,c)
    box(x,y-r,1,r*2+1,c)
    box(x-1,y-1,3,3,c)

func halo(x,y,r,c):
    if not glow_enabled:
        return
    if quality==3:
        for i in range(1,5):
            disc(x,y,r*i/4.0,c+"10")
    else:
        disc(x,y,r*0.8,c+"20")
    disc(x,y,r*0.34,c+"18")

func parallax_offset(scroll):
    return scroll*0.026

func backdrop():
    var palette = zone
    if roaming:
        palette = [3,1,2,4,0,3,2][region]
    if theme_id>0:
        palette = theme_id-1
    var sky = ["150f29","051729","190d24","090d2e","041c1c"][palette]
    var tone_mid = ["68204b","095062","781936","423985","226452"][palette]
    var lit = ["ff846f","5cffdc","ff435c","ceadff","dcff85"][palette]
    var shadow = ["130f23","041429","130b1b","0b1032","032120"][palette]
    var shift = parallax_offset(camera_x)
    var tm = clock_fx*0.012
    if roaming and theme_id==0:
        sky = ["14172e","041925","240b24","081c1b","251024","0b0c25","1e0921"][region]
        tone_mid = ["534b89","10637b","83254e","3c6444","993f24","34336a","831348"][region]
    draw_sky(sky,tone_mid,shift)
    if roaming:
        architecture()
    if palette==3:
        for i in range(24):
            fleck((i*179+750-int(shift))%721-30,55+i*83%247,2,"b999ff80")
    if palette==4:
        for i in range(11):
            var bx = i*67+25-int(shift)
            var by = 100+i*71%190+sin(tm+i)*8
            disc(bx,by,24,lit+"33")
            disc(bx,by,22,shadow+"ca")
            disc(bx-10,by-11,4,lit+"60")
    for j in range(8):
        var x = (113*j+room*51+808-int(shift))%800-72
        var y = (j*131+zone*17)%260+30
        var r = 30+(j*31)%53
        disc(x,y,r,lit+"13")
        if shadows_enabled:
            disc(x+2,y+3,r-3,shadow+"b0")
        disc(x+6,y-2,r-9,tone_mid+"51")
        if shadows_enabled:
            disc(x+11,y-6,r*0.39,shadow+"68")
        if detail>0:
            for n in range(4+quality*2):
                var a = j+n*2.4+tm*0.09
                disc(x+cos(a)*r*0.81,y+sin(a)*r*0.81,1+n%4,lit+"23")
    for j in range(5):
        var seed = room*17+j*97
        var points = []
        for i in range(-14,185,4):
            var x = i*4-shift*1.6+43
            var y = j*85+23*sin(i*0.07+seed)+16*sin(i*0.031+tm*0.2+j)
            points.append(point(x,y))
            if detail>0 and i%28==2:
                disc(x,y+3,2,lit+"39")
        ribbon(points,12,shadow+"a8")
        ribbon(points,2,lit+"39")
    for i in range(10+quality*18):
        var x = (i*107+810-draw_x*0.24+clock_fx*(0.11+0.07*(i%4))) 
        x -= int(x/730)*730+40
        var y = (i*83+zone*13)%335+sin(tm+i)*12
        if i%8==0:
            disc(x,y,10,tone_mid)
            disc(x-1,y-2,8,lit+"60")
            disc(x+1,y-1,6,shadow+"ae")
            box(x-5,y-8,6,2,lit+"99")
        elif particles_enabled:
            box(x,y,1+i%2,1+i%2,lit+"9a")
    for i in range(44):
        var x = i*16-14
        var h = 22+sin(i*0.71)*10+cos(i*0.35)*8
        disc(x,363-h*0.4,h,tone_mid)
        disc(x,367-h*0.4,h,shadow)
        if quality==3:
            var stem = [point(x,352-h*1.26),point(x+sin(i+tm)*3,346-h*1.26),point(x+sin(i+2.1+tm)*3,340-h*1.26)]
            ribbon(stem,2,tone_mid)
            disc(x+sin(i+2.1+tm)*3,340-h*1.26,2,lit+"88")
        var cap = 9+sin(i*0.4+room)*8
        disc(x,20,cap+6,shadow)

func bake_tissue(t):
    var x = t[0]
    var y = t[1]
    var w = t[2]
    var c = ["aa4062","1c7685","a32c50"][zone]
    var rim = ["ffab84","76ffe1","ff705f"][zone]
    var shade = ["461d44","0c314d","501337"][zone]
    var base = ["21132f","071e37","250d27"][zone]
    box(x+2,y+4,w-4,12,base)
    for i in range(5,w,10):
        var h = 7+int(4*sin(i*31+x)+3*cos(i*0.13))
        var tx = x+i
        disc(tx,y+8+h,6,base)
        disc(tx,y+5+h,5,shade)
        if i%30==5:
            var length_fx = 6+int(4*sin(i*1.8))
            for j in range(length_fx):
                var tx2 = tx+sin(i+clock_fx*0.038+j*0.3)*j*0.39
                box(tx2,y+11+h+j*2,2,3,shade)
                if j==length_fx-1:
                    disc(tx2+1,y+13+h+j*2,2,c)
        disc(tx,y+7,6,shade)
        disc(tx-1,y+6,5,c)
        disc(tx,y+7,3,shade)
        box(tx-3,y+3,4,1,rim)
        box(tx+2,y+9,1,1,rim)
    box(x,y,w,3,rim)
    box(x+1,y,w-2,1,milk)
    box(x,y+3,w,2,c+"88")
    for i in range(3,w-4,7):
        box(x+i,y+2,3,1,milk+"a8")
        if i%5==0:
            box(x+i,y-2,2,2,rim)
            box(x+i+4,y-4,1,4,c)

func avatar(x,y,s):
    var tm = clock_fx
    var run = min(1.0,abs(vx)/3.1)
    var tilt = clamp(vx*0.26,-1.7,1.7)
    var pulse = sin(tm*0.069)*0.46
    var step_fx = stride-(1-blend)*abs(px-prev_x)*0.13
    var lift = abs(sin(step_fx))*1.35*run
    var squash = compression*0.28
    var f = face
    if not ground:
        lift = 0
        squash = -abs(vy)*0.011
    if burst>0:
        squash = 0.22
    if s>2:
        run = 0
        tilt = 0
        lift = 0
        squash = 0
        f = 1
    if roaming and s==2:
        squash += pose_squash
        tilt += pose_lean
        if hp<=2:
            halo(x,y-14,21+sin(tm*0.27)*6,red)
        if charging>0 or rebirth>0 or flourish>0 or feeding>0:
            var shine = gold
            if charging<24:
                shine = aqua
            for n in range(9):
                var ang = n*0.69813+tm*0.1
                var rad = 20+sin(tm*0.15+n)*4+rebirth*0.36
                disc(x+cos(ang)*rad,y-14+sin(ang)*rad,2,shine)
        for n in range(genes.size()):
            var ang = 3.65+n*0.63+0.12*sin(tm*0.1)
            fleck(x+cos(ang)*16,y-14+sin(ang)*16,3,gold)
    var hx = x+tilt*s
    var hy = y-(8.0+lift+pulse-4*squash)*s
    halo(hx,hy,22*s,"21ffe5")
    for k in range(2):
        var side = k*2-1
        var foot_x = x+side*(2.5+sin(step_fx)*2.1*run)*s
        var foot_y = y-s-max(0.0,cos(step_fx)*side)*run*2.6*s
        if not ground or s>2:
            foot_y = y-s*(1.9+side*0.9+sin(tm*0.1+k)*0.45)
        disc(foot_x,foot_y,1.45*s,"207ca0")
        disc(foot_x,foot_y-0.44*s,s,"94ffe6")
        for j in range(12):
            var q = j/11.0
            var tx = hx-f*s*(3+q*(5+run*5+k*2))
            var ty = hy+s*(3+k+q*(2+sin(q*4-tm*0.19+k)*1.6-run*3))
            disc(tx,ty,s*(1.55-q),"21a4bf")
            box(tx,ty-s*0.7,s,s,aqua)
        for j in range(5):
            var tx = hx+s*(side*(3+j*0.48)+sin(tm*0.10+k)*j*0.22-tilt*j*0.35)
            var ty = hy-s*(4.5+j*0.9)
            disc(tx,ty,s*0.63,"50d6cd")
            if j==4:
                disc(tx,ty,s*1.2,aqua)
                box(tx-s*0.5,ty-s*0.6,s,s,milk)
    var colors = ["8cecdc","d6ffef","effffd","ffffff","2697b3","09203a"]
    var sx = s*(1+squash*0.65)
    var sy = s*(1-squash)
    if shell_atlas.size()==0:
        cache_shell()
    if roaming and s==2 and impact>5:
        colors = ["ff6681","ffbfce","ffffff","ffffff","df345a","370824"]
    for span in shell_atlas:
        var ax = hx+(span[0]-7)*sx+(5-span[1])*tilt*0.26
        var ay = hy+(span[1]-6)*sy
        box(ax-sx*0.5,ay,sx*span[2],sy,colors[span[3]])
    var blink = 2.25
    if int(tm+75)%209<6 or (roaming and impact>6):
        blink = 0.65
    for side in range(-1,2,2):
        var eye_x = hx+(side*2.2+0.46*f)*sx
        box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),1.35*s,blink*sy,aqua)
        box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),s,s*0.72,milk)
    if parry>0 and s==2:
        for i in range(20):
            var theta = i*0.314159+clock_fx*0.08
            disc(x+cos(theta)*23,y-13+sin(theta)*23,1.6,aqua)
    if swing>=10-3*int(expedition) and s==2:
        var prog = clamp((21-3*int(expedition)-swing+blend)/12.0,0.0,1.0)
        var arc = -1.52+prog*3.35
        for i in range(27):
            var a = arc-i*0.064
            if roaming and sequence_step==2:
                a = -a
            var radius = 47-i*0.45
            var ax = hx+(slash_x*cos(a)-slash_y*sin(a)*0.72)*radius
            var ay = hy+(slash_y*cos(a)+slash_x*sin(a)*0.72)*radius
            disc(ax,ay,5-i*0.16,"51e9ee66")
            if heavy:
                disc(ax,ay,6-i*0.19,gold)
            disc(ax,ay,3-i*0.09,milk)
            if i==0:
                fleck(ax,ay,6,milk)

func creature(e):
    var x = e.ox+(e.x-e.ox)*blend
    var y = e.oy+(e.y-e.oy)*blend
    var tm = clock_fx+e.home
    var c = [red,"60bdff","cf7aff","ff365c"][e.k]
    if roaming:
        c = hues[region]
        if e.k!=3:
            c = hues[int(e.uid/100)]
        if e.k==3 and region==6:
            c = red
    var dark = ["631139","183068","48155b","510d2a"][e.k]
    if e.hp==1 and e.k!=3:
        c = gold
        label_at(x,y-20,"K",gold,10)
    if e.flash>6:
        c = milk
    var r = 11
    if e.k==3:
        r = 30
    halo(x,y,r*2,c)
    if e.k==3:
        var arms = 12
        if roaming and region==4:
            arms = 6
        if roaming and region==5:
            arms = 4
        for i in range(arms):
            var a = i*6.283185/arms+tm*0.011*phase
            for j in range(8):
                var b = a+sin(tm*0.071+i+j*0.45)*j*0.029
                var d = 22+j*3+sin(tm*0.056+i)*3
                var tx = x+cos(b)*d
                var ty = y+sin(b)*d
                disc(tx,ty,7-j*0.72,dark)
                disc(tx,ty-1,5.3-j*0.57,c)
                if j==7:
                    disc(tx,ty,2,gold)
        if roaming and region==4:
            for n in range(8):
                var rotor = tm*0.033+n*0.7854
                box(x+cos(rotor)*39-6,y+sin(rotor)*39-6,13,13,gold)
        if roaming and region==5:
            for n in range(5):
                for k in range(9):
                    disc(x-20+n*10+sin(tm*0.09+k*0.7)*7,y+24+k*6,5-k*0.48,c)
        disc(x,y,34,dark)
        disc(x,y,31,c)
        disc(x,y,28,"82153f")
        for i in range(14):
            var a = i*0.4488-tm*0.018
            var tx = x+cos(a)*24
            var ty = y+sin(a)*24
            disc(tx,ty,6,dark)
            disc(tx,ty-1,4,c)
            box(tx-2,ty-4,3,2,"ffb586")
        disc(x,y,20,"220c2a")
        var iris_x = x+clamp((draw_x-x)*0.075,-7,7)
        var iris_y = y+clamp((draw_y-12-y)*0.08,-7,7)
        disc(iris_x,iris_y,13+sin(tm*0.11),c)
        disc(iris_x,iris_y,10,gold)
        disc(iris_x,iris_y,7,"260e2d")
        box(iris_x-2,iris_y-8,4,16,"260e2d")
        disc(iris_x-5,iris_y-5,3,milk)
    else:
        for side in range(-1,2,2):
            for j in range(7):
                var tx = x+side*(6+j*1.6)
                var ty = y
                if e.k==0:
                    ty += 4+j+sin(tm*0.3+side)*2
                    tx -= side*abs(3-j)
                elif e.k==1:
                    ty -= 1+j*(1.1+sin(tm*0.39)*1.5)
                else:
                    ty -= j*1.7
                    tx += sin(tm*0.16+j*0.4)*2
                disc(tx,ty,4-j*0.42,dark)
                disc(tx,ty-1,3-j*0.34,c)
        disc(x,y,11,dark)
        disc(x,y-1,10,c)
        disc(x,y,8,dark)
        var rows = [crawler,wing,pod][e.k]
        sprite(rows,x,y-8+sin(tm*0.16),2,1,[c,"fff0bd",dark,"200e2a",c])
        for j in range(e.hp):
            box(x-6+j*4,y+14,3,2,c)
    if e.cool<24 and e.k>0:
        var d = r+3+e.cool*0.72
        for i in range(14):
            var a = i*0.4488+tm*0.09
            box(x+cos(a)*d,y+sin(a)*d,2,2,gold)

func visible_x(x,margin):
    return not expedition or (x>=camera_x-margin and x<=camera_x+640+margin)

func draw_expedition_objects():
    if roaming:
        world_art()
    if not roaming and zone==2 and visible_x(arena_x,32):
        var seal = aqua
        if boss:
            seal = red
            box(arena_x-6,0,12,285,"72164c88")
            box(arena_x-1,0,2,285,"ffbaca")
            for n in range(28):
                var sy = n*10
                var wave_x = sin(clock_fx*0.085+n*0.76)*6
                disc(arena_x+wave_x,sy,3,seal)
                disc(arena_x-wave_x,sy,2,"ffc1dc")
        for sy in [5,279]:
            halo(arena_x,sy,21,seal)
            box(arena_x-12,sy-5,24,11,"24132f")
            box(arena_x-10,sy-3,20,6,seal)
            fleck(arena_x,sy,4,milk)
    for s in springs:
        if visible_x(s[0],26):
            var bounce = sin(clock_fx*0.15+s[0])*2
            halo(s[0],s[1]-7,21,aqua)
            box(s[0]-13,s[1]-5,26,6,"0a344e")
            box(s[0]-10,s[1]-8+bounce,20,3,aqua)
            label_at(s[0],s[1]-13+bounce,"↑",milk,13)
    for v in vents:
        if visible_x(v[0],46):
            var warm = vent_phase(v)
            box(v[0]-14,v[1]-3,28,5,"a32c50")
            if warm>=84:
                var height = 18+(warm-84)*0.45
                var color_fx = gold
                if warm>=112:
                    height = 84+sin(clock_fx*0.27)*6
                    color_fx = red
                halo(v[0],v[1]-height*0.5,height*0.65,color_fx)
                for j in range(7):
                    var x = v[0]+sin(j+clock_fx*0.18)*9
                    box(x,v[1]-height*0.85,3,height*0.85,color_fx+"77")
                    disc(x,v[1]-height*(0.39+j*0.096),2+j%3,color_fx)
    for c in caches:
        if c[2]>0 and visible_x(c[0],32):
            halo(c[0],c[1],27,gold)
            box(c[0]-13,c[1]-7,26,13,"4c2954")
            box(c[0]-12,c[1]-8,24,2,gold)
            box(c[0]-3,c[1]-2,6,6,gold)
            box(c[0]-1,c[1]-1,2,4,"5d3e42")
    for lock in locks:
        if lock[3]==1 and visible_x(lock[0],185):
            box(lock[0]-5,46,10,239,"f24a7448")
            box(lock[0]-2,46,4,239,"ff7198")
            for j in range(12):
                var y = 52+j*19+sin(clock_fx*0.17+j)*3
                box(lock[0]-8,y,16,2,"ffb18e")
            halo(lock[1],lock[2],24,gold)
            disc(lock[1],lock[2],9,"723d56")
            disc(lock[1],lock[2],5,gold)
            label_at(lock[1],lock[2]-14,"РЕЛЕ",gold,10)
    for x in stations:
        if visible_x(x,42):
            halo(x,260,39,aqua)
            box(x-12,274,24,11,"14617a")
            disc(x,263,9,"1f8294")
            disc(x,263,4+sin(clock_fx*0.08)*1.5,milk)
            label_at(x,245,"B  /  УЗЕЛ",aqua,11)
    if not roaming and not boss and visible_x(zone_length-30,44):
        halo(zone_length-30,257,36,aqua)
        label_at(zone_length-30,258,">",milk,20)
    for p in pulse_shots:
        if visible_x(p[0],22):
            var direction = p[2]/10.0
            halo(p[0],p[1],16,"74e9ff")
            for n in range(1,5):
                disc(p[0]-n*direction*3,p[1]-n*p[4]*0.3,3.0-n*0.45,"74e9ff88")
            box(p[0]-4,p[1]-2,9,5,aqua)
            box(p[0],p[1]-2,4,4,milk)

func rupture(d):
    var t = (d[3]+blend)/28.0
    var x = d[0]+clamp(d[4],-15,15)*t
    var y = d[1]-sin(t*3.14159)*8
    var c = [red,"60bdff","cf7aff"][d[2]]
    var radius = 11+sin(t*10)*3-t*12
    if t<0.56:
        disc(x,y,radius+2,"381539")
        disc(x,y,radius,c)
        disc(x,y,5*(1-t),milk)
    for i in range(10):
        var a = i*0.628319+t*(d[2]-1)
        var r = 9+max(0.0,t-0.18)*(21+i%3*8)
        var tx = x+cos(a)*r
        var ty = y+sin(a)*r+t*t*12
        disc(tx,ty,5*(1-t),c)
        if t<0.52:
            disc(tx,ty,2,milk)

func targeting():
    if not cursor_aim or mode!="play" or not expedition:
        return
    var tx = mouse_x+camera_x
    var ty = mouse_y+camera_y
    var color = aqua
    var radius = 11+max(0,pulse_cd)*0.28
    for target in foes:
        var size = 17
        if target.k==3:
            size = 33
        if abs(target.x-tx)<size and abs(target.y-ty)<size:
            color = gold
            radius = 9
            break
    var ang = atan2(ty-draw_y+13,tx-draw_x)
    for i in range(3):
        var a = ang+2.094395*i
        for n in range(-2,3):
            var b = a+n*0.13
            var r = radius+abs(n)
            disc(tx+cos(b)*r,ty+sin(b)*r,2,"031628")
            disc(tx+cos(b)*r,ty+sin(b)*r,1,color)
    disc(tx,ty,2,"031628")
    disc(tx,ty,1,milk)
    if energy<13-2*pulse_rank:
        color = red
    for i in range(6):
        var distance = 21+i*5
        if distance*distance<(tx-draw_x)*(tx-draw_x)+(ty-draw_y+13)*(ty-draw_y+13):
            disc(draw_x+cos(ang)*distance,draw_y-13+sin(ang)*distance,1,color)
    for i in range(int(energy/(13-2*pulse_rank))):
        box(tx-8+i*2,ty+20,1,3,color)

func world():
    if roaming:
        clip_y = camera_y
        layer(1.0,-camera_y,1.0)
    draw_offset = camera_x
    for t in tiles:
        if t[1]>camera_y-60 and t[1]<camera_y+380 and visible_x(t[0]+t[2]*0.5,t[2]*0.5+16):
            cached_tissue(t)
    if expedition:
        draw_expedition_objects()
    else:
        var gate = red
        if foes.size()==0:
            gate = aqua
        halo(607,258,41,gate)
        for i in range(34):
            var a = i*0.1848+clock_fx*0.025
            disc(607+cos(a)*15,257+sin(a)*25,2+sin(a*3+clock_fx*0.09),gate)
        label_at(607,262,">",gate,15)
        if has_fork():
            var upper = red
            if foes.size()==0:
                upper = gold
            halo(608,196,29,upper)
            for i in range(20):
                var a = i*0.314+clock_fx*0.033
                disc(608+cos(a)*13,196+sin(a)*20,2,upper)
            label_at(565,190,"ОЧАГ",upper,10)
            label_at(568,253,"ОБХОД",gate,10)
    for g in gems:
        if not visible_x(g[0],23):
            continue
        var y = g[1]+sin(clock_fx*0.07+g[0])*3
        halo(g[0],y,17,gold)
        var w = 1+abs(sin(clock_fx*0.055+g[0]))*3
        for j in range(-5,6):
            var width = w*(1-abs(j)*0.16)
            box(g[0]-width,y+j,width*2,1,gold)
        box(g[0]-1,y-3,1,6,milk)
    for d in dissolving:
        if visible_x(d[0],60):
            rupture(d)
    for e in foes:
        if visible_x(e.x,72):
            creature(e)
    for b in shots:
        if not visible_x(b[0],22):
            continue
        var bx = b[0]-b[2]*(1-blend)
        var by = b[1]-b[3]*(1-blend)
        if shots.size()<28:
            halo(bx,by,14,red)
        disc(bx-b[2]*2,by-b[3]*2,4,red+"66")
        disc(bx,by,5,red)
        disc(bx,by,2,milk)
    for p in trail:
        disc(p[0],p[1]-13,p[2]*1.7,aqua+"40")
        box(p[0]-8,p[1]-14,16,2,aqua+"8c")
    if mode!="dead":
        if hurt>0:
            disc(draw_x,draw_y-14,18,red+"42")
        avatar(draw_x,draw_y,2)
        if hurt>0:
            for i in range(16):
                var a = clock_fx*0.042+i*0.3927
                box(draw_x+cos(a)*17,draw_y-13+sin(a)*17,2,2,milk)
    elif death<26:
        for i in range(22):
            var a = i*0.2856
            disc(draw_x+cos(a)*death*1.6,draw_y-13+sin(a)*death*1.6,4-death*0.14,aqua)
    for p in sparks:
        if not particles_enabled:
            break
        box(p[0]-p[2]*(1-blend),p[1]-p[3]*(1-blend),2,2,p[5])
    targeting()
    clip_y = 0.0
    if roaming:
        layer(1.0,0.0,1.0)
    draw_offset = 0.0

func plate(x,y,w,h,fill,edge):
    var inner = fill
    if fill.length()==6:
        inner = fill+"ee"
    box(x+1,y+4,w-2,h-8,inner)
    box(x+4,y+1,w-8,3,inner)
    box(x+4,y+h-4,w-8,3,inner)
    box(x+4,y,w-8,1,edge)
    box(x+4,y+h-1,w-8,1,edge)
    box(x,y+4,1,h-8,edge)
    box(x+w-1,y+4,1,h-8,edge)
    for i in range(1,4):
        box(x+i,y+4-i,1,1,edge)
        box(x+w-1-i,y+4-i,1,1,edge)
        box(x+i,y+h-5+i,1,1,edge)
        box(x+w-1-i,y+h-5+i,1,1,edge)

func mark(x,y,s,c):
    for i in range(-s,s+1):
        var span = s-abs(i)
        box(x-span,y+i,2*span+1,1,c)

func glyph(name,x,y,c):
    if name=="plus":
        box(x-6,y-1,13,3,c)
        box(x-1,y-6,3,13,c)
    elif name=="pause":
        box(x-4,y-5,3,11,c)
        box(x+2,y-5,3,11,c)
    elif name=="book":
        for d in [-1,1]:
            box(x+d*4-3,y-5,7,10,c)
            box(x+d*4-2,y-4,5,8,ui_deep)
            box(x+d*4-1,y-2,3,1,c)
        box(x-1,y+4,3,2,c)
    elif name=="bag":
        box(x-6,y-3,13,9,c)
        box(x-5,y-2,11,7,ui_deep)
        box(x-3,y-6,7,3,c)
        box(x-2,y-5,5,2,ui_deep)
        box(x-5,y,11,1,c)
        box(x-1,y,3,3,c)
    elif name=="map":
        for i in range(3):
            var top = y-5+(i%2)*2
            box(x-7+i*5,top,4,10,c)
            box(x-6+i*5,top+1,2,8,ui_deep)
    elif name=="bolt":
        for i in range(6):
            box(x+1-i,y-6+i,3+i,1,c)
            box(x-3,y+1+i,8-i,1,c)
    elif name=="arrow":
        for i in range(6):
            box(x-3+i,y-5+i,3,2,c)
            box(x-3+i,y+5-i,3,2,c)
    else:
        mark(x,y,6,c)
        mark(x,y,3,ui_deep)
        box(x,y-2,2,3,c)

func ecg(x,y,c):
    ribbon([point(x,y),point(x+11,y),point(x+15,y-4),point(x+19,y+6),point(x+24,y-10),point(x+29,y+2),point(x+33,y),point(x+50,y)],1.5,c)

func stage_frame(x,y,w,h,title,symbol):
    plate(x+2,y+5,w,h,"020a17","071221")
    plate(x,y,w,h,"091927","31515f")
    box(x+16,y,58,2,ui_tint)
    box(x+17,y+47,w-34,1,ui_line)
    glyph(symbol,x+27,y+25,ui_tint)
    label_at(320,y+31,title,ui_light,18)
    ecg(x+w-70,y+25,"347379")

func button(i,title):
    var rect = ui_rect(i)
    var focus = ui_focus[i]
    var push = 0.0
    if choice==i:
        push = ui_click
    var delta = int(3*focus-4*push)
    var x = rect[0]-delta
    var y = rect[1]+int(2*push)
    var w = rect[2]+2*delta
    var h = rect[3]
    var edge = "243f50"
    var fill = "102436"
    var c = "b9d1da"
    if mode=="menu" and title=="Открытый мир":
        c = gold
        edge = gold
        fill = "332633"
    if i==choice:
        edge = ui_tint
        fill = "124350"
        c = ui_light
        if detail>0:
            box(x-2,y+2,w+4,h-4,"56ffe423")
    if push>0.25:
        fill = "246c73"
    plate(x,y,w,h,fill,edge)
    if choice==i:
        box(x+3,y+5,2,h-10,ui_tint)
        glyph("arrow",x+17,y+h*0.5,ui_tint)
    if mode=="menu" and title=="Открытый мир":
        fleck(x+w-16,y+14,4,gold)
    if mode=="settings" and i==4:
        label_at(x+91,y+20,title,c,14)
        label_at(x+235,y+20,["По зоне","Костный мозг","Лимфа","Очаг","Сумерки","Хлорофилл"][theme_id],ui_tint,13)
    elif mode=="settings" and i<3:
        label_at(x+91,y+h*0.5+5,title,c,14)
        if i==0:
            for j in range(5):
                var bar = "385569"
                if j<volume:
                    bar = ui_tint
                box(x+212+j*12,y+20-j*2,8,5+j*2,bar)
            label_at(x+290,y+22,str(volume),ui_light,12)
        elif i==1:
            label_at(x+239,y+22,["Минимум","Полные"][detail],ui_tint,13)
        else:
            label_at(x+239,y+22,["Оконный","Полный экран"][int(fullscreen)],ui_tint,13)
    else:
        label_at(x+w*0.5,y+h*0.5+5,title,c,14)

func button_list():
    var items = options()
    for i in range(items.size()):
        button(i,items[i])

func title_scene():
    box(0,0,640,360,"03121dda")
    for j in range(4):
        var count = 28+j*10
        var radius = 72+j*25
        for i in range(count):
            if (i+j*3)%17<3:
                continue
            var a = i*6.283185/count+ui_clock*(0.14-0.065*j)*detail
            var x = 456+cos(a)*radius
            var y = 172+sin(a)*radius
            var c = "21505b"
            if i%7==0:
                c = "5bbdaf"
                if j==3:
                    mark(x,y,3,c)
            box(x,y,2,2,c)
    halo(456,175,148,"20ebcc")
    avatar(456,235+sin(ui_clock*2.3)*5*detail,8)
    for i in range(4):
        var x = 456+(i%2*2-1)*86
        var y = 170+(int(i/2)*2-1)*84
        box(x-6,y,13,1,ui_tint)
        box(x,y-6,1,13,ui_tint)
    box(54,48,1,80,"326577")
    ecg(66,48,ui_tint)
    label_at(204,52,"THE LAST DEFENSE",ui_tint,12)
    for k in range(4):
        var rows = brand[min(k,2)]
        for j in range(7):
            for i in range(6):
                if rows[j][i]=="1":
                    var x = 65+k*54+i*7
                    var y = 68+j*8
                    box(x,y+3,7,8,"1d656e")
                    box(x,y,7,8,ui_light)
    box(65,132,205,1,"357081")
    button_list()
    label_at(456,309,"C E L L   /   0 1",ui_tint,11)
    label_at(168,345,"↑  ↓    Выбор     •     Enter    Принять",ui_muted,10)

func map_drawing(x,y,w,h,compact):
    var extent = 640.0
    if expedition:
        extent = zone_length*1.0
    var sx = w/extent
    var sy = h/255.0
    for t in tiles:
        var c = "577487"
        if t[0]<px:
            c = "75cdc7"
        box(x+t[0]*sx,y+(t[1]-65)*sy,max(2,t[2]*sx),2,c)
    if expedition:
        for i in range(stations.size()):
            var c = "517287"
            if i<=checkpoint_id:
                c = ui_tint
            var sx_pos = x+stations[i]*sx
            box(sx_pos,y+202*sy,2,18*sy,c)
            if not compact:
                glyph("plus",sx_pos,y+198*sy,c)
        for barrier in locks:
            if barrier[3]==1:
                box(x+barrier[0]*sx,y+7,2,h*0.82,red)
                if not compact:
                    mark(x+barrier[1]*sx,y+(barrier[2]-65)*sy,4,gold)
        if not compact:
            for cache in caches:
                if cache[2]>0:
                    mark(x+cache[0]*sx,y+(cache[1]-65)*sy,4,gold)
    var mx = x+px*sx
    var my = y+clamp((py-78)*sy,0,h)
    if not compact:
        halo(mx,my,17,ui_tint)
        mark(mx,my,6,ui_tint)
    disc(mx,my,3,ui_light)

func location_text():
    if roaming and vault:
        return relics[region]
    if roaming:
        return region_names[region]
    if expedition:
        return sector_names[zone][sector]
    return level_names[zone]+"   "+str(room+1)+" / "+str(routes[zone].size())

func hud():
    plate(7,6,159,47,"081925","254553")
    glyph("plus",20,19,red)
    for i in range(7):
        var x = 33+18*i
        box(x,15,15,8,"462133")
        if i>=hp and i<ui_hp:
            box(x,15,15*clamp(ui_hp-i,0.0,1.0),8,"f9b9ae")
        if i<hp:
            box(x,15,15*clamp(ui_hp-i,0.0,1.0),8,red)
            box(x,15,14,1,"ffadad")
    glyph("bolt",20,37,ui_tint)
    box(33,32,122,6,"17374a")
    box(33,32,clamp(ui_atp,0.0,100.0)*1.22,6,ui_tint)
    for i in range(1,4):
        box(33+i*30,32,1,6,ui_deep)
    if expedition:
        var guard_color = aqua
        if recovery>0:
            guard_color = ui_muted
        plate(8,56,95,17,"081925","254553")
        label_at(55,68,"F  ПАРИРОВАНИЕ",guard_color,9)
        box(12,71,87*clamp(1.0-recovery/42.0,0.0,1.0),1,aqua)
        label_at(49,49,"ATP",ui_muted,9)
        for i in range(11):
            var c = "355060"
            if i<int(ui_ammo+0.5):
                c = "91dbfe"
            box(69+6*i,42,4,6,c)
        label_at(147,50,str(int(energy/(13-2*pulse_rank))),ui_light,10+int(2*ui_ammo_flash*detail))
    else:
        label_at(91,49,"ATP   "+str(int(energy)),ui_tint,9)
    if ui_hit>0.0 and post_enabled:
        box(12,6,149,2,red)
    plate(174,6,193,39,"081925","254553")
    label_at(270,21,location_text(),ui_light,11)
    if roaming:
        for i in range(coords.size()):
            var tint = "3b4760"
            if discovered.find(i)>=0:
                tint = aqua
            if i==region:
                tint = gold
            box(198+coords[i][0]*37,27+coords[i][1]*7,33,5,tint)
        box(198+coords[region][0]*37+int((px-wx(region))*30/chunk_w),26+coords[region][1]*7,2,7,milk)
    else:
        map_drawing(185,23,170,18,true)
    plate(375,6,80,31,"081925","254553")
    glyph("coin",392,21,gold)
    label_at(424,26,str(int(ui_cash+0.5)),gold,14+int(ui_cash_flash*3*detail))
    for i in range(5):
        var x = 462+34*i
        var color = ui_muted
        var fill = "0b2031"
        if ui_focus[i]>0.15 or (i==2 and station_near()):
            fill = "15525c"
            color = ui_tint
        var delta = int(2*ui_focus[i])
        plate(x,6-delta,31,31+delta,fill,"2c5660")
        glyph(ui_symbols[i],x+15,21-delta,color)
    if ui_hover>=0 and ui_hover<5:
        plate(467,41,164,22,"081925","366678")
        label_at(549,56,ui_headings[ui_hover]+"  ["+ui_shortcuts[ui_hover]+"]",ui_light,11)
    if boss and foes.size()>0:
        for e in foes:
            if e.k==3:
                plate(193,51,254,26,"1b1326","772d47")
                label_at(320,64,guardian_name()+"    /    ФАЗА "+str(phase),milk,10)
                box(200,68,240,4,"43162c")
                box(200,68,max(0,e.hp)*10,4,red)
    if roaming:
        plate(8,76,95,16,"081925","254553")
        label_at(55,88,"E   ЗАРЯД",gold,9)
        box(12,90,87*min(1.0,charging/24.0),1,gold)
    if chain>1 and combo_time>0:
        label_at(78,108,"СЕРИЯ  ×"+str(chain),gold,11)
    if duration>0:
        var t = min(ease_out(ui_notice_age/0.24),ease_out(duration/16.0))
        if detail==0:
            t = 1.0
        layer(0.98+0.02*t,(1-t)*14,t)
        plate(42,312,556,31,"0a1c2a","377275")
        mark(58,327,3,ui_tint)
        label_at(320,332,message,ui_light,11)
        box(54,341,532*duration/215.0,1,ui_tint)
        layer(1.0,0.0,1.0)

func shop_screen():
    stage_frame(66,36,508,292,"Узел улучшений","plus")
    label_at(320,102,"В наличии   ◆ "+str(cells),gold,12)
    var names = ["Импульс","Подвижность"]
    var first = ["Меньше расход ATP","Быстрее бег"]
    var second = ["На II ранге +1 к урону","Чаще доступен рывок"]
    for i in range(2):
        var rank = [pulse_rank,sprint_rank][i]
        var cost = 8+2*i+6*rank
        var rect = ui_rect(i)
        var x = rect[0]
        var y = rect[1]-int(3*ui_focus[i])
        var edge = ui_line
        var fill = "0c2334"
        if choice==i:
            edge = ui_tint
            fill = "103947"
            y += int(3*ui_click)
        plate(x,y,225,129,fill,edge)
        glyph(["bolt","arrow"][i],x+22,y+23,ui_tint)
        label_at(x+112,y+28,names[i],ui_light,16)
        for j in range(2):
            var c = "415d6b"
            if j<rank:
                c = ui_tint
            box(x+76+j*39,y+40,35,3,c)
        label_at(x+112,y+64,first[i],ui_light,12)
        label_at(x+112,y+81,second[i],ui_muted,11)
        var price = "Купить   ◆ "+str(cost)
        var price_color = gold
        if rank==2:
            price = "Максимальный ранг"
            price_color = ui_tint
        elif cells<cost:
            price = "Не хватает   ◆ "+str(cost-cells)
            price_color = "ffa995"
        label_at(x+112,y+111,price,price_color,13)
    if shop_time>0.0:
        label_at(320,262,shop_note,ui_tint,12)
    else:
        label_at(320,262,"Выбери улучшение мышью или стрелками",ui_muted,11)
    button(2,"Вернуться")

func map_screen():
    if roaming:
        network_map()
        return
    stage_frame(42,34,556,296,"Карта зоны","map")
    label_at(320,101,level_names[zone]+"   /   "+location_text(),ui_light,13)
    plate(63,112,514,123,"061420","214457")
    for j in range(1,10):
        box(70+j*50,115,1,115,"102535")
    for j in range(1,5):
        box(65,114+j*23,508,1,"102535")
    map_drawing(74,120,490,104,false)
    mark(105,254,4,milk)
    label_at(134,258,"Вы",milk,11)
    glyph("plus",199,254,ui_tint)
    label_at(235,258,"Узел",ui_muted,11)
    mark(303,254,4,gold)
    label_at(365,258,"Тайник / реле",ui_muted,11)
    box(472,248,3,12,red)
    label_at(510,258,"Барьер",ui_muted,11)
    button(0,"Назад")

func inventory_screen():
    stage_frame(69,35,502,293,"Инвентарь","bag")
    glyph("coin",137,103,gold)
    label_at(202,108,"Молекулы   "+str(cells),gold,13)
    label_at(426,108,"Заряд   "+str(int(energy))+" / 100",ui_tint,13)
    var double_jump = can_double()
    var dash_ready = can_dash()
    var ranks = ["Ранг "+str(pulse_rank)+" / 2","Ранг "+str(sprint_rank)+" / 2",["Закрыт","Открыт"][int(double_jump)],["Закрыт","Открыт"][int(dash_ready)]]
    if not expedition:
        ranks[0] = "В экспедиции"
        ranks[1] = "В экспедиции"
    var names = ["Импульс","Подвижность","Двойной прыжок","Рывок"]
    var controls = ["Q","A / D","Пробел","Shift"]
    for i in range(4):
        var y = 124+i*36
        plate(91,y,458,31,"102638","204657")
        glyph(["bolt","arrow","plus","arrow"][i],111,y+15,ui_tint)
        label_at(215,y+20,names[i],ui_light,13)
        label_at(355,y+20,ranks[i],ui_tint,12)
        label_at(487,y+20,controls[i],ui_muted,12)
    button(0,"Назад")

func summary_screen():
    var title = "Зона пройдена"
    var line = level_names[zone]
    var accent = ui_tint
    if mode=="dead":
        title = "Мембрана разрушена"
        accent = red
        line = "Возвращение к последней контрольной точке"
    elif mode=="win":
        title = "Очаг подавлен"
        line = "Сердечный ритм стабилен. CELL-01 уходит в дозор."
    elif zone<2:
        line = level_names[zone]+"   →   "+level_names[zone+1]
    plate(94,59,452,242,"091925","34505e")
    box(126,59,388,2,accent)
    halo(320,94,30,accent)
    ecg(295,94,accent)
    label_at(320,137,title,accent,24)
    label_at(320,162,line,ui_light,13)
    var seconds = int(stamp/60)
    var values = [str(cells),str(lost),str(int(seconds/60))+" мин "+str(seconds%60)+" с"]
    for i in range(3):
        var x = 181+i*139
        label_at(x,193,["МОЛЕКУЛЫ","ПОТЕРИ","ВРЕМЯ"][i],ui_muted,10)
        label_at(x,215,values[i],ui_light,15)
    button_list()

func render_game():
    draw_offset = 0.0
    backdrop()
    if mode=="play" or mode=="pause" or mode=="dead" or mode=="win" or mode=="complete" or mode=="shop" or mode=="map" or mode=="inventory":
        world()
        if mode=="play":
            hud()
            if ui_enter<1.0 and post_enabled:
                layer(1.0,0.0,(1-ui_enter)*0.65)
                box(0,0,640,360,"04101c")
                layer(1.0,0.0,1.0)
            return
        if mode=="dead" and death<27:
            return
    box(0,0,640,360,"040d1bb8")
    var t = ui_enter
    if mode=="dead" and detail>0:
        t = ease_out((death-26+blend)/14.0)
    layer(0.965+0.035*t,14*(1-t),t)
    if mode=="menu":
        title_scene()
    elif mode=="pause":
        stage_frame(175,36,290,278,"Пауза","pause")
        button_list()
    elif mode=="graphics":
        graphics_screen()
    elif mode=="settings":
        stage_frame(137,40,366,278,"Настройки","bolt")
        button_list()
        label_at(320,309,"←  →   Изменить      •      F11   Экран",ui_muted,11)
    elif mode=="confirm":
        stage_frame(133,86,374,193,"Новая игра","plus")
        label_at(320,157,"Заменить текущее сохранение?",ui_light,14)
        button_list()
    elif mode=="shop":
        shop_screen()
    elif mode=="inventory":
        inventory_screen()
    elif mode=="map":
        map_screen()
    elif mode=="atlas":
        stage_frame(55,30,530,303,"Атлас клетки","book")
        for i in range(atlas.size()):
            var y = 95+25*i
            mark(78,y+3,2,ui_tint)
            label_at(323,y+7,atlas[i],ui_light,12)
        button_list()
    else:
        summary_screen()
    layer(1.0,0.0,1.0)

var roaming = false
var camera_y = 0.0
var clip_y = 0.0
var region = 0
var anchor = 0
var discovered = [0]
var genes = []
var depleted = []
var slain = []
var active_chunks = []
var region_names = ["Заброшенная поверхность","Исследовательская лаборатория","Заражённый биологический сектор","Токсичные коллекторы","Энергетический реактор","Подземные бездны","Центральное ядро"]
var coords = [[0,0],[1,0],[2,0],[0,1],[1,1],[2,1],[3,1]]
var chunk_w = 1280
var chunk_h = 540

func wx(i):
    return coords[i][0]*chunk_w

func wy(i):
    return coords[i][1]*chunk_h

func region_at(x,y):
    for i in range(coords.size()):
        if x>=wx(i) and x<wx(i)+chunk_w and y>=wy(i) and y<wy(i)+chunk_h:
            return i
    return -1

func nearby_chunks(x,y):
    var ids = []
    for i in range(coords.size()):
        if abs(wx(i)+chunk_w*0.5-x)<chunk_w*0.5+560 and abs(wy(i)+chunk_h*0.5-y)<chunk_h*0.5+310:
            ids.append(i)
    return ids

func save_world():
    if not world_write([1,anchor,cells,lost,stamp,pulse_rank,sprint_rank,region,discovered,genes,depleted,slain]):
        tell("Ошибка записи мира")

var ledges = [[[220,402,123],[355,339,114],[486,280,158],[612,216,85],[465,154,83],[814,399,216],[956,327,145],[1110,268,114]],[[238,398,80],[320,330,70],[230,268,110],[354,205,310],[714,402,102],[830,344,79],[936,288,86],[1030,229,145],[907,164,92]],[[212,395,161],[409,340,104],[566,297,138],[726,246,152],[923,198,79],[770,131,112],[348,230,105],[1100,385,139],[1014,321,78]],[[215,409,106],[355,362,113],[490,304,139],[655,251,81],[811,194,225],[990,357,244],[414,174,90],[291,121,99]],[[236,403,95],[391,349,105],[548,289,184],[777,340,116],[911,269,106],[1055,211,137],[763,161,87],[416,210,105],[283,149,85]],[[235,391,69],[349,321,69],[451,257,69],[325,192,100],[228,135,85],[632,224,91],[792,290,81],[974,386,98],[1105,304,91],[957,211,80],[803,155,90]],[[234,407,168],[435,350,105],[582,295,115],[738,235,166],[993,167,119],[1088,364,130],[794,376,121],[464,166,135]]]

func enter_world():
    var a = world_read()
    if a.size()!=12 or a[0]!=1 or a[1]<0 or a[1]>=coords.size():
        a = [1,0,0,0,0,0,0,0,[0],[],[],[]]
    roaming = true
    expedition = true
    run_seed = 3141
    zone = 0
    checkpoint_id = 0
    anchor = a[1]
    cells = a[2]
    lost = a[3]
    stamp = a[4]
    pulse_rank = clamp(a[5],0,2)
    sprint_rank = clamp(a[6],0,2)
    discovered = a[8]
    genes = a[9]
    depleted = a[10]
    slain = a[11]
    start_expedition()

func land_world():
    vault = false
    lift_to = -1
    region = anchor
    zone = region%3
    rebirth = 32
    impact = 0
    charging = 0
    flourish = 0
    hurt = 54
    stations = []
    px = wx(region)+130.0
    py = wy(region)+462.0
    lastx = px
    lasty = py
    prev_x = px
    prev_y = py
    active_chunks = []
    zone_length = 0
    for i in range(coords.size()):
        zone_length = max(zone_length,wx(i)+chunk_w)
    stream_chunks()
    interpolate_frame(1)
    tell(region_names[region]+"   •   M карта   •   B улучшения")
    save_world()

func near_node():
    return abs(px-wx(region)-130)<56 and abs(py-wy(region)-462)<24

func same_ids(a,b):
    if a.size()!=b.size():
        return false
    for i in range(a.size()):
        if a[i]!=b[i]:
            return false
    return true

func stream_chunks():
    var ids = nearby_chunks(px,py)
    if same_ids(ids,active_chunks):
        return
    active_chunks = ids
    var prev_foes = foes
    foes = []
    tiles = []
    gems = []
    springs = []
    caches = []
    vents = []
    for i in ids:
        var x = wx(i)
        var y = wy(i)
        for k in range(4):
            tiles.append([x+k*320,y+462,320])
        for j in range(ledges[i].size()):
            var p = ledges[i][j]
            var t = [x+p[0],y+p[1],p[2]]
            tiles.append(t)
            var uid = i*100+j
            if j%2==0 and depleted.find(uid)<0:
                gems.append([t[0]+p[2]*0.5,t[1]-23,uid])
            if j==4 and depleted.find(uid+50)<0:
                caches.append([t[0]+22,t[1]-15,1,uid+50])
            if j%3==1 and slain.find(uid)<0:
                var exists = false
                for e in prev_foes:
                    if e.k!=3 and e.uid==uid:
                        foes.append(e)
                        exists = true
                if not exists:
                    spawn((i+int(j/3))%3,t)
                    foes[foes.size()-1].uid = uid
        tiles.append([x+secret_x[i]-60,y+119,120])
        if slain.find(i*100+80)<0:
            var reused = false
            for e in prev_foes:
                if e.k!=3 and e.uid==i*100+80:
                    foes.append(e)
                    reused = true
            if not reused:
                spawn(i%3,[x+600,y+462,132])
                foes[foes.size()-1].uid = i*100+80
    for e in prev_foes:
        if e.k==3:
            foes.append(e)

var destination = 0
var gene_titles = ["Второй прыжок","Рывок","Регенерация","Фильтр","Термозащита","Биосвет","Иммунитет"]
var map_titles = ["Поверхность","Лаборатория","Биосектор","Коллекторы","Реактор","Бездны","Ядро"]

func can_double():
    if roaming:
        return genes.find(0)>=0
    return zone>0 or room>=5 or (expedition and furthest_x>=500)

func can_dash():
    if roaming:
        return genes.find(1)>=0
    return zone>1 or (zone==1 and room>=5) or (expedition and (zone>0 or furthest_x>=1500))

func network_map():
    stage_frame(22,25,596,310,"Сеть узлов","map")
    for i in range(coords.size()):
        var x = 116+136*coords[i][0]
        var y = 125+61*coords[i][1]
        var edge = "294252"
        if discovered.find(i)>=0:
            edge = aqua
        if destination==i:
            edge = gold
        if region_at(wx(i)+chunk_w,wy(i))>=0:
            box(x+62,y,12,2,edge)
        if region_at(wx(i),wy(i)+chunk_h)>=0:
            box(x,y+21,2,19,edge)
        plate(x-62,y-22,124,44,"0b1c2a",edge)
        label_at(x,y-3,map_titles[i],edge,12)
        var status = "Нет связи"
        if discovered.find(i)>=0:
            status = "Перенос"
        if i==region:
            status = "Вы здесь"
        label_at(x,y+13,status,ui_muted,10)
        if genes.find(i)>=0:
            fleck(x+52,y+13,3,gold)
    label_at(320,238,region_names[destination]+"   /   "+gene_titles[destination],gold,13)
    label_at(320,260,"Стрелки и Enter или клик по узлу   •   M закрыть",ui_muted,11)
    button(0,"Назад")

func evolve(i):
    if genes.find(i)<0:
        genes.append(i)
        flourish = 50
        hp = 7
        energy = 100
        cloud(px,py-15,gold,32)
        tone(970,0.32)
        save_world()
        tell("Мутация   •   "+gene_titles[i])

func world_tick():
    if vault:
        vault_tick()
        return
    if genes.find(2)>=0 and age%600==0 and hurt<=0:
        hp = min(7,hp+1)
        feeding = 22
    if region<4:
        var gene = ledges[region][2]
        if abs(px-wx(region)-gene[0]-36)<30 and abs(py-wy(region)-gene[1])<38:
            evolve(region)
    var next = region_at(px,py)
    if next>=0 and next!=region:
        region = next
        zone = region%3
        tell(region_names[region])
    if near_node() and anchor!=region:
        anchor = region
        if discovered.find(region)<0:
            discovered.append(region)
        hp = 7
        save_world()
        tell("Узел синхронизирован • M карта")
    stream_chunks()
    var local = px-wx(region)
    if region>=4 and genes.find(region)<0 and not boss and local>=560:
        boss = true
        shots = []
        age = 0
        spawn(3,[wx(region)+790,wy(region)+440,120])
        var guardian = foes[foes.size()-1]
        guardian.x = wx(region)+935
        guardian.y = wy(region)+327
        guardian.ox = guardian.x
        guardian.oy = guardian.y
        guardian.base = guardian.y
        guardian.home = guardian.x
        guardian.cool = 80
        guardian.hp = 16+(region-4)*4
        tell(guardian_name()+"   •   F отражает снаряды")
    if region==5:
        vy = min(vy,5.5)
    if region==2 and local>730 and local<825 and vy<0 and tap("jump"):
        vy = -12
    if region==3 and genes.find(3)>=0:
        energy = min(100,energy+0.22)
    if region==0 and local>700 and local<780 and not ground:
        vy -= 0.26
    if region==1 and local>800 and local<914 and ground:
        energy = min(100,energy+1.3)
    if region==4 and local>300 and local<400:
        vy -= 0.29
    if region==6 and phase>1:
        energy = min(100,energy+0.08)
    if abs(local-hazards[region])<42 and py>wy(region)+437 and burst<=0 and danger(region):
        damage(false)

func world_art():
    if vault:
        vault_art()
        return
    for i in active_chunks:
        if i<4 and genes.find(i)<0:
            var gene = ledges[i][2]
            var gx = wx(i)+gene[0]+36
            var gy = wy(i)+gene[1]-24
            if visible_x(gx,80):
                halo(gx,gy,32,gold)
                for n in range(8):
                    var dx = sin(clock_fx*0.06+n*0.72)*7
                    disc(gx+dx,gy+n*3-11,2,gold)
                    disc(gx-dx,gy+n*3-11,2,aqua)
                label_at(gx,gy-21,gene_titles[i],milk,10)
        var x = wx(i)+130
        var y = wy(i)+462
        if visible_x(x,140):
            halo(x,y-30,45,aqua)
            disc(x,y-29,15,"126376")
            disc(x,y-29,8+sin(clock_fx*0.09)*2,aqua)
            var hint = "B • Узел"
            if i<3:
                hint = "S ↓   /   B"
            elif i<6:
                hint = "W ↑   /   B"
            label_at(x,y-57,hint,milk,11)
        draw_landmarks(i)

var pose = "idle"
var pose_age = 0
var pose_squash = 0.0
var pose_lean = 0.0
var impact = 0
var rebirth = 0
var feeding = 0
var flourish = 0
var charging = 0
var heavy = false
var sequence_step = 0
var shell_atlas = []

func cache_shell():
    for j in range(12):
        var row = hero_shell[j]
        var end = 0
        for i in range(15):
            if i<end:
                continue
            var v = "abcdef".find(row[i])
            if v>=0:
                end = i+1
                for n in range(i+1,15):
                    if row[n]!=row[i]:
                        break
                    end += 1
                shell_atlas.append([i,j,end-i,v])

func animate_cell(was_grounded,fall_speed,facing_before):
    impact = max(0,impact-1)
    rebirth = max(0,rebirth-1)
    feeding = max(0,feeding-1)
    flourish = max(0,flourish-1)
    var state = "idle"
    var deform = 0.0
    var lean = 0.0
    if impact>0:
        state = "stun"
        deform = min(0.37,impact*0.028)
        lean = -face*impact*0.12
    elif rebirth>16:
        state = "spawn"
        deform = (rebirth-16)*0.023
    elif burst>0:
        state = "dodge"
        lean = face*1.6
    elif parry>0:
        state = "guard"
        deform = 0.11
    elif swing>0:
        state = "strike"
        lean = slash_x*1.4
        deform = -0.07+slash_y*0.1
        if heavy:
            state = "heavy"
            lean *= 1.6
        elif not ground:
            state = "air"
        elif abs(vx)>2:
            state = "lunge"
        if swing<7:
            state = "recover"
            lean *= swing/7.0
    elif charging>0:
        state = "charge"
        deform = 0.15+sin(age*0.43)*0.06
    elif not ground:
        state = "fall"
        if vy<0:
            state = "jump"
            if jumps==2:
                state = "double"
                lean = sin(vy*0.85)*1.5
            deform = -0.1
            if was_grounded:
                state = "push"
                deform = 0.32
    elif not was_grounded:
        state = "land"
        if fall_speed>7:
            state = "slam"
            deform = 0.26
            cloud(px,py,aqua,6)
    elif down("down"):
        state = "crouch"
        deform = 0.37
        if abs(vx)>2:
            state = "slide"
            lean = face*1.8
    elif facing_before!=face or vx*face<0:
        state = "turn"
        lean = -2*face
    elif abs(vx)>0.1:
        state = "walk"
        if not down("left") and not down("right"):
            state = "brake"
            lean = -face*1.6
        elif abs(vx)<1.5:
            state = "start"
            lean = face*1.6
        elif abs(vx)>3:
            state = "run"
    if state!=pose:
        pose = state
        pose_age = 0
    pose_age += 1
    pose_lean += (lean-pose_lean)*0.42
    pose_squash += (deform-pose_squash)*0.57

var lift_to = -1
var secret_x = [627,1090,672,585,630,550,675]
var hazards = [910,547,688,820,517,1155,427]
var relics = ["Чёрный ящик","Журнал смены","Генная проба","Старая помпа","Пусковой код","Эхо зонда","Ключ хозяина"]
var hues = ["c7baff","64efff","ff769c","b1eb69","ff9955","8988ff","ff497f"]

func accessible(i):
    if i==2:
        return can_dash()
    if i==4:
        return genes.find(3)>=0
    if i==5:
        return genes.find(4)>=0
    if i==6:
        return genes.find(5)>=0 and genes.find(2)>=0 and can_double()
    return true

func gate_note(i):
    return ["","","Нужен рывок из лаборатории","","Нужен фильтр из коллекторов","Победите стража реактора","Нужны биосвет, регенерация и второй прыжок"][i]

func ride_lift():
    var target = wy(lift_to)+462
    py = move_toward(py,target,7)
    stream_chunks()
    if py==target:
        ground = true
        lift_to = -1
        world_tick()
        hurt = 54

func danger(i):
    if (i==3 and genes.find(3)>=0) or (i==4 and genes.find(4)>=0):
        return false
    return i==3 or (age+i*27)%150>85

func draw_landmarks(i):
    var x = wx(i)
    var y = wy(i)
    var c = hues[i]
    var hx = x+hazards[i]
    if visible_x(hx,70):
        box(hx-46,y+457,92,5,"562745")
        var tint = c
        if danger(i):
            tint = red
        for n in range(13):
            var h = 3+sin(clock_fx*0.12+n)*2+int(danger(i))*15
            box(hx-45+n*7,y+462-h,6,h,tint)
        if danger(i):
            halo(hx,y+454,42,red)
    var sx = x+secret_x[i]
    if visible_x(sx,70):
        plate(sx-59,y+49,118,69,"090e20",c)
        for n in range(12):
            box(sx-56+n*10,y+52,6,63,c+"42")
        fleck(sx,y+90,5,gold)
        if i==region and at_secret():
            label_at(sx,y+77,"W • Войти",milk,11)
    if boss and i==region:
        for edge in [x+522,x+1268]:
            box(edge-4,y,8,462,"ff426588")
            for n in range(30):
                disc(edge+sin(n+clock_fx*0.13)*4,y+12+n*15,3,red)
    if visible_x(x+343,143):
        box(x+342,y+416,3,46,c)
        plate(x+223,y+381,240,37,"061728",c)
        label_at(x+343,y+395,records[i],milk,10)
        label_at(x+343,y+410,clues[i],c,10)
    var east = region_at(x+chunk_w,y)
    if east<0 or not accessible(east):
        if visible_x(x+chunk_w,100):
            box(x+chunk_w-5,y,6,462,c+"90")
            for n in range(14):
                disc(x+chunk_w-3,y+26+n*32,4,c)
            if east>=0:
                label_at(x+chunk_w-140,y+410,gate_note(east),milk,10)

func architecture():
    var c = hues[region]
    var tm = clock_fx*0.025
    for j in range(7):
        var x = j*118-int(camera_x*0.24)%118
        var y = 172+sin(j*3.4)*65-int(camera_y*0.12)%70
        if region==0:
            box(x, y,79,360,"14192e")
            box(x+17,y-47,3,50,c+"55")
            for k in range(4):
                box(x+8+k*17,y+12,9,21,c+"32")
        elif region==1:
            box(x+7,0,38,360,"031524")
            box(x+12,0,28,360,c+"2a")
            disc(x+24,y+sin(tm+j)*29,11,c+"75")
            box(x, y+51,54,10,"12394a")
        elif region==2 or region==3:
            box(x,266,118,94,c+"15")
            for k in range(11):
                disc(x+sin(tm+k*0.35)*9,320-k*14,13-k,"0b1425")
                disc(x+sin(tm+k*0.35)*9,318-k*14,11-k,c+"42")
            disc(x+sin(tm+3.5)*9,181,9+sin(tm+j)*3,c+"85")
            if region==3:
                box(x,264+sin(j+tm)*3,118,3,c+"55")
        elif region==4:
            disc(x,y,46,"251728")
            for k in range(10):
                var a = tm+k*0.6283
                disc(x+cos(a)*42,y+sin(a)*42,8,c+"55")
            disc(x,y,28,c+"52")
            disc(x,y,19,"1a1628")
        elif region==5:
            for k in range(9):
                box(x+k*5,0,6,y-k*9,"090c24")
            fleck(x,y+sin(tm+j)*17,4,c)
        else:
            for k in range(12):
                var a = k*0.524+tm
                var radius = 37+sin(tm*3)*6
                disc(x+cos(a)*radius,y+sin(a)*radius,6,c+"52")

var records = ["Лог 01 • Последний сигнал снаружи","Лог 02 • CELL выращена из OMEGA","Лог 03 • Штамм помнит хозяина","Лог 04 • Стоки несут споры к реактору","Лог 05 • Жар запечатал нижний шлюз","Лог 06 • В темноте слышен пульс","Лог 07 • Разорвите петлю заражения"]
var clues = ["Ген наверху • S у узла ведёт вниз","Найдите рывок на левой башне","Ищите регенерацию среди спор","Фильтр на третьем уступе","Прыгайте через волну по полу","Смотрите вверх перед залпом","Зажмите E и отпустите для удара"]

func guardian_name():
    if roaming and region==4:
        return "ГЕЛИОС"
    if roaming and region==5:
        return "МЕДУЗА"
    return "OMEGA"

var vault = false
var vault_routes = [[400,515,640,760,868],[440,555,656,540,406],[390,512,620,718,605],[435,529,417,537,683],[450,593,714,810,692],[429,565,708,592,464],[461,576,707,820,705]]

func at_secret():
    return abs(px-wx(region)-secret_x[region])<56 and abs(py-wy(region)-119)<20

func toggle_vault():
    vault = not vault
    shots = []
    pulse_shots = []
    trail = []
    vx = 0
    vy = 0
    ground = true
    burst = 0
    hurt = 40
    active_chunks = []
    if vault:
        tiles = []
        foes = []
        gems = []
        caches = []
        px = wx(region)+348
        py = wy(region)+462
        tiles.append([wx(region)+300,py,320])
        tiles.append([wx(region)+620,py,320])
        for j in range(5):
            tiles.append([wx(region)+vault_routes[region][j]-49,py-63*(j+1),98])
        tell("Скрытый архив   •   Доберитесь до реликвии   •   W выход")
    else:
        px = wx(region)+secret_x[region]
        py = wy(region)+119
        stream_chunks()
    prev_x = px
    prev_y = py
    tone(536,0.2)

func vault_tick():
    if abs(px-wx(region)-vault_routes[region][4])<42 and abs(py-wy(region)-147)<25 and depleted.find(region*100+92)<0:
        depleted.append(region*100+92)
        cells += 9
        cloud(px,py-15,gold,22)
        save_world()
        tell(relics[region]+"  +9 молекул   •   W выход")

func vault_art():
    var x = wx(region)
    var y = wy(region)
    var c = hues[region]
    for side in [302,939]:
        box(x+side,y,7,462,c)
        for k in range(14):
            box(x+side-6,y+k*33,18,8,"254559")
    for j in range(5):
        var tx = x+vault_routes[region][j]
        var ty = y+399-63*j
        box(tx-49,ty-3,98,3,c)
        if j==4 and depleted.find(region*100+92)<0:
            halo(tx,ty-28,28,gold)
            fleck(tx,ty-28+sin(clock_fx*0.07)*5,10,gold)
            label_at(tx,ty-54,relics[region],milk,12)
    label_at(x+370,y+419,"W • Выйти",milk,11)
