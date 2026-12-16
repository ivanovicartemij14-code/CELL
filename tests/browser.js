const {abs,min,max,sin,cos,atan2,trunc:int}=Math,str=String,clamp=(n,a,b)=>max(a,min(b,n)),move_toward=(n,b,k)=>n+clamp(b-n,-k,k);
function range(a,b,s=1){if(b===undefined){b=a;a=0}let v=[];for(let i=a;s>0?i<b:i>b;i+=s)v.push(i);return v}
let held={},pressed={};const tap=k=>!!pressed[k],down=k=>!!held[k];
function screen(){}function tone(){}function persist(){return true}function box(){}function disc(){}function label_at(){}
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
let hints = ["CELL-01, очнись. Иди вправо [D] и прыгай [Пробел].","Удерживай прыжок дольше, чтобы подняться выше.","[J] Удар мембраной. Уничтожь носителя для прохода.","Золотой контур — цель ослабла. [K] Поглотить и вернуть HP.","Собери молекулы. Каждые 8 дают единицу здоровья.","Открыт второй прыжок. Нажми пробел ещё раз в воздухе.","Синие споры летят по прямой. Перепрыгни их.","[Tab] Атлас клетки. Возвращайся той же клавишей.","Сигнал OMEGA пробился в ткани. Очисти переход."];
let atlas = ["Костный мозг образует клетки крови из стволовых клеток.","Лейкоциты участвуют в защите организма от инфекций.","Фагоцитоз — захват и переваривание частиц клеткой.","АТФ переносит энергию для клеточных процессов.","Антиген — структура, которую распознаёт иммунная система.","Клетки памяти ускоряют повторный иммунный ответ.","CELL-01 и инфекция OMEGA вымышлены."];
function tell(s){
message = s;
duration = 215;
}
function cloud(x,y,c,n){
for(let i of range(n)){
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
foes.push({"k":k,"x":x,"y":y,"home":x,"base":y,"span":t[2]*0.5-11,"hp":life,"cool":75,"flash":0,"dir":1});
}
function checkpoint(){
saved = [zone,room,cells,lost,stamp];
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
for(let t of layouts[code]){
tiles.push(t);
if(!boss){
gems.push([t[0]+t[2]*0.5,t[1]-38]);
}
}
duration = 0;
if(zone == 0){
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
if(room%3 == 0 || boss || (room == 5 && zone < 2)){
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
enter_room();
}
function damage(fall){
if(hurt <= 0 || fall){
hp -= 1;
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
if(down("hit") && swing <= 0 && burst <= 0){
swing = 21;
tone(216,0.09);
}
for(let i of range(foes.length-1,-1,-1)){
let e = foes[i];
e.flash -= 1;
e.cool -= 1;
if(e.k == 0){
e.x += e.dir*0.88;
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
fire(e,a,2.1);
e.cool = 141;
if(e.k >= 2){
fire(e,a+0.36,1.9);
fire(e,a-0.36,1.9);
e.cool = 115;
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
if(boss){
mode = "win";
tone(1245,0.7);
return;
}
if(foes.length == 0){
tell("Мембрана открыта • Иди к свету справа");
}
}
else if(abs(dx)<17+extra && abs(dy)<19+extra && burst <= 0 && e.flash <= 0){
damage(false);
}
}
for(let i of range(shots.length-1,-1,-1)){
let b = shots[i];
b[0] += b[2];
b[1] += b[3];
if(abs(b[0]-px)<11 && abs(b[1]-py+12)<14 && burst <= 0){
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
if(axis != 0){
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
if(mode == "play" && foes.length==0 && px>=597 && py>=237){
room += 1;
if(room >= routes[zone].length){
zone += 1;
room = 0;
}
enter_room();
tone(740,0.34);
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
saved = [0,0,0,0,0];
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
let hero = ["    aa    a  ","   abba  ab  ","  abbbbaabca "," abbbbbbbbca ","abbbdddddbbca","abbddbddbdcca","acbddbddbdcca"," acbdddddcca "," accbbbbccca ","  acceeecca  ","   aeeeeea   "];
let crawler = [" a  a   a  a "," ba acaca ab ","  abbbbbcba  "," abdddddddca ","abddbdbdbddca"," accddddccca ","  aacccccaa  "," aa a   a aa "];
let wing = ["a    a a    a","ab  abbba  ba","acbabbbbabcca"," accbdddcbca ","  acbdbdccca ","   acdddcca  ","   aacccaa   ","  a  aca  a  "];
let pod = ["     aaa     ","    abbba    ","  aabbcbbaa  "," abbccccc b a"," abdddbddcca "," acdddddddca ","  accbbbcca  ","  aacccccaa  "," aa  aca  aa "];
let omega = ["  a    a    a  ","  ab  aba  ba  ","  acabbcbbaca  "," aabcccccccbaa ","abccbbbbbbbccba"," accbdddddbcca ","  acddbdbddca  ","abccddbdbddccba"," accbdddddbcca "," aacccbbbcccaa ","ab aacccccaa ba","  ab  aca  ba  ","  a  a   a  a  "];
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
function halo(x,y,r,c){
if(detail>0){
disc(x,y,r,c+"0d");
disc(x,y,r*0.68,c+"15");
}
disc(x,y,r*0.39,c+"22");
}
function backdrop(){
let sky = ["130f23","071426","180b20"][zone];
let vein = ["972f59","16647b","a62547"][zone];
let pink = ["fb6474","3fe3c7","ff435c"][zone];
box(0,0,640,360,sky);
for(let i of range(13)){
let x = (i*197+533+room*31-int(px*0.06))%820-80;
let y = (i*103+zone*43)%360;
disc(x,y,82,vein+"21");
disc(x,y,74,sky+"66");
disc(x+14,y+3,33,vein+"18");
}
for(let j of range(3)){
for(let i of range(0,690,6)){
let x = i-21-int(px*0.16)%20;
let y = 55+j*136+sin((i+room*51+int(px*0.16))*0.013+j)*49;
disc(x,y,13-j*3,vein+"27");
disc(x,y-6,3,pink+"10");
}
}
for(let i of range(32+detail*34)){
let x = (i*107+820-int(px*0.22)+int(tick*0.12))%710-35;
let y = (i*83+zone*13+int(tick*0.08))%390-15;
if(i%7==0){
disc(x,y,12,vein+"9f");
disc(x,y-2,9,pink+"4c");
disc(x+1,y-2,6,sky+"ab");
box(x-6,y-9,7,2,pink+"88");
}
else{
box(x,y,1+i%3,1+i%3,pink+"83");
}
}
for(let i of range(41)){
let h = 16+sin(i*0.72)*8+cos(i*0.36)*9;
disc(i*16,357-h*0.35,h,vein);
disc(i*16,362-h*0.35,h,sky);
box(i*16-3,355-h*1.35,6,2,pink);
}
}
function tissue(t){
let x = t[0];
let y = t[1];
let w = t[2];
let c = ["983f63","25617a","9f334e"][zone];
let rim = ["ff997e","5aefda","ff576c"][zone];
for(let i of range(6,w,12)){
let h = 8+int(5*sin(i*31+x));
disc(x+i,y+h,9,"351932");
disc(x+i,y+7,8,c);
disc(x+i-1,y+7,5,"33153188");
box(x+i-4,y+2,6,2,rim+"a0");
if(i%36==6){
box(x+i,y+12,2,h+6,c);
disc(x+i+1,y+h+18,3,c);
}
}
box(x,y,w,2,rim);
box(x+1,y,w-2,1,milk+"a9");
}
function avatar(x,y,s){
let bounce = 0;
if(ground && abs(vx)>0.2){
bounce = int(sin(tick*0.55)*2);
}
halo(x,y-6*s,21*s,aqua);
for(let i of range(2)){
let foot = (2*i-1);
let fy = y-2*s+bounce*foot;
if(!ground){
fy = y-3*s+foot;
}
box(x+foot*3*s-s,fy,2*s,2*s,aqua);
}
sprite(hero,x,y-13*s+abs(bounce),s,face,[aqua,milk,"70cbd9","0b3049","418aaa"]);
if(swing>=14){
for(let i of range(-12,13)){
box(x+face*(46-i*i*0.14),y-13+i*2,5,3,milk);
box(x+face*(39-i*i*0.14),y-13+i*2,5,3,aqua+"77");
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
for(let i of range(24)){
disc(607+cos(i*0.262)*14,257+sin(i*0.262)*25,2,gate);
}
label_at(607,262,">",gate,15);
for(let g of gems){
let y = g[1]+sin(tick*0.07)*3;
halo(g[0],y,14,gold);
box(g[0]-2,y-5,4,10,gold);
box(g[0]-4,y-2,8,4,gold);
box(g[0]-1,y-3,2,4,milk);
}
for(let e of foes){
let c = [red,"60bdff","d173ff",red][e.k];
let s = 2;
if(e.k==3){
s = 5;
for(let i of range(10)){
let a = i*0.628+age*0.016;
disc(e.x+cos(a)*44,e.y+sin(a)*44,4,c);
}
}
if(e.hp==1 && e.k!=3){
c = gold;
label_at(e.x,e.y-18,"K",gold,10);
}
if(e.flash>6){
c = milk;
}
halo(e.x,e.y,s*13,c);
if(e.cool<24 && e.k>0){
disc(e.x,e.y,9+e.cool*0.5,"ffd87755");
}
let rows = [crawler,wing,pod,omega][e.k];
sprite(rows,e.x,e.y-int(rows.length*s*0.5),s,1,[c,"fff0bd",c,"411438",c]);
if(e.k!=3){
for(let j of range(e.hp)){
box(e.x-6+j*4,e.y+12,3,2,c);
}
}
else{
box(195,48,252,4,"441931");
box(195,48,e.hp*10.5,4,red);
label_at(320,44,"OMEGA   /   ФАЗА "+str(phase),milk,10);
}
}
for(let b of shots){
halo(b[0],b[1],11,red);
disc(b[0],b[1],5,red);
disc(b[0],b[1],2,milk);
}
if(mode!="dead" && (hurt<=0 || tick%6<4)){
avatar(px,py,2);
}
for(let p of sparks){
box(p[0],p[1],2,2,p[5]);
}
box(0,0,640,31,ink+"dd");
for(let i of range(7)){
let c = "45314c";
if(hp>i){
c = red;
}
disc(17+13*i,10,5,c);
box(14+13*i,7,3,2,"ffffff99");
}
box(12,20,100,4,"2d3852");
box(12,20,energy,4,aqua);
label_at(133,26,"ATP",aqua,9);
label_at(320,20,str(zone+1)+"   /   "+level_names[zone]+"     "+str(room+1)+" · "+str(routes[zone].length),milk,13);
label_at(563,20,"◆  "+str(cells),gold,12);
label_at(607,20,"TAB",aqua,10);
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
avatar(460,224+sin(tick*0.045)*6,8);
for(let i of range(40)){
let a = i*0.157+tick*0.003;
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
label_at(320,332,"↑  ↓    Выбор        ENTER    Принять        F11    Экран",milk,11);}
function checks(){let tests=[];function check(flag,name){if(!flag)throw Error(name);tests.push(name)}
pressed={ok:1};update_game();check(mode==='play'&&saved.length===5,'start')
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