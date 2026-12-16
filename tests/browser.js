const {abs,min,max,sin,cos,atan2,trunc:int}=Math,str=String,clamp=(n,a,b)=>max(a,min(b,n)),move_toward=(n,b,k)=>n+clamp(b-n,-k,k);
function range(a,b,s=1){if(b===undefined){b=a;a=0}let v=[];for(let i=a;s>0?i<b:i>b;i+=s)v.push(i);return v}
let held={},pressed={};const tap=k=>!!pressed[k],down=k=>!!held[k];
function screen(){}function tone(){}function persist(){return true}function box(){}function disc(){}function label_at(){}
function new_seed(){return 0}
function point(x,y){return [x,y]}
function ribbon(){}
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
let mouse_x = -1.0;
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
function pointer_move(x,y){
mouse_x = x;
let menu_x = 320;
if(mode=="menu"){
menu_x = 192;
}
if(y>=160 && abs(x-menu_x)<=104){
let row = int((y-160)/31);
if(row<options().length && y-160-row*31<27){
choice = row;
return true;
}
}
return false;
}
function pointer_click(button,x,y){
let on_menu = pointer_move(x,y);
if(mode=="play"){
if(button==1){
if(x>=604 && y>=0 && y<=30){
pressed["esc"] = true;
}
else if(x>=552 && x<601 && y>=0 && y<=30){
pressed["book"] = true;
}
else{
return "mouse_hit";
}
}
else if(button==2){
return "eat";
}
else if(button==3 || button==4){
return "dash";
}
else if(button==5){
return "jump";
}
}
else if(button==1 && (on_menu || mode=="dead" || mode=="win" || mode=="atlas")){
pressed["ok"] = true;
}
return "";
}
function tell(s){
message = s;
duration = 215;
}
function cloud(x,y,c,n){
for(let i of range(min(n,max(0,160-sparks.length)))){
sparks.push([x,y,sin(i*7.7)*2.1,cos(i*7.7)*2.1-0.8,24,c]);
}
}
function spawn(k,t){
let life = [3,3,4,24][k];
let x = t[0]+t[2]*0.5;
let y = t[1]-11;
if(k == 3){
x = 440;
y = 243;
}
foes.push({"k":k,"x":x,"y":y,"ox":x,"oy":y,"home":x,"base":y,"span":t[2]*0.5-11,"hp":life,"cool":75+room_roll(int(x)%13,31)*int(run_seed>0),"flash":0,"dir":1});
}
function checkpoint(){
saved = [zone,room,cells,lost,stamp,run_seed,branch];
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
swing = 0;
hurt = 0;
tiles = [[0,285,143],[500,285,140]];
foes = [];
shots = [];
sparks = [];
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
zone = saved[0];
room = saved[1];
cells = saved[2];
lost = saved[3];
stamp = saved[4];
run_seed = 0;
branch = 0;
if(saved.length==7){
run_seed = saved[5];
branch = saved[6];
}
enter_room();
}
function damage(fall){
if(hurt <= 0 || fall){
hp -= 1;
chain = 0;
hurt = 68;
tone(108,0.25);
cloud(px,py-10,"ff5079",16);
if(hp <= 0){
mode = "dead";
death = 0;
lost += 1;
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
cells += 1;
energy = min(100.0,energy+12);
if(cells%8 == 0){
hp = min(7,hp+1);
}
tone(986,0.1);
}
function fire(e,a,s){
shots.push([e.x,e.y,cos(a)*s,sin(a)*s]);
}
function combat(){
let eat = tap("eat");
if((down("hit") || down("mouse_hit") || tap("mouse_hit")) && swing <= 0 && burst <= 0){
if((down("mouse_hit") || tap("mouse_hit")) && abs(mouse_x-px)>4){
face = 1;
if(mouse_x<px){
face = -1;
}
}
swing = 21;
tone(216,0.09);
}
for(let i of range(foes.length-1,-1,-1)){
let e = foes[i];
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
e.y = 222+cos(age*0.04)*32;
}
let dx = e.x-px;
let dy = e.y-py+12;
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
e.cool = 111-17*phase;
if(phase > 1){
for(let j of range(phase*3)){
fire(e,age*0.05+j*6.283185/(phase*3),1.45);
}
}
if(phase == 3 && gems.length<10){
gems.push([e.x,265]);
}
}
}
let extra = 0;
if(e.k == 3){
extra = 20;
}
if(eat && e.hp == 1 && e.k != 3 && abs(dx)<61 && abs(dy)<48){
hp = min(7,hp+2);
energy = 100.0;
hurt = 40;
e.hp = 0;
eat = false;
cloud(e.x,e.y,"83ffe5",20);
}
else if(swing >= 14 && e.flash <= 0 && abs(dx)<51+extra && dx*face > -17-extra && abs(dy)<35+extra){
e.hp -= 1;
if(e.k==3 && (e.hp==16 || e.hp==8)){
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
if(boss){
mode = "win";
tone(1245,0.7);
return;
}
if(foes.length == 0){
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
if(run_seed>0 && swing>=14 && abs(shot_dx)<54 && shot_dx*face>=0 && abs(b[1]-py+13)<30){
shots.splice(i,1);
energy = min(100.0,energy+5);
cloud(b[0],b[1],aqua,6);
tone(880,0.07);
}
else if(abs(b[0]-px)<11 && abs(b[1]-py+12)<14 && burst <= 0){
damage(false);
shots.splice(i,1);
}
else if(b[0]<0 || b[0]>640 || b[1]<0 || b[1]>360){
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
swing -= 1;
burst -= 1;
buffer -= 1;
grace -= 1;
energy = min(100.0,energy+0.19);
let axis = 0;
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
vx = move_toward(vx,axis*3.1,0.54);
if(buffer>0 && (grace>0 || (jumps<2 && (zone>0 || room>=5)))){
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
if(!down("jump") && vy < -4){
vy = -4;
}
vy = min(10.0,vy+0.48);
if(tap("dash") && delay<=0 && energy>=25 && (zone>1 || (zone==1 && room>=5))){
energy -= 25;
burst = 10;
delay = 32;
vx = face*10.0;
vy = 0;
tone(145,0.19);
}
}
if(burst > 0){
cloud(px,py-10,"5ffff0",3);
}
else if(delay == 22){
vx = face*3;
}
px = clamp(px+vx,10,627);
let old = py;
py += vy;
ground = false;
for(let t of tiles){
if(px>=t[0]-5 && px<=t[0]+t[2]+5 && old<=t[1] && py>=t[1] && vy>=0){
py = t[1];
vy = 0;
ground = true;
lastx = clamp(px,t[0]+9,t[0]+t[2]-9);
lasty = py;
}
}
if(py>350){
damage(true);
return;
}
for(let i of range(gems.length-1,-1,-1)){
let g = gems[i];
if(abs(px-g[0])<17 && abs(py-12-g[1])<24){
gems.splice(i,1);
collect();
}
}
combat();
if(mode=="play" && foes.length==0 && px>=597){
if(has_fork() && ground && abs(py-217)<2){
exit_room(1);
}
else if(py>=237){
exit_room(0);
}
}
}
function options(){
if(mode == "menu"){
if(saved.length>0){
return ["Продолжить","Новая игра","Настройки","Атлас"];
}
return ["Новая игра","Настройки","Атлас"];
}
if(mode == "pause"){
return ["Вернуться","Настройки","Атлас","В главное меню"];
}
if(mode == "settings"){
return ["Звук   "+str(volume)+" / 5","Эффекты   "+["низкие","высокие"][detail],"Сменить режим экрана","Назад"];
}
if(mode == "confirm"){
return ["Отмена","Начать заново"];
}
return [];
}
function switch_to(s){
mode = s;
choice = 0;
}
function update_game(){
tick += 1;
if(tap("full")){
screen();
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
if(mode=="play"){
if(tap("esc")){
switch_to("pause");
}
else if(tap("book")){
prior = "play";
switch_to("atlas");
}
else{
play();
}
return;
}
if(mode=="dead"){
death += 1;
if(death>28 && tap("ok")){
resume_run();
}
return;
}
if(mode=="win"){
if(tap("ok")){
switch_to("menu");
}
return;
}
if(mode=="atlas"){
if(tap("esc") || tap("book") || tap("ok")){
switch_to(prior);
}
return;
}
if(tap("esc")){
if(mode=="pause"){
switch_to("play");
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
if(tap("up")){
choice = (choice+items.length-1)%items.length;
}
if(tap("down")){
choice = (choice+1)%items.length;
}
if(tap("ok")){
let item = items[choice];
tone(660,0.12);
if(mode=="settings"){
if(choice==0){
volume = (volume+1)%6;
}
else if(choice==1){
detail = 1-detail;
}
else if(choice==2){
screen();
}
else{
switch_to(prior);
}
}
else if(item=="Новая игра" && saved.length>0){
switch_to("confirm");
}
else if(item=="Новая игра" || item=="Начать заново"){
saved = [0,0,0,0,0,new_seed(),0];
resume_run();
}
else if(item=="Продолжить"){
resume_run();
}
else if(item=="Вернуться"){
switch_to("play");
}
else if(item=="Атлас"){
prior = mode;
switch_to("atlas");
}
else if(item=="Настройки"){
prior = mode;
switch_to("settings");
}
else{
switch_to("menu");
}
}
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
prev_x = px;
prev_y = py;
for(let e of foes){
e.ox = e.x;
e.oy = e.y;
}
update_game();
if(old_room!=room || old_zone!=zone || old_mode!=mode || abs(px-prev_x)>14 || abs(py-prev_y)>16){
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
}
function fleck(x,y,r,c){
box(x-r,y,r*2+1,1,c);
box(x,y-r,1,r*2+1,c);
box(x-1,y-1,3,3,c);
}
function halo(x,y,r,c){
if(detail>0){
for(let i of range(1,5)){
disc(x,y,r*i/4.0,c+"10");
}
}
disc(x,y,r*0.34,c+"18");
}
function backdrop(){
let sky = ["150f29","051729","190d24"][zone];
let tone_mid = ["68204b","095062","781936"][zone];
let lit = ["ff846f","5cffdc","ff435c"][zone];
let shadow = ["130f23","041429","130b1b"][zone];
let shift = draw_x*0.09;
let tm = clock_fx*0.012;
box(0,0,640,360,sky);
for(let i of range(10)){
disc(365-shift,95,395-i*34,tone_mid+"32");
}
for(let j of range(8)){
let x = (113*j+room*51+808-int(shift))%800-72;
let y = (j*131+zone*17)%260+30;
let r = 30+(j*31)%53;
disc(x,y,r,lit+"13");
disc(x+2,y+3,r-3,shadow+"b0");
disc(x+6,y-2,r-9,tone_mid+"51");
disc(x+11,y-6,r*0.39,shadow+"68");
if(detail>0){
for(let n of range(12)){
let a = j+n*2.4+tm*0.09;
disc(x+cos(a)*r*0.81,y+sin(a)*r*0.81,1+n%4,lit+"23");
}
}
}
for(let j of range(5)){
let seed = room*17+j*97;
let points = [];
for(let i of range(-14,177,4)){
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
for(let i of range(27+detail*39)){
let x = (i*107+810-draw_x*0.24+clock_fx*(0.11+0.07*(i%4)));
x -= int(x/730)*730+40;
let y = (i*83+zone*13)%335+sin(tm+i)*12;
if(i%8==0){
disc(x,y,10,tone_mid);
disc(x-1,y-2,8,lit+"60");
disc(x+1,y-1,6,shadow+"ae");
box(x-5,y-8,6,2,lit+"99");
}
else{
box(x,y,1+i%2,1+i%2,lit+"9a");
}
}
for(let i of range(44)){
let x = i*16-14;
let h = 22+sin(i*0.71)*10+cos(i*0.35)*8;
disc(x,363-h*0.4,h,tone_mid);
disc(x,367-h*0.4,h,shadow);
if(detail>0){
let stem = [point(x,352-h*1.26),point(x+sin(i+tm)*3,346-h*1.26),point(x+sin(i+2.1+tm)*3,340-h*1.26)];
ribbon(stem,2,tone_mid);
disc(x+sin(i+2.1+tm)*3,340-h*1.26,2,lit+"88");
}
let cap = 9+sin(i*0.4+room)*8;
disc(x,20,cap+6,shadow);
}
}
function tissue(t){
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
for(let j of range(12)){
let row = hero_shell[j];
for(let i of range(15)){
let v = "abcdef".indexOf(row[i]);
if(v>=0){
let ax = hx+(i-7)*sx+(5-j)*tilt*0.26;
let ay = hy+(j-6)*sy;
box(ax-sx*0.5,ay,sx,sy,colors[v]);
}
}
}
let blink = 2.25;
if(int(tm+75)%209<6){
blink = 0.65;
}
for(let side of range(-1,2,2)){
let eye_x = hx+(side*2.2+0.46*f)*sx;
box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),1.35*s,blink*sy,aqua);
box(eye_x-0.65*s,hy+sy*(0.96-blink*0.5),s,s*0.72,milk);
}
if(swing>=10 && s==2){
let prog = clamp((21-swing+blend)/12.0,0.0,1.0);
let arc = -1.52+prog*3.35;
for(let i of range(27)){
let a = arc-i*0.064;
let radius = 47-i*0.45;
let ax = hx+face*cos(a)*radius;
let ay = hy+sin(a)*radius*0.72;
disc(ax,ay,5-i*0.16,"51e9ee66");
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
for(let i of range(12)){
let a = i*0.523599+tm*0.011*phase;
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
box(195,48,252,4,"441931");
box(195,48,e.hp*10.5,4,red);
label_at(320,44,"OMEGA   /   ФАЗА "+str(phase),milk,10);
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
function world(){
for(let t of tiles){
tissue(t);
}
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
for(let g of gems){
let y = g[1]+sin(clock_fx*0.07+g[0])*3;
halo(g[0],y,17,gold);
let w = 1+abs(sin(clock_fx*0.055+g[0]))*3;
for(let j of range(-5,6)){
let width = w*(1-abs(j)*0.16);
box(g[0]-width,y+j,width*2,1,gold);
}
box(g[0]-1,y-3,1,6,milk);
}
for(let e of foes){
creature(e);
}
for(let b of shots){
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
box(p[0]-p[2]*(1-blend),p[1]-p[3]*(1-blend),2,2,p[5]);
}
box(0,0,640,31,ink+"dd");
for(let i of range(7)){
let c = "45314c";
if(hp>i){
c = red;
}
let x = 17+13*i;
box(x-4,7,9,5,c);
box(x-3,6,3,1,c);
box(x+1,6,3,1,c);
box(x-3,12,7,1,c);
box(x-2,13,5,1,c);
box(x-1,14,3,1,c);
box(x-3,7,2,2,"ffffff99");
}
box(12,20,100,4,"2d3852");
box(12,20,energy,4,aqua);
for(let i of range(1,4)){
box(12+25*i,20,1,4,ink);
}
label_at(133,26,"ATP",aqua,9);
label_at(320,20,str(zone+1)+"   /   "+level_names[zone]+"     "+str(room+1)+" · "+str(routes[zone].length),milk,13);
label_at(518,20,"◆ "+str(cells),gold,12);
box(552,3,49,24,"164052");
box(604,3,33,24,"164052");
label_at(576,20,"АТЛАС",aqua,10);
label_at(620,20,"Ⅱ",aqua,15);
if(chain>1 && combo_time>0){
label_at(83,47,"СЕРИЯ ×"+str(chain),gold,12);
}
if(duration>0){
box(37,311,566,30,ink+"ed");
label_at(320,331,message,milk,12);
}
}
function render_game(){
backdrop();
if(mode=="play" || mode=="pause" || mode=="dead" || mode=="win"){
world();
if(mode=="play" || (mode=="dead" && death<27)){
return;
}
}
box(0,0,640,360,ink+"a4");
if(mode=="atlas"){
label_at(320,57,"АТЛАС   /   CELL-01",aqua,22);
for(let i of range(atlas.length)){
label_at(320,95+i*29,atlas[i],milk,13);
}
label_at(320,319,"TAB   •   Закрыть",gold,12);
return;
}
if(mode=="dead" || mode=="win"){
if(mode=="win"){
label_at(320,103,"ОЧАГ ПОДАВЛЕН",aqua,32);
label_at(320,146,"Сердечный ритм стабилен. CELL-01 уходит в дозор.",milk,15);
label_at(320,188,"Молекулы   "+str(cells)+"      Потери   "+str(lost)+"      Время   "+str(int(stamp/60))+" с",gold,13);
label_at(320,254,"КОНЕЦ ДЕМОВЕРСИИ    /    ENTER",milk,13);
}
else{
label_at(320,138,"МЕМБРАНА РАЗРУШЕНА",red,27);
label_at(320,205,"ENTER   •   Возродиться у контрольной точки",milk,15);
}
return;
}
let x = 320;
if(mode=="menu"){
x = 192;
halo(460,171,139,aqua);
avatar(460,236+sin(clock_fx*0.045)*6,8);
for(let i of range(40)){
let a = i*0.157+clock_fx*0.003;
box(460+cos(a)*89,171+sin(a)*89,3,3,aqua+"70");
}
label_at(x,100,"C E L L",milk,54);
label_at(x,129,"T H E    L A S T    D E F E N S E",aqua,12);
}
else if(mode=="pause"){
label_at(x,110,"ПАУЗА",milk,26);
}
else if(mode=="confirm"){
label_at(x,110,"Заменить сохранение?",milk,22);
}
else{
label_at(x,110,"НАСТРОЙКИ",milk,24);
}
let items = options();
for(let i of range(items.length)){
let c = "a0b7cb";
if(i == choice){
c = aqua;
box(x-104,160+i*31,208,27,"164052");
box(x-104,160+i*31,3,27,aqua);
}
label_at(x,179+i*31,items[i],c,15);
}
label_at(320,332,"Мышь или ↑ ↓ / Enter    •    F11  Экран",milk,11);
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
