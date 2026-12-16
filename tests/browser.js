const {abs,min,max,sin,cos,atan2,trunc:int}=Math,str=String,clamp=(n,a,b)=>max(a,min(b,n)),move_toward=(n,b,k)=>n+clamp(b-n,-k,k);
function range(a,b,s=1){if(b===undefined){b=a;a=0}let v=[];for(let i=a;s>0?i<b:i>b;i+=s)v.push(i);return v}
let held={},pressed={};const tap=k=>!!pressed[k],down=k=>!!held[k];
function screen(){}function tone(){}let slot=[];function world_read(){return JSON.parse(JSON.stringify(slot))}function world_write(a){slot=JSON.parse(JSON.stringify(a));return true}function persist(){return true}function box(){}function disc(){}function label_at(){}
function new_seed(){return 0}
function point(x,y){return [x,y]}
function ribbon(){}
const exp=Math.exp;function save_preferences(){}function layer(){}
let quality = 2
let frame_limit = 60
let resolution = 100
let glow_enabled = true
let shadows_enabled = true
let particles_enabled = true
let post_enabled = false
let fps_enabled = false
let auto_quality = false
let sample_time = 0.0
let sample_frames = 0
let sample_skip = 0.5
let fps_time = 0.0
let fps_count = 0
let fps_value = 0
let quality_names = ["Очень низкие","Низкие","Средние","Высокие"]
let frame_choices = [30,60,120,0]
let scale_choices = [60,75,90,100]
let graphics_labels = ["Профиль","Лимит FPS","Масштаб","Свечение","Тени","Частицы","Постэффекты","Счётчик FPS","Автоподбор","Назад"]

function set_quality(q){
 quality=q;detail=Number(q>0);glow_enabled=shadows_enabled=q>=2;particles_enabled=q>0;post_enabled=q===3;
}
function apply_display(){
 cv.width=640*resolution/100;cv.height=360*resolution/100;
 ctx.setTransform(resolution/100,0,0,resolution/100,0,0);ui_idle=0;
}
function change_graphics(i,direction){
 const cycle=(list,v)=>list[(list.indexOf(v)+direction+list.length)%list.length];
 if(i<7)auto_quality=false;
 if(i===0)set_quality((quality+direction+4)%4);
 if(i===1)frame_limit=cycle(frame_choices,frame_limit);
 if(i===2)resolution=cycle(scale_choices,resolution);
 if(i===3)glow_enabled=!glow_enabled;
 if(i===4)shadows_enabled=!shadows_enabled;
 if(i===5)particles_enabled=!particles_enabled;
 if(i===6)post_enabled=!post_enabled;
 if(i===7)fps_enabled=!fps_enabled;
 if(i===8){auto_quality=true;set_quality(3);sample_time=-.6;sample_frames=0;resolution=100;frame_limit=60}
 if(i===9){switch_to('settings');return}
 apply_display();if(!auto_quality)save_preferences()
}
function graphics_screen(){
 stage_frame(96,10,448,340,"Графика","bolt");
 let values=[quality_names[quality],frame_limit||"Без лимита",resolution+" %",...[glow_enabled,shadows_enabled,particles_enabled,post_enabled,fps_enabled].map(v=>v?"Вкл":"Выкл"),auto_quality?"В игре…":"Запустить",""];
 graphics_labels.forEach((name,i)=>{
 const [x,y,w,h]=ui_rect(i);
 plate(x,y,w,h,i===choice?"10434b":"102436",i===choice?ui_tint:ui_line);
 label_at(246,y+16,name,ui_light,12);label_at(425,y+16,String(values[i]),ui_tint,12)
 });
 label_at(320,335,"Автоподбор измеряет FPS во время игры",ui_muted,11);
}
function monitor_frames(dt){
 if(fps_enabled||auto_quality){
 fps_time+=dt;fps_count++;
 if(fps_time>=.5){fps_value=Math.round(fps_count/fps_time);fps_count=fps_time=0}
 box(5,337,104,19,ink+"f0");label_at(57,351,(auto_quality?"Тест ":"")+fps_value+" FPS",aqua,11)
 }
 if(!auto_quality||mode!=="play")return;
 sample_time+=dt;if(sample_time<=0)return;
 sample_frames++;if(sample_time<2.5)return;
 const rate=sample_frames/sample_time;
 if(rate<56&&quality>0){set_quality(quality-1);resolution=scale_choices[quality];sample_frames=0;sample_time=-.45;apply_display()}
 else{auto_quality=false;frame_limit=rate<50?30:60;save_preferences();tell("Тест • "+quality_names[quality]+" • "+Math.round(rate)+" FPS")}
}
function draw_sky(sky,mid,shift){
 if(typeof ctx==='undefined')return;
 const x=365-shift;const grad=ctx.createRadialGradient(x,95,0,x,95,415);
 grad.addColorStop(0,'#'+mid);grad.addColorStop(1,'#'+sky);
 ctx.fillStyle=grad;ctx.fillRect(0,0,640,360)
}
let zone = 0;
let room = 0;
let tick = 0;
let age = 0;
let mode = "menu";
let choice = 0;
let volume = 3;
let detail = 1;
let muted = false;
let fullscreen = false;
let prior = "menu";
let cells = 0;
let lost = 0;
let stamp = 0;
let hp = 7;
let energy = 100.0;
let px = 52.0;
let py = 285.0;
let vx = 0.0;
let vy = 0.0;
let face = 1;
let ground = true;
let grace = 6;
let buffer = 0;
let jumps = 0;
let burst = 0;
let delay = 0;
let parry = 0;
let recovery = 0;
let swing = 0;
let hurt = 0;
let death = 0;
let tiles = [];
let foes = [];
let shots = [];
let sparks = [];
let gems = [];
let notes = [];
let message = "";
let duration = 0;
let saved = [];
let lastx = 52.0;
let lasty = 285.0;
let boss = false;
let phase = 0;
let code = 0;
let level_names = ["Пробуждение","Заражение","Первый очаг"];
let routes = [[0,1,2,3,4,5,6,7,8],[3,9,10,6,11,12,13,7,14,15,16],[11,14,17,13,18,16,19,20,21,22]];
let layouts = [[[175,248,112],[343,218,100]],[[166,230,92],[305,173,88],[443,225,75]],[[172,267,130],[361,254,123]],[[171,225,84],[279,166,96],[424,224,70]],[[154,252,95],[264,193,85],[378,140,96],[447,244,56]],[[187,189,90],[342,126,97],[430,228,70]],[[194,262,93],[320,155,102],[458,229,64]],[[171,182,89],[300,247,94],[404,138,88]],[[158,238,335],[269,130,94]],[[201,171,89],[373,174,90]],[[158,261,88],[287,142,91],[438,248,65]],[[179,211,79],[304,110,84],[433,216,72]],[[192,176,77],[380,244,80],[429,124,80]],[[170,258,65],[319,143,84],[442,203,62]],[[193,159,84],[382,166,92],[283,254,72]],[[178,251,90],[407,245,80],[318,120,68]],[[187,181,70],[400,144,74],[289,249,84]],[[182,246,66],[333,128,62],[455,240,54]],[[169,165,65],[375,243,68],[441,133,67]],[[167,245,80],[325,142,73],[463,228,56]],[[200,164,70],[415,166,64],[285,253,75]],[[174,248,81],[308,116,79],[445,241,65]],[[140,285,360],[155,193,94],[392,193,94]]];
let hints = ["CELL-01, очнись. Иди вправо [D] и прыгай [Пробел].","Удерживай прыжок дольше, чтобы подняться выше.","Удар [ЛКМ / J] отбивает споры. Очисти комнату.","Золотая цель ослабла. [ПКМ / K] Поглотить и вернуть HP.","Собери молекулы. Каждые 8 дают единицу здоровья.","Открыт второй прыжок. Нажми пробел ещё раз в воздухе.","Синие споры летят по прямой. Перепрыгни их.","[Tab] Атлас клетки. Возвращайся той же клавишей.","Сигнал OMEGA пробился в ткани. Очисти переход."];
let atlas = ["Костный мозг образует клетки крови из стволовых клеток.","Лейкоциты участвуют в защите организма от инфекций.","Фагоцитоз — захват и переваривание частиц клеткой.","АТФ переносит энергию для клеточных процессов.","Антиген — структура, которую распознаёт иммунная система.","Клетки памяти ускоряют повторный иммунный ответ.","CELL-01 и инфекция OMEGA вымышлены."];
let run_seed = 0;
let branch = 0;
let chain = 0;
let combo_time = 0;
let wave_pending = false;
let mouse_y = 0.0;
let cursor_aim = false;
let slash_x = 1.0;
let slash_y = 0.0;
let dissolving = [];
let theme_id = 0;
let mouse_x = -1.0;
let expedition = false;
let checkpoint_id = 0;
let zone_length = 3000;
let camera_x = 0.0;
let draw_offset = 0.0;
let pulse_rank = 0;
let sprint_rank = 0;
let pulse_cd = 0;
let pulse_shots = [];
let springs = [];
let vents = [];
let caches = [];
let locks = [];
let stations = [];
let sector = 0;
let spring_lift = 0;
let furthest_x = 0.0;
let arena_x = 3000;
let sector_names = [["Капсула","Ниши костного мозга","Мембранная шахта","Камера созревания","Лестница капилляров","Выход в ткани"],["Окраина отёка","Сеть капилляров","Кислотный тоннель","Споровой карман","Клапанная галерея","Разрыв оболочки"],["Наружный барьер","Узлы некроза","Камера давления","Перешеек","Защитная оболочка","Подход к ядру","Ядро OMEGA"]];
let shelf_profiles = [[[246,199,154,223,248],[240,185,126,180,238],[251,203,156,111,225],[220,161,205,149,232],[249,193,148,185,248],[230,179,128,171,226]],[[241,188,140,196,243],[217,167,123,185,238],[254,206,156,108,224],[227,181,137,116,249],[234,180,130,182,237],[250,200,149,99,235]],[[230,181,132,180,216],[244,192,144,105,227],[217,169,123,175,229],[247,196,147,193,244],[226,177,128,173,218],[246,197,148,103,236]]];
function station_near(){
if(roaming){
return !vault && near_node() && !boss;
}
return expedition && checkpoint_id<stations.length && abs(px-stations[checkpoint_id])<75 && py>=249 && !boss;
}
function set_sector(){
if(mode!="play"){
return;
}
if(zone==0 && furthest_x<500 && px>=500){
tell("Второй прыжок открыт • Нажми пробел в воздухе");
}
if(zone==0 && furthest_x<1500 && px>=1500){
tell("Рывок открыт • Shift или колёсико");
}
furthest_x = max(px,furthest_x);
let next_sector = min(sector_names[zone].length-1,int(px/500));
if(sector!=next_sector){
sector = next_sector;
if(duration<160){
tell(sector_names[zone][sector]);
}
}
for(let i of range(checkpoint_id+1,stations.length)){
if(px>=stations[i]-12 && py>=250){
checkpoint_id = i;
hp = 7;
energy = 100.0;
checkpoint();
tell("Контрольная точка • [B] Улучшения");
cloud(stations[i],264,aqua,28);
tone(780,0.22);
}
}
if(zone==2 && px>=arena_x+16 && !boss){
boss = true;
lastx = arena_x+24;
lasty = 285;
age = 0;
shots = [];
spawn(3,[arena_x+230,285,240]);
tell("Ядро OMEGA • Рывок, выстрел и ближний бой");
}
if(zone<2 && px>=zone_length-32 && py>=230){
switch_to("complete");
}
}
function start_expedition(){
mode = "play";
room = 0;
age = 0;
boss = false;
phase = 1;
zone_length = 3000;
if(zone==2){
zone_length = 3500;
}
stations = [52,1052,2052];
if(zone==2){
stations.push(2952);
}
px = stations[checkpoint_id]*1.0;
py = 285.0;
furthest_x = px;
spring_lift = 0;
prev_x = px;
prev_y = py;
lastx = px;
lasty = py;
vx = 0.0;
vy = 0.0;
ground = true;
grace = 6;
buffer = 0;
jumps = 0;
face = 1;
burst = 0;
delay = 0;
parry = 0;
recovery = 0;
swing = 0;
heavy = false;
hurt = 0;
chain = 0;
combo_time = 0;
hp = 7;
energy = 100.0;
pulse_cd = 0;
sector = int(px/500);
foes = [];
shots = [];
pulse_shots = [];
sparks = [];
dissolving = [];
cursor_aim = false;
trail = [];
gems = [];
tiles = [];
springs = [];
vents = [];
caches = [];
locks = [];
if(roaming){
land_world();
return;
}
build_expedition();
if(zone==0 && checkpoint_id==0){
tell("A / D + пробел   •   ЛКМ / J удар   •   Q выстрел   •   B улучшения");
}
else if(zone==1 && checkpoint_id==0){
tell("Сеть капилляров • Гейзеры предупреждают свечением");
}
else if(zone==2 && checkpoint_id==0){
tell("Найди ядро. Верхний маршрут ведёт к тайникам.");
}
else{
tell("Мембрана восстановлена • B улучшения");
}
checkpoint();
}
function build_expedition(){
for(let part of range(6)){
let start = part*500;
let floor_width = 423+(zone*7+part*11)%34;
if(part==5){
floor_width = 500;
}
tiles.push([start,285,floor_width]);
let profile = shelf_profiles[zone][part];
let layout = (part+zone*2+run_seed%5)%5;
let x_positions = [[84,164,246,326,422],[27,117,246,353,414],[108,183,246,321,403],[43,157,246,340,425],[70,147,246,311,392]][layout];
for(let j of range(5)){
let x = start+x_positions[j]+((run_seed+part*11+j*7)%13)-6;
let y = profile[j];
if(j==1 && layout==1){
y = 116;
}
if(j==3 && layout==3){
y = 238;
}
if(j==4 && layout==4){
y = 144;
}
let platform = [x,y,72+(part*17+j*9+zone*7)%26];
tiles.push(platform);
if(j%2==0){
gems.push([x+platform[2]*0.5,y-25]);
}
if((part>0 || zone>0) && (j==0 || j==3)){
spawn((zone+part+j+run_seed%3)%3,platform);
}
}
if(zone>0 && part%2==1){
let ridge = start+36;
if(zone==2){
ridge = start+342;
}
tiles.push([ridge,90,90]);
tiles.push([ridge+55,154,58]);
gems.push([ridge+42,68]);
caches.push([ridge+68,74,1]);
}
if(part%2==0 || zone>0){
springs.push([start+156+part*10,285]);
}
if(zone>0 && part%2==0){
vents.push([start+276,285,part*41+zone*21]);
}
let cache_x = start+284;
if(part%2==1){
caches.push([cache_x,profile[2]-16,1]);
}
if(part>0){
spawn(0,[start+329,285,87]);
}
if(zone>0 && part%2==1){
let low = [start+125,285,90];
spawn(2,low);
}
}
for(let part of [2,4]){
let wall = part*500+395;
let relay_x = part*500+277;
let relay_y = shelf_profiles[zone][part][2]-17;
let sealed = 1;
if(wall<px){
sealed = 0;
}
locks.push([wall,relay_x,relay_y,sealed]);
if(sealed==1){
spawn(0,[wall-76,285,70]);
foes[foes.length-1].guard = wall;
spawn(1,[wall-153,241,86]);
foes[foes.length-1].guard = wall;
}
}
if(zone==2){
tiles.push([arena_x,285,500]);
tiles.push([arena_x+55,218,101]);
tiles.push([arena_x+196,176,112]);
tiles.push([arena_x+344,221,111]);
}
}
function open_shop(){
if(station_near()){
switch_to("shop");
}
else{
tell("Улучшения доступны у светящихся контрольных точек");
}
}
function buy_upgrade(){
let cost = 8+pulse_rank*6;
if(choice==1){
cost = 10+sprint_rank*6;
}
if(choice==2){
switch_to("play");
return;
}
if((choice==0 && pulse_rank>=2) || (choice==1 && sprint_rank>=2)){
shop_note = "Достигнут максимальный ранг";
shop_time = 1.8;
tone(155,0.12);
return;
}
if(cells<cost){
shop_note = "Недостаточно молекул";
shop_time = 1.8;
tone(155,0.12);
return;
}
shop_note = "Улучшение установлено";
shop_time = 1.8;
cells -= cost;
if(choice==0){
pulse_rank += 1;
}
else{
sprint_rank += 1;
}
checkpoint();
tone(920,0.18);
}
function aim_vector(use_pointer){
if(use_pointer && cursor_aim){
let dx = mouse_x+camera_x-px;
let dy = mouse_y+camera_y-py+13;
if(dx*dx+dy*dy>16){
let a = atan2(dy,dx);
return [cos(a),sin(a)];
}
}
let vertical = int(down("down"))-int(down("up"));
if(vertical!=0){
if(down("left") || down("right")){
return [face*0.707107,vertical*0.707107];
}
return [0.0,vertical*1.0];
}
return [face*1.0,0.0];
}
function in_slash(dx,dy,reach,width,back){
let along = dx*slash_x+dy*slash_y;
return along<reach && along> -back && abs(dy*slash_x-dx*slash_y)<width;
}
function launch_pulse(){
let cost = 13-pulse_rank*2;
if(pulse_cd>0 || energy<cost){
return;
}
energy -= cost;
pulse_cd = 19-pulse_rank*2;
let aim = aim_vector(!down("key_shoot") && !tap("key_shoot"));
let muzzle_x = px+aim[0]*13;
let muzzle_y = py-13+aim[1]*13;
pulse_shots.push([muzzle_x,muzzle_y,aim[0]*10.0,41,aim[1]*10.0]);
cloud(muzzle_x,muzzle_y,"9adbff",5);
tone(475,0.09);
}
function update_pulses(){
for(let i of range(pulse_shots.length-1,-1,-1)){
let pulse = pulse_shots[i];
pulse[0] += pulse[2];
pulse[1] += pulse[4];
pulse[3] -= 1;
for(let e of foes){
if(abs(e.x-pulse[0])>33){
continue;
}
let radius = 17;
if(e.k==3){
radius = 33;
}
if(e.hp>0 && abs(e.x-pulse[0])<radius && abs(e.y-pulse[1])<radius){
let before = e.hp;
e.hp -= 1+int(pulse_rank==2);
if(e.k==3 && ((before>16 && e.hp<=16) || (before>8 && e.hp<=8))){
hp = min(7,hp+3);
shots = [];
tell("Оболочка сброшена • Восстановлено 3 HP");
}
e.flash = 9;
energy = min(100.0,energy+2);
cloud(e.x,e.y,"83e5ff",10);
pulse[3] = 0;
break;
}
}
if(pulse[3]<=0){
pulse_shots.splice(i,1);
}
}
}
function vent_phase(v){
return (age+v[2])%160;
}
function expedition_objects(){
for(let p of springs){
if(ground && abs(px-p[0])<12 && abs(py-p[1])<1){
vy = -12.1;
spring_lift = 19;
grace = 0;
jumps = 1;
ground = false;
cloud(p[0],p[1]-3,aqua,16);
tone(782,0.13);
}
}
for(let v of vents){
if(vent_phase(v)>=112 && abs(px-v[0])<19 && py>v[1]-89 && burst<=0){
damage(false);
}
}
for(let c of caches){
if(c[2]==1 && in_slash(c[0]-px,c[1]-py+12,36,32,17) && swing>=11){
c[2] = 0;
if(roaming){
depleted.push(c[3]);
}
cells += 4;
energy = 100.0;
tell("Тайник вскрыт • +4 молекулы");
cloud(c[0],c[1],gold,22);
tone(950,0.16);
}
}
for(let lock of locks){
if(lock[3]==0 || abs(px-lock[0])>230){
continue;
}
let guards = 0;
for(let e of foes){
if(e.guard==lock[0] && e.hp>0){
guards += 1;
}
}
let relay_hit = swing>=11 && in_slash(lock[1]-px,lock[2]-py+13,42,33,17);
if(guards==0 || relay_hit){
lock[3] = 0;
cells += 3;
cloud(lock[1],lock[2],aqua,19);
tell("Барьер открыт • +3 молекулы");
tone(975,0.17);
}
else if(duration<=0 && abs(px-lock[0])<35){
tell("Убери двух стражей или разбей верхнее реле");
}
}
if(roaming){
world_tick();
}
else{
set_sector();
}
}
function room_roll(slot, limit){
let n = (run_seed+9733*(zone*11+room+1)+6197*(branch+1)+1499*slot)%65521;
return ((n*n+1013*slot+127)%65521)%limit;
}
function generated_room(){
let width = 72+((zone*11+room)*11+run_seed%37)%37;
let style = (room_roll(1,3)+branch)%3;
let rise = [[56,101,62],[31,74,114],[67,61,97]][style];
let platforms = [];
for(let i of range(3)){
let x = 151+i*113+room_roll(2+i,11);
let y = 285-rise[i]-room_roll(5+i,15);
let w = 79+room_roll(9+i,24);
if(i==0){
w = width;
}
platforms.push([x,y,w]);
}
if(room_roll(8,3)==0 || branch==1){
platforms.push([295+room_roll(12,28),111-room_roll(13,20),63+room_roll(14,32)]);
}
return platforms;
}
function has_fork(){
return run_seed>0 && (room==3 || room==6);
}
function exit_room(next_branch){
if(has_fork()){
branch = next_branch;
}
room += 1;
if(room >= routes[zone].length){
zone += 1;
room = 0;
branch = 0;
}
enter_room();
tone(740,0.34);
}
let ui_mode = "";
let ui_age = 0.0;
let ui_clock = 0.0;
let ui_enter = 1.0;
let ui_click = 0.0;
let ui_hover = -1;
let ui_focus = [0.0,0.0,0.0,0.0,0.0,0.0,0.0];
let ui_hp = 7.0;
let ui_atp = 100.0;
let ui_cash = 0.0;
let ui_ammo = 0.0;
let ui_cash_flash = 0.0;
let ui_ammo_flash = 0.0;
let ui_hit = 0.0;
let ui_previous_cash = 0;
let ui_previous_ammo = 0;
let ui_previous_hp = 7;
let ui_notice_age = 0.0;
let shop_note = "";
let shop_time = 0.0;
let ui_tint = "66ffe3";
let ui_muted = "99bac8";
let ui_light = "eafaff";
let ui_deep = "06131f";
let ui_line = "264555";
let ui_actions = ["map","inventory","shop","book","esc"];
let ui_shortcuts = ["M","I","B","Tab","Esc"];
let ui_symbols = ["map","bag","plus","book","pause"];
let ui_headings = ["Карта","Инвентарь","Узел","Атлас","Пауза"];
let brand = [["011111","110000","110000","110000","110000","110000","011111"],["111111","110000","110000","111110","110000","110000","111111"],["110000","110000","110000","110000","110000","110000","111111"]];
function ease_out(t){
let left = 1.0-clamp(t,0.0,1.0);
return 1.0-left*left*left;
}
let ui_last_choice = -1;
let ui_idle = 0.0;
function ui_draw_needed(dt){
if(mode=="play" || (mode=="menu" && detail>0) || (mode=="dead" && death<48)){
ui_idle = 0.0;
return true;
}
if(ui_last_choice!=choice || ui_age<0.44 || ui_click>0.0 || shop_time>0.0){
ui_idle = 0.0;
ui_last_choice = choice;
}
ui_idle += dt;
return ui_idle<0.48;
}
function ui_tick(dt){
let ammo = int(energy/(13-pulse_rank*2));
if(mode!=ui_mode){
ui_mode = mode;
ui_age = 0.0;
ui_hover = -1;
ui_click = 0.0;
for(let i of range(7)){
ui_focus[i] = 0.0;
}
if(mode=="menu" || mode=="play"){
ui_previous_hp = hp;
}
if(mode=="shop"){
shop_time = 0.0;
}
}
ui_age += dt;
ui_clock += dt;
ui_notice_age += dt;
ui_enter = ease_out(ui_age/0.26);
ui_click = max(0.0,ui_click-dt*6.0);
shop_time = max(0.0,shop_time-dt);
let weight = 1.0-exp(-16.0*dt);
let focus_weight = 1.0-exp(-23.0*dt);
if(detail==0){
ui_enter = 1.0;
weight = 1.0;
focus_weight = 1.0;
}
for(let i of range(7)){
let target = 0.0;
if((mode=="play" && i==ui_hover) || (mode!="play" && choice==i)){
target = 1.0;
}
ui_focus[i] += (target-ui_focus[i])*focus_weight;
}
ui_hp += (hp-ui_hp)*weight;
ui_atp += (energy-ui_atp)*weight;
ui_cash += (cells-ui_cash)*weight;
ui_ammo += (ammo-ui_ammo)*weight;
ui_cash_flash = max(0.0,ui_cash_flash-dt*3.0);
ui_ammo_flash = max(0.0,ui_ammo_flash-dt*5.0);
ui_hit = max(0.0,ui_hit-dt*4.0);
if(ui_previous_cash!=cells){
ui_cash_flash = 1.0;
}
if(ui_previous_ammo!=ammo){
ui_ammo_flash = 1.0;
}
if(ui_previous_hp>hp){
ui_hit = 1.0;
}
ui_previous_hp = hp;
ui_previous_cash = cells;
ui_previous_ammo = ammo;
}
function options(){
if(mode=="menu"){
if(saved.length>0){
return ["Продолжить","Новая игра","Настройки","Атлас","Открытый мир"];
}
return ["Новая игра","Настройки","Атлас","Открытый мир"];
}
if(mode=="pause"){
return ["Вернуться","Инвентарь","Карта","Настройки","Атлас","В главное меню"];
}
if(mode=="settings"){
return ["Звук","Эффекты","Режим экрана","Графика","Фон","Назад"];
}
if(mode=="graphics"){
return graphics_labels;
}
if(mode=="shop"){
return ["Импульс","Подвижность","Вернуться"];
}
if(mode=="confirm"){
return ["Отмена","Начать заново"];
}
if(mode=="dead"){
return ["Возродиться"];
}
if(mode=="win"){
return ["В главное меню"];
}
if(mode=="complete"){
return ["Продолжить"];
}
if(mode=="atlas" || mode=="map" || mode=="inventory"){
return ["Назад"];
}
return [];
}
function ui_rect(i){
if(mode=="menu"){
return [64,158+34*i,208,29];
}
if(mode=="pause"){
return [203,98+32*i,234,27];
}
if(mode=="graphics"){
return [119,63+i*26,402,23];
}
if(mode=="settings"){
return [162,105+32*i,316,30];
}
if(mode=="confirm"){
return [204,177+37*i,232,31];
}
if(mode=="shop" && i<2){
return [91+233*i,111,225,129];
}
if(mode=="shop"){
return [216,277,208,30];
}
if(mode=="win" || mode=="complete" || mode=="dead"){
return [208,238,224,32];
}
return [216,280,208,30];
}
function inside(rect,x,y){
return x>=rect[0] && x<rect[0]+rect[2] && y>=rect[1] && y<rect[1]+rect[3];
}
function pointer_move(x,y){
mouse_x = x;
mouse_y = y;
cursor_aim = false;
ui_hover = -1;
if(mode=="play"){
if(x>=174 && x<367 && y>=6 && y<=45){
ui_hover = 0;
return true;
}
if(y>=6 && y<38 && x>=462 && x<632){
ui_hover = int((x-462)/34);
return true;
}
cursor_aim = true;
return false;
}
for(let i of range(options().length)){
if(inside(ui_rect(i),x,y)){
choice = i;
ui_hover = i;
return true;
}
}
return false;
}
function pointer_click(button,x,y){
if(roaming && mode=="map" && button==1){
for(let i of range(coords.length)){
if(abs(x-116-136*coords[i][0])<64 && abs(y-125-61*coords[i][1])<24){
destination = i;
pressed["ok"] = true;
return "";
}
}
if(inside(ui_rect(0),x,y)){
pressed["esc"] = true;
}
return "";
}
let on_menu = pointer_move(x,y);
if(button==1 && on_menu){
ui_click = 1.0;
if(mode=="play"){
pressed[ui_actions[ui_hover]] = true;
}
else{
pressed["ok"] = true;
}
return "";
}
if(mode=="play"){
if(button==1){
return "mouse_hit";
}
if(button==2){
if(expedition){
for(let e of foes){
if(e.k!=3 && e.hp==1 && abs(e.x-px)<61 && abs(e.y-py+12)<48){
return "eat";
}
}
return "shoot";
}
return "eat";
}
if(button==3 || button==4){
return "dash";
}
if(button==6 && expedition){
return "parry";
}
if(button==5){
return "jump";
}
}
return "";
}
function open_panel(panel){
destination = region;
prior = mode;
switch_to(panel);
}
function panel_input(){
if(mode=="play"){
if(roaming && tap("up") && !boss && (vault || at_secret())){
toggle_vault();
return;
}
if(roaming && lift_to>=0){
ride_lift();
return;
}
if(roaming && !vault && near_node() && (tap("up") || tap("down"))){
let other = region_at(px,py+chunk_h*(1-2*int(tap("up"))));
if(other>=0){
if(accessible(other)){
lift_to = other;
shots = [];
pulse_shots = [];
vy = 0;
vx = 0;
ground = false;
tone(423,0.28);
}
else{
tell(gate_note(other));
}
return;
}
}
if(tap("shop")){
if(expedition){
open_shop();
}
else{
tell("Магазин доступен в экспедиции");
}
}
else if(tap("esc")){
switch_to("pause");
}
else if(tap("book")){
open_panel("atlas");
}
else if(tap("inventory")){
open_panel("inventory");
}
else if(tap("map")){
open_panel("map");
}
else{
play();
}
return;
}
if(mode=="dead"){
death += 1;
if(death>28 && tap("ok")){
if(roaming){
enter_world();
}
else{
resume_run();
}
}
return;
}
if(mode=="complete"){
if(tap("ok")){
zone += 1;
checkpoint_id = 0;
start_expedition();
}
return;
}
if(mode=="win"){
if(tap("ok")){
switch_to("menu");
}
return;
}
if(mode=="map" && roaming){
if(tap("esc") || tap("map")){
switch_to(prior);
}
else if(tap("right") || tap("down")){
destination = (destination+1)%coords.length;
}
else if(tap("left") || tap("up")){
destination = (destination+coords.length-1)%coords.length;
}
else if(tap("ok")){
if(destination==region){
switch_to(prior);
}
else if(discovered.indexOf(destination)>=0 && !boss){
anchor = destination;
save_world();
enter_world();
}
else{
tone(135,0.12);
}
}
return;
}
if(mode=="atlas" || mode=="inventory" || mode=="map"){
if(tap("ok") || tap("esc") || (mode=="atlas" && tap("book")) || tap(mode)){
switch_to(prior);
}
return;
}
if(tap("esc")){
if(mode=="pause" || mode=="shop"){
switch_to("play");
}
else if(mode=="graphics"){
switch_to("settings");
}
else if(mode=="settings"){
switch_to(prior);
}
else{
switch_to("menu");
}
return;
}
let items = options();
if(tap("up") || (mode=="shop" && tap("left"))){
choice = (choice+items.length-1)%items.length;
}
if(tap("down") || (mode=="shop" && tap("right"))){
choice = (choice+1)%items.length;
}
if(mode=="graphics"){
if(tap("ok") || tap("left") || tap("right")){
ui_idle = 0.0;
change_graphics(choice,tap("left") ? -1 : 1);
}
return;
}
let adjust = mode=="settings" && (choice<3 || choice==4) && (tap("left") || tap("right"));
if(!tap("ok") && !adjust){
return;
}
ui_click = 1.0;
let item = items[choice];
if(mode=="shop"){
buy_upgrade();
return;
}
if(mode=="settings"){
if(choice==0){
volume = (volume+1+4*int(tap("left")))%6;
}
else if(choice==1){
set_quality(detail ? 0 : 3);
auto_quality = false;
}
else if(choice==2){
screen();
}
else if(choice==3){
switch_to("graphics");
}
else if(choice==4){
theme_id = (theme_id+1+4*int(tap("left")))%6;
}
else{
switch_to(prior);
}
save_preferences();
}
else if(item=="Открытый мир"){
enter_world();
}
else if(item=="Новая игра" && saved.length>0){
switch_to("confirm");
}
else if(item=="Новая игра" || item=="Начать заново"){
let seed = new_seed();
if(seed==0){
saved = [0,0,0,0,0,0,0];
}
else{
saved = [0,0,0,0,0,seed,0,1,0,0,0];
}
resume_run();
}
else if(item=="Продолжить"){
resume_run();
}
else if(item=="Вернуться"){
switch_to("play");
}
else if(item=="Атлас"){
open_panel("atlas");
}
else if(item=="Карта"){
open_panel("map");
}
else if(item=="Инвентарь"){
open_panel("inventory");
}
else if(item=="Настройки"){
open_panel("settings");
}
else{
switch_to("menu");
}
tone(660,0.12);
}
function tell(s){
message = s;
duration = 215;
ui_notice_age = 0.0;
}
function cloud(x,y,c,n){
if(!particles_enabled || !visible_x(x,70)){
return;
}
for(let i of range(min(n,max(0,[24,48,96,160][quality]-sparks.length)))){
sparks.push([x,y,sin(i*7.7)*2.1,cos(i*7.7)*2.1-0.8,24,c]);
}
}
function spawn(k,t){
let life = [3,3,4,24][k];
let x = t[0]+t[2]*0.5;
let y = t[1]-11;
if(k == 3){
x = 440;
if(expedition){
x += arena_x;
}
y = 243;
}
foes.push({"k":k,"x":x,"y":y,"ox":x,"oy":y,"home":x,"base":y,"guard":0,"span":t[2]*0.5-11,"hp":life,"cool":75+room_roll(int(x)%13,31)*int(run_seed>0),"flash":0,"dir":1});
}
function checkpoint(){
if(roaming){
save_world();
return;
}
saved = [zone,room,cells,lost,stamp,run_seed,branch];
if(expedition){
saved = [zone,0,cells,lost,stamp,run_seed,0,1,checkpoint_id,pulse_rank,sprint_rank];
}
if(!persist(saved)){
if(duration<=0){
tell("Сохранение доступно только до закрытия игры.");
}
}
}
function enter_room(){
mode = "play";
age = 0;
px = 52.0;
py = 285.0;
lastx = px;
lasty = py;
vx = 0.0;
vy = 0.0;
face = 1;
ground = true;
grace = 6;
buffer = 0;
jumps = 0;
burst = 0;
delay = 0;
parry = 0;
recovery = 0;
swing = 0;
hurt = 0;
tiles = [[0,285,143],[500,285,140]];
foes = [];
shots = [];
sparks = [];
dissolving = [];
cursor_aim = false;
gems = [];
code = routes[zone][room];
boss = code == 22;
phase = 1;
wave_pending = run_seed>0 && branch==1 && !boss && (room==4 || room==7);
chain = 0;
combo_time = 0;
let room_layout = layouts[code];
if(run_seed>0 && !boss){
room_layout = generated_room();
}
for(let t of room_layout){
tiles.push(t);
if(!boss){
gems.push([t[0]+t[2]*0.5,t[1]-38]);
}
}
if(has_fork()){
tiles.push([544,217,96]);
}
duration = 0;
if(wave_pending){
tell("Инфицированный ход • Приготовься к подкреплению");
}
else if(zone == 0){
tell(hints[room]);
}
else if(room == 0){
tell(["","Ткани повреждены. Найди источник спор.","Сердечный ритм падает. Отыщи ядро OMEGA."][zone]);
}
else if(zone == 1 && room == 5){
tell("Открыт рывок [Shift]. Расход 25 ATP. Проходи сквозь споры.");
}
else if(boss){
tell("OMEGA • Уклоняйся от импульсов. Бей ядро между залпами.");
}
else if(room % 3 == 0){
tell("Контрольная точка • Мембрана восстановлена");
}
if(boss){
spawn(3,tiles[2]);
}
else if(zone > 0 || room >= 2){
let k = 0;
if(zone > 0 || room >= 6){
k = (room+zone+1)%3;
}
spawn(k,tiles[2]);
if(zone > 0 || room >= 7){
spawn((k+1)%3,tiles[3]);
}
if(zone == 2 || (zone == 1 && room >= 6)){
spawn((k+2)%3,tiles[4]);
}
}
if(room%3 == 0 || boss || (room == 5 && zone < 2) || (run_seed>0 && (room==4 || room==7))){
hp = 7;
energy = 100.0;
checkpoint();
}
}
function resume_run(){
roaming = false;
camera_y = 0.0;
zone = saved[0];
room = saved[1];
cells = saved[2];
lost = saved[3];
stamp = saved[4];
run_seed = 0;
branch = 0;
expedition = saved.length==11;
if(expedition){
run_seed = saved[5];
checkpoint_id = saved[8];
pulse_rank = saved[9];
sprint_rank = saved[10];
start_expedition();
return;
}
if(saved.length==7){
run_seed = saved[5];
branch = saved[6];
}
enter_room();
}
function damage(fall){
if(hurt <= 0 || fall){
hp -= 1;
if(roaming){
impact = 11+5*int(boss || fall);
charging = 0;
if(!fall){
vx = -face*(2.5+int(boss));
vy = -2.7;
burst = 0;
ground = false;
}
}
chain = 0;
hurt = 68;
tone(108,0.25);
cloud(px,py-10,"ff5079",16);
if(hp <= 0){
mode = "dead";
death = 0;
lost += 1;
if(roaming){
save_world();
return;
}
saved[3] = lost;
saved[4] = stamp;
persist(saved);
}
}
if(fall){
px = lastx;
py = lasty;
vx = 0;
vy = 0;
burst = 0;
ground = true;
jumps = 0;
}
}
function collect(){
feeding = 12;
cells += 1;
energy = min(100.0,energy+12);
if(!expedition && cells%8 == 0){
hp = min(7,hp+1);
}
tone(986,0.1);
}
function fire(e,a,s){
shots.push([e.x,e.y,cos(a)*s,sin(a)*s]);
}
function counter(){
parry = 0;
hurt = max(hurt,22);
energy = min(100.0,energy+20);
delay = 0;
jumps = 0;
cloud(px,py-12,aqua,14);
tone(1140,0.12);
tell("Парирование  •  +20 ATP");
}
function combat(){
let eat = tap("eat");
let unleash = false;
if(roaming){
if(down("charge") && energy>=25 && burst<=0){
charging = min(45,charging+1);
}
else if(charging>0){
unleash = charging>=24 && energy>=25 && burst<=0;
charging = 0;
if(unleash){
swing = 0;
energy -= 25;
cloud(px,py-14,gold,16);
}
}
}
if((unleash || down("hit") || down("mouse_hit") || tap("mouse_hit")) && swing <= 0 && burst <= 0){
heavy = unleash;
sequence_step = (sequence_step+1)%3;
let aim = aim_vector(unleash || down("mouse_hit") || tap("mouse_hit"));
slash_x = aim[0];
slash_y = aim[1];
if(abs(slash_x)>0.01){
face = 1;
if(slash_x<0){
face = -1;
}
}
swing = 21;
if(expedition){
swing = 18;
}
tone(216,0.09);
}
for(let i of range(foes.length-1,-1,-1)){
let e = foes[i];
if(roaming && abs(e.base-py)>390 && e.k!=3){
continue;
}
if(expedition && abs(e.home-px)>460 && e.k!=3){
continue;
}
if(expedition && boss && e.k!=3){
continue;
}
e.flash -= 1;
e.cool -= 1;
if(e.k == 0){
let speed = 0.88;
if(run_seed>0 && zone+room>=4 && abs(px-e.x)<112 && abs(py-12-e.y)<30){
let cycle = (age+int(e.home))%100;
if(cycle<23){
speed = 2.85;
}
else if(cycle>=83){
speed = 0.12;
}
}
e.x += e.dir*speed;
if(abs(e.x-e.home) >= e.span){
e.dir *= -1;
}
}
else if(e.k == 1){
e.x = e.home+sin(age*0.032)*43;
e.y = e.base-18+sin(age*0.053)*25;
}
else if(e.k == 2){
e.y = e.base-abs(sin(age*0.042))*31;
}
else{
phase = 1;
if(e.hp <= 16){
phase = 2;
}
if(e.hp <= 8){
phase = 3;
}
e.x = 320+cos(age*(0.012+phase*0.004))*167;
if(expedition){
e.x += arena_x-42;
}
e.y = 222+cos(age*0.04)*32;
if(roaming){
e.x = wx(region)+906+sin(age*0.018)*184;
e.y = wy(region)+336+cos(age*0.04)*84;
if(region==4){
e.y = wy(region)+419-abs(sin(age*0.025))*72;
}
else if(region==5){
e.x = wx(region)+893+sin(age*0.032)*223;
e.y = wy(region)+245+sin(age*0.064)*152;
}
}
}
let dx = e.x-px;
let dy = e.y-py+12;
if(roaming && e.k!=3){
let habitat = int(e.uid/100);
if(habitat==1 && e.k==1){
e.y += sin(age*0.02)*33;
}
else if(habitat==2 && e.k==2){
e.y -= abs(sin(age*0.042))*31;
}
else if(habitat==3 && e.k==0 && age%110<24){
e.x = e.home+sin(age*0.12)*e.span;
}
else if(habitat==4 && e.k==1){
e.x = e.home+cos(age*0.067)*56;
}
else if(habitat==5 && e.k==2){
e.y = e.base-60+sin(age*0.034)*59;
}
else if(habitat==6 && e.k==0){
e.y = e.base-abs(sin(age*0.055))*28;
}
dx = e.x-px;
dy = e.y-py+12;
}
if(e.k > 0 && e.cool <= 0){
let a = atan2(-dy,-dx);
fire(e,a,2.1+branch*0.38);
e.cool = 141-branch*32;
if(run_seed>0 && e.k==1 && zone>=1 && branch==1){
fire(e,a-0.18,2.4);
}
if(e.k >= 2){
fire(e,a+0.36,1.9);
fire(e,a-0.36,1.9);
e.cool = 115-branch*23;
}
if(e.k == 3){
e.cool = 115-16*phase;
if(roaming && region==4){
for(let side of [-1,1]){
shots.push([e.x,wy(region)+447,side*3.1,0]);
}
e.cool = 99;
}
else if(roaming && region==5){
for(let n of range(5)){
shots.push([wx(region)+600+n*134,wy(region)+107,0,2.4]);
}
e.cool = 112;
}
else if(phase > 1){
for(let j of range(phase*3)){
fire(e,age*0.05+j*6.283185/(phase*3),1.45);
}
}
if(!roaming && phase == 3 && (!expedition || age%3==0)){
gems.push([e.x,265]);
}
}
}
let extra = 0;
if(e.k == 3){
extra = 20;
}
if(eat && e.hp == 1 && e.k != 3 && abs(dx)<61 && abs(dy)<48){
feeding = 23;
hp = min(7,hp+2);
energy = 100.0;
hurt = 40;
e.hp = 0;
eat = false;
cloud(e.x,e.y,"83ffe5",20);
}
else if(parry>0 && e.hp>0 && abs(dx)<26+extra && abs(dy)<27+extra && e.flash<=0){
counter();
e.flash = 7;
e.cool = max(28,e.cool);
if(!ground){
vy = -6.5;
spring_lift = 9;
}
}
else if(swing >= 14-3*int(expedition) && e.flash <= 0 && in_slash(dx,dy,51+extra,35+extra,17+extra)){
let previous_health = e.hp;
e.hp -= 1+2*int(heavy);
if(e.k==3 && ((previous_health>16 && e.hp<=16) || (previous_health>8 && e.hp<=8))){
hp = min(7,hp+3);
shots = [];
cloud(px,py-12,aqua,20);
tell("Оболочка сброшена • Восстановлено 3 HP");
}
e.flash = 13;
energy = min(100.0,energy+6);
cloud(e.x,e.y,"ff98a0",8);
tone(332,0.08);
}
if(e.hp <= 0){
if(e.k!=3){
dissolving.push([e.x,e.y,e.k,0,e.x-px]);
}
if(roaming && e.k!=3){
slain.push(e.uid);
}
foes.splice(i,1);
collect();
if(run_seed>0){
chain += 1;
combo_time = 210;
if(chain==2){
energy = 100.0;
hp = min(7,hp+1);
tell("Серия ×2 • +1 HP и полный ATP");
}
}
if(e.k==3){
if(roaming){
boss = false;
shots = [];
evolve(region);
if(region!=6){
return;
}
}
mode = "win";
tone(1245,0.7);
return;
}
if(!expedition && foes.length == 0){
if(wave_pending){
wave_pending = false;
spawn((room+zone)%3,tiles[3]);
spawn((room+zone+1)%3,tiles[4]);
tell("ПОДКРЕПЛЕНИЕ • Вторая волна");
tone(95,0.32);
}
else if(has_fork()){
tell("Справа: верхний ход с боем и наградой • Нижний ход безопаснее");
}
else if(branch==1 && (room==4 || room==7)){
cells += 5;
hp = min(7,hp+2);
tell("Ход очищен • +5 молекул и +2 HP");
}
else{
tell("Мембрана открыта • Иди к свету справа");
}
}
}
else if((e.k!=0 || run_seed==0 || age>28) && abs(dx)<17+extra && abs(dy)<19+extra && burst <= 0 && e.flash <= 0){
damage(false);
}
}
for(let i of range(shots.length-1,-1,-1)){
let b = shots[i];
b[0] += b[2];
b[1] += b[3];
let shot_dx = b[0]-px;
if(parry>0 && abs(shot_dx)<25 && abs(b[1]-py+13)<25){
counter();
let reflect_dir = face;
if(abs(b[2])>0.1){
reflect_dir = 1;
if(b[2]>0){
reflect_dir = -1;
}
}
pulse_shots.push([b[0],b[1],reflect_dir*10.0,41,0.0]);
shots.splice(i,1);
}
else if(abs(b[0]-px)<11 && abs(b[1]-py+12)<14 && burst <= 0){
damage(false);
shots.splice(i,1);
}
else if(abs(b[0]-px)>720 || b[0]<0 || (!expedition && b[0]>640) || b[1]<0 || abs(b[1]-py)>370){
shots.splice(i,1);
}
}
}
function play(){
age += 1;
stamp += 1;
combo_time -= 1;
if(combo_time<=0){
chain = 0;
}
hurt -= 1;
duration -= 1;
delay -= 1;
parry -= 1;
recovery -= 1;
if(expedition && tap("parry") && recovery<=0 && burst<=0){
parry = 10;
recovery = 42;
tone(615,0.05);
}
swing -= 1;
burst -= 1;
buffer -= 1;
grace -= 1;
energy = min(100.0,energy+0.19);
let axis = 0;
pulse_cd -= 1;
spring_lift -= 1;
if(down("left")){
axis -= 1;
}
if(down("right")){
axis += 1;
}
if(tap("jump")){
buffer = 8;
}
if(ground){
jumps = 0;
grace = 6;
}
if(burst <= 0){
if(axis != 0 && (swing<=0 || !down("mouse_hit"))){
face = axis;
}
let speed = 3.1;
if(expedition){
speed = 4.25+sprint_rank*0.32;
}
vx = move_toward(vx,axis*speed,0.64-0.10*int(!expedition));
if(buffer>0 && (grace>0 || (jumps<2 && (can_double())))){
if(grace>0){
jumps = 1;
}
else{
jumps = 2;
}
ground = false;
buffer = 0;
grace = 0;
vy = -9.1;
cloud(px,py,"7ffff2",7);
tone(551,0.13);
}
if(!down("jump") && spring_lift<=0 && vy < -4){
vy = -4;
}
vy = min(10.0,vy+0.48);
if(tap("dash") && delay<=0 && energy>=25 && (can_dash())){
energy -= 25;
burst = 10;
delay = 32;
if(expedition){
delay = 27-sprint_rank*3;
}
vx = face*10.0;
vy = 0;
tone(145,0.19);
}
}
if(burst > 0){
cloud(px,py-10,"5ffff0",3);
}
else if(delay == 22 && !expedition){
vx = face*3;
}
if(expedition){
let next_x = clamp(px+vx,10,zone_length-12);
if(roaming){
let cross = region_at(next_x,wy(region)+460);
if(cross<0 || (cross!=region && !accessible(cross))){
next_x = clamp(next_x,wx(region)+10,wx(region)+chunk_w-10);
if(cross>=0 && duration<65){
tell(gate_note(cross));
}
}
}
for(let lock of locks){
if(lock[3]==1 && px<=lock[0]-12 && next_x>lock[0]-12){
next_x = lock[0]-12;
vx = 0;
}
}
px = next_x;
if(roaming && vault){
px = clamp(px,wx(region)+320,wx(region)+930);
}
else if(roaming && boss){
px = clamp(px,wx(region)+534,wx(region)+1256);
}
else if(boss){
px = max(px,arena_x+12);
}
}
else{
px = clamp(px+vx,10,627);
}
let old = py;
py += vy;
if(roaming){
py = max(wy(region)+24,py);
}
ground = false;
for(let t of tiles){
if(t[1]<old || t[1]>py){
continue;
}
if(px>=t[0]-5 && px<=t[0]+t[2]+5 && old<=t[1] && py>=t[1] && vy>=0){
py = t[1];
vy = 0;
ground = true;
lastx = clamp(px,t[0]+9,t[0]+t[2]-9);
lasty = py;
}
}
if(!roaming && py>350){
damage(true);
return;
}
for(let i of range(gems.length-1,-1,-1)){
let g = gems[i];
if(abs(px-g[0])<17 && abs(py-12-g[1])<24){
if(roaming){
depleted.push(g[2]);
}
gems.splice(i,1);
collect();
}
}
if(expedition){
if(down("shoot") || tap("shoot")){
launch_pulse();
}
update_pulses();
}
combat();
if(expedition){
if(mode=="play"){
expedition_objects();
}
return;
}
if(mode=="play" && foes.length==0 && px>=597){
if(has_fork() && ground && abs(py-217)<2){
exit_room(1);
}
else if(py>=237){
exit_room(0);
}
}
}
function switch_to(s){
if(s=="menu" && roaming){
save_world();
roaming = false;
camera_y = 0.0;
}
mode = s;
choice = 0;
}
function update_game(){
tick += 1;
if(tap("full")){
screen();
save_preferences();
}
if(tick%18 == 1 && mode != "pause"){
let beat = int((tick-1)/18)%32;
let root_note = [110.0,82.407,130.81,98.0][int(beat/8)];
if(beat%4 == 0){
tone(root_note,1.14);
}
if(beat%2 == 0 || boss){
tone(root_note*[2,3,4,6,4,3,4.7568,3][beat%8],0.48);
}
}
if(mode=="play" || mode=="dead"){
for(let i of range(dissolving.length-1,-1,-1)){
dissolving[i][3] += 1;
if(dissolving[i][3]>=28){
dissolving.splice(i,1);
}
}
for(let i of range(sparks.length-1,-1,-1)){
let p = sparks[i];
p[0] += p[2];
p[1] += p[3];
p[3] += 0.06;
p[4] -= 1;
if(p[4]<=0){
sparks.splice(i,1);
}
}
}
panel_input();
}
let crawler = [" a  a   a  a "," ba acaca ab ","  abbbbbcba  "," abdddddddca ","abddbdbdbddca"," accddddccca ","  aacccccaa  "," aa a   a aa "];
let wing = ["a    a a    a","ab  abbba  ba","acbabbbbabcca"," accbdddcbca ","  acbdbdccca ","   acdddcca  ","   aacccaa   ","  a  aca  a  "];
let pod = ["     aaa     ","    abbba    ","  aabbcbbaa  "," abbccccc b a"," abdddbddcca "," acdddddddca ","  accbbbcca  ","  aacccccaa  "," aa  aca  aa "];
let aqua = "66ffe3";
let milk = "ecfff6";
let gold = "ffda79";
let red = "ff527c";
let ink = "070f22";
function sprite(rows,x,y,s,f,palette){
for(let j of range(rows.length)){
let row = rows[j];
for(let i of range(row.length)){
let v = "abcde".indexOf(row[i]);
if(v>=0){
box(x+((i-int(row.length/2))*f)*s,y+j*s,s,s,palette[v]);
}
}
}
}
let prev_x = 52.0;
let prev_y = 285.0;
let stride = 0.0;
let compression = 0.0;
let blend = 1.0;
let clock_fx = 0.0;
let draw_x = 52.0;
let draw_y = 285.0;
let trail = [];
let hero_shell = ["     bbbbb     ","   bbcccccbba  ","  bccddcccccae "," bcddcccccccabe"," bccaaaaaaaaabe","bcaafffffffffae","bcaafffffffffae","bcaafffffffffae","ebcaafffffffaee"," ebbaaaaaaabee ","  eeabbbbbbee  ","    eeeeeee    "];
function motion_step(){
let old_zone = zone;
let old_room = room;
let was_grounded = ground;
let old_mode = mode;
let fall_speed = vy;
let facing_before = face;
prev_x = px;
prev_y = py;
for(let e of foes){
if(roaming && abs(e.base-py)>390 && e.k!=3){
continue;
}
if(expedition && abs(e.home-px)>475 && e.k!=3){
continue;
}
e.ox = e.x;
e.oy = e.y;
}
update_game();
if(roaming && mode=="play"){
animate_cell(was_grounded,fall_speed,facing_before);
}
if(old_room!=room || (old_zone!=zone && !roaming) || old_mode!=mode || abs(px-prev_x)>14 || abs(py-prev_y)>16){
prev_x = px;
prev_y = py;
trail = [];
compression = 0;
}
if(mode=="play"){
compression *= 0.78;
if(!was_grounded && ground){
compression = 1.0;
}
if(ground){
stride += abs(px-prev_x)*0.13;
}
if(burst>0){
trail.push([px,py,8]);
}
for(let i of range(trail.length-1,-1,-1)){
trail[i][2] -= 1;
if(trail[i][2]<=0){
trail.splice(i,1);
}
}
}
}
function interpolate_frame(fraction){
blend = clamp(fraction,0.0,1.0);
if(mode!="play"){
blend = 1.0;
}
draw_x = prev_x+(px-prev_x)*blend;
draw_y = prev_y+(py-prev_y)*blend;
clock_fx = tick+fraction;
if(mode!="play" && (mode!="menu" || detail==0)){
clock_fx = 75.0;
}
camera_x = 0.0;
camera_y = 0.0;
if(roaming && mode!="menu"){
camera_x = max(0,int(draw_x)-290);
camera_y = max(0,int(draw_y)-235);
if(impact>4 && post_enabled && detail>0){
camera_y += int(sin(impact*2)*impact*0.19);
}
return;
}
if(expedition && mode!="menu"){
camera_x = clamp(int(draw_x)-280.0,0.0,zone_length-640.0);
}
}
function fleck(x,y,r,c){
box(x-r,y,r*2+1,1,c);
box(x,y-r,1,r*2+1,c);
box(x-1,y-1,3,3,c);
}
function halo(x,y,r,c){
if(!glow_enabled){
return;
}
if(quality==3){
for(let i of range(1,5)){
disc(x,y,r*i/4.0,c+"10");
}
}
else{
disc(x,y,r*0.8,c+"20");
}
disc(x,y,r*0.34,c+"18");
}
function parallax_offset(scroll){
return scroll*0.026;
}
function backdrop(){
let palette = zone;
if(roaming){
palette = [3,1,2,4,0,3,2][region];
}
if(theme_id>0){
palette = theme_id-1;
}
let sky = ["150f29","051729","190d24","090d2e","041c1c"][palette];
let tone_mid = ["68204b","095062","781936","423985","226452"][palette];
let lit = ["ff846f","5cffdc","ff435c","ceadff","dcff85"][palette];
let shadow = ["130f23","041429","130b1b","0b1032","032120"][palette];
let shift = parallax_offset(camera_x);
let tm = clock_fx*0.012;
if(roaming && theme_id==0){
sky = ["14172e","041925","240b24","081c1b","251024","0b0c25","1e0921"][region];
tone_mid = ["534b89","10637b","83254e","3c6444","993f24","34336a","831348"][region];
}
draw_sky(sky,tone_mid,shift);
if(roaming){
architecture();
}
if(palette==3){
for(let i of range(24)){
fleck((i*179+750-int(shift))%721-30,55+i*83%247,2,"b999ff80");
}
}
if(palette==4){
for(let i of range(11)){
let bx = i*67+25-int(shift);
let by = 100+i*71%190+sin(tm+i)*8;
disc(bx,by,24,lit+"33");
disc(bx,by,22,shadow+"ca");
disc(bx-10,by-11,4,lit+"60");
}
}
for(let j of range(8)){
let x = (113*j+room*51+808-int(shift))%800-72;
let y = (j*131+zone*17)%260+30;
let r = 30+(j*31)%53;
disc(x,y,r,lit+"13");
if(shadows_enabled){
disc(x+2,y+3,r-3,shadow+"b0");
}
disc(x+6,y-2,r-9,tone_mid+"51");
if(shadows_enabled){
disc(x+11,y-6,r*0.39,shadow+"68");
}
if(detail>0){
for(let n of range(4+quality*2)){
let a = j+n*2.4+tm*0.09;
disc(x+cos(a)*r*0.81,y+sin(a)*r*0.81,1+n%4,lit+"23");
}
}
}
for(let j of range(5)){
let seed = room*17+j*97;
let points = [];
for(let i of range(-14,185,4)){
let x = i*4-shift*1.6+43;
let y = j*85+23*sin(i*0.07+seed)+16*sin(i*0.031+tm*0.2+j);
points.push(point(x,y));
if(detail>0 && i%28==2){
disc(x,y+3,2,lit+"39");
}
}
ribbon(points,12,shadow+"a8");
ribbon(points,2,lit+"39");
}
for(let i of range(10+quality*18)){
let x = (i*107+810-draw_x*0.24+clock_fx*(0.11+0.07*(i%4)));
x -= int(x/730)*730+40;
let y = (i*83+zone*13)%335+sin(tm+i)*12;
if(i%8==0){
disc(x,y,10,tone_mid);
disc(x-1,y-2,8,lit+"60");
disc(x+1,y-1,6,shadow+"ae");
box(x-5,y-8,6,2,lit+"99");
}
else if(particles_enabled){
box(x,y,1+i%2,1+i%2,lit+"9a");
}
}
for(let i of range(44)){
let x = i*16-14;
let h = 22+sin(i*0.71)*10+cos(i*0.35)*8;
disc(x,363-h*0.4,h,tone_mid);
disc(x,367-h*0.4,h,shadow);
if(quality==3){
let stem = [point(x,352-h*1.26),point(x+sin(i+tm)*3,346-h*1.26),point(x+sin(i+2.1+tm)*3,340-h*1.26)];
ribbon(stem,2,tone_mid);
disc(x+sin(i+2.1+tm)*3,340-h*1.26,2,lit+"88");
}
let cap = 9+sin(i*0.4+room)*8;
disc(x,20,cap+6,shadow);
}
}
function bake_tissue(t){
let x = t[0];
let y = t[1];
let w = t[2];
let c = ["aa4062","1c7685","a32c50"][zone];
let rim = ["ffab84","76ffe1","ff705f"][zone];
let shade = ["461d44","0c314d","501337"][zone];
let base = ["21132f","071e37","250d27"][zone];
box(x+2,y+4,w-4,12,base);
for(let i of range(5,w,10)){
let h = 7+int(4*sin(i*31+x)+3*cos(i*0.13));
let tx = x+i;
disc(tx,y+8+h,6,base);
disc(tx,y+5+h,5,shade);
if(i%30==5){
let length_fx = 6+int(4*sin(i*1.8));
for(let j of range(length_fx)){
let tx2 = tx+sin(i+clock_fx*0.038+j*0.3)*j*0.39;
box(tx2,y+11+h+j*2,2,3,shade);
if(j==length_fx-1){
disc(tx2+1,y+13+h+j*2,2,c);
}
}
}
disc(tx,y+7,6,shade);
disc(tx-1,y+6,5,c);
disc(tx,y+7,3,shade);
box(tx-3,y+3,4,1,rim);
box(tx+2,y+9,1,1,rim);
}
box(x,y,w,3,rim);
box(x+1,y,w-2,1,milk);
box(x,y+3,w,2,c+"88");
for(let i of range(3,w-4,7)){
box(x+i,y+2,3,1,milk+"a8");
if(i%5==0){
box(x+i,y-2,2,2,rim);
box(x+i+4,y-4,1,4,c);
}
}
}
function avatar(x,y,s){
let tm = clock_fx;
let run = min(1.0,abs(vx)/3.1);
let tilt = clamp(vx*0.26,-1.7,1.7);
let pulse = sin(tm*0.069)*0.46;
let step_fx = stride-(1-blend)*abs(px-prev_x)*0.13;
let lift = abs(sin(step_fx))*1.35*run;
let squash = compression*0.28;
let f = face;
if(!ground){
lift = 0;
squash = -abs(vy)*0.011;
}
if(burst>0){
squash = 0.22;
}
if(s>2){
run = 0;
tilt = 0;
lift = 0;
squash = 0;
f = 1;
}
if(roaming && s==2){
squash += pose_squash;
tilt += pose_lean;
if(hp<=2){
halo(x,y-14,21+sin(tm*0.27)*6,red);
}
if(charging>0 || rebirth>0 || flourish>0 || feeding>0){
let shine = gold;
if(charging<24){
shine = aqua;
}
for(let n of range(9)){
let ang = n*0.69813+tm*0.1;
let rad = 20+sin(tm*0.15+n)*4+rebirth*0.36;
disc(x+cos(ang)*rad,y-14+sin(ang)*rad,2,shine);
}
}
for(let n of range(genes.length)){
let ang = 3.65+n*0.63+0.12*sin(tm*0.1);
fleck(x+cos(ang)*16,y-14+sin(ang)*16,3,gold);
}
}
let hx = x+tilt*s;
let hy = y-(8.0+lift+pulse-4*squash)*s;
halo(hx,hy,22*s,"21ffe5");
for(let k of range(2)){
let side = k*2-1;
let foot_x = x+side*(2.5+sin(step_fx)*2.1*run)*s;
let foot_y = y-s-max(0.0,cos(step_fx)*side)*run*2.6*s;
if(!ground || s>2){
foot_y = y-s*(1.9+side*0.9+sin(tm*0.1+k)*0.45);
}
disc(foot_x,foot_y,1.45*s,"207ca0");
disc(foot_x,foot_y-0.44*s,s,"94ffe6");
for(let j of range(12)){
let q = j/11.0;
let tx = hx-f*s*(3+q*(5+run*5+k*2));
let ty = hy+s*(3+k+q*(2+sin(q*4-tm*0.19+k)*1.6-run*3));
disc(tx,ty,s*(1.55-q),"21a4bf");
box(tx,ty-s*0.7,s,s,aqua);
}
for(let j of range(5)){
let tx = hx+s*(side*(3+j*0.48)+sin(tm*0.10+k)*j*0.22-tilt*j*0.35);
let ty = hy-s*(4.5+j*0.9);
disc(tx,ty,s*0.63,"50d6cd");
if(j==4){
disc(tx,ty,s*1.2,aqua);
box(tx-s*0.5,ty-s*0.6,s,s,milk);
}
}
}
let colors = ["8cecdc","d6ffef","effffd","ffffff","2697b3","09203a"];
let sx = s*(1+squash*0.65);
let sy = s*(1-squash);
if(shell_atlas.length==0){
cache_shell();
}
if(roaming && s==2 && impact>5){
colors = ["ff6681","ffbfce","ffffff","ffffff","df345a","370824"];
}
for(let span of shell_atlas){
let ax = hx+(span[0]-7)*sx+(5-span[1])*tilt*0.26;
let ay = hy+(span[1]-6)*sy;
box(ax-sx*0.5,ay,sx*span[2],sy,colors[span[3]]);
}
let blink = 2.25;
if(int(tm+75)%209<6 || (roaming && impact>6)){
blink = 0.65;
}
for(let side of range(-1,2,2)){
let eye_x = hx+(side*2.2+0.46*f)*sx;
box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),1.35*s,blink*sy,aqua);
box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),s,s*0.72,milk);
}
if(parry>0 && s==2){
for(let i of range(20)){
let theta = i*0.314159+clock_fx*0.08;
disc(x+cos(theta)*23,y-13+sin(theta)*23,1.6,aqua);
}
}
if(swing>=10-3*int(expedition) && s==2){
let prog = clamp((21-3*int(expedition)-swing+blend)/12.0,0.0,1.0);
let arc = -1.52+prog*3.35;
for(let i of range(27)){
let a = arc-i*0.064;
if(roaming && sequence_step==2){
a = -a;
}
let radius = 47-i*0.45;
let ax = hx+(slash_x*cos(a)-slash_y*sin(a)*0.72)*radius;
let ay = hy+(slash_y*cos(a)+slash_x*sin(a)*0.72)*radius;
disc(ax,ay,5-i*0.16,"51e9ee66");
if(heavy){
disc(ax,ay,6-i*0.19,gold);
}
disc(ax,ay,3-i*0.09,milk);
if(i==0){
fleck(ax,ay,6,milk);
}
}
}
}
function creature(e){
let x = e.ox+(e.x-e.ox)*blend;
let y = e.oy+(e.y-e.oy)*blend;
let tm = clock_fx+e.home;
let c = [red,"60bdff","cf7aff","ff365c"][e.k];
if(roaming){
c = hues[region];
if(e.k!=3){
c = hues[int(e.uid/100)];
}
if(e.k==3 && region==6){
c = red;
}
}
let dark = ["631139","183068","48155b","510d2a"][e.k];
if(e.hp==1 && e.k!=3){
c = gold;
label_at(x,y-20,"K",gold,10);
}
if(e.flash>6){
c = milk;
}
let r = 11;
if(e.k==3){
r = 30;
}
halo(x,y,r*2,c);
if(e.k==3){
let arms = 12;
if(roaming && region==4){
arms = 6;
}
if(roaming && region==5){
arms = 4;
}
for(let i of range(arms)){
let a = i*6.283185/arms+tm*0.011*phase;
for(let j of range(8)){
let b = a+sin(tm*0.071+i+j*0.45)*j*0.029;
let d = 22+j*3+sin(tm*0.056+i)*3;
let tx = x+cos(b)*d;
let ty = y+sin(b)*d;
disc(tx,ty,7-j*0.72,dark);
disc(tx,ty-1,5.3-j*0.57,c);
if(j==7){
disc(tx,ty,2,gold);
}
}
}
if(roaming && region==4){
for(let n of range(8)){
let rotor = tm*0.033+n*0.7854;
box(x+cos(rotor)*39-6,y+sin(rotor)*39-6,13,13,gold);
}
}
if(roaming && region==5){
for(let n of range(5)){
for(let k of range(9)){
disc(x-20+n*10+sin(tm*0.09+k*0.7)*7,y+24+k*6,5-k*0.48,c);
}
}
}
disc(x,y,34,dark);
disc(x,y,31,c);
disc(x,y,28,"82153f");
for(let i of range(14)){
let a = i*0.4488-tm*0.018;
let tx = x+cos(a)*24;
let ty = y+sin(a)*24;
disc(tx,ty,6,dark);
disc(tx,ty-1,4,c);
box(tx-2,ty-4,3,2,"ffb586");
}
disc(x,y,20,"220c2a");
let iris_x = x+clamp((draw_x-x)*0.075,-7,7);
let iris_y = y+clamp((draw_y-12-y)*0.08,-7,7);
disc(iris_x,iris_y,13+sin(tm*0.11),c);
disc(iris_x,iris_y,10,gold);
disc(iris_x,iris_y,7,"260e2d");
box(iris_x-2,iris_y-8,4,16,"260e2d");
disc(iris_x-5,iris_y-5,3,milk);
}
else{
for(let side of range(-1,2,2)){
for(let j of range(7)){
let tx = x+side*(6+j*1.6);
let ty = y;
if(e.k==0){
ty += 4+j+sin(tm*0.3+side)*2;
tx -= side*abs(3-j);
}
else if(e.k==1){
ty -= 1+j*(1.1+sin(tm*0.39)*1.5);
}
else{
ty -= j*1.7;
tx += sin(tm*0.16+j*0.4)*2;
}
disc(tx,ty,4-j*0.42,dark);
disc(tx,ty-1,3-j*0.34,c);
}
}
disc(x,y,11,dark);
disc(x,y-1,10,c);
disc(x,y,8,dark);
let rows = [crawler,wing,pod][e.k];
sprite(rows,x,y-8+sin(tm*0.16),2,1,[c,"fff0bd",dark,"200e2a",c]);
for(let j of range(e.hp)){
box(x-6+j*4,y+14,3,2,c);
}
}
if(e.cool<24 && e.k>0){
let d = r+3+e.cool*0.72;
for(let i of range(14)){
let a = i*0.4488+tm*0.09;
box(x+cos(a)*d,y+sin(a)*d,2,2,gold);
}
}
}
function visible_x(x,margin){
return !expedition || (x>=camera_x-margin && x<=camera_x+640+margin);
}
function draw_expedition_objects(){
if(roaming){
world_art();
}
if(!roaming && zone==2 && visible_x(arena_x,32)){
let seal = aqua;
if(boss){
seal = red;
box(arena_x-6,0,12,285,"72164c88");
box(arena_x-1,0,2,285,"ffbaca");
for(let n of range(28)){
let sy = n*10;
let wave_x = sin(clock_fx*0.085+n*0.76)*6;
disc(arena_x+wave_x,sy,3,seal);
disc(arena_x-wave_x,sy,2,"ffc1dc");
}
}
for(let sy of [5,279]){
halo(arena_x,sy,21,seal);
box(arena_x-12,sy-5,24,11,"24132f");
box(arena_x-10,sy-3,20,6,seal);
fleck(arena_x,sy,4,milk);
}
}
for(let s of springs){
if(visible_x(s[0],26)){
let bounce = sin(clock_fx*0.15+s[0])*2;
halo(s[0],s[1]-7,21,aqua);
box(s[0]-13,s[1]-5,26,6,"0a344e");
box(s[0]-10,s[1]-8+bounce,20,3,aqua);
label_at(s[0],s[1]-13+bounce,"↑",milk,13);
}
}
for(let v of vents){
if(visible_x(v[0],46)){
let warm = vent_phase(v);
box(v[0]-14,v[1]-3,28,5,"a32c50");
if(warm>=84){
let height = 18+(warm-84)*0.45;
let color_fx = gold;
if(warm>=112){
height = 84+sin(clock_fx*0.27)*6;
color_fx = red;
}
halo(v[0],v[1]-height*0.5,height*0.65,color_fx);
for(let j of range(7)){
let x = v[0]+sin(j+clock_fx*0.18)*9;
box(x,v[1]-height*0.85,3,height*0.85,color_fx+"77");
disc(x,v[1]-height*(0.39+j*0.096),2+j%3,color_fx);
}
}
}
}
for(let c of caches){
if(c[2]>0 && visible_x(c[0],32)){
halo(c[0],c[1],27,gold);
box(c[0]-13,c[1]-7,26,13,"4c2954");
box(c[0]-12,c[1]-8,24,2,gold);
box(c[0]-3,c[1]-2,6,6,gold);
box(c[0]-1,c[1]-1,2,4,"5d3e42");
}
}
for(let lock of locks){
if(lock[3]==1 && visible_x(lock[0],185)){
box(lock[0]-5,46,10,239,"f24a7448");
box(lock[0]-2,46,4,239,"ff7198");
for(let j of range(12)){
let y = 52+j*19+sin(clock_fx*0.17+j)*3;
box(lock[0]-8,y,16,2,"ffb18e");
}
halo(lock[1],lock[2],24,gold);
disc(lock[1],lock[2],9,"723d56");
disc(lock[1],lock[2],5,gold);
label_at(lock[1],lock[2]-14,"РЕЛЕ",gold,10);
}
}
for(let x of stations){
if(visible_x(x,42)){
halo(x,260,39,aqua);
box(x-12,274,24,11,"14617a");
disc(x,263,9,"1f8294");
disc(x,263,4+sin(clock_fx*0.08)*1.5,milk);
label_at(x,245,"B  /  УЗЕЛ",aqua,11);
}
}
if(!roaming && !boss && visible_x(zone_length-30,44)){
halo(zone_length-30,257,36,aqua);
label_at(zone_length-30,258,">",milk,20);
}
for(let p of pulse_shots){
if(visible_x(p[0],22)){
let direction = p[2]/10.0;
halo(p[0],p[1],16,"74e9ff");
for(let n of range(1,5)){
disc(p[0]-n*direction*3,p[1]-n*p[4]*0.3,3.0-n*0.45,"74e9ff88");
}
box(p[0]-4,p[1]-2,9,5,aqua);
box(p[0],p[1]-2,4,4,milk);
}
}
}
function rupture(d){
let t = (d[3]+blend)/28.0;
let x = d[0]+clamp(d[4],-15,15)*t;
let y = d[1]-sin(t*3.14159)*8;
let c = [red,"60bdff","cf7aff"][d[2]];
let radius = 11+sin(t*10)*3-t*12;
if(t<0.56){
disc(x,y,radius+2,"381539");
disc(x,y,radius,c);
disc(x,y,5*(1-t),milk);
}
for(let i of range(10)){
let a = i*0.628319+t*(d[2]-1);
let r = 9+max(0.0,t-0.18)*(21+i%3*8);
let tx = x+cos(a)*r;
let ty = y+sin(a)*r+t*t*12;
disc(tx,ty,5*(1-t),c);
if(t<0.52){
disc(tx,ty,2,milk);
}
}
}
function targeting(){
if(!cursor_aim || mode!="play" || !expedition){
return;
}
let tx = mouse_x+camera_x;
let ty = mouse_y+camera_y;
let color = aqua;
let radius = 11+max(0,pulse_cd)*0.28;
for(let target of foes){
let size = 17;
if(target.k==3){
size = 33;
}
if(abs(target.x-tx)<size && abs(target.y-ty)<size){
color = gold;
radius = 9;
break;
}
}
let ang = atan2(ty-draw_y+13,tx-draw_x);
for(let i of range(3)){
let a = ang+2.094395*i;
for(let n of range(-2,3)){
let b = a+n*0.13;
let r = radius+abs(n);
disc(tx+cos(b)*r,ty+sin(b)*r,2,"031628");
disc(tx+cos(b)*r,ty+sin(b)*r,1,color);
}
}
disc(tx,ty,2,"031628");
disc(tx,ty,1,milk);
if(energy<13-2*pulse_rank){
color = red;
}
for(let i of range(6)){
let distance = 21+i*5;
if(distance*distance<(tx-draw_x)*(tx-draw_x)+(ty-draw_y+13)*(ty-draw_y+13)){
disc(draw_x+cos(ang)*distance,draw_y-13+sin(ang)*distance,1,color);
}
}
for(let i of range(int(energy/(13-2*pulse_rank)))){
box(tx-8+i*2,ty+20,1,3,color);
}
}
function world(){
if(roaming){
clip_y = camera_y;
layer(1.0,-camera_y,1.0);
}
draw_offset = camera_x;
for(let t of tiles){
if(t[1]>camera_y-60 && t[1]<camera_y+380 && visible_x(t[0]+t[2]*0.5,t[2]*0.5+16)){
bake_tissue(t);
}
}
if(expedition){
draw_expedition_objects();
}
else{
let gate = red;
if(foes.length==0){
gate = aqua;
}
halo(607,258,41,gate);
for(let i of range(34)){
let a = i*0.1848+clock_fx*0.025;
disc(607+cos(a)*15,257+sin(a)*25,2+sin(a*3+clock_fx*0.09),gate);
}
label_at(607,262,">",gate,15);
if(has_fork()){
let upper = red;
if(foes.length==0){
upper = gold;
}
halo(608,196,29,upper);
for(let i of range(20)){
let a = i*0.314+clock_fx*0.033;
disc(608+cos(a)*13,196+sin(a)*20,2,upper);
}
label_at(565,190,"ОЧАГ",upper,10);
label_at(568,253,"ОБХОД",gate,10);
}
}
for(let g of gems){
if(!visible_x(g[0],23)){
continue;
}
let y = g[1]+sin(clock_fx*0.07+g[0])*3;
halo(g[0],y,17,gold);
let w = 1+abs(sin(clock_fx*0.055+g[0]))*3;
for(let j of range(-5,6)){
let width = w*(1-abs(j)*0.16);
box(g[0]-width,y+j,width*2,1,gold);
}
box(g[0]-1,y-3,1,6,milk);
}
for(let d of dissolving){
if(visible_x(d[0],60)){
rupture(d);
}
}
for(let e of foes){
if(visible_x(e.x,72)){
creature(e);
}
}
for(let b of shots){
if(!visible_x(b[0],22)){
continue;
}
let bx = b[0]-b[2]*(1-blend);
let by = b[1]-b[3]*(1-blend);
if(shots.length<28){
halo(bx,by,14,red);
}
disc(bx-b[2]*2,by-b[3]*2,4,red+"66");
disc(bx,by,5,red);
disc(bx,by,2,milk);
}
for(let p of trail){
disc(p[0],p[1]-13,p[2]*1.7,aqua+"40");
box(p[0]-8,p[1]-14,16,2,aqua+"8c");
}
if(mode!="dead"){
if(hurt>0){
disc(draw_x,draw_y-14,18,red+"42");
}
avatar(draw_x,draw_y,2);
if(hurt>0){
for(let i of range(16)){
let a = clock_fx*0.042+i*0.3927;
box(draw_x+cos(a)*17,draw_y-13+sin(a)*17,2,2,milk);
}
}
}
else if(death<26){
for(let i of range(22)){
let a = i*0.2856;
disc(draw_x+cos(a)*death*1.6,draw_y-13+sin(a)*death*1.6,4-death*0.14,aqua);
}
}
for(let p of sparks){
if(!particles_enabled){
break;
}
box(p[0]-p[2]*(1-blend),p[1]-p[3]*(1-blend),2,2,p[5]);
}
targeting();
clip_y = 0.0;
if(roaming){
layer(1.0,0.0,1.0);
}
draw_offset = 0.0;
}
function plate(x,y,w,h,fill,edge){
let inner = fill;
if(fill.length==6){
inner = fill+"ee";
}
box(x+1,y+4,w-2,h-8,inner);
box(x+4,y+1,w-8,3,inner);
box(x+4,y+h-4,w-8,3,inner);
box(x+4,y,w-8,1,edge);
box(x+4,y+h-1,w-8,1,edge);
box(x,y+4,1,h-8,edge);
box(x+w-1,y+4,1,h-8,edge);
for(let i of range(1,4)){
box(x+i,y+4-i,1,1,edge);
box(x+w-1-i,y+4-i,1,1,edge);
box(x+i,y+h-5+i,1,1,edge);
box(x+w-1-i,y+h-5+i,1,1,edge);
}
}
function mark(x,y,s,c){
for(let i of range(-s,s+1)){
let span = s-abs(i);
box(x-span,y+i,2*span+1,1,c);
}
}
function glyph(name,x,y,c){
if(name=="plus"){
box(x-6,y-1,13,3,c);
box(x-1,y-6,3,13,c);
}
else if(name=="pause"){
box(x-4,y-5,3,11,c);
box(x+2,y-5,3,11,c);
}
else if(name=="book"){
for(let d of [-1,1]){
box(x+d*4-3,y-5,7,10,c);
box(x+d*4-2,y-4,5,8,ui_deep);
box(x+d*4-1,y-2,3,1,c);
}
box(x-1,y+4,3,2,c);
}
else if(name=="bag"){
box(x-6,y-3,13,9,c);
box(x-5,y-2,11,7,ui_deep);
box(x-3,y-6,7,3,c);
box(x-2,y-5,5,2,ui_deep);
box(x-5,y,11,1,c);
box(x-1,y,3,3,c);
}
else if(name=="map"){
for(let i of range(3)){
let top = y-5+(i%2)*2;
box(x-7+i*5,top,4,10,c);
box(x-6+i*5,top+1,2,8,ui_deep);
}
}
else if(name=="bolt"){
for(let i of range(6)){
box(x+1-i,y-6+i,3+i,1,c);
box(x-3,y+1+i,8-i,1,c);
}
}
else if(name=="arrow"){
for(let i of range(6)){
box(x-3+i,y-5+i,3,2,c);
box(x-3+i,y+5-i,3,2,c);
}
}
else{
mark(x,y,6,c);
mark(x,y,3,ui_deep);
box(x,y-2,2,3,c);
}
}
function ecg(x,y,c){
ribbon([point(x,y),point(x+11,y),point(x+15,y-4),point(x+19,y+6),point(x+24,y-10),point(x+29,y+2),point(x+33,y),point(x+50,y)],1.5,c);
}
function stage_frame(x,y,w,h,title,symbol){
plate(x+2,y+5,w,h,"020a17","071221");
plate(x,y,w,h,"091927","31515f");
box(x+16,y,58,2,ui_tint);
box(x+17,y+47,w-34,1,ui_line);
glyph(symbol,x+27,y+25,ui_tint);
label_at(320,y+31,title,ui_light,18);
ecg(x+w-70,y+25,"347379");
}
function button(i,title){
let rect = ui_rect(i);
let focus = ui_focus[i];
let push = 0.0;
if(choice==i){
push = ui_click;
}
let delta = int(3*focus-4*push);
let x = rect[0]-delta;
let y = rect[1]+int(2*push);
let w = rect[2]+2*delta;
let h = rect[3];
let edge = "243f50";
let fill = "102436";
let c = "b9d1da";
if(mode=="menu" && title=="Открытый мир"){
c = gold;
edge = gold;
fill = "332633";
}
if(i==choice){
edge = ui_tint;
fill = "124350";
c = ui_light;
if(detail>0){
box(x-2,y+2,w+4,h-4,"56ffe423");
}
}
if(push>0.25){
fill = "246c73";
}
plate(x,y,w,h,fill,edge);
if(choice==i){
box(x+3,y+5,2,h-10,ui_tint);
glyph("arrow",x+17,y+h*0.5,ui_tint);
}
if(mode=="menu" && title=="Открытый мир"){
fleck(x+w-16,y+14,4,gold);
}
if(mode=="settings" && i==4){
label_at(x+91,y+20,title,c,14);
label_at(x+235,y+20,["По зоне","Костный мозг","Лимфа","Очаг","Сумерки","Хлорофилл"][theme_id],ui_tint,13);
}
else if(mode=="settings" && i<3){
label_at(x+91,y+h*0.5+5,title,c,14);
if(i==0){
for(let j of range(5)){
let bar = "385569";
if(j<volume){
bar = ui_tint;
}
box(x+212+j*12,y+20-j*2,8,5+j*2,bar);
}
label_at(x+290,y+22,str(volume),ui_light,12);
}
else if(i==1){
label_at(x+239,y+22,["Минимум","Полные"][detail],ui_tint,13);
}
else{
label_at(x+239,y+22,["Оконный","Полный экран"][int(fullscreen)],ui_tint,13);
}
}
else{
label_at(x+w*0.5,y+h*0.5+5,title,c,14);
}
}
function button_list(){
let items = options();
for(let i of range(items.length)){
button(i,items[i]);
}
}
function title_scene(){
box(0,0,640,360,"03121dda");
for(let j of range(4)){
let count = 28+j*10;
let radius = 72+j*25;
for(let i of range(count)){
if((i+j*3)%17<3){
continue;
}
let a = i*6.283185/count+ui_clock*(0.14-0.065*j)*detail;
let x = 456+cos(a)*radius;
let y = 172+sin(a)*radius;
let c = "21505b";
if(i%7==0){
c = "5bbdaf";
if(j==3){
mark(x,y,3,c);
}
}
box(x,y,2,2,c);
}
}
halo(456,175,148,"20ebcc");
avatar(456,235+sin(ui_clock*2.3)*5*detail,8);
for(let i of range(4)){
let x = 456+(i%2*2-1)*86;
let y = 170+(int(i/2)*2-1)*84;
box(x-6,y,13,1,ui_tint);
box(x,y-6,1,13,ui_tint);
}
box(54,48,1,80,"326577");
ecg(66,48,ui_tint);
label_at(204,52,"THE LAST DEFENSE",ui_tint,12);
for(let k of range(4)){
let rows = brand[min(k,2)];
for(let j of range(7)){
for(let i of range(6)){
if(rows[j][i]=="1"){
let x = 65+k*54+i*7;
let y = 68+j*8;
box(x,y+3,7,8,"1d656e");
box(x,y,7,8,ui_light);
}
}
}
}
box(65,132,205,1,"357081");
button_list();
label_at(456,309,"C E L L   /   0 1",ui_tint,11);
label_at(168,345,"↑  ↓    Выбор     •     Enter    Принять",ui_muted,10);
}
function map_drawing(x,y,w,h,compact){
let extent = 640.0;
if(expedition){
extent = zone_length*1.0;
}
let sx = w/extent;
let sy = h/255.0;
for(let t of tiles){
let c = "577487";
if(t[0]<px){
c = "75cdc7";
}
box(x+t[0]*sx,y+(t[1]-65)*sy,max(2,t[2]*sx),2,c);
}
if(expedition){
for(let i of range(stations.length)){
let c = "517287";
if(i<=checkpoint_id){
c = ui_tint;
}
let sx_pos = x+stations[i]*sx;
box(sx_pos,y+202*sy,2,18*sy,c);
if(!compact){
glyph("plus",sx_pos,y+198*sy,c);
}
}
for(let barrier of locks){
if(barrier[3]==1){
box(x+barrier[0]*sx,y+7,2,h*0.82,red);
if(!compact){
mark(x+barrier[1]*sx,y+(barrier[2]-65)*sy,4,gold);
}
}
}
if(!compact){
for(let cache of caches){
if(cache[2]>0){
mark(x+cache[0]*sx,y+(cache[1]-65)*sy,4,gold);
}
}
}
}
let mx = x+px*sx;
let my = y+clamp((py-78)*sy,0,h);
if(!compact){
halo(mx,my,17,ui_tint);
mark(mx,my,6,ui_tint);
}
disc(mx,my,3,ui_light);
}
function location_text(){
if(roaming && vault){
return relics[region];
}
if(roaming){
return region_names[region];
}
if(expedition){
return sector_names[zone][sector];
}
return level_names[zone]+"   "+str(room+1)+" / "+str(routes[zone].length);
}
function hud(){
plate(7,6,159,47,"081925","254553");
glyph("plus",20,19,red);
for(let i of range(7)){
let x = 33+18*i;
box(x,15,15,8,"462133");
if(i>=hp && i<ui_hp){
box(x,15,15*clamp(ui_hp-i,0.0,1.0),8,"f9b9ae");
}
if(i<hp){
box(x,15,15*clamp(ui_hp-i,0.0,1.0),8,red);
box(x,15,14,1,"ffadad");
}
}
glyph("bolt",20,37,ui_tint);
box(33,32,122,6,"17374a");
box(33,32,clamp(ui_atp,0.0,100.0)*1.22,6,ui_tint);
for(let i of range(1,4)){
box(33+i*30,32,1,6,ui_deep);
}
if(expedition){
let guard_color = aqua;
if(recovery>0){
guard_color = ui_muted;
}
plate(8,56,95,17,"081925","254553");
label_at(55,68,"F  ПАРИРОВАНИЕ",guard_color,9);
box(12,71,87*clamp(1.0-recovery/42.0,0.0,1.0),1,aqua);
label_at(49,49,"ATP",ui_muted,9);
for(let i of range(11)){
let c = "355060";
if(i<int(ui_ammo+0.5)){
c = "91dbfe";
}
box(69+6*i,42,4,6,c);
}
label_at(147,50,str(int(energy/(13-2*pulse_rank))),ui_light,10+int(2*ui_ammo_flash*detail));
}
else{
label_at(91,49,"ATP   "+str(int(energy)),ui_tint,9);
}
if(ui_hit>0.0 && post_enabled){
box(12,6,149,2,red);
}
plate(174,6,193,39,"081925","254553");
label_at(270,21,location_text(),ui_light,11);
if(roaming){
for(let i of range(coords.length)){
let tint = "3b4760";
if(discovered.indexOf(i)>=0){
tint = aqua;
}
if(i==region){
tint = gold;
}
box(198+coords[i][0]*37,27+coords[i][1]*7,33,5,tint);
}
box(198+coords[region][0]*37+int((px-wx(region))*30/chunk_w),26+coords[region][1]*7,2,7,milk);
}
else{
map_drawing(185,23,170,18,true);
}
plate(375,6,80,31,"081925","254553");
glyph("coin",392,21,gold);
label_at(424,26,str(int(ui_cash+0.5)),gold,14+int(ui_cash_flash*3*detail));
for(let i of range(5)){
let x = 462+34*i;
let color = ui_muted;
let fill = "0b2031";
if(ui_focus[i]>0.15 || (i==2 && station_near())){
fill = "15525c";
color = ui_tint;
}
let delta = int(2*ui_focus[i]);
plate(x,6-delta,31,31+delta,fill,"2c5660");
glyph(ui_symbols[i],x+15,21-delta,color);
}
if(ui_hover>=0 && ui_hover<5){
plate(467,41,164,22,"081925","366678");
label_at(549,56,ui_headings[ui_hover]+"  ["+ui_shortcuts[ui_hover]+"]",ui_light,11);
}
if(boss && foes.length>0){
for(let e of foes){
if(e.k==3){
plate(193,51,254,26,"1b1326","772d47");
label_at(320,64,guardian_name()+"    /    ФАЗА "+str(phase),milk,10);
box(200,68,240,4,"43162c");
box(200,68,max(0,e.hp)*10,4,red);
}
}
}
if(roaming){
plate(8,76,95,16,"081925","254553");
label_at(55,88,"E   ЗАРЯД",gold,9);
box(12,90,87*min(1.0,charging/24.0),1,gold);
}
if(chain>1 && combo_time>0){
label_at(78,108,"СЕРИЯ  ×"+str(chain),gold,11);
}
if(duration>0){
let t = min(ease_out(ui_notice_age/0.24),ease_out(duration/16.0));
if(detail==0){
t = 1.0;
}
layer(0.98+0.02*t,(1-t)*14,t);
plate(42,312,556,31,"0a1c2a","377275");
mark(58,327,3,ui_tint);
label_at(320,332,message,ui_light,11);
box(54,341,532*duration/215.0,1,ui_tint);
layer(1.0,0.0,1.0);
}
}
function shop_screen(){
stage_frame(66,36,508,292,"Узел улучшений","plus");
label_at(320,102,"В наличии   ◆ "+str(cells),gold,12);
let names = ["Импульс","Подвижность"];
let first = ["Меньше расход ATP","Быстрее бег"];
let second = ["На II ранге +1 к урону","Чаще доступен рывок"];
for(let i of range(2)){
let rank = [pulse_rank,sprint_rank][i];
let cost = 8+2*i+6*rank;
let rect = ui_rect(i);
let x = rect[0];
let y = rect[1]-int(3*ui_focus[i]);
let edge = ui_line;
let fill = "0c2334";
if(choice==i){
edge = ui_tint;
fill = "103947";
y += int(3*ui_click);
}
plate(x,y,225,129,fill,edge);
glyph(["bolt","arrow"][i],x+22,y+23,ui_tint);
label_at(x+112,y+28,names[i],ui_light,16);
for(let j of range(2)){
let c = "415d6b";
if(j<rank){
c = ui_tint;
}
box(x+76+j*39,y+40,35,3,c);
}
label_at(x+112,y+64,first[i],ui_light,12);
label_at(x+112,y+81,second[i],ui_muted,11);
let price = "Купить   ◆ "+str(cost);
let price_color = gold;
if(rank==2){
price = "Максимальный ранг";
price_color = ui_tint;
}
else if(cells<cost){
price = "Не хватает   ◆ "+str(cost-cells);
price_color = "ffa995";
}
label_at(x+112,y+111,price,price_color,13);
}
if(shop_time>0.0){
label_at(320,262,shop_note,ui_tint,12);
}
else{
label_at(320,262,"Выбери улучшение мышью или стрелками",ui_muted,11);
}
button(2,"Вернуться");
}
function map_screen(){
if(roaming){
network_map();
return;
}
stage_frame(42,34,556,296,"Карта зоны","map");
label_at(320,101,level_names[zone]+"   /   "+location_text(),ui_light,13);
plate(63,112,514,123,"061420","214457");
for(let j of range(1,10)){
box(70+j*50,115,1,115,"102535");
}
for(let j of range(1,5)){
box(65,114+j*23,508,1,"102535");
}
map_drawing(74,120,490,104,false);
mark(105,254,4,milk);
label_at(134,258,"Вы",milk,11);
glyph("plus",199,254,ui_tint);
label_at(235,258,"Узел",ui_muted,11);
mark(303,254,4,gold);
label_at(365,258,"Тайник / реле",ui_muted,11);
box(472,248,3,12,red);
label_at(510,258,"Барьер",ui_muted,11);
button(0,"Назад");
}
function inventory_screen(){
stage_frame(69,35,502,293,"Инвентарь","bag");
glyph("coin",137,103,gold);
label_at(202,108,"Молекулы   "+str(cells),gold,13);
label_at(426,108,"Заряд   "+str(int(energy))+" / 100",ui_tint,13);
let double_jump = can_double();
let dash_ready = can_dash();
let ranks = ["Ранг "+str(pulse_rank)+" / 2","Ранг "+str(sprint_rank)+" / 2",["Закрыт","Открыт"][int(double_jump)],["Закрыт","Открыт"][int(dash_ready)]];
if(!expedition){
ranks[0] = "В экспедиции";
ranks[1] = "В экспедиции";
}
let names = ["Импульс","Подвижность","Двойной прыжок","Рывок"];
let controls = ["Q","A / D","Пробел","Shift"];
for(let i of range(4)){
let y = 124+i*36;
plate(91,y,458,31,"102638","204657");
glyph(["bolt","arrow","plus","arrow"][i],111,y+15,ui_tint);
label_at(215,y+20,names[i],ui_light,13);
label_at(355,y+20,ranks[i],ui_tint,12);
label_at(487,y+20,controls[i],ui_muted,12);
}
button(0,"Назад");
}
function summary_screen(){
let title = "Зона пройдена";
let line = level_names[zone];
let accent = ui_tint;
if(mode=="dead"){
title = "Мембрана разрушена";
accent = red;
line = "Возвращение к последней контрольной точке";
}
else if(mode=="win"){
title = "Очаг подавлен";
line = "Сердечный ритм стабилен. CELL-01 уходит в дозор.";
}
else if(zone<2){
line = level_names[zone]+"   →   "+level_names[zone+1];
}
plate(94,59,452,242,"091925","34505e");
box(126,59,388,2,accent);
halo(320,94,30,accent);
ecg(295,94,accent);
label_at(320,137,title,accent,24);
label_at(320,162,line,ui_light,13);
let seconds = int(stamp/60);
let values = [str(cells),str(lost),str(int(seconds/60))+" мин "+str(seconds%60)+" с"];
for(let i of range(3)){
let x = 181+i*139;
label_at(x,193,["МОЛЕКУЛЫ","ПОТЕРИ","ВРЕМЯ"][i],ui_muted,10);
label_at(x,215,values[i],ui_light,15);
}
button_list();
}
function render_game(){
draw_offset = 0.0;
backdrop();
if(mode=="play" || mode=="pause" || mode=="dead" || mode=="win" || mode=="complete" || mode=="shop" || mode=="map" || mode=="inventory"){
world();
if(mode=="play"){
hud();
if(ui_enter<1.0 && post_enabled){
layer(1.0,0.0,(1-ui_enter)*0.65);
box(0,0,640,360,"04101c");
layer(1.0,0.0,1.0);
}
return;
}
if(mode=="dead" && death<27){
return;
}
}
box(0,0,640,360,"040d1bb8");
let t = ui_enter;
if(mode=="dead" && detail>0){
t = ease_out((death-26+blend)/14.0);
}
layer(0.965+0.035*t,14*(1-t),t);
if(mode=="menu"){
title_scene();
}
else if(mode=="pause"){
stage_frame(175,36,290,278,"Пауза","pause");
button_list();
}
else if(mode=="graphics"){
graphics_screen();
}
else if(mode=="settings"){
stage_frame(137,40,366,278,"Настройки","bolt");
button_list();
label_at(320,309,"←  →   Изменить      •      F11   Экран",ui_muted,11);
}
else if(mode=="confirm"){
stage_frame(133,86,374,193,"Новая игра","plus");
label_at(320,157,"Заменить текущее сохранение?",ui_light,14);
button_list();
}
else if(mode=="shop"){
shop_screen();
}
else if(mode=="inventory"){
inventory_screen();
}
else if(mode=="map"){
map_screen();
}
else if(mode=="atlas"){
stage_frame(55,30,530,303,"Атлас клетки","book");
for(let i of range(atlas.length)){
let y = 95+25*i;
mark(78,y+3,2,ui_tint);
label_at(323,y+7,atlas[i],ui_light,12);
}
button_list();
}
else{
summary_screen();
}
layer(1.0,0.0,1.0);
}
let roaming = false;
let camera_y = 0.0;
let clip_y = 0.0;
let region = 0;
let anchor = 0;
let discovered = [0];
let genes = [];
let depleted = [];
let slain = [];
let active_chunks = [];
let region_names = ["Заброшенная поверхность","Исследовательская лаборатория","Заражённый биологический сектор","Токсичные коллекторы","Энергетический реактор","Подземные бездны","Центральное ядро"];
let coords = [[0,0],[1,0],[2,0],[0,1],[1,1],[2,1],[3,1]];
let chunk_w = 1280;
let chunk_h = 540;
function wx(i){
return coords[i][0]*chunk_w;
}
function wy(i){
return coords[i][1]*chunk_h;
}
function region_at(x,y){
for(let i of range(coords.length)){
if(x>=wx(i) && x<wx(i)+chunk_w && y>=wy(i) && y<wy(i)+chunk_h){
return i;
}
}
return -1;
}
function nearby_chunks(x,y){
let ids = [];
for(let i of range(coords.length)){
if(abs(wx(i)+chunk_w*0.5-x)<chunk_w*0.5+560 && abs(wy(i)+chunk_h*0.5-y)<chunk_h*0.5+310){
ids.push(i);
}
}
return ids;
}
function save_world(){
if(!world_write([1,anchor,cells,lost,stamp,pulse_rank,sprint_rank,region,discovered,genes,depleted,slain])){
tell("Ошибка записи мира");
}
}
let ledges = [[[220,402,123],[355,339,114],[486,280,158],[612,216,85],[465,154,83],[814,399,216],[956,327,145],[1110,268,114]],[[238,398,80],[320,330,70],[230,268,110],[354,205,310],[714,402,102],[830,344,79],[936,288,86],[1030,229,145],[907,164,92]],[[212,395,161],[409,340,104],[566,297,138],[726,246,152],[923,198,79],[770,131,112],[348,230,105],[1100,385,139],[1014,321,78]],[[215,409,106],[355,362,113],[490,304,139],[655,251,81],[811,194,225],[990,357,244],[414,174,90],[291,121,99]],[[236,403,95],[391,349,105],[548,289,184],[777,340,116],[911,269,106],[1055,211,137],[763,161,87],[416,210,105],[283,149,85]],[[235,391,69],[349,321,69],[451,257,69],[325,192,100],[228,135,85],[632,224,91],[792,290,81],[974,386,98],[1105,304,91],[957,211,80],[803,155,90]],[[234,407,168],[435,350,105],[582,295,115],[738,235,166],[993,167,119],[1088,364,130],[794,376,121],[464,166,135]]];
function enter_world(){
let a = world_read();
if(a.length!=12 || a[0]!=1 || a[1]<0 || a[1]>=coords.length){
a = [1,0,0,0,0,0,0,0,[0],[],[],[]];
}
roaming = true;
expedition = true;
run_seed = 3141;
zone = 0;
checkpoint_id = 0;
anchor = a[1];
cells = a[2];
lost = a[3];
stamp = a[4];
pulse_rank = clamp(a[5],0,2);
sprint_rank = clamp(a[6],0,2);
discovered = a[8];
genes = a[9];
depleted = a[10];
slain = a[11];
start_expedition();
}
function land_world(){
vault = false;
lift_to = -1;
region = anchor;
zone = region%3;
rebirth = 32;
impact = 0;
charging = 0;
flourish = 0;
hurt = 54;
stations = [];
px = wx(region)+130.0;
py = wy(region)+462.0;
lastx = px;
lasty = py;
prev_x = px;
prev_y = py;
active_chunks = [];
zone_length = 0;
for(let i of range(coords.length)){
zone_length = max(zone_length,wx(i)+chunk_w);
}
stream_chunks();
interpolate_frame(1);
tell(region_names[region]+"   •   M карта   •   B улучшения");
save_world();
}
function near_node(){
return abs(px-wx(region)-130)<56 && abs(py-wy(region)-462)<24;
}
function same_ids(a,b){
if(a.length!=b.length){
return false;
}
for(let i of range(a.length)){
if(a[i]!=b[i]){
return false;
}
}
return true;
}
function stream_chunks(){
let ids = nearby_chunks(px,py);
if(same_ids(ids,active_chunks)){
return;
}
active_chunks = ids;
let prev_foes = foes;
foes = [];
tiles = [];
gems = [];
springs = [];
caches = [];
vents = [];
for(let i of ids){
let x = wx(i);
let y = wy(i);
for(let k of range(4)){
tiles.push([x+k*320,y+462,320]);
}
for(let j of range(ledges[i].length)){
let p = ledges[i][j];
let t = [x+p[0],y+p[1],p[2]];
tiles.push(t);
let uid = i*100+j;
if(j%2==0 && depleted.indexOf(uid)<0){
gems.push([t[0]+p[2]*0.5,t[1]-23,uid]);
}
if(j==4 && depleted.indexOf(uid+50)<0){
caches.push([t[0]+22,t[1]-15,1,uid+50]);
}
if(j%3==1 && slain.indexOf(uid)<0){
let exists = false;
for(let e of prev_foes){
if(e.k!=3 && e.uid==uid){
foes.push(e);
exists = true;
}
}
if(!exists){
spawn((i+int(j/3))%3,t);
foes[foes.length-1].uid = uid;
}
}
}
tiles.push([x+secret_x[i]-60,y+119,120]);
if(slain.indexOf(i*100+80)<0){
let reused = false;
for(let e of prev_foes){
if(e.k!=3 && e.uid==i*100+80){
foes.push(e);
reused = true;
}
}
if(!reused){
spawn(i%3,[x+600,y+462,132]);
foes[foes.length-1].uid = i*100+80;
}
}
}
for(let e of prev_foes){
if(e.k==3){
foes.push(e);
}
}
}
let destination = 0;
let gene_titles = ["Второй прыжок","Рывок","Регенерация","Фильтр","Термозащита","Биосвет","Иммунитет"];
let map_titles = ["Поверхность","Лаборатория","Биосектор","Коллекторы","Реактор","Бездны","Ядро"];
function can_double(){
if(roaming){
return genes.indexOf(0)>=0;
}
return zone>0 || room>=5 || (expedition && furthest_x>=500);
}
function can_dash(){
if(roaming){
return genes.indexOf(1)>=0;
}
return zone>1 || (zone==1 && room>=5) || (expedition && (zone>0 || furthest_x>=1500));
}
function network_map(){
stage_frame(22,25,596,310,"Сеть узлов","map");
for(let i of range(coords.length)){
let x = 116+136*coords[i][0];
let y = 125+61*coords[i][1];
let edge = "294252";
if(discovered.indexOf(i)>=0){
edge = aqua;
}
if(destination==i){
edge = gold;
}
if(region_at(wx(i)+chunk_w,wy(i))>=0){
box(x+62,y,12,2,edge);
}
if(region_at(wx(i),wy(i)+chunk_h)>=0){
box(x,y+21,2,19,edge);
}
plate(x-62,y-22,124,44,"0b1c2a",edge);
label_at(x,y-3,map_titles[i],edge,12);
let status = "Нет связи";
if(discovered.indexOf(i)>=0){
status = "Перенос";
}
if(i==region){
status = "Вы здесь";
}
label_at(x,y+13,status,ui_muted,10);
if(genes.indexOf(i)>=0){
fleck(x+52,y+13,3,gold);
}
}
label_at(320,238,region_names[destination]+"   /   "+gene_titles[destination],gold,13);
label_at(320,260,"Стрелки и Enter или клик по узлу   •   M закрыть",ui_muted,11);
button(0,"Назад");
}
function evolve(i){
if(genes.indexOf(i)<0){
genes.push(i);
flourish = 50;
hp = 7;
energy = 100;
cloud(px,py-15,gold,32);
tone(970,0.32);
save_world();
tell("Мутация   •   "+gene_titles[i]);
}
}
function world_tick(){
if(vault){
vault_tick();
return;
}
if(genes.indexOf(2)>=0 && age%600==0 && hurt<=0){
hp = min(7,hp+1);
feeding = 22;
}
if(region<4){
let gene = ledges[region][2];
if(abs(px-wx(region)-gene[0]-36)<30 && abs(py-wy(region)-gene[1])<38){
evolve(region);
}
}
let next = region_at(px,py);
if(next>=0 && next!=region){
region = next;
zone = region%3;
tell(region_names[region]);
}
if(near_node() && anchor!=region){
anchor = region;
if(discovered.indexOf(region)<0){
discovered.push(region);
}
hp = 7;
save_world();
tell("Узел синхронизирован • M карта");
}
stream_chunks();
let local = px-wx(region);
if(region>=4 && genes.indexOf(region)<0 && !boss && local>=560){
boss = true;
shots = [];
age = 0;
spawn(3,[wx(region)+790,wy(region)+440,120]);
let guardian = foes[foes.length-1];
guardian.x = wx(region)+935;
guardian.y = wy(region)+327;
guardian.ox = guardian.x;
guardian.oy = guardian.y;
guardian.base = guardian.y;
guardian.home = guardian.x;
guardian.cool = 80;
guardian.hp = 16+(region-4)*4;
tell(guardian_name()+"   •   F отражает снаряды");
}
if(region==5){
vy = min(vy,5.5);
}
if(region==2 && local>730 && local<825 && vy<0 && tap("jump")){
vy = -12;
}
if(region==3 && genes.indexOf(3)>=0){
energy = min(100,energy+0.22);
}
if(region==0 && local>700 && local<780 && !ground){
vy -= 0.26;
}
if(region==1 && local>800 && local<914 && ground){
energy = min(100,energy+1.3);
}
if(region==4 && local>300 && local<400){
vy -= 0.29;
}
if(region==6 && phase>1){
energy = min(100,energy+0.08);
}
if(abs(local-hazards[region])<42 && py>wy(region)+437 && burst<=0 && danger(region)){
damage(false);
}
}
function world_art(){
if(vault){
vault_art();
return;
}
for(let i of active_chunks){
if(i<4 && genes.indexOf(i)<0){
let gene = ledges[i][2];
let gx = wx(i)+gene[0]+36;
let gy = wy(i)+gene[1]-24;
if(visible_x(gx,80)){
halo(gx,gy,32,gold);
for(let n of range(8)){
let dx = sin(clock_fx*0.06+n*0.72)*7;
disc(gx+dx,gy+n*3-11,2,gold);
disc(gx-dx,gy+n*3-11,2,aqua);
}
label_at(gx,gy-21,gene_titles[i],milk,10);
}
}
let x = wx(i)+130;
let y = wy(i)+462;
if(visible_x(x,140)){
halo(x,y-30,45,aqua);
disc(x,y-29,15,"126376");
disc(x,y-29,8+sin(clock_fx*0.09)*2,aqua);
let hint = "B • Узел";
if(i<3){
hint = "S ↓   /   B";
}
else if(i<6){
hint = "W ↑   /   B";
}
label_at(x,y-57,hint,milk,11);
}
draw_landmarks(i);
}
}
let pose = "idle";
let pose_age = 0;
let pose_squash = 0.0;
let pose_lean = 0.0;
let impact = 0;
let rebirth = 0;
let feeding = 0;
let flourish = 0;
let charging = 0;
let heavy = false;
let sequence_step = 0;
let shell_atlas = [];
function cache_shell(){
for(let j of range(12)){
let row = hero_shell[j];
let end = 0;
for(let i of range(15)){
if(i<end){
continue;
}
let v = "abcdef".indexOf(row[i]);
if(v>=0){
end = i+1;
for(let n of range(i+1,15)){
if(row[n]!=row[i]){
break;
}
end += 1;
}
shell_atlas.push([i,j,end-i,v]);
}
}
}
}
function animate_cell(was_grounded,fall_speed,facing_before){
impact = max(0,impact-1);
rebirth = max(0,rebirth-1);
feeding = max(0,feeding-1);
flourish = max(0,flourish-1);
let state = "idle";
let deform = 0.0;
let lean = 0.0;
if(impact>0){
state = "stun";
deform = min(0.37,impact*0.028);
lean = -face*impact*0.12;
}
else if(rebirth>16){
state = "spawn";
deform = (rebirth-16)*0.023;
}
else if(burst>0){
state = "dodge";
lean = face*1.6;
}
else if(parry>0){
state = "guard";
deform = 0.11;
}
else if(swing>0){
state = "strike";
lean = slash_x*1.4;
deform = -0.07+slash_y*0.1;
if(heavy){
state = "heavy";
lean *= 1.6;
}
else if(!ground){
state = "air";
}
else if(abs(vx)>2){
state = "lunge";
}
if(swing<7){
state = "recover";
lean *= swing/7.0;
}
}
else if(charging>0){
state = "charge";
deform = 0.15+sin(age*0.43)*0.06;
}
else if(!ground){
state = "fall";
if(vy<0){
state = "jump";
if(jumps==2){
state = "double";
lean = sin(vy*0.85)*1.5;
}
deform = -0.1;
if(was_grounded){
state = "push";
deform = 0.32;
}
}
}
else if(!was_grounded){
state = "land";
if(fall_speed>7){
state = "slam";
deform = 0.26;
cloud(px,py,aqua,6);
}
}
else if(down("down")){
state = "crouch";
deform = 0.37;
if(abs(vx)>2){
state = "slide";
lean = face*1.8;
}
}
else if(facing_before!=face || vx*face<0){
state = "turn";
lean = -2*face;
}
else if(abs(vx)>0.1){
state = "walk";
if(!down("left") && !down("right")){
state = "brake";
lean = -face*1.6;
}
else if(abs(vx)<1.5){
state = "start";
lean = face*1.6;
}
else if(abs(vx)>3){
state = "run";
}
}
if(state!=pose){
pose = state;
pose_age = 0;
}
pose_age += 1;
pose_lean += (lean-pose_lean)*0.42;
pose_squash += (deform-pose_squash)*0.57;
}
let lift_to = -1;
let secret_x = [627,1090,672,585,630,550,675];
let hazards = [910,547,688,820,517,1155,427];
let relics = ["Чёрный ящик","Журнал смены","Генная проба","Старая помпа","Пусковой код","Эхо зонда","Ключ хозяина"];
let hues = ["c7baff","64efff","ff769c","b1eb69","ff9955","8988ff","ff497f"];
function accessible(i){
if(i==2){
return can_dash();
}
if(i==4){
return genes.indexOf(3)>=0;
}
if(i==5){
return genes.indexOf(4)>=0;
}
if(i==6){
return genes.indexOf(5)>=0 && genes.indexOf(2)>=0 && can_double();
}
return true;
}
function gate_note(i){
return ["","","Нужен рывок из лаборатории","","Нужен фильтр из коллекторов","Победите стража реактора","Нужны биосвет, регенерация и второй прыжок"][i];
}
function ride_lift(){
let target = wy(lift_to)+462;
py = move_toward(py,target,7);
stream_chunks();
if(py==target){
ground = true;
lift_to = -1;
world_tick();
hurt = 54;
}
}
function danger(i){
if((i==3 && genes.indexOf(3)>=0) || (i==4 && genes.indexOf(4)>=0)){
return false;
}
return i==3 || (age+i*27)%150>85;
}
function draw_landmarks(i){
let x = wx(i);
let y = wy(i);
let c = hues[i];
let hx = x+hazards[i];
if(visible_x(hx,70)){
box(hx-46,y+457,92,5,"562745");
let tint = c;
if(danger(i)){
tint = red;
}
for(let n of range(13)){
let h = 3+sin(clock_fx*0.12+n)*2+int(danger(i))*15;
box(hx-45+n*7,y+462-h,6,h,tint);
}
if(danger(i)){
halo(hx,y+454,42,red);
}
}
let sx = x+secret_x[i];
if(visible_x(sx,70)){
plate(sx-59,y+49,118,69,"090e20",c);
for(let n of range(12)){
box(sx-56+n*10,y+52,6,63,c+"42");
}
fleck(sx,y+90,5,gold);
if(i==region && at_secret()){
label_at(sx,y+77,"W • Войти",milk,11);
}
}
if(boss && i==region){
for(let edge of [x+522,x+1268]){
box(edge-4,y,8,462,"ff426588");
for(let n of range(30)){
disc(edge+sin(n+clock_fx*0.13)*4,y+12+n*15,3,red);
}
}
}
if(visible_x(x+343,143)){
box(x+342,y+416,3,46,c);
plate(x+223,y+381,240,37,"061728",c);
label_at(x+343,y+395,records[i],milk,10);
label_at(x+343,y+410,clues[i],c,10);
}
let east = region_at(x+chunk_w,y);
if(east<0 || !accessible(east)){
if(visible_x(x+chunk_w,100)){
box(x+chunk_w-5,y,6,462,c+"90");
for(let n of range(14)){
disc(x+chunk_w-3,y+26+n*32,4,c);
}
if(east>=0){
label_at(x+chunk_w-140,y+410,gate_note(east),milk,10);
}
}
}
}
function architecture(){
let c = hues[region];
let tm = clock_fx*0.025;
for(let j of range(7)){
let x = j*118-int(camera_x*0.24)%118;
let y = 172+sin(j*3.4)*65-int(camera_y*0.12)%70;
if(region==0){
box(x, y,79,360,"14192e");
box(x+17,y-47,3,50,c+"55");
for(let k of range(4)){
box(x+8+k*17,y+12,9,21,c+"32");
}
}
else if(region==1){
box(x+7,0,38,360,"031524");
box(x+12,0,28,360,c+"2a");
disc(x+24,y+sin(tm+j)*29,11,c+"75");
box(x, y+51,54,10,"12394a");
}
else if(region==2 || region==3){
box(x,266,118,94,c+"15");
for(let k of range(11)){
disc(x+sin(tm+k*0.35)*9,320-k*14,13-k,"0b1425");
disc(x+sin(tm+k*0.35)*9,318-k*14,11-k,c+"42");
}
disc(x+sin(tm+3.5)*9,181,9+sin(tm+j)*3,c+"85");
if(region==3){
box(x,264+sin(j+tm)*3,118,3,c+"55");
}
}
else if(region==4){
disc(x,y,46,"251728");
for(let k of range(10)){
let a = tm+k*0.6283;
disc(x+cos(a)*42,y+sin(a)*42,8,c+"55");
}
disc(x,y,28,c+"52");
disc(x,y,19,"1a1628");
}
else if(region==5){
for(let k of range(9)){
box(x+k*5,0,6,y-k*9,"090c24");
}
fleck(x,y+sin(tm+j)*17,4,c);
}
else{
for(let k of range(12)){
let a = k*0.524+tm;
let radius = 37+sin(tm*3)*6;
disc(x+cos(a)*radius,y+sin(a)*radius,6,c+"52");
}
}
}
}
let records = ["Лог 01 • Последний сигнал снаружи","Лог 02 • CELL выращена из OMEGA","Лог 03 • Штамм помнит хозяина","Лог 04 • Стоки несут споры к реактору","Лог 05 • Жар запечатал нижний шлюз","Лог 06 • В темноте слышен пульс","Лог 07 • Разорвите петлю заражения"];
let clues = ["Ген наверху • S у узла ведёт вниз","Найдите рывок на левой башне","Ищите регенерацию среди спор","Фильтр на третьем уступе","Прыгайте через волну по полу","Смотрите вверх перед залпом","Зажмите E и отпустите для удара"];
function guardian_name(){
if(roaming && region==4){
return "ГЕЛИОС";
}
if(roaming && region==5){
return "МЕДУЗА";
}
return "OMEGA";
}
let vault = false;
let vault_routes = [[400,515,640,760,868],[440,555,656,540,406],[390,512,620,718,605],[435,529,417,537,683],[450,593,714,810,692],[429,565,708,592,464],[461,576,707,820,705]];
function at_secret(){
return abs(px-wx(region)-secret_x[region])<56 && abs(py-wy(region)-119)<20;
}
function toggle_vault(){
vault = !vault;
shots = [];
pulse_shots = [];
trail = [];
vx = 0;
vy = 0;
ground = true;
burst = 0;
hurt = 40;
active_chunks = [];
if(vault){
tiles = [];
foes = [];
gems = [];
caches = [];
px = wx(region)+348;
py = wy(region)+462;
tiles.push([wx(region)+300,py,320]);
tiles.push([wx(region)+620,py,320]);
for(let j of range(5)){
tiles.push([wx(region)+vault_routes[region][j]-49,py-63*(j+1),98]);
}
tell("Скрытый архив   •   Доберитесь до реликвии   •   W выход");
}
else{
px = wx(region)+secret_x[region];
py = wy(region)+119;
stream_chunks();
}
prev_x = px;
prev_y = py;
tone(536,0.2);
}
function vault_tick(){
if(abs(px-wx(region)-vault_routes[region][4])<42 && abs(py-wy(region)-147)<25 && depleted.indexOf(region*100+92)<0){
depleted.push(region*100+92);
cells += 9;
cloud(px,py-15,gold,22);
save_world();
tell(relics[region]+"  +9 молекул   •   W выход");
}
}
function vault_art(){
let x = wx(region);
let y = wy(region);
let c = hues[region];
for(let side of [302,939]){
box(x+side,y,7,462,c);
for(let k of range(14)){
box(x+side-6,y+k*33,18,8,"254559");
}
}
for(let j of range(5)){
let tx = x+vault_routes[region][j];
let ty = y+399-63*j;
box(tx-49,ty-3,98,3,c);
if(j==4 && depleted.indexOf(region*100+92)<0){
halo(tx,ty-28,28,gold);
fleck(tx,ty-28+sin(clock_fx*0.07)*5,10,gold);
label_at(tx,ty-54,relics[region],milk,12);
}
}
label_at(x+370,y+419,"W • Выйти",milk,11);
}
function checks(){let tests=[];function check(flag,name){if(!flag)throw Error(name);tests.push(name)}
pressed={ok:1};update_game();check(mode==='play'&&saved.length===7,'start')
pressed={esc:1};update_game();check(mode==='pause','pause')
pressed={ok:1};update_game();check(mode==='play','resume')
pressed={book:1};update_game();check(mode==='atlas','atlas');update_game()
zone=0;room=0;enter_room();ground=false;grace=4;held={jump:1};pressed={jump:1};update_game();check(vy<0&&jumps===1,'coyote');update_game();check(jumps===1,'lock')
enter_room();ground=false;grace=0;py=283;vy=3;update_game();pressed={};update_game();check(vy<0,'buffer')
room=5;enter_room();pressed={jump:1};update_game();update_game();check(jumps===2,'double')
zone=1;enter_room();pressed={dash:1};update_game();check(burst===10&&energy===75,'dash')
zone=0;room=3;enter_room();foes[0].hp=1;hp=3;px=foes[0].x;py=foes[0].y+10;held={};pressed={eat:1};update_game();check(hp===5&&foes.length===0,'eat')
hp=1;py=360;update_game();check(mode==='dead','death');pressed={ok:1};for(let i=0;i<30;i++)update_game();check(hp===7&&room===3&&lost===1,'checkpoint')
switch_to('menu');choice=0;pressed={ok:1};update_game();check(mode==='play'&&room===3,'continue')
return tests}
console.log(checks());saved=[];switch_to("menu");function run(){pressed={ok:1};update_game();let log=[],loc='',frames=0;
for(let step=0;step<65000;step++){
 if(mode==='win')return [mode,step,lost,log.length,log.slice(-4)]
 if(mode==='dead'){pressed={ok:1};update_game();continue}
 if(loc!==zone+':'+room){loc=zone+':'+room;frames=0;log.push([loc,hp,step])}
 if(++frames>2300||lost>5)return [mode,step,lost,log.slice(-6),px,py,foes]
 let e=foes[0],x=e?e.x:613,y=e?e.y+12:285
 if(!boss&&zone===0&&room<5&&ground){let t=tiles.slice(2).find(t=>t[0]>px+10&&t[0]<x-35);if(t){x=t[0]+t[2]*.5;y=t[1]}}
 if(ground&&x-px>95&&tiles.some(t=>t[1]===py&&t[0]+t[2]-px>5&&t[0]<px))y=999
 let dist=x-px,dy=py-y,dir=Math.sign(dist)
 let jump=ground&&y!==999&&(dy>24||abs(dist)>60||boss)
 if((zone||room>=5)&&!ground&&jumps<2&&vy>=-0.8&&(dy>13||abs(dist)>59))jump=true
 if(boss)jump=ground&&dy>44;held={jump:boss?jump:1,hit:1,left:dist< -8||(face===1&&dist< -2),right:dist>8||(face===-1&&dist>2)}
 pressed={jump,eat:1,dash:!ground&&jumps===2&&vy>=-1&&abs(dist)>93&&!boss}
 update_game()
}return log.slice(-5)}
let result=run();console.log(result);if(result[0]!=="win")throw Error("incomplete")
for (let seed of [1,37,1100,4922,49337,65520]) {
    const rooms = new Set();
    run_seed = seed;
    for (let z=0;z<3;z++) for (let r=0;r<routes[z].length;r++) {
        zone=z;room=r;branch=(r+seed)%2;
        if (z===2&&r===9) continue;
        const level=generated_room(),signature=JSON.stringify(level);
        if(rooms.has(signature)||signature!==JSON.stringify(generated_room()))throw Error('repeated or nondeterministic room');
        rooms.add(signature);
        let previous=[0,285,143];
        for(let tile of level.slice(0,3)){
            if(tile[0]-previous[0]-previous[2]>=55||previous[1]-tile[1]>82) throw Error('invalid platform gap: '+signature);
            previous=tile;
        }
    }
    if(rooms.size!==29)throw Error('missing room');
}
zone=1;room=3;branch=0;run_seed=461;enter_room();foes=[];px=605;py=217;held={};pressed={};play();
if(!wave_pending||branch!==1||room!==4)throw Error('upper gate');
let geometry=JSON.stringify(tiles);
resume_run();
if(run_seed!==461||geometry!==JSON.stringify(tiles))throw Error('resume changed room');
zone=1;room=3;enter_room();foes=[];px=605;py=285;play();
if(wave_pending||branch!==0||room!==4)throw Error('lower gate');
switch_to('menu');pointer_click(1,192,172);if(!tap('ok')||choice!==0)throw Error('mouse menu');
console.log('CELL_GENERATION_OK (6 seeds, 29 distinct layouts per seed, both routes and restored seed)');

function expeditionRun(seed){
saved=[0,0,0,0,0,seed,0,1,0,0,0];resume_run();
let history=[], key='';
for(let step=0;step<33000;step++){
  if(mode==='complete'){pressed={ok:1};motion_step();continue}
  if(mode==='win')return [mode,step,lost,history,px,hp];
  if(mode==='dead'){pressed={ok:1};update_game();if(lost>12)break;continue}
  if(key!==zone+':'+sector){key=zone+':'+sector;history.push([key,step,hp]);}
  const barrier=locks.find(l=>l[3]===1&&l[0]-px>=0&&l[0]-px<145);
  const foe=boss?foes.find(e=>e.k===3):barrier?foes.find(e=>e.guard===barrier[0]&&e.hp>0):null;
  let axis=1,jump=false,heal=false;
  if(foe){
    const dx=foe.x-px,dy=py-12-foe.y;
    axis=Math.sign(dx);if(abs(dx)<13){axis=0;face=Math.sign(dx)||face;}
    jump=(ground&&dy>27)||(!ground&&jumps<2&&vy>=-1&&dy>40); heal=foe.hp===1&&abs(dx)<47&&abs(dy)<42;
  } else {
    let edge=tiles.find(t=>t[1]===py&&px>=t[0]-5&&px<=t[0]+t[2]+5);
    jump=ground&&edge&&(edge[0]+edge[2]-px<22||vents.some(v=>v[0]-px>=8&&v[0]-px<40));
    let target=foes.find(e=>e.hp===1&&abs(e.x-px)<48&&abs(e.y-py+12)<42);
    heal=!!target;
  }
  held={right:axis>0,left:axis<0,hit:true,jump:!foe||jump,shoot:!!foe};
  pressed={jump, eat:heal};
  motion_step();interpolate_frame(.5);
}
return [mode,zone,sector,px,py,hp,lost,history.slice(-9),foes.length];
}
for(const seed of [1,37,5233,11000,65520]){const result=expeditionRun(seed);if(result[0]!=='win'||result[3].length!==19)throw Error(JSON.stringify(result));console.log('CELL_EXPEDITION_OK',seed,result[1],result[2]);}

function testUI(){
 const check=(v,msg)=>{if(!v)throw Error(msg)}
 const act=k=>{held={};pressed={[k]:true};motion_step();pressed={};ui_tick(0.5);interpolate_frame(1);render_game()}
 const click=(x,y)=>{pointer_click(1,x,y);motion_step();pressed={};ui_tick(0.5);interpolate_frame(1);render_game()}
 held={};pressed={};saved=[0,0,22,1,5800,5233,0,1,1,1,0];switch_to('menu');click(182,174)
 check(mode==='play','start');click(615,20);check(mode==='pause','pause')
 act('down');act('ok');check(mode==='inventory','items');act('esc');act('esc');click(475,20);check(mode==='map','map')
 act('map');click(545,20);check(mode==='shop','shop');click(400,165);check(sprint_rank===1&&cells===12,'buy')
 act('esc');act('book');check(mode==='atlas','atlas');act('book');act('esc');click(320,207);check(mode==='settings','settings')
 click(295,163);check(detail===0,'reduced effects');act('ok');act('esc');act('esc')
 px=2990;py=285;set_sector();check(mode==='complete','end');act('ok');check(zone===1&&mode==='play','next')
 let values=[]
 for(const fps of [30,60,120]){
   ui_atp=0;energy=100;ui_age=0;ui_mode=mode
   for(let i=0;i<fps/5;i++)ui_tick(1/fps)
   values.push([ui_atp,ui_enter])
 }
 check(Math.abs(values[0][0]-values[2][0])<0.00001&&Math.abs(values[0][1]-values[2][1])<0.00001,'frame rate')
 console.log("CELL_UI_BROWSER_OK",values)
}
testUI()

function testCounter(){
 const verify=(ok,msg)=>{if(!ok)throw Error(msg)}
 held={};pressed={};saved=[0,0,0,0,0,5233,0,1,0,0,0];resume_run()
 foes=[];shots=[[px+10,py-12,-2,0]];energy=30;delay=15;hurt=0
 const life=hp
 pressed={parry:true};motion_step()
 verify(hp===life&&shots.length===0&&pulse_shots.length===1&&pulse_shots[0][2]>0&&energy>=50&&delay===0,'counter')
 pressed={parry:true};motion_step();verify(parry<=0&&recovery>0,'cooldown')
 for(const x of [840,1680,2520]){
   prev_x=x-1;px=x+1;interpolate_frame(0);const a=parallax_offset(camera_x)
   interpolate_frame(1);verify(abs(parallax_offset(camera_x)-a)<0.1,'scroll')
 }
 zone=2;checkpoint_id=3;start_expedition();px=arena_x+16;py=285;set_sector()
 held={left:true};pressed={};for(let i=0;i<20;i++)motion_step()
 verify(boss&&px>=arena_x+12,'seal');interpolate_frame(1);render_game()
 console.log('CELL_COUNTER_SCROLL_SEAL_OK')
}
testCounter()

function testBiology(){
 const expect=(v,k)=>{if(!v)throw Error(k)}
 saved=[0,0,0,0,0,5233,0,1,0,0,0];resume_run()
 held={};pressed={};px=180;py=220;foes=[];camera_x=0
 pointer_move(180,100);launch_pulse()
 expect(pulse_shots[0][4]<-9.9&&abs(pulse_shots[0][2])<0.01,'vertical')
 shots=[[px+30,py-13,-1,0]];held={hit:true};combat()
 expect(shots.length===1,'sword cannot deflect')
 swing=0;held={mouse_hit:true};spawn(0,[150,189,60]);foes[0].hp=1;particles_enabled=false;combat()
 expect(foes.length===0&&dissolving.length===1&&slash_y<-.99,'upward melee')
 held={};shots=[];interpolate_frame(1);render_game()
 for(let n=0;n<29;n++)motion_step()
 expect(!dissolving.length,'cleanup')
 switch_to("settings");choice=4
 for(let n=1;n<=6;n++){pressed={ok:true};motion_step();render_game();expect(theme_id===n%6,'palette')}
 console.log('CELL_AIM_RUPTURE_THEME_OK')
}
testBiology()

function worldTest(){
 slot=[];held={right:true};pressed={};enter_world()
 for(let n=0;n<350;n++)motion_step()
 if(region!==1||anchor!==1)throw Error('walk')
 held={};enter_world();if(region!==1||!near_node())throw Error('save')
 hurt=0;damage(false);motion_step();if(pose!=='stun')throw Error('hit')
 held={charge:true};for(let n=0;n<32;n++)motion_step()
 held={};motion_step();if(!heavy)throw Error('charge')
 console.log("WORLD_CONTROL_OK")
}
worldTest()

function playWorld(){
 slot=[];held={};pressed={};switch_to("menu");slot=[];choice=options().indexOf("Открытый мир");pressed={ok:true};motion_step();pressed={}
 let stage=0, step=0
 const route=[0,1,2,3,4,5,6]
 for(let frame=0;frame<14500;frame++){
  if(mode==='win'){console.log("WORLD_WIN",frame,lost,genes);return}
  if(mode==='dead'){pressed={ok:true};motion_step();step=0;continue}
  let i=route[stage],x=wx(i)+130,y=wy(i)+462
  if(genes.includes(i)){
   console.log("WORLD_GENE",i,frame,hp);stage++;step=0;continue
  }
  pressed={};held={}
  if(i===3&&region<3&&region!==0){
    pressed={map:true};motion_step();pressed={};pointer_click(1,116,125);motion_step();continue
  }
  if(i===3&&region===0){pressed={down:true};motion_step();continue}
  if(i===region&&i<4){
    let t=ledges[i][step]
    x=wx(i)+t[0]+36;y=wy(i)+t[1]
    if(ground&&Math.abs(py-y)<1&&Math.abs(px-x)<33&&step<2){step++;continue}
    if(ground&&py-y>92){step=Math.max(0,step-1);continue}
  }
  if(i>=4)x=wx(i)+735
  let dx=x-px
  let target=foes.filter(e=>Math.abs(e.x-px)<350&&Math.abs(e.y-py)<290&&(!boss||e.k===3)).sort((a,b)=>Math.hypot(a.x-px,a.y-py)-Math.hypot(b.x-px,b.y-py))[0]
  if(target)pointer_move(target.x-camera_x,target.y-camera_y)
  let jump=(i===region&&i<4&&py>y+1&&Math.abs(dx)<160)||(boss&&frame%65<9)
  held={right:dx>12,left:dx< -12,jump:true,mouse_hit:!!target,shoot:!!target}
  pressed={jump:ground&&jump,parry:shots.some(b=>abs(px-b[0])<30&&abs(py-13-b[1])<28),eat:true}
  motion_step();interpolate_frame(1)
  if(frame%2500===0)console.log("WORLD_POS",region,px,py,i,step,mode,anchor,hp)
 }
 throw Error('world replay '+[stage,step,px,py,hp,genes,lost])
}
playWorld()

for(let i=0;i<7;i++){
 anchor=i;start_expedition();px=wx(i)+secret_x[i];py=wy(i)+119;pressed={up:true};held={};motion_step()
 if(!vault)throw Error('entrance')
 pressed={};px=wx(i)+vault_routes[i][4];py=wy(i)+147
 const before=cells;motion_step();interpolate_frame(1);render_game();motion_step()
 if(cells!==before+9)throw Error('relic')
 pressed={up:true};motion_step()
 if(vault||!at_secret())throw Error('return')
}
console.log("WORLD_ARCHIVES_OK")
