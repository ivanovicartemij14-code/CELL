extends Node2D

var keys = {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],"hit":[KEY_J],"eat":[KEY_K],"dash":[KEY_SHIFT],"esc":[KEY_ESCAPE],"book":[KEY_TAB],"full":[KEY_F11],"ok":[KEY_ENTER,KEY_KP_ENTER],"shoot":[KEY_Q],"shop":[KEY_B]}
var pressed = {}
var held = {}
var bank = {}
var save_path = "user://cell01.save"
var testing = false
var mouse_held = {}
var mouse_buttons = {}

func _ready():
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

func persist(a):
    var f = FileAccess.open(save_path,FileAccess.WRITE)
    if f:
        f.store_var(a)
        f.close()
        return true
    return false

func _input(event):
    if event is InputEventMouseMotion:
        pointer_move(event.position.x,event.position.y)
    if event is InputEventMouseButton:
        var button = event.button_index
        if button==MOUSE_BUTTON_XBUTTON1:
            button = 5
        elif button==MOUSE_BUTTON_WHEEL_UP or button==MOUSE_BUTTON_WHEEL_DOWN:
            button = 4
        elif button>=4:
            return
        if event.pressed:
            var action = pointer_click(button,event.position.x,event.position.y)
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
    draw_polyline(PackedVector2Array(points),Color(c),width,false)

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
    var player = AudioStreamPlayer.new()
    add_child(player)
    player.volume_db = linear_to_db(volume*0.16)
    player.stream = bank[key]
    player.finished.connect(player.queue_free)
    player.play()

func _exit_tree():
    for child in get_children():
        if child is AudioStreamPlayer:
            child.stop()
            child.stream = null
    bank.clear()

func box(x,y,w,h,c):
    draw_rect(Rect2(floor(x-draw_offset),floor(y),ceil(w),ceil(h)),Color(c))

func disc(x,y,r,c):
    draw_circle(Vector2(floor(x-draw_offset),floor(y)),max(1.0,floor(r)),Color(c))

func label_at(x,y,s,c,n):
    draw_string(ThemeDB.fallback_font,Vector2(x-draw_offset-320,y),s,HORIZONTAL_ALIGNMENT_CENTER,640,n,Color(c))

func _physics_process(_dt):
    if not testing:
        motion_step()
        pressed.clear()

func _process(_delta):
    if not testing:
        queue_redraw()

func _draw():
    interpolate_frame(Engine.get_physics_interpolation_fraction())
    render_game()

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
    return expedition and checkpoint_id<stations.size() and abs(px-stations[checkpoint_id])<75 and py>=249 and not boss

func set_sector():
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
        age = 0
        shots = []
        spawn(3,[arena_x+230,285,240])
        tell("Ядро OMEGA • Рывок, выстрел и ближний бой")
    if zone<2 and px>=zone_length-32 and py>=230:
        zone += 1
        checkpoint_id = 0
        start_expedition()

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
    swing = 0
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
    trail = []
    gems = []
    tiles = []
    springs = []
    vents = []
    caches = []
    locks = []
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
        var x_positions = [84,164,246,326,422]
        for j in range(5):
            var x = start+x_positions[j]+((run_seed+part*11+j*7)%13)-6
            var y = profile[j]
            var platform = [x,y,72+(part*17+j*9+zone*7)%26]
            tiles.append(platform)
            if j%2==0:
                gems.append([x+platform[2]*0.5,y-25])
            if (part>0 or zone>0) and (j==0 or j==3):
                spawn((zone+part+j+run_seed%3)%3,platform)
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
        tone(155,0.12)
        return
    if cells<cost:
        tone(155,0.12)
        return
    cells -= cost
    if choice==0:
        pulse_rank += 1
    else:
        sprint_rank += 1
    checkpoint()
    tone(920,0.18)

func launch_pulse():
    var cost = 13-pulse_rank*2
    if pulse_cd>0 or energy<cost:
        return
    energy -= cost
    pulse_cd = 19-pulse_rank*2
    pulse_shots.append([px+face*13,py-15,face*10.0,41])
    cloud(px+face*15,py-15,"9adbff",5)
    tone(475,0.09)

func update_pulses():
    for i in range(pulse_shots.size()-1,-1,-1):
        var pulse = pulse_shots[i]
        pulse[0] += pulse[2]
        pulse[3] -= 1
        for e in foes:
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
        if c[2]==1 and abs(px-c[0])<32 and abs(py-12-c[1])<36 and swing>=11:
            c[2] = 0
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
        var relay_hit = swing>=11 and abs(px-lock[1])<42 and abs(py-13-lock[2])<33
        if guards==0 or relay_hit:
            lock[3] = 0
            cells += 3
            cloud(lock[1],lock[2],aqua,19)
            tell("Барьер открыт • +3 молекулы")
            tone(975,0.17)
        elif duration<=0 and abs(px-lock[0])<35:
            tell("Убери двух стражей или разбей верхнее реле")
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

func pointer_move(x,y):
    mouse_x = x
    var menu_x = 320
    if mode=="menu":
        menu_x = 192
    if y>=160 and abs(x-menu_x)<=104:
        var row = int((y-160)/31)
        if row<options().size() and y-160-row*31<27:
            choice = row
            return true
    return false

func pointer_click(button,x,y):
    var on_menu = pointer_move(x,y)
    if mode=="play":
        if button==1:
            if expedition and x>=530 and x<575 and y>=0 and y<=44:
                pressed["shop"] = true
            elif x>=604 and y>=0 and y<=44:
                pressed["esc"] = true
            elif ((expedition and x>=576) or (not expedition and x>=552)) and x<604 and y>=0 and y<=44:
                pressed["book"] = true
            else:
                return "mouse_hit"
        elif button==2:
            if expedition:
                var has_target = false
                for e in foes:
                    if e.k!=3 and e.hp==1 and abs(e.x-px)<61 and abs(e.y-py+12)<48:
                        has_target = true
                if not has_target:
                    return "shoot"
            return "eat"
        elif button==3 or button==4:
            return "dash"
        elif button==5:
            return "jump"
    elif button==1 and (on_menu or mode=="dead" or mode=="win" or mode=="atlas"):
        pressed["ok"] = true
    return ""

func tell(s):
    message = s
    duration = 215

func cloud(x,y,c,n):
    for i in range(min(n,max(0,160-sparks.size()))):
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
    swing = 0
    hurt = 0
    tiles = [[0,285,143],[500,285,140]]
    foes = []
    shots = []
    sparks = []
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
        chain = 0
        hurt = 68
        tone(108,0.25)
        cloud(px,py-10,"ff5079",16)
        if hp <= 0:
            mode = "dead"
            death = 0
            lost += 1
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
    cells += 1
    energy = min(100.0,energy+12)
    if not expedition and cells%8 == 0:
        hp = min(7,hp+1)
    tone(986,0.1)

func fire(e,a,s):
    shots.append([e.x,e.y,cos(a)*s,sin(a)*s])

func combat():
    var eat = tap("eat")
    if (down("hit") or down("mouse_hit") or tap("mouse_hit")) and swing <= 0 and burst <= 0:
        if (down("mouse_hit") or tap("mouse_hit")) and abs(mouse_x+camera_x-px)>4:
            face = 1
            if mouse_x+camera_x<px:
                face = -1
        swing = 21
        if expedition:
            swing = 18
        tone(216,0.09)
    for i in range(foes.size()-1,-1,-1):
        var e = foes[i]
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
        var dx = e.x-px
        var dy = e.y-py+12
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
                e.cool = 111-17*phase
                if phase > 1:
                    for j in range(phase*3):
                        fire(e,age*0.05+j*6.283185/(phase*3),1.45)
                if phase == 3 and (not expedition or age%3==0):
                    gems.append([e.x,265])
        var extra = 0
        if e.k == 3:
            extra = 20
        if eat and e.hp == 1 and e.k != 3 and abs(dx)<61 and abs(dy)<48:
            hp = min(7,hp+2)
            energy = 100.0
            hurt = 40
            e.hp = 0
            eat = false
            cloud(e.x,e.y,"83ffe5",20)
        elif swing >= 14-3*int(expedition) and e.flash <= 0 and abs(dx)<51+extra and dx*face > -17-extra and abs(dy)<35+extra:
            e.hp -= 1
            if e.k==3 and (e.hp==16 or e.hp==8):
                hp = min(7,hp+3)
                shots = []
                cloud(px,py-12,aqua,20)
                tell("Оболочка сброшена • Восстановлено 3 HP")
            e.flash = 13
            energy = min(100.0,energy+6)
            cloud(e.x,e.y,"ff98a0",8)
            tone(332,0.08)
        if e.hp <= 0:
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
        if run_seed>0 and swing>=14-3*int(expedition) and abs(shot_dx)<54 and shot_dx*face>=0 and abs(b[1]-py+13)<30:
            shots.remove_at(i)
            energy = min(100.0,energy+5)
            cloud(b[0],b[1],aqua,6)
            tone(880,0.07)
        elif abs(b[0]-px)<11 and abs(b[1]-py+12)<14 and burst <= 0:
            damage(false)
            shots.remove_at(i)
        elif abs(b[0]-px)>720 or b[0]<0 or (not expedition and b[0]>640) or b[1]<0 or b[1]>360:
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
        if buffer>0 and (grace>0 or (jumps<2 and (zone>0 or room>=5 or (expedition and furthest_x>=500)))):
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
        if tap("dash") and delay<=0 and energy>=25 and (zone>1 or (zone==1 and room>=5) or (expedition and (zone>0 or furthest_x>=1500))):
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
        for lock in locks:
            if lock[3]==1 and px<=lock[0]-12 and next_x>lock[0]-12:
                next_x = lock[0]-12
                vx = 0
        px = next_x
        if boss:
            px = max(px,arena_x+12)
    else:
        px = clamp(px+vx,10,627)
    var old = py
    py += vy
    ground = false
    for t in tiles:
        if px>=t[0]-5 and px<=t[0]+t[2]+5 and old<=t[1] and py>=t[1] and vy>=0:
            py = t[1]
            vy = 0
            ground = true
            lastx = clamp(px,t[0]+9,t[0]+t[2]-9)
            lasty = py
    if py>350:
        damage(true)
        return
    for i in range(gems.size()-1,-1,-1):
        var g = gems[i]
        if abs(px-g[0])<17 and abs(py-12-g[1])<24:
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

func options():
    if mode == "menu":
        if saved.size()>0:
            return ["Продолжить","Новая игра","Настройки","Атлас"]
        return ["Новая игра","Настройки","Атлас"]
    if mode == "pause":
        return ["Вернуться","Настройки","Атлас","В главное меню"]
    if mode == "settings":
        return ["Звук   "+str(volume)+" / 5","Эффекты   "+["низкие","высокие"][detail],"Сменить режим экрана","Назад"]
    if mode == "shop":
        var pulse_label = "Импульс   "+str(pulse_rank)+"/2   •   "+str(8+pulse_rank*6)+" ◆"
        var move_label = "Подвижность   "+str(sprint_rank)+"/2   •   "+str(10+sprint_rank*6)+" ◆"
        if pulse_rank==2:
            pulse_label = "Импульс   •   Макс."
        if sprint_rank==2:
            move_label = "Подвижность   •   Макс."
        return [pulse_label,move_label,"Вернуться"]
    if mode == "confirm":
        return ["Отмена","Начать заново"]
    return []

func switch_to(s):
    mode = s
    choice = 0

func update_game():
    tick += 1
    if tap("full"):
        screen()
    if tick%18 == 1 and mode != "pause":
        var beat = int((tick-1)/18)%32
        var root_note = [110.0,82.407,130.81,98.0][int(beat/8)]
        if beat%4 == 0:
            tone(root_note,1.14)
        if beat%2 == 0 or boss:
            tone(root_note*[2,3,4,6,4,3,4.7568,3][beat%8],0.48)
    if mode=="play" or mode=="dead":
        for i in range(sparks.size()-1,-1,-1):
            var p = sparks[i]
            p[0] += p[2]
            p[1] += p[3]
            p[3] += 0.06
            p[4] -= 1
            if p[4]<=0:
                sparks.remove_at(i)
    if mode=="play":
        if tap("shop"):
            open_shop()
        elif tap("esc"):
            switch_to("pause")
        elif tap("book"):
            prior = "play"
            switch_to("atlas")
        else:
            play()
        return
    if mode=="dead":
        death += 1
        if death>28 and tap("ok"):
            resume_run()
        return
    if mode=="win":
        if tap("ok"):
            switch_to("menu")
        return
    if mode=="atlas":
        if tap("esc") or tap("book") or tap("ok"):
            switch_to(prior)
        return
    if tap("esc"):
        if mode=="pause" or mode=="shop":
            switch_to("play")
        elif mode=="settings":
            switch_to(prior)
        else:
            switch_to("menu")
        return
    var items = options()
    if tap("up"):
        choice = (choice+items.size()-1)%items.size()
    if tap("down"):
        choice = (choice+1)%items.size()
    if tap("ok"):
        var item = items[choice]
        tone(660,0.12)
        if mode=="shop":
            buy_upgrade()
        elif mode=="settings":
            if choice==0:
                volume = (volume+1)%6
            elif choice==1:
                detail = 1-detail
            elif choice==2:
                screen()
            else:
                switch_to(prior)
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
            prior = mode
            switch_to("atlas")
        elif item=="Настройки":
            prior = mode
            switch_to("settings")
        else:
            switch_to("menu")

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
    prev_x = px
    prev_y = py
    for e in foes:
        e.ox = e.x
        e.oy = e.y
    update_game()
    if old_room!=room or old_zone!=zone or old_mode!=mode or abs(px-prev_x)>14 or abs(py-prev_y)>16:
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
    camera_x = 0.0
    if expedition and mode!="menu":
        camera_x = clamp(draw_x-280.0,0.0,zone_length-640.0)

func fleck(x,y,r,c):
    box(x-r,y,r*2+1,1,c)
    box(x,y-r,1,r*2+1,c)
    box(x-1,y-1,3,3,c)

func halo(x,y,r,c):
    if detail>0:
        for i in range(1,5):
            disc(x,y,r*i/4.0,c+"10")
    disc(x,y,r*0.34,c+"18")

func backdrop():
    var sky = ["150f29","051729","190d24"][zone]
    var tone_mid = ["68204b","095062","781936"][zone]
    var lit = ["ff846f","5cffdc","ff435c"][zone]
    var shadow = ["130f23","041429","130b1b"][zone]
    var shift = (draw_x-int(draw_x/840)*840)*0.09
    var tm = clock_fx*0.012
    box(0,0,640,360,sky)
    for i in range(10):
        disc(365-shift,95,395-i*34,tone_mid+"32")
    for j in range(8):
        var x = (113*j+room*51+808-int(shift))%800-72
        var y = (j*131+zone*17)%260+30
        var r = 30+(j*31)%53
        disc(x,y,r,lit+"13")
        disc(x+2,y+3,r-3,shadow+"b0")
        disc(x+6,y-2,r-9,tone_mid+"51")
        disc(x+11,y-6,r*0.39,shadow+"68")
        if detail>0:
            for n in range(12):
                var a = j+n*2.4+tm*0.09
                disc(x+cos(a)*r*0.81,y+sin(a)*r*0.81,1+n%4,lit+"23")
    for j in range(5):
        var seed = room*17+j*97
        var points = []
        for i in range(-14,177,4):
            var x = i*4-shift*1.6+43
            var y = j*85+23*sin(i*0.07+seed)+16*sin(i*0.031+tm*0.2+j)
            points.append(point(x,y))
            if detail>0 and i%28==2:
                disc(x,y+3,2,lit+"39")
        ribbon(points,12,shadow+"a8")
        ribbon(points,2,lit+"39")
    for i in range(27+detail*39):
        var x = (i*107+810-draw_x*0.24+clock_fx*(0.11+0.07*(i%4))) 
        x -= int(x/730)*730+40
        var y = (i*83+zone*13)%335+sin(tm+i)*12
        if i%8==0:
            disc(x,y,10,tone_mid)
            disc(x-1,y-2,8,lit+"60")
            disc(x+1,y-1,6,shadow+"ae")
            box(x-5,y-8,6,2,lit+"99")
        else:
            box(x,y,1+i%2,1+i%2,lit+"9a")
    for i in range(44):
        var x = i*16-14
        var h = 22+sin(i*0.71)*10+cos(i*0.35)*8
        disc(x,363-h*0.4,h,tone_mid)
        disc(x,367-h*0.4,h,shadow)
        if detail>0:
            var stem = [point(x,352-h*1.26),point(x+sin(i+tm)*3,346-h*1.26),point(x+sin(i+2.1+tm)*3,340-h*1.26)]
            ribbon(stem,2,tone_mid)
            disc(x+sin(i+2.1+tm)*3,340-h*1.26,2,lit+"88")
        var cap = 9+sin(i*0.4+room)*8
        disc(x,20,cap+6,shadow)

func tissue(t):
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
    for j in range(12):
        var row = hero_shell[j]
        for i in range(15):
            var v = "abcdef".find(row[i])
            if v>=0:
                var ax = hx+(i-7)*sx+(5-j)*tilt*0.26
                var ay = hy+(j-6)*sy
                box(ax-sx*0.5,ay,sx,sy,colors[v])
    var blink = 2.25
    if int(tm+75)%209<6:
        blink = 0.65
    for side in range(-1,2,2):
        var eye_x = hx+(side*2.2+0.46*f)*sx
        box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),1.35*s,blink*sy,aqua)
        box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),s,s*0.72,milk)
    if swing>=10-3*int(expedition) and s==2:
        var prog = clamp((21-3*int(expedition)-swing+blend)/12.0,0.0,1.0)
        var arc = -1.52+prog*3.35
        for i in range(27):
            var a = arc-i*0.064
            var radius = 47-i*0.45
            var ax = hx+face*cos(a)*radius
            var ay = hy+sin(a)*radius*0.72
            disc(ax,ay,5-i*0.16,"51e9ee66")
            disc(ax,ay,3-i*0.09,milk)
            if i==0:
                fleck(ax,ay,6,milk)

func creature(e):
    var x = e.ox+(e.x-e.ox)*blend
    var y = e.oy+(e.y-e.oy)*blend
    var tm = clock_fx+e.home
    var c = [red,"60bdff","cf7aff","ff365c"][e.k]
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
        for i in range(12):
            var a = i*0.523599+tm*0.011*phase
            for j in range(8):
                var b = a+sin(tm*0.071+i+j*0.45)*j*0.029
                var d = 22+j*3+sin(tm*0.056+i)*3
                var tx = x+cos(b)*d
                var ty = y+sin(b)*d
                disc(tx,ty,7-j*0.72,dark)
                disc(tx,ty-1,5.3-j*0.57,c)
                if j==7:
                    disc(tx,ty,2,gold)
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
        box(draw_offset+195,55,252,4,"441931")
        box(draw_offset+195,55,max(0,e.hp)*10.5,4,red)
        label_at(draw_offset+320,51,"OMEGA   /   ФАЗА "+str(phase),milk,10)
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
    if not boss and visible_x(zone_length-30,44):
        halo(zone_length-30,257,36,aqua)
        label_at(zone_length-30,258,">",milk,20)
    for p in pulse_shots:
        if visible_x(p[0],22):
            var direction = p[2]/10.0
            halo(p[0],p[1],16,"74e9ff")
            box(p[0]-6-direction*6,p[1]-1,13,3,"74e9ff88")
            box(p[0]-4,p[1]-2,9,5,aqua)
            box(p[0],p[1]-2,4,4,milk)

func hud_expedition():
    box(0,0,640,45,ink+"f5")
    box(0,44,640,1,"2b4a63")
    for k in range(7):
        var x = 14+k*16
        var c = "263348"
        if hp>k:
            c = "ff5b83"
        box(x,10,12,8,c)
        box(x+1,9,10,1,c)
        box(x+2,18,8,2,c)
        box(x+2,11,7,1,milk+"69")
    box(14,28,124,5,"293853")
    box(14,28,energy*1.24,5,aqua)
    label_at(153,34,"ATP",aqua,9)
    label_at(321,16,level_names[zone]+"   /   "+sector_names[zone][sector],milk,12)
    box(204,24,234,3,"294056")
    box(204,24,234*px/zone_length,3,aqua)
    for x in stations:
        var marker = 204+234*x/zone_length
        box(marker,22,2,7,milk)
    if chain>1 and combo_time>0:
        label_at(321,41,"СЕРИЯ ×"+str(chain),gold,10)
    label_at(495,24,"◆ "+str(cells),gold,13)
    var shop_color = "273149"
    if station_near():
        shop_color = "167083"
    box(530,7,44,27,shop_color)
    label_at(552,24,"УЗЕЛ",milk,10)
    box(577,7,24,27,"164052")
    label_at(589,24,"T",aqua,13)
    box(605,7,27,27,"164052")
    label_at(618,24,"Ⅱ",aqua,14)
    if duration>0:
        box(41,310,558,28,ink+"f1")
        box(41,310,3,28,aqua)
        label_at(320,329,message,milk,12)

func draw_shop():
    box(178,72,284,256,"101d32")
    box(178,72,284,2,aqua)
    label_at(320,108,"УЗЕЛ ВОССТАНОВЛЕНИЯ",milk,19)
    label_at(320,139,"ДОСТУПНО    ◆ "+str(cells),gold,13)
    var rows = options()
    for i in range(rows.size()):
        var c = "273149"
        if choice==i:
            c = "166178"
        box(216,160+i*31,208,27,c)
        label_at(320,178+i*31,rows[i],milk,12)
    label_at(320,272,"Импульс снижает расход ATP. II ранг даёт +1 урон.",aqua,10)
    label_at(320,291,"Подвижность ускоряет бег и перезарядку рывка.",aqua,10)
    label_at(320,313,"Мышь или Enter   •   Esc закрыть",milk,10)

func world():
    draw_offset = camera_x
    for t in tiles:
        if visible_x(t[0]+t[2]*0.5,t[2]*0.5+16):
            tissue(t)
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
        box(p[0]-p[2]*(1-blend),p[1]-p[3]*(1-blend),2,2,p[5])
    draw_offset = 0.0
    if expedition:
        hud_expedition()
        return
    box(0,0,640,31,ink+"dd")
    for i in range(7):
        var c = "45314c"
        if hp>i:
            c = red
        var x = 17+13*i
        box(x-4,7,9,5,c)
        box(x-3,6,3,1,c)
        box(x+1,6,3,1,c)
        box(x-3,12,7,1,c)
        box(x-2,13,5,1,c)
        box(x-1,14,3,1,c)
        box(x-3,7,2,2,"ffffff99")
    box(12,20,100,4,"2d3852")
    box(12,20,energy,4,aqua)
    for i in range(1,4):
        box(12+25*i,20,1,4,ink)
    label_at(133,26,"ATP",aqua,9)
    label_at(320,20,str(zone+1)+"   /   "+level_names[zone]+"     "+str(room+1)+" · "+str(routes[zone].size()),milk,13)
    label_at(518,20,"◆ "+str(cells),gold,12)
    box(552,3,49,24,"164052")
    box(604,3,33,24,"164052")
    label_at(576,20,"АТЛАС",aqua,10)
    label_at(620,20,"Ⅱ",aqua,15)
    if chain>1 and combo_time>0:
        label_at(83,47,"СЕРИЯ ×"+str(chain),gold,12)
    if duration>0:
        box(37,311,566,30,ink+"ed")
        label_at(320,331,message,milk,12)

func render_game():
    draw_offset = 0.0
    backdrop()
    if mode=="play" or mode=="pause" or mode=="dead" or mode=="win" or mode=="shop":
        world()
        if mode=="play" or (mode=="dead" and death<27):
            return
    box(0,0,640,360,ink+"a4")
    if mode=="shop":
        draw_shop()
        return
    if mode=="atlas":
        label_at(320,57,"АТЛАС   /   CELL-01",aqua,22)
        for i in range(atlas.size()):
            label_at(320,95+i*29,atlas[i],milk,13)
        label_at(320,319,"TAB   •   Закрыть",gold,12)
        return
    if mode=="dead" or mode=="win":
        if mode=="win":
            label_at(320,103,"ОЧАГ ПОДАВЛЕН",aqua,32)
            label_at(320,146,"Сердечный ритм стабилен. CELL-01 уходит в дозор.",milk,15)
            label_at(320,188,"Молекулы   "+str(cells)+"      Потери   "+str(lost)+"      Время   "+str(int(stamp/60))+" с",gold,13)
            label_at(320,254,"КОНЕЦ ДЕМОВЕРСИИ    /    ENTER",milk,13)
        else:
            label_at(320,138,"МЕМБРАНА РАЗРУШЕНА",red,27)
            label_at(320,205,"ENTER   •   Возродиться у контрольной точки",milk,15)
        return
    var x = 320
    if mode=="menu":
        x = 192
        halo(460,171,139,aqua)
        avatar(460,236+sin(clock_fx*0.045)*6,8)
        for i in range(40):
            var a = i*0.157+clock_fx*0.003
            box(460+cos(a)*89,171+sin(a)*89,3,3,aqua+"70")
        label_at(x,100,"C E L L",milk,54)
        label_at(x,129,"T H E    L A S T    D E F E N S E",aqua,12)
    elif mode=="pause":
        label_at(x,110,"ПАУЗА",milk,26)
    elif mode=="confirm":
        label_at(x,110,"Заменить сохранение?",milk,22)
    else:
        label_at(x,110,"НАСТРОЙКИ",milk,24)
    var items = options()
    for i in range(items.size()):
        var c = "a0b7cb"
        if i == choice:
            c = aqua
            box(x-104,160+i*31,208,27,"164052")
            box(x-104,160+i*31,3,27,aqua)
        label_at(x,179+i*31,items[i],c,15)
    label_at(320,332,"Мышь или ↑ ↓ / Enter    •    F11  Экран",milk,11)
