// Original 梦境 moon fox. Run from the app with Node.js and sharp installed.
// The in-app sprite, iOS PiP and external overlay use the very same pose sheets.
const sharp = require('sharp')
const fs = require('node:fs/promises')
const path = require('node:path')
const target = path.resolve(__dirname, '../assets/pets/yunzhao')
const ink = '#453966'
const stroke = 'stroke-linejoin="round" stroke-linecap="round"'
const group = (t, items) => '<g transform="' + t + '">' + items + '</g>'
const move = (x, y, items) => group('translate('+x+' '+y+')', items)
const turn = (deg, x, y, items) => group('rotate('+deg+' '+x+' '+y+')', items)
const sym = f => f(-1)+f(1)
const oval = (x,y,w,h,c,s='none',d=4) =>
  '<ellipse cx="'+x+'" cy="'+y+'" rx="'+w+'" ry="'+h+'" fill="'+c+'" stroke="'+s+'" stroke-width="'+d+'"/>'
const draw = (p,c='none',s=ink,d=4) =>
  '<path d="'+p+'" fill="'+c+'" stroke="'+s+'" stroke-width="'+d+'"/>'
const fill = (p,c) => draw(p,c,'none')
const grad = (id, ...colors) =>
  '<linearGradient id="'+id+'" x1="20%" x2="60%" y1="0%" y2="100%">'+colors.map((s,i) =>
    '<stop offset="'+i/(colors.length-1)+'" stop-color="'+s+'"/>').join('')+'</linearGradient>'
const color = k=>'url(#'+k+')'
const defs = '<defs>'+
  grad('fur','#fffdfb','#fff','#f1ecff','#d4c9ff')+
  grad('gold','#fff9be','#ffda67','#f69836')+
  grad('ribbon','#b29afe','#8061e7','#523ba4')+
  grad('tail','#fffdf9','#e1d7ff','#aa95f0')+
  grad('inside','#b38bed','#f2b6dc','#fff2ed')+
  grad('eyes','#312650','#6651b2','#c497ff')+
  grad('rose','#ffc6cc','#fb6990')+
  '<radialGradient id="blush"><stop stop-color="#ff8f9c" stop-opacity=".8"/><stop offset="1" stop-color="#ff98ad" stop-opacity="0"/></radialGradient></defs>'
function star(x,y,r,c=color('gold'),border='#b16e37') {
  return group('translate('+x+','+y+') scale('+r/12+')',
    draw('M0 -14 Q2 -3 12 0 Q2 2 0 14 Q-3 2 -12 0 Q-2 -3 0 -14Z',c,border,2))
}
function heart(x,y,r) {
  return group('translate('+x+','+y+') scale('+r/12+')',
    draw('M0 -4 C-9 -17 -22 0 0 12 C22 0 9 -17 0 -4Z',color('rose'),'#a63e6d',2.6))
}
function ear(side,bend) {
  return group('translate(110 0) scale('+side+' 1)',
    turn(bend,55,98,
      draw('M26 74 C41 50 70 24 79 33 Q87 40 77 91 L66 109 Z',color('fur'),ink,5)+
      draw('M36 79 Q52 55 73 44 Q77 54 69 92 Z',color('inside'),'#9774bd',2.5)+
      fill('M49 85 Q56 70 65 68 L63 79 L73 76 L67 97Z','#faf6ff')))
}
function tail(angle) {
  return turn(angle,160,205,
    draw('M133 205 C164 179 202 179 196 111 Q209 121 212 127 Q219 107 214 84 Q241 94 245 134 L251 128 Q255 203 191 222 Q156 229 133 205Z',color('tail'),ink,5)+
    fill('M157 209 Q190 198 201 168 L211 174 L218 155 L222 167 Q234 157 237 139 Q232 199 177 218Z','#b499ef')+
    fill('M171 209 Q189 208 199 193 L205 198 Q225 185 230 172 Q217 209 180 217Z','#9276db')+
    fill('M198 121 L212 132 Q221 121 217 91 Q240 105 242 142 L248 136 Q249 151 243 164 L238 154 L223 168 L222 151 Q216 164 208 168 L203 151 L198 157Z','#fffdf9')+
    draw('M220 107 Q230 117 231 134','none','#ece3ff',5))
}
function eye(side,pose) {
  const {mood,blink,look}=pose
  const closed=blink || mood==='sleep' || mood==='happy' || mood==='love' ||
    (mood==='winkL' && side<0) || (mood==='winkR' && side>0)
  const frame = items => group('translate('+(110+side*37)+' 128) scale('+side+' 1)',items)
  if(closed){
    return frame(draw(mood==='happy'||mood==='love'||mood.startsWith('wink')
      ?'M-11 1 Q-1 -14 12 0 L16 -3':'M-11 0 Q0 10 13 -1 L16 -2','none',ink,5))
  }
  const x=side*look
  return frame(
    oval(x,1,11.5,16,color('eyes'),ink,3)+
    draw('M'+(x-11)+' -7 Q'+(x-1)+' -22 '+(x+11)+' -11 l5 -3 l-4 8','#41335f',ink,3)+
    oval(x,2,5.5,9,'#362856')+
    oval(x-side*4,-6,4.8,5.5,'white')+
    oval(x+side*4,7,2.3,2.7,'white')+
    (mood==='sad'?draw('M7 14 Q18 26 8 28 Q-1 27 7 14Z','#95dfff','#627cbd',2):'')+
    (mood==='sad'?draw('M-8 -24 Q-4 -19 7 -21','none',ink,3):''))
}
function face(p) {
  const happy = p.mood==='happy'||p.mood==='love'
  const surprised=p.mood==='surprised'
  const sad = p.mood==='sad'
  return turn(p.tilt,110,156,move(0,p.nod,
    sym(s=>ear(s,p.bend+(s>0?p.twitch:0)))+
    draw('M40 92 Q64 64 96 63 Q91 57 83 56 Q100 49 113 59 Q117 52 125 51 L123 61 Q160 62 180 92 Q186 102 187 116 Q193 128 203 129 Q201 137 190 141 Q194 147 202 149 Q190 162 176 161 Q155 184 110 184 Q65 184 44 161 Q30 162 18 149 Q26 147 30 141 Q19 137 17 129 Q27 128 33 116 Q34 102 40 92Z',color('fur'),ink,5)+
    fill('M39 104 Q57 65 100 67 Q97 61 94 58 Q108 60 115 67 Q119 61 122 59 L121 66 Q164 67 181 105 Q165 97 163 109 Q148 87 129 95 Q110 106 92 96 Q71 86 56 109 Q53 97 39 104Z','#fff')+
    fill('M34 135 Q44 116 76 128 Q92 136 110 131 Q128 136 144 128 Q176 116 186 135 L180 141 L192 150 Q182 158 174 156 Q148 178 110 178 Q72 178 46 156 Q38 158 28 150 L40 141Z','#fffeff')+
    sym(s=>oval(110+55*s,145,20,12,color('blush')))+
    sym(s=>move(110+s*57,145,draw('M-3 -2 L-5 2 M3 -2 L1 2','none','#ed8aa5',2.1)))+
    sym(s=>eye(s,p))+
    // Crescent on the forehead, with a single four-point glint.
    draw('M115 74 C92 72 91 100 110 101 Q125 101 126 87 Q117 96 109 88 Q103 80 115 74Z',color('gold'),'#c47c3d',2.4)+
    star(124,77,4.9)+
    (surprised?oval(110,154,4,6,'#cc697b',ink,3):
     sad?draw('M104 155 Q110 148 116 155','none',ink,3.4):
     (happy?draw('M102 152 Q110 176 118 152Z','#fa89a2',ink,3):'')+
     draw('M97 149 Q103 158 110 148 Q117 158 123 149','none',ink,3.5))+
    draw('M106 142 Q110 140 114 142 Q110 148 106 142Z',ink,ink,2)))
}
function ribbon(p) {
  return turn(p.tilt/3,110,182,move(0,p.nod/3,
    sym(s=>group('translate(110 183) scale('+s+' 1)',
      draw('M5 2 Q29 -8 33 -2 L41 21 L28 18 L22 28 L8 8Z',color('ribbon'),ink,3.8)+
      draw('M0 1 Q34 -21 33 -4 Q34 14 27 14 L0 7Z',color('ribbon'),ink,3.8)+
      draw('M10 2 L23 0','none','#c5a5ff',3)))+
    oval(110,188,12,12,color('gold'),ink,3.7)+
    draw('M102 187 L118 187 M110 190 L110 195','none','#985229',2.7)+
    oval(106,183,3.2,2.2,'white')))
}
function body(p){
  return draw('M80 157 Q63 179 62 209 Q61 230 110 230 Q159 230 158 209 Q157 181 140 157Z',color('fur'),ink,5)+
    oval(110,212,30,15,'#fff')+
    sym(s=>group('translate('+(110+s*31)+' '+(223+(s*p.stride)) +') scale('+s+' 1)',
      oval(0,0,18,10,color('fur'),ink,4)+draw('M6 2 L7 8','none','#ae98d0',2.5)))
}
function hands(p){
  return sym(s=>{
    const lift=s===-1?p.left:p.right
    const x=110+s*(16+Math.max(0,lift-7)*0.85)
    const y=214-lift
    return turn(s*lift*1.8,x,y,
      oval(x,y,10,13,color('fur'),ink,3.6)+
      (lift>16 ? oval(x,y,5.3,4.6,'#ff9bad')+sym(a=>oval(x+a*4.4,y-6,2,2.1,'#ff9bad')):''))
  })
}
function paint(p,n){
  return '<svg width="'+n+'" height="'+n+'" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" '+stroke+'>'+
    defs+'<g opacity=".17">'+oval(124,234,84-0.75*p.jump,9,'#664898')+'</g>'+
    move(p.sway,-p.jump,move(-6,0,tail(p.tail))+body(p)+face(p)+ribbon(p)+p.prop+hands(p))+p.fx+'</svg>'
}
function pose(anim,i,count){
  const a=i/count*2*Math.PI
  const s=Math.sin(a), c=Math.cos(a), pulse=(1-c)*0.5
  const t=i/(count-1), ease=Math.sin(t*Math.PI)
  const p={mood:'idle',blink:false,look:0,bend:0,twitch:0,tilt:0,nod:-2*s,tail:-3+4*s,
    left:0,right:0,stride:0,fx:'',prop:'',jump:0,sway:0}
  if(anim==='idle'){
    p.blink=i===9
    p.twitch=i===4?6:i===5?-3:0
  }
  if(anim==='look'){
    p.tilt=7*s;p.look=s*4;p.twitch=-5*c
    p.fx=star(113+48*s,36+8*c,8)
  }
  if(anim==='thinking') {
    p.tilt=6+2*s;p.look=-3;p.blink=i===8;p.left=23
    p.fx=sym(sign=>oval(119+sign*15,31+4*sign*c,4.7,4.7,'#977bea',ink,2))+
      oval(119,31+4*s,4.7,4.7,'#fff3a6',ink,2)
  }
  if(anim==='typing'||anim==='building'){
    p.nod=3+2*Math.sin(2*a);p.look=-1;p.blink=i===4
    p.left=7-6*s;p.right=7+6*s
    p.prop=draw('M65 205 H155 L163 230 H57 Z','#9685ca',ink,4)+
      [77,94,111,128,145].map(x=>draw('M'+(x-4)+' 221 h8','none','#fff5eb',5)).join('')
    if(anim==='building')p.fx=star(30,174+6*s,9)+star(187,188-8*c,7)
  }
  if(anim==='juggling'||anim==='conducting'){
    p.left=16-13*c;p.right=16+13*c;p.tilt=4*s;p.look=-4*c
    p.fx=sym(sign=>star(111+sign*(86+7*c*c),114+83*sign*s,10,
       sign>0?color('gold'):color('ribbon'),ink))
    if(anim==='conducting')p.fx+=star(113,29+13*c,8,'#ff99b6',ink)
  }
  if(anim==='sweeping'){
    p.tail=-8-6*c;p.sway=5*s-2;p.tilt=s*3
    p.fx=sym(sign=>star(103+72*s+15*sign,211-9*sign*c,9))
  }
  if(anim==='notification'){
    p.mood='surprised';p.right=23+7*s;p.tilt=-4*s
    p.fx=move(113,28+5*c,draw('M-6 -13 Q0 -17 6 -13 L4 2 Q0 6 -4 2Z',color('gold'),ink,3)+
      oval(0,11,4.6,4.6,'#ffbe50',ink,3))
  }
  if(anim==='happy'||anim==='tickle'){
    p.mood=anim==='happy'?'happy':'love';p.jump=12*pulse;p.tilt=4*s;p.bend=-3*c
    p.left=22+6*s;p.right=22-6*s
    p.fx=(anim==='happy'?star(21,81+6*c,12):heart(22,81+6*c,12))+
      heart(113,29-10*pulse,13)+star(210,52-5*c,8)
  }
  if(anim==='error'){
    p.mood='sad';p.bend=9;p.nod=6+2*c;p.tail=2;p.tilt=4*s
    p.fx=move(109,34+4*c,draw('M-8 -8 L8 8 M8 -8 L-8 8','none','#d85476',7))
  }
  if(anim==='carrying'){
    p.nod=2*c;p.left=11;p.right=11
    p.prop=draw('M85 191 H135 V226 H85 Z','#f7b378',ink,4)+
      draw('M104 191 H116 V204 H104Z','#ffeaba',ink,2.5)
  }
  if(anim==='sleeping'){
    p.mood='sleep';p.nod=20+2*s;p.bend=12;p.tilt=5;p.tail=-13+c*3
    p.fx=move(112,50-10*pulse,draw('M-6 -6 H6 L-6 6 H6','none','#7460b8',4))+
      move(133,33-8*pulse,draw('M-8 -8 H8 L-8 8 H8','none','#7460b8',5))
  }
  if(anim==='waking'){
    p.nod=(1-t)*21-14*ease;p.mood=t<0.47?'sleep':t<0.8?'surprised':'idle'
    p.left=32*ease;p.right=p.left;p.bend=10*(1-t)
  }
  if(anim==='poke-left'||anim==='poke-right'){
    const left=anim==='poke-left'
    p.tilt=(left?-9:9)*ease;p.mood=left?'winkL':'winkR'
    p[left?'left':'right']=30*ease
    p.fx=heart(left?22:202,77-25*t,6+6*ease)
  }
  if(anim==='drag'){
    p.jump=9+3*c;p.mood='surprised';p.tilt=5*s;p.bend=-6;p.stride=6*s
    p.fx=star(108,24,9)
  }
  if(anim==='roam'){
    p.tilt=-6;p.jump=11*pulse;p.stride=6*s;p.left=7+7*s;p.right=7-7*s;p.look=-3
  }
  return p
}
const names=['idle','thinking','working','juggling','sweeping','notification','attention','error','carrying','sleeping','waking']
const states=Object.fromEntries(names.map(n=>[n,[n]]))
states.idle.push('look')
states.working=['typing']
states.attention=['happy']
const reactions={tapLeft:'poke-left',tapRight:'poke-right',tickle:'tickle',drag:'drag'}
const frame=192
const box={x:0,y:0,w:frame,h:frame}
const animations={}
const pack={
  schema:1,id:'yunzhao',name:'云昭',author:'软饭',license:'AGPL-3.0',
  source:'https://github.com/m6gg822zcw-cpu/ruabfyujing',pixelArt:false,scale:1,
  canvas:{w:frame,h:frame},anchor:{x:83,baseline:175},
  contentBox:{x:14,y:23,w:138,h:152},animations,states,reactions,
  roam:{anim:'roam',faces:'left'},
  tiers:{working:[{min:1,anim:'typing'},{min:2,anim:'building'}],
    juggling:[{min:1,anim:'juggling'},{min:2,anim:'conducting'}]},
  idlePool:{anims:[{anim:'look',ms:2240,weight:1}],everyMs:{mean:23000,min:14000,max:42000}},
  sleep:{afterMs:60000}
}
const specs={
  idle:[16,188], look:[16,140,false], thinking:[12,155], typing:[8,100], building:[8,80],
  juggling:[12,116], conducting:[12,84], sweeping:[12,95],notification:[12,122],
  happy:[12,110],error:[8,147],carrying:[8,133],sleeping:[12,244],waking:[12,116,false],
  'poke-left':[8,105,false],'poke-right':[8,105,false],tickle:[12,92,false],drag:[8,104],roam:[8,86]
}
const render=(name,i,n)=>sharp(Buffer.from(paint(pose(name,i,specs[name][0]),n)))
async function build() {
  await fs.mkdir(target,{recursive:true})
  await render('idle',0,512).png().toFile(path.join(target,'portrait.png'))
  if(process.argv[2]){
    await fs.mkdir(process.argv[2],{recursive:true})
    for(const n of ['idle','happy','sleeping']){
      await render(n,n==='happy'?5:0,512).png().toFile(path.join(process.argv[2],n+'.png'))
    }
  }
  const cols=4
  for(const [name,[count,ms,loop=true]] of Object.entries(specs)) {
    const frames=[],layers=[]
    const sheet=name+'.png'
    for(let i=0;i<count;i++){
      const input=await render(name,i,frame*2).resize(frame).png().toBuffer()
      frames.push({i,ms:name==='idle'&&i===9?98:ms})
      layers.push({input,left:i%cols*frame,top:Math.floor(i/cols)*frame})
    }
    const blank={width:frame*cols,height:frame*Math.ceil(count/cols),channels:4,background:'#00000000'}
    await sharp({create:blank}).composite(layers).png({compressionLevel:9}).toFile(path.join(target,sheet))
    animations[name]={sheet,frameW:frame,frameH:frame,cols,box,frames,loop}
  }
  await fs.writeFile(path.join(target,'pack.json'),JSON.stringify(pack,null,2)+'\n')
}
build().catch(e=>{console.error(e); process.exitCode=1})
