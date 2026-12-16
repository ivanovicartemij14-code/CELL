extends Node2D

var keys = {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],"hit":[KEY_J],"eat":[KEY_K],"dash":[KEY_SHIFT],"esc":[KEY_ESCAPE],"book":[KEY_TAB],"full":[KEY_F11],"ok":[KEY_ENTER,KEY_KP_ENTER]}
var pressed = {}
var held = {}
var bank = {}
var save_path = "user://cell01.save"
var testing = false

func _ready():
    testing = "--verify" in OS.get_cmdline_user_args()
    if testing:
        save_path = "user://verify.save"
    elif FileAccess.file_exists(save_path):
        var f = FileAccess.open(save_path,FileAccess.READ)
        if f:
            var a = f.get_var()
            if a is Array and a.size()==5 and a[0] is int and a[0]>=0 and a[0]<3 and a[1] is int and a[1]>=0 and a[1]<routes[a[0]].size() and a[2] is int and a[3] is int and a[4] is int:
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
    if event is InputEventKey and not event.echo:
        for k in keys:
            if event.keycode in keys[k] or event.physical_keycode in keys[k]:
                held[k] = event.pressed
                if event.pressed:
                    pressed[k] = true

func _notification(what):
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        held = {}
        pressed = {}
        if mode == "play":
            switch_to("pause")

func down(k):
    return held.get(k,false)

func tap(k):
    return pressed.get(k,false)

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
    draw_rect(Rect2(floor(x),floor(y),ceil(w),ceil(h)),Color(c))

func disc(x,y,r,c):
    draw_circle(Vector2(floor(x),floor(y)),max(1.0,floor(r)),Color(c))

func label_at(x,y,s,c,n):
    draw_string(ThemeDB.fallback_font,Vector2(x-320,y),s,HORIZONTAL_ALIGNMENT_CENTER,640,n,Color(c))

func _physics_process(_dt):
    if not testing:
        update_game()
        pressed.clear()
        queue_redraw()

func _draw():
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
    if not replay():
        get_tree().quit(1)
        return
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
        update_game()
    print("CELL_ROUTE_FAILED ",zone," ",room)
    return false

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
var hints = ["CELL-01, очнись. Иди вправо [D] и прыгай [Пробел].","Удерживай прыжок дольше, чтобы подняться выше.","[J] Удар мембраной. Уничтожь носителя для прохода.","Золотой контур — цель ослабла. [K] Поглотить и вернуть HP.","Собери молекулы. Каждые 8 дают единицу здоровья.","Открыт второй прыжок. Нажми пробел ещё раз в воздухе.","Синие споры летят по прямой. Перепрыгни их.","[Tab] Атлас клетки. Возвращайся той же клавишей.","Сигнал OMEGA пробился в ткани. Очисти переход."]
var atlas = ["Костный мозг образует клетки крови из стволовых клеток.","Лейкоциты участвуют в защите организма от инфекций.","Фагоцитоз — захват и переваривание частиц клеткой.","АТФ переносит энергию для клеточных процессов.","Антиген — структура, которую распознаёт иммунная система.","Клетки памяти ускоряют повторный иммунный ответ.","CELL-01 и инфекция OMEGA вымышлены."]

func tell(s):
    message = s
    duration = 215

func cloud(x,y,c,n):
    for i in range(n):
        sparks.append([x,y,sin(i*7.7)*2.1,cos(i*7.7)*2.1-0.8,24,c])

func spawn(k,t):
    var life = [3,3,4,24][k]
    var x = t[0]+t[2]*0.5
    var y = t[1]-11
    if k == 3:
        x = 440
        y = 243
    foes.append({"k":k,"x":x,"y":y,"home":x,"base":y,"span":t[2]*0.5-11,"hp":life,"cool":75,"flash":0,"dir":1})

func checkpoint():
    saved = [zone,room,cells,lost,stamp]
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
    for t in layouts[code]:
        tiles.append(t)
        if not boss:
            gems.append([t[0]+t[2]*0.5,t[1]-38])
    duration = 0
    if zone == 0:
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
    if room%3 == 0 or boss or (room == 5 and zone < 2):
        hp = 7
        energy = 100.0
        checkpoint()

func resume_run():
    zone = saved[0]
    room = saved[1]
    cells = saved[2]
    lost = saved[3]
    stamp = saved[4]
    enter_room()

func damage(fall):
    if hurt <= 0 or fall:
        hp -= 1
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
    if cells%8 == 0:
        hp = min(7,hp+1)
    tone(986,0.1)

func fire(e,a,s):
    shots.append([e.x,e.y,cos(a)*s,sin(a)*s])

func combat():
    var eat = tap("eat")
    if down("hit") and swing <= 0 and burst <= 0:
        swing = 21
        tone(216,0.09)
    for i in range(foes.size()-1,-1,-1):
        var e = foes[i]
        e.flash -= 1
        e.cool -= 1
        if e.k == 0:
            e.x += e.dir*0.88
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
            e.y = 222+cos(age*0.04)*32
        var dx = e.x-px
        var dy = e.y-py+12
        if e.k > 0 and e.cool <= 0:
            var a = atan2(-dy,-dx)
            fire(e,a,2.1)
            e.cool = 141
            if e.k >= 2:
                fire(e,a+0.36,1.9)
                fire(e,a-0.36,1.9)
                e.cool = 115
            if e.k == 3:
                e.cool = 111-17*phase
                if phase > 1:
                    for j in range(phase*3):
                        fire(e,age*0.05+j*6.283185/(phase*3),1.45)
                if phase == 3 and gems.size()<10:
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
        elif swing >= 14 and e.flash <= 0 and abs(dx)<51+extra and dx*face > -17-extra and abs(dy)<35+extra:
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
            if boss:
                mode = "win"
                tone(1245,0.7)
                return
            if foes.size() == 0:
                tell("Мембрана открыта • Иди к свету справа")
        elif abs(dx)<17+extra and abs(dy)<19+extra and burst <= 0 and e.flash <= 0:
            damage(false)
    for i in range(shots.size()-1,-1,-1):
        var b = shots[i]
        b[0] += b[2]
        b[1] += b[3]
        if abs(b[0]-px)<11 and abs(b[1]-py+12)<14 and burst <= 0:
            damage(false)
            shots.remove_at(i)
        elif b[0]<0 or b[0]>640 or b[1]<0 or b[1]>360:
            shots.remove_at(i)

func play():
    age += 1
    stamp += 1
    hurt -= 1
    duration -= 1
    delay -= 1
    swing -= 1
    burst -= 1
    buffer -= 1
    grace -= 1
    energy = min(100.0,energy+0.19)
    var axis = 0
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
        if axis != 0:
            face = axis
        vx = move_toward(vx,axis*3.1,0.54)
        if buffer>0 and (grace>0 or (jumps<2 and (zone>0 or room>=5))):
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
        if not down("jump") and vy < -4:
            vy = -4
        vy = min(10.0,vy+0.48)
        if tap("dash") and delay<=0 and energy>=25 and (zone>1 or (zone==1 and room>=5)):
            energy -= 25
            burst = 10
            delay = 32
            vx = face*10.0
            vy = 0
            tone(145,0.19)
    if burst > 0:
        cloud(px,py-10,"5ffff0",3)
    elif delay == 22:
        vx = face*3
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
    combat()
    if mode == "play" and foes.size()==0 and px>=597 and py>=237:
        room += 1
        if room >= routes[zone].size():
            zone += 1
            room = 0
        enter_room()
        tone(740,0.34)

func options():
    if mode == "menu":
        if saved.size()>0:
            return ["Продолжить","Новая игра","Настройки","Атлас"]
        return ["Новая игра","Настройки","Атлас"]
    if mode == "pause":
        return ["Вернуться","Настройки","Атлас","В главное меню"]
    if mode == "settings":
        return ["Звук   "+str(volume)+" / 5","Эффекты   "+["низкие","высокие"][detail],"Сменить режим экрана","Назад"]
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
        if tap("esc"):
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
        if mode=="pause":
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
        if mode=="settings":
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
            saved = [0,0,0,0,0]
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

var hero = ["    aa    a  ","   abba  ab  ","  abbbbaabca "," abbbbbbbbca ","abbbdddddbbca","abbddbddbdcca","acbddbddbdcca"," acbdddddcca "," accbbbbccca ","  acceeecca  ","   aeeeeea   "]
var crawler = [" a  a   a  a "," ba acaca ab ","  abbbbbcba  "," abdddddddca ","abddbdbdbddca"," accddddccca ","  aacccccaa  "," aa a   a aa "]
var wing = ["a    a a    a","ab  abbba  ba","acbabbbbabcca"," accbdddcbca ","  acbdbdccca ","   acdddcca  ","   aacccaa   ","  a  aca  a  "]
var pod = ["     aaa     ","    abbba    ","  aabbcbbaa  "," abbccccc b a"," abdddbddcca "," acdddddddca ","  accbbbcca  ","  aacccccaa  "," aa  aca  aa "]
var omega = ["  a    a    a  ","  ab  aba  ba  ","  acabbcbbaca  "," aabcccccccbaa ","abccbbbbbbbccba"," accbdddddbcca ","  acddbdbddca  ","abccddbdbddccba"," accbdddddbcca "," aacccbbbcccaa ","ab aacccccaa ba","  ab  aca  ba  ","  a  a   a  a  "]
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

func halo(x,y,r,c):
    if detail>0:
        disc(x,y,r,c+"0d")
        disc(x,y,r*0.68,c+"15")
    disc(x,y,r*0.39,c+"22")

func backdrop():
    var sky = ["130f23","071426","180b20"][zone]
    var vein = ["972f59","16647b","a62547"][zone]
    var pink = ["fb6474","3fe3c7","ff435c"][zone]
    box(0,0,640,360,sky)
    for i in range(13):
        var x = (i*197+533+room*31-int(px*0.06))%820-80
        var y = (i*103+zone*43)%360
        disc(x,y,82,vein+"21")
        disc(x,y,74,sky+"66")
        disc(x+14,y+3,33,vein+"18")
    for j in range(3):
        for i in range(0,690,6):
            var x = i-21-int(px*0.16)%20
            var y = 55+j*136+sin((i+room*51+int(px*0.16))*0.013+j)*49
            disc(x,y,13-j*3,vein+"27")
            disc(x,y-6,3,pink+"10")
    for i in range(32+detail*34):
        var x = (i*107+820-int(px*0.22)+int(tick*0.12))%710-35
        var y = (i*83+zone*13+int(tick*0.08))%390-15
        if i%7==0:
            disc(x,y,12,vein+"9f")
            disc(x,y-2,9,pink+"4c")
            disc(x+1,y-2,6,sky+"ab")
            box(x-6,y-9,7,2,pink+"88")
        else:
            box(x,y,1+i%3,1+i%3,pink+"83")
    for i in range(41):
        var h = 16+sin(i*0.72)*8+cos(i*0.36)*9
        disc(i*16,357-h*0.35,h,vein)
        disc(i*16,362-h*0.35,h,sky)
        box(i*16-3,355-h*1.35,6,2,pink)

func tissue(t):
    var x = t[0]
    var y = t[1]
    var w = t[2]
    var c = ["983f63","25617a","9f334e"][zone]
    var rim = ["ff997e","5aefda","ff576c"][zone]
    for i in range(6,w,12):
        var h = 8+int(5*sin(i*31+x))
        disc(x+i,y+h,9,"351932")
        disc(x+i,y+7,8,c)
        disc(x+i-1,y+7,5,"33153188")
        box(x+i-4,y+2,6,2,rim+"a0")
        if i%36==6:
            box(x+i,y+12,2,h+6,c)
            disc(x+i+1,y+h+18,3,c)
    box(x,y,w,2,rim)
    box(x+1,y,w-2,1,milk+"a9")

func avatar(x,y,s):
    var bounce = 0
    if ground and abs(vx)>0.2:
        bounce = int(sin(tick*0.55)*2)
    halo(x,y-6*s,21*s,aqua)
    for i in range(2):
        var foot = (2*i-1)
        var fy = y-2*s+bounce*foot
        if not ground:
            fy = y-3*s+foot
        box(x+foot*3*s-s,fy,2*s,2*s,aqua)
    sprite(hero,x,y-13*s+abs(bounce),s,face,[aqua,milk,"70cbd9","0b3049","418aaa"])
    if swing>=14:
        for i in range(-12,13):
            box(x+face*(46-i*i*0.14),y-13+i*2,5,3,milk)
            box(x+face*(39-i*i*0.14),y-13+i*2,5,3,aqua+"77")

func world():
    for t in tiles:
        tissue(t)
    var gate = red
    if foes.size()==0:
        gate = aqua
    halo(607,258,41,gate)
    for i in range(24):
        disc(607+cos(i*0.262)*14,257+sin(i*0.262)*25,2,gate)
    label_at(607,262,">",gate,15)
    for g in gems:
        var y = g[1]+sin(tick*0.07)*3
        halo(g[0],y,14,gold)
        box(g[0]-2,y-5,4,10,gold)
        box(g[0]-4,y-2,8,4,gold)
        box(g[0]-1,y-3,2,4,milk)
    for e in foes:
        var c = [red,"60bdff","d173ff",red][e.k]
        var s = 2
        if e.k==3:
            s = 5
            for i in range(10):
                var a = i*0.628+age*0.016
                disc(e.x+cos(a)*44,e.y+sin(a)*44,4,c)
        if e.hp==1 and e.k!=3:
            c = gold
            label_at(e.x,e.y-18,"K",gold,10)
        if e.flash>6:
            c = milk
        halo(e.x,e.y,s*13,c)
        if e.cool<24 and e.k>0:
            disc(e.x,e.y,9+e.cool*0.5,"ffd87755")
        var rows = [crawler,wing,pod,omega][e.k]
        sprite(rows,e.x,e.y-int(rows.size()*s*0.5),s,1,[c,"fff0bd",c,"411438",c])
        if e.k!=3:
            for j in range(e.hp):
                box(e.x-6+j*4,e.y+12,3,2,c)
        else:
            box(195,48,252,4,"441931")
            box(195,48,e.hp*10.5,4,red)
            label_at(320,44,"OMEGA   /   ФАЗА "+str(phase),milk,10)
    for b in shots:
        halo(b[0],b[1],11,red)
        disc(b[0],b[1],5,red)
        disc(b[0],b[1],2,milk)
    if mode!="dead" and (hurt<=0 or tick%6<4):
        avatar(px,py,2)
    for p in sparks:
        box(p[0],p[1],2,2,p[5])
    box(0,0,640,31,ink+"dd")
    for i in range(7):
        var c = "45314c"
        if hp>i:
            c = red
        disc(17+13*i,10,5,c)
        box(14+13*i,7,3,2,"ffffff99")
    box(12,20,100,4,"2d3852")
    box(12,20,energy,4,aqua)
    label_at(133,26,"ATP",aqua,9)
    label_at(320,20,str(zone+1)+"   /   "+level_names[zone]+"     "+str(room+1)+" · "+str(routes[zone].size()),milk,13)
    label_at(563,20,"◆  "+str(cells),gold,12)
    label_at(607,20,"TAB",aqua,10)
    if duration>0:
        box(37,311,566,30,ink+"ed")
        label_at(320,331,message,milk,12)

func render_game():
    backdrop()
    if mode=="play" or mode=="pause" or mode=="dead" or mode=="win":
        world()
        if mode=="play" or (mode=="dead" and death<27):
            return
    box(0,0,640,360,ink+"a4")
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
        avatar(460,224+sin(tick*0.045)*6,8)
        for i in range(40):
            var a = i*0.157+tick*0.003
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
    label_at(320,332,"↑  ↓    Выбор        ENTER    Принять        F11    Экран",milk,11)
