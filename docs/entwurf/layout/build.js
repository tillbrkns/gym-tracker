const fs=require('fs'),vm=require('vm');const OUT=__dirname+'/project/';
const I={home:'M4 10.500 12 4l8 6.500V20H4z',chart:'M4 18l5-6 4 3 7-9',heart:'M12 20C5 15 3 11.500 3 8.500A4.500 4.500 0 0 1 12 7a4.500 4.500 0 0 1 9 1.500C21 11.500 19 15 12 20z',star:'M8 4h8v5a4 4 0 0 1-8 0zM8 5H4c0 4 2 5 4 5M16 5h4c0 4-2 5-4 5M12 13v4M8 20h8M12 17v3',back:'M15 5l-7 7 7 7',next:'M9 5l7 7-7 7',arrow:'M5 12h14M13 6l6 6-6 6',gear:'M4 7h9M17 7h3M4 17h3M11 17h9M13 7a2 2 0 1 0 4 0 2 2 0 1 0-4 0M7 17a2 2 0 1 0 4 0 2 2 0 1 0-4 0',plus:'M12 5v14M5 12h14',minus:'M5 12h14',check:'M5 13l5 5 9-11',close:'M6 6l12 12M18 6L6 18',grip:'M5 9h14M5 15h14',pin:'M12 21c5-6 7-8.500 7-12a7 7 0 0 0-14 0c0 3.500 2 6 7 12zM9.500 9a2.500 2.500 0 1 0 5 0 2.500 2.500 0 1 0-5 0'};
const ic=(k,s=24,c='currentColor',w=1.8)=>`<svg viewBox="0 0 24 24" width="${s}" height="${s}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="display: block; flex: none"><path d="${I[k]}"></path></svg>`;
const F=require('./farben.js');
/* Farben sind CSS-Variablen aus farben.js: tx Text, mu ruhiger Text, ac Linien, pb/pf Knopf und Auswahl, gl Glasfläche, ln Rand */
const MU='var(--mu)',TX='var(--tx)',AC='var(--ac)',DK='var(--pf)',PB='var(--pb)',GL='var(--gl)',LN='var(--ln)';
const BTN='font: inherit; color: inherit; background: none; border: 0; padding: 0; cursor: pointer; text-align: left';
const row=(g=0,x='')=>`display: flex; align-items: center; gap: ${g}px; ${x}`,col=(g=0,x='')=>`display: flex; flex-direction: column; gap: ${g}px; ${x}`;
const S=require('./schriften.js');
const h1=(t,s=34)=>`<h1 style="margin: 0; font-family: var(--fh); font-size: calc(${s}px * var(--fz)); font-weight: 700; letter-spacing: -.035em; line-height: 1.1">${t}</h1>`;
const mut=(t,s=15)=>`<span style="font-size: ${s}px; color: ${MU}">${t}</span>`;
const card=(h,x='')=>`<div style="background: var(--gk); border: 1px solid var(--gb); box-shadow: var(--gs); border-radius: 22px; padding: 14px 16px; ${x}">${h}</div>`;
const sp='<div style="flex: 1"></div>';
const h2=(t,r='')=>`<div style="${row(8,'justify-content: space-between')}"><h2 style="margin: 0; font-size: 18px; font-weight: 700; letter-spacing: -.02em">${t}</h2>${r}</div>`;
const back=(href,t,r='')=>`<div style="${row(8,'justify-content: space-between; min-height: 44px; margin: -6px 0 0 -8px')}"><a href="${href}" style="${row(4,'min-height: 44px; font-size: 16px; text-decoration: none')}">${ic('back')}${t}</a>${r}</div>`;
const TABS=[['Main','home','Training'],['Verlauf','chart','Verlauf'],['Koerper','heart','Körper'],['Erfolge','star','Erfolge']];
const nav=n=>`<nav aria-label="Bereiche" style="${row(0,'justify-content: space-between; margin: 0 -6px')}">${TABS.map(([f,i,t])=>`<a href="${f}.dc.html" ${t==n?'aria-current="page"':''} style="${col(3,`align-items: center; justify-content: center; width: 84px; height: 54px; border-radius: 20px; font-size: 13px; text-decoration: none; color: ${t==n?TX:MU}; background: ${t==n?'var(--hi)':'none'}`)}">${ic(i,22)}${t}</a>`).join('')}</nav>`;
const seg=(list,label)=>`<div role="group" aria-label="${label}" style="${row(0,`background: ${GL}; border-radius: 24px; padding: 4px`)}"><sc-for list="{{ ${list} }}" as="g" hint-placeholder-count="3"><button type="button" onClick="{{ g.pick }}" aria-pressed="{{ g.on }}" style="${BTN}; flex: 1; min-height: 44px; border-radius: 20px; text-align: center; font-size: 16px; font-weight: 500; background: {{ g.bg }}; color: {{ g.fg }}">{{ g.n }}</button></sc-for></div>`;
const segLink=(items)=>`<div style="${row(0,`background: ${GL}; border-radius: 24px; padding: 4px`)}">${items.map(([t,f,on])=>`<a href="${f}.dc.html" ${on?'aria-current="page"':''} style="flex: 1; line-height: 44px; border-radius: 20px; text-align: center; font-size: 16px; font-weight: 500; text-decoration: none; background: ${on?PB:'none'}; color: ${on?DK:TX}">${t}</a>`).join('')}</div>`;
const JSEG=`const seg=(names,cur,set)=>names.map((n,i)=>({n,on:i===cur,bg:i===cur?'${PB}':'transparent',fg:i===cur?'${DK}':'${TX}',pick:()=>set(i)}));`;
const big=(href,t,x='')=>`<a href="${href}" style="display: block; line-height: 56px; border-radius: 28px; text-align: center; font-size: 17px; font-weight: 600; text-decoration: none; background: ${PB}; color: ${DK}; ${x}">${t}</a>`;
const path=(v,W,H,p=4)=>{const lo=Math.min(...v),d=Math.max(...v)-lo||1;return v.map((y,i)=>`${i?'L':'M'}${(p+(W-2*p)*i/(v.length-1)).toFixed(1)} ${(H-p-(H-2*p)*(y-lo)/d).toFixed(1)}`).join(' ')};
const spark=(v,W=140,H=40,c=AC)=>{const d=path(v,W,H,5),e=d.split(/[ML]/).pop().trim().split(' ');return`<svg viewBox="0 0 ${W} ${H}" aria-hidden="true" style="display: block; width: 100%; height: ${H}px"><path d="${d}" fill="none" stroke="${c}" stroke-width="2.200" stroke-linejoin="round" stroke-linecap="round"></path><circle cx="${e[0]}" cy="${e[1]}" r="4" fill="${c}"></circle></svg>`};
const files={};
function board(f,title,body,js='',vals='',extra='',bg=''){files[f]=`<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?${S.g}&display=swap">
<style>
body{margin:0}
${F.CSS}
a{color:var(--tx)}a:hover{color:var(--tx)}
@keyframes schweben{from{transform:translateY(-4px)}to{transform:translateY(5px)}}
.f{animation:schweben 9s ease-in-out infinite alternate}
@keyframes glut{from{opacity:.93}to{opacity:1}}
.glut{animation:glut 1.8s ease-in-out infinite alternate}
@media(prefers-reduced-motion:reduce){.f,.glut{animation:none}}
input[type=range]{-webkit-appearance:none;appearance:none;width:100%;height:44px;margin:0;background:transparent;cursor:pointer}
input[type=range]:disabled{opacity:.4;cursor:default}
input[type=range]::-webkit-slider-runnable-track{height:8px;border-radius:4px;background:linear-gradient(90deg,var(--fe),var(--ac))}
input[type=range]::-moz-range-track{height:8px;border-radius:4px;background:linear-gradient(90deg,var(--fe),var(--ac))}
input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:30px;height:30px;margin-top:-11px;border-radius:15px;background:#fff;box-shadow:0 2px 8px rgba(var(--sh),.55)}
input[type=range]::-moz-range-thumb{width:30px;height:30px;border:0;border-radius:15px;background:#fff;box-shadow:0 2px 8px rgba(var(--sh),.55)}
input::placeholder{color:var(--mu);opacity:.85}
button:focus-visible,a:focus-visible,input:focus-visible{outline:2px solid var(--ac);outline-offset:2px}
</style>
</helmet>
<div class="{{ th }}" onClick="{{ merk }}" style="--st: {{ st }}; position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; background: var(--bg); color: ${TX}; --fh: ${S.h}; --fz: ${S.z}; font-family: ${S.t}, system-ui, sans-serif; font-size: 16px; line-height: 1.3; font-variant-numeric: tabular-nums">
${F.FILTER}
${bg}<div style="position: absolute; inset: 0; box-sizing: border-box; padding: 30px 22px 18px; ${col(14)}">
${body}
</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":390,"height":844}}'>
${extra}
class Component extends DCLogic {
${js||'state = {};'}
/* Farbe gehört zum Gym, die Farbintensität (st, 40 bis 100) gilt für alle. Beim Wechsel der Seite wandern beide mit. */
farbe() {
const s = this.state;
if (!this.gelesen) { this.gelesen = true; this.fest = s.st !== undefined; try {
if (!this.fest) { const v = localStorage.getItem('gym-farbstaerke'); s.st = v === null ? 100 : Math.max(40, Number(v)); }
const m = JSON.parse(localStorage.getItem('gym-layout')); if (m && Date.now() - m.t < 4000) { if (s.gyms) { s.gyms = m.gyms; } s.gym = m.gym; s.farben = m.farben; s.st = m.st; }
} catch (e) {}
if (!this.fest && typeof window !== 'undefined') window.addEventListener('gym-farbstaerke', e => { if (this.state.st !== e.detail) this.setState({ st: e.detail }); }); }
const farben = s.farben || [0, 1, 2], gym = s.gym || 0, st = s.st === undefined ? 100 : s.st;
return { th: 't' + farben[gym], st: (st - 40) / 0.6 + '%', merk: e => { if (!e.target.closest || !e.target.closest('a')) return; try { localStorage.setItem('gym-layout', JSON.stringify({ t: Date.now(), gym, farben, st, gyms: s.gyms || ['Gym 1', 'Gym 2', 'Gym 3'] })); } catch (x) {} } };
}
renderVals() { const f = this.farbe(); return { ...this.seite(), ...f }; }
seite() {
${vals||'return {};'}
}
}
</script>
</body>
</html>
`}
const figure=(u,o=1)=>`<img src="${u}" alt="" style="position: absolute; left: 0; top: -9px; width: 390px; height: 862px; opacity: ${o}">\n`;

const EX={ok:[['schraeg','Schrägbank',[60]],['butterfly','Butterfly',[55,45,50]],['latzug','Latzug',[70,35,55]],['rudern','Rudern am Kabel',[65,40,50]],['reverse','Butterfly reverse',[40,30,35]],['seitheben','Seitheben',[10]],['trizeps','Trizeps am Kabel',[30,20,25]],['bizeps','Bizeps',[14]],['crunch','Crunches',[35,25,30]]],
uk:[['presse','Beinpresse',[160,110,140]],['strecker','Beinstrecker',[55,45,50]],['beuger','Beinbeuger',[45,30,40]],['rdl','Rumänisches Kreuzheben',[80]],['waden','Wadenheben',[60,45,50]],['beinheben','Leg Raises',[0]]]};
/* Puls: Beispielkurve für 62 Minuten ab 17:32. Zugeordnet wird nur über Beginn und Ende des Trainings, nicht je Übung oder Satz. */
const SPITZEN=[138,146,128,131,136,141,139,158,122,126,125,129,121,124,126,130,128,133].map((p,i)=>({p,t:3.5+(i>>1)*6.5+(i%2?5:2)}));
const HR=[];for(let i=0;i<=124;i++){const t=i/2,g=92+Math.min(t,12)*1.6;HR.push(Math.round(Math.max(g,...SPITZEN.map(s=>g+(s.p-g)*Math.exp(-(((t-s.t)/.9)**2))))))}
const avg=Math.round(HR.reduce((x,y)=>x+y)/HR.length),HM=Math.max(...HR),HOCH=[SPITZEN[7],SPITZEN[1],SPITZEN[5]];
const zeit=m=>{const z=17*60+32+Math.round(m);return Math.floor(z/60)+':'+String(z%60).padStart(2,'0')};
const hrChart=(H,ax)=>{const W=ax?282:314,lo=80,hi=170,X=i=>i/124*W,Y=v=>H-(v-lo)/(hi-lo)*H,d=HR.map((v,i)=>`${i?'L':'M'}${X(i).toFixed(1)} ${Y(v).toFixed(1)}`).join(' ');return`<svg viewBox="0 0 314 ${H+(ax?22:0)}" role="img" aria-label="Pulsverlauf über 62 Minuten, Höchstwert ${HM}" style="display: block; width: 100%">${ax?[100,130,160].map(v=>`<path d="M0 ${Y(v)}H${W}" stroke="var(--li)"></path><text x="314" y="${Y(v)+4}" text-anchor="end" font-size="13" fill="${MU}">${v}</text>`).join(''):''}<path d="${d}" fill="none" stroke="${AC}" stroke-width="2" stroke-linejoin="round"></path>${(ax?HOCH:[SPITZEN[7]]).map(s=>`<circle cx="${X(s.t*2)}" cy="${Y(s.p)}" r="4.500" fill="${TX}"></circle>`).join('')}${ax?`<text x="0" y="${H+18}" font-size="13" fill="${MU}">${zeit(0)}</text><text x="${W/2}" y="${H+18}" text-anchor="middle" font-size="13" fill="${MU}">${zeit(31)}</text><text x="${W}" y="${H+18}" text-anchor="end" font-size="13" fill="${MU}">${zeit(62)}</text>`:''}</svg>`};
const fact=(n,t,s=26)=>`<div style="${col(1,'flex: 1')}"><span style="font-family: var(--fh); font-size: ${s}px; font-weight: 700; letter-spacing: -.03em">${n}</span>${mut(t,14)}</div>`;
const T1=require('./training.js');T1({board,EX,ic,BTN,row,col,h1,mut,sp,card,nav,F,PB,fact,hrChart,avg,HM,MU,TX,AC,DK,GL,LN});
const foto=k=>F.bild(T1.B(T1.U[k][0]),T1.B(T1.U[k][1]),'','width: 84px; height: 84px; margin: -8px 0; flex: none');

/* Sperrbildschirm mit laufender Pause */
const lk=(t,x='')=>`<span style="display: grid; place-items: center; min-height: 40px; border-radius: 20px; background: var(--fe); font-size: 15px; font-weight: 600; ${x}">${t}</span>`;
board('Sperrbildschirm','Pause auf dem Sperrbildschirm',`<div style="${col(0,'align-items: center; padding-top: 34px')}"><span style="font-size: 20px; font-weight: 600">Freitag, 25. Dezember</span><span style="font-family: var(--fh); font-size: 96px; font-weight: 600; letter-spacing: -.04em; line-height: 1.05">17:42</span></div>
${sp}
<div role="group" aria-label="Pause läuft" style="${col(12,'background: var(--dl); border: 1px solid var(--gb); box-shadow: var(--gs); border-radius: 30px; padding: 16px; margin: 0 -8px')}"><div style="${row(14)}"><svg viewBox="0 0 60 60" width="60" height="60" aria-hidden="true" style="flex: none"><circle cx="30" cy="30" r="27" fill="none" stroke="var(--li)" stroke-width="3"></circle><circle cx="30" cy="30" r="27" fill="none" stroke="${AC}" stroke-width="4" stroke-linecap="round" pathLength="100" stroke-dasharray="62 100" transform="rotate(-90 30 30)"></circle></svg><div style="${col(1,'flex: 1')}"><span style="font-size: 17px; font-weight: 700">Pause</span>${mut('Danach Latzug, Satz 2',15)}</div><span style="font-family: var(--fh); font-size: 40px; font-weight: 700; letter-spacing: -.03em">1:14</span></div><div style="display: grid; grid-template-columns: 1fr 1fr 1.6fr; gap: 8px">${lk('−15')}${lk('+15')}${lk('Überspringen')}</div></div>
<div style="height: 44px; flex: none"></div>`,'','','',F.szene(T1.POSEN[0]));

/* 3 Verlauf */
const G=[[1,1.02,1.02,1.05,1.07,1.1,1.12],[1,1,1.03,1.04,1.03,1.06,1.08],[1,1.04,1.04,1.08,1.12,1.12,1.17],[1,1.01,1.04,1.06,1.06,1.07,1.09],[1,1,1,1.02,1.03,1.03,1.05],[1,1.04,1.04,1.08,1.08,1.1,1.1],[1,1.02,1.05,1.05,1.08,1.11,1.14],[1,1.03,1.03,1.03,1.05,1.07,1.07]];
const tiles=d=>EX[d].map(([k,n,w],i)=>{const s=G[(i+(d=='uk'?3:0))%8],p=path(s,140,40,5),e=p.split('L').pop().trim().split(' ');return{n:n.replace('Rumänisches Kreuzheben','Rum. Kreuzheben'),w,d:p,x:e[0],y:e[1],p:'+'+Math.round((s[6]-1)*100)+' %',r:k==='crunch'?20:10}});
board('Verlauf','Verlauf',`${h1('Verlauf')}
${segLink([['Übungen','Verlauf',1],['Woche','Woche',0]])}
<div style="${row(8,'justify-content: space-between')}"><div style="${row(4)}"><sc-for list="{{ days }}" as="g" hint-placeholder-count="2"><button type="button" onClick="{{ g.pick }}" aria-pressed="{{ g.on }}" style="${BTN}; min-height: 44px; padding: 0 12px; border-radius: 22px; font-size: 16px; background: {{ g.bg }}">{{ g.n }}</button></sc-for></div><button type="button" onClick="{{ nextGym }}" aria-label="Gym wechseln, jetzt {{ gymName }}" style="${BTN}; ${row(4,'min-height: 44px; font-size: 15px; white-space: nowrap')}">${ic('pin',18)}{{ gymName }}</button></div>
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px"><sc-for list="{{ tiles }}" as="t" hint-placeholder-count="8"><a href="Uebung.dc.html" style="${col(4,`text-decoration: none; background: var(--gk); border: 1px solid var(--gb); box-shadow: var(--gs); border-radius: 20px; padding: 10px 13px; box-sizing: border-box; height: 99px`)}"><span style="font-size: 16px; font-weight: 700; letter-spacing: -.02em; white-space: nowrap">{{ t.n }}</span><svg viewBox="0 0 140 40" aria-hidden="true" style="display: block; width: 100%; flex: 1; min-height: 0"><path d="{{ t.d }}" fill="none" stroke="${AC}" stroke-width="2.200" stroke-linejoin="round" stroke-linecap="round"></path><circle cx="{{ t.x }}" cy="{{ t.y }}" r="4" fill="${AC}"></circle></svg><span style="${row(4,'justify-content: space-between; font-size: 15px; white-space: nowrap')}"><span>{{ t.kg }}</span><span style="color: ${MU}">{{ t.p }}</span></span></a></sc-for></div>
${sp}
${nav('Verlauf')}`,'state = { day: 0, gym: 0 };',`const s = this.state;
return { days: ['Oberkörper', 'Unterkörper'].map((n, i) => ({ n, on: i === s.day, bg: i === s.day ? 'var(--hi)' : 'transparent', pick: () => this.setState({ day: i }) })),
gymName: 'Gym ' + (s.gym + 1), nextGym: () => this.setState({ gym: (s.gym + 1) % 3 }),
tiles: T[s.day].map(t => ({ ...t, kg: t.w[0] ? String(t.w.length > 1 ? t.w[s.gym] : t.w[0]).replace('.', ',') + ' kg × ' + t.r : '20 Wdh.' })) };`,'const T = '+JSON.stringify([tiles('ok'),tiles('uk')])+';');

const UG=[[60,62.5,62.5,65,67.5,67.5,70],[30,30,32.5,32.5,32.5,35,35],[47.5,50,50,52.5,52.5,55,55]];
const UB=UG.map(v=>{const d=path(v,300,150,10),p=d.slice(1).split('L').map(q=>{const[x,y]=q.trim().split(' ');return{x,y}});return{d,p,a:String(v[0]).replace('.',','),b:String(v[6]),g:String(v[6]-v[0]).replace('.',','),l:[[v[6],10,9,'Mo, 21. Dez.'],[v[5],12,12,'Do, 17. Dez.'],[v[4],11,10,'Mo, 14. Dez.']].map(q=>({t:q[3],v:String(q[0]).replace('.',',')+' kg × '+q[1]+' und '+q[2]}))}});
board('Uebung','Eine Übung im Verlauf',`${back('Verlauf.dc.html','Verlauf')}
<div style="${row(10,'justify-content: space-between')}">${h1('Latzug')}${foto('latzug')}</div>
${seg('gyms','Gym wählen')}
<div style="${row(8)}"><div style="${col(1,'flex: 1')}"><span style="font-size: 26px; font-weight: 700; letter-spacing: -.03em">{{ u.b }} kg × 10</span>${mut('Bestwert',14)}</div><div style="${col(1,'flex: 1')}"><span style="font-size: 26px; font-weight: 700; letter-spacing: -.03em">+{{ u.g }} kg</span>${mut('in 6 Wochen',14)}</div></div>
${card(`<svg viewBox="0 0 300 172" role="img" aria-label="Gewicht in den letzten sechs Wochen" style="display: block; width: 100%"><path d="{{ u.d }}" fill="none" stroke="${AC}" stroke-width="2.600" stroke-linejoin="round" stroke-linecap="round"></path><sc-for list="{{ u.p }}" as="q" hint-placeholder-count="7"><circle cx="{{ q.x }}" cy="{{ q.y }}" r="4.500" fill="${AC}"></circle></sc-for><text x="6" y="168" font-size="13" fill="${MU}">Mitte November: {{ u.a }} kg</text><text x="294" y="168" text-anchor="end" font-size="13" fill="${MU}">heute</text></svg>`)}
${h2('Letzte Trainings')}
<div style="${col(0)}"><sc-for list="{{ u.l }}" as="q" hint-placeholder-count="3"><div style="${row(8,'justify-content: space-between; min-height: 42px; border-top: 1px solid var(--li); font-size: 16px')}"><span style="color: ${MU}">{{ q.t }}</span><span>{{ q.v }}</span></div></sc-for></div>
${sp}`,'state = { gym: 0 };',`return { u: U[this.state.gym], gyms: seg(['Gym 1','Gym 2','Gym 3'], this.state.gym, gym => this.setState({ gym })) };`,JSEG+'\nconst U = '+JSON.stringify(UB)+';');

const barRow=(n,v,max,u='')=>`<div style="display: grid; grid-template-columns: 92px minmax(0, 1fr) 30px; gap: 10px; align-items: center; font-size: 15px; line-height: 27px"><span>${n}</span><span style="height: 8px; border-radius: 4px; background: var(--li)"><span style="display: block; width: ${v/max*100}%; height: 8px; border-radius: 4px; background: ${AC}"></span></span><span style="text-align: right">${v}</span></div>`;
const vs=(n,t,p)=>`<div style="${col(1,'flex: 1')}"><span style="font-size: 22px; font-weight: 700; letter-spacing: -.03em; white-space: nowrap">${n}</span>${mut(t,14)}${mut('vorher '+p,14)}</div>`;
board('Woche','Wochenrückblick',`${h1('Verlauf')}
${segLink([['Übungen','Verlauf',0],['Woche','Woche',1]])}
<div style="${row(8,'justify-content: space-between')}"><button type="button" aria-label="Woche davor" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px">${ic('back')}</button><span style="font-size: 17px; font-weight: 500">14. bis 20. Dezember</span><button type="button" aria-label="Woche danach" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px">${ic('next')}</button></div>
${card(`<div style="${row(12,'align-items: flex-start')}">${vs('24.900&nbsp;kg','bewegt','23.700')}${vs('68','Sätze','66')}${vs('4:05 h','trainiert','3:58')}</div>`)}
${h2('Sätze pro Muskel')}
<div>${[['Rücken',8],['Brust',8],['Schultern',8],['Arme',8],['Beine vorn',12],['Beine hinten',12],['Waden',4],['Bauch',8]].map(([n,v])=>barRow(n,v,12)).join('')}</div>
${h2('Stärker geworden')}
<div style="${col(0)}">${[['Latzug','+2,5 kg'],['Trizeps am Kabel','+2 Wdh.'],['Beinpresse','+5 kg']].map(([n,v])=>`<div style="${row(8,'justify-content: space-between; min-height: 40px; border-top: 1px solid var(--li); font-size: 16px')}"><span>${n}</span><span style="font-weight: 600; color: var(--tx)">${v}</span></div>`).join('')}</div>
${sp}
${nav('Verlauf')}`);

/* 4 Körper */
const mt=(n,v,s,vs)=>`<div style="${col(4,`background: var(--gk); border: 1px solid var(--gb); box-shadow: var(--gs); border-radius: 20px; padding: 9px 13px`)}">${mut(n,14)}<span style="font-size: 21px; font-weight: 700; letter-spacing: -.02em; white-space: nowrap">${v}</span>${spark(vs,140,24)}${mut(s,14)}</div>`;
board('Koerper','Körper',`${h1('Körper')}
<a href="Puls.dc.html" style="display: block; text-decoration: none">${card(`<div style="${col(8)}"><div style="${row(8,'justify-content: space-between')}"><span style="font-size: 17px; font-weight: 500">Puls im letzten Training</span>${ic('next',20)}</div>${hrChart(46,0)}${mut('Oberkörper, Montag, im Schnitt '+avg,14)}</div>`)}</a>
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px">${mt('Ruhepuls','56','vor 6 Wochen 60',[60,60,59,58,58,57,56])}${mt('Erholung nach Sätzen','−34 in 1 min','vor 6 Wochen −27',[27,28,30,29,32,33,34])}${mt('Schlaf','7:10 h','im Schnitt der Woche',[6.8,7.2,6.5,7.4,7.6,6.9,7.1])}${mt('Körpergewicht','78,4 kg','vor 6 Wochen 77,6',[77.6,77.7,77.9,77.8,78.1,78.3,78.4])}${mt('Tageserholung (HRV)','62 ms','vor 6 Wochen 55',[55,57,54,58,60,59,62])}${mt('Ausdauer (VO₂max)','44,8','vor 6 Wochen 43,9',[43.9,44,44.1,44.3,44.3,44.6,44.8])}</div>
${h2('Zusammenhänge')}
<div style="${col(8)}">${[['Nach über 7 Stunden Schlaf','+6 % Kraft'],['Mit gutem Gefühl vorher','+3 % Kraft'],['Pausen über 2 Minuten','+1 Wdh.']].map(([n,v])=>`<div style="${row(8,'justify-content: space-between; font-size: 16px')}"><span>${n}</span><span style="font-weight: 600; white-space: nowrap">${v}</span></div>`).join('')}</div>
${sp}
${nav('Körper')}`);

const zeilen=l=>`<div style="${col(0)}">${l.map(([n,v])=>`<div style="${row(8,'justify-content: space-between; min-height: 42px; border-top: 1px solid var(--li); font-size: 16px')}"><span>${n}</span><span style="font-weight: 600; white-space: nowrap">${v}</span></div>`).join('')}</div>`;
board('Puls','Puls im Training',`${back('Koerper.dc.html','Körper')}
<div style="${col(2)}">${h1('Puls im Training')}${mut('Oberkörper, Montag, 21. Dezember, '+zeit(0)+' bis '+zeit(62))}</div>
${card(hrChart(170,1))}
<div style="${row(8)}">${fact(avg,'im Schnitt')}${fact(HM,'höchster Wert')}${fact('−34','in 1 min Pause')}</div>
${h2('Hier war der Puls am höchsten')}
${zeilen(HOCH.map(s=>['um '+zeit(s.t)+' Uhr',s.p]))}
${h2('Wirst du fitter?')}
${zeilen([['Erholung in 1 Minute','−27 → −34'],['Ruhepuls','60 → 56']])}
${mut('Verglichen mit Mitte November.',14)}
${sp}`);

/* 5 Erfolge */
const flame=`<svg viewBox="0 0 60 76" width="76" height="96" aria-hidden="true"><path fill="var(--ac)" d="M31 2C35 15 52 24 55 43C58 62 46 74 30 74C14 74 3 63 5 47C6 37 12 31 15 23C19 27 21 31 22 35C28 27 32 15 31 2Z"></path><path fill="var(--c)" d="M31 36C34 45 43 49 42 59C41 67 36 70 30 70C23 70 18 66 18 59C18 53 22 50 24 45C26 47 27 49 28 51C30 47 31 42 31 36Z"></path></svg>`;
const badge=(n,t,on)=>`<div style="${col(6,'align-items: center; text-align: center')}"><span style="display: grid; place-items: center; width: 76px; height: 76px; box-sizing: border-box; border-radius: 38px; font-size: 21px; font-weight: 600; ${on?`background: ${PB}; color: ${DK}; box-shadow: inset 0 0 0 4px rgba(var(--sh),0), inset 0 0 0 6px rgba(var(--sh),.16)`:`border: 1.500px dashed ${LN}; color: ${MU}`}">${n}</span><span style="font-size: 14px; color: ${on?TX:MU}">${t}</span></div>`;
for(const [f,t,o] of [['Erfolge','Erfolge','offen: false'],['Auszeit','Auszeit eintragen','offen: true']])board(f,t,`${h1('Erfolge')}
<div style="${row(6,'justify-content: center; margin-top: 4px')}"><span style="font-size: 104px; font-weight: 500; letter-spacing: -.04em; line-height: 1">6</span>${flame}</div>
<div style="${col(2,'text-align: center')}"><span style="font-size: 19px; font-weight: 500">Wochen am Stück</span>${mut('{{ rekord }}')}</div>
<button type="button" onClick="{{ auf }}" style="${BTN}; align-self: center; min-height: 44px; padding: 0 20px; border-radius: 22px; background: ${GL}; font-size: 16px; font-weight: 600; flex: none">{{ azText }}</button>
${h2('Abzeichen')}
<div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 9px 8px">${badge('100 t','bewegt',1)}${badge('25','Bestwerte',1)}${badge('4 W','am Stück',1)}${badge('250 t','bewegt',0)}${badge('50','Bestwerte',0)}${badge('8 W','am Stück',0)}</div>
${h2('Neueste Bestwerte')}
<div style="${col(0)}">${[['Latzug, Gym 1','70 kg × 10'],['Trizeps am Kabel, Gym 1','30 kg × 12'],['Beinpresse, Gym 1','160 kg × 12']].map(([n,v])=>`<div style="${row(8,'justify-content: space-between; min-height: 38px; border-top: 1px solid var(--li); font-size: 16px')}"><span>${n}</span><span style="font-weight: 600; color: var(--tx)">${v}</span></div>`).join('')}</div>
${sp}
${nav('Erfolge')}
<sc-if value="{{ offen }}" hint-placeholder-val="{{ false }}"><div style="position: absolute; inset: 0; background: var(--ov); display: flex; align-items: center; padding: 0 16px"><div role="dialog" aria-modal="true" aria-label="Auszeit" style="${col(16,'width: 100%; box-sizing: border-box; background: var(--dl); border: 1px solid var(--gb); border-radius: 34px; padding: 26px 20px 14px; box-shadow: 0 24px 60px rgba(0,0,0,.45)')}"><div style="${col(6,'text-align: center')}"><h2 style="margin: 0; font-family: var(--fh); font-size: 27px; font-weight: 700; letter-spacing: -.03em">Auszeit</h2><span style="font-size: 16px">Deine Serie bleibt so lange stehen.</span></div>${seg('grund','Grund der Auszeit')}<div style="${row(8,'justify-content: space-between')}"><button type="button" onClick="{{ wm }}" aria-label="Eine Woche weniger" style="${BTN}; display: grid; place-items: center; width: 54px; height: 54px; border-radius: 20px; background: var(--fe)">${ic('minus')}</button><span style="${col(1,'text-align: center')}"><span style="font-size: 24px; font-weight: 700; letter-spacing: -.02em">{{ dauer }}</span>${mut('bis {{ ende }}',15)}</span><button type="button" onClick="{{ wp }}" aria-label="Eine Woche mehr" style="${BTN}; display: grid; place-items: center; width: 54px; height: 54px; border-radius: 20px; background: var(--fe)">${ic('plus')}</button></div><button type="button" onClick="{{ los }}" style="${BTN}; min-height: 54px; border-radius: 27px; text-align: center; font-size: 17px; font-weight: 700; background: ${PB}; color: ${DK}">Auszeit eintragen</button><button type="button" onClick="{{ zu }}" style="${BTN}; min-height: 44px; text-align: center; font-size: 16px; color: ${MU}">Abbrechen</button></div></div></sc-if>`,'state = { '+o+', g: 0, w: 1, aktiv: false };',`const s = this.state, ende = ['1. Januar', '8. Januar', '15. Januar', '22. Januar'][s.w - 1], grund = ['Urlaub', 'Krankheit'];
return { rekord: s.aktiv ? 'Auszeit bis ' + ende + ', deine Serie bleibt' : 'Dein Rekord sind 9', azText: s.aktiv ? 'Auszeit beenden' : 'Auszeit eintragen', auf: () => this.setState(s.aktiv ? { aktiv: false } : { offen: true }), zu: () => this.setState({ offen: false }), los: () => this.setState({ offen: false, aktiv: true }),
offen: s.offen, grund: seg(grund, s.g, g => this.setState({ g })), dauer: s.w === 1 ? '1 Woche' : s.w + ' Wochen', ende, wm: () => this.setState({ w: Math.max(1, s.w - 1) }), wp: () => this.setState({ w: Math.min(4, s.w + 1) }) };`,JSEG);

/* 6 Einrichten */
const linkRow=(f,t,s)=>`<a href="${f}.dc.html" style="${row(8,'justify-content: space-between; min-height: 56px; border-top: 1px solid var(--li); text-decoration: none')}"><span style="${col(1)}"><span style="font-size: 17px">${t}</span>${mut(s,14)}</span>${ic('next',20)}</a>`;
board('Plan','Plan und Einstellungen',`${back('Main.dc.html','Start')}
${h1('Mein Plan')}
${seg('days','Tag wählen')}
<div style="${col(0,'flex: 1; min-height: 0; overflow-y: auto; scrollbar-width: none')}"><sc-for list="{{ list }}" as="x" hint-placeholder-count="8"><a href="Uebung-anpassen.dc.html" style="${row(12,'min-height: 41px; border-top: 1px solid var(--li); text-decoration: none; font-size: 17px')}"><span style="color: ${MU}">${ic('grip',20)}</span><span style="flex: 1">{{ x.n }}</span>${mut('{{ x.z }}')}</a></sc-for><button type="button" style="${BTN}; ${row(12,`min-height: 44px; border-top: 1px solid var(--li); font-size: 17px; color: ${AC}`)}">${ic('plus',20)}Übung hinzufügen</button></div>
<div style="${col(0)}">${linkRow('Gyms','Gyms und Farben','Farbe je Gym, Farbintensität')}${linkRow('Verbindungen','Verbindungen und Backup','Apple Health, Habits, Pulsmesser')}</div>
<div style="${row(8,'justify-content: space-between; min-height: 48px; border-top: 1px solid var(--li)')}"><span style="font-size: 17px">Wochenziel für die Serie</span><span style="${row(4)}"><button type="button" onClick="{{ zm }}" aria-label="Ein Training weniger" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px">${ic('minus',20)}</button><span style="font-size: 20px; font-weight: 600; width: 20px; text-align: center">{{ z }}</span><button type="button" onClick="{{ zp }}" aria-label="Ein Training mehr" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px">${ic('plus',20)}</button></span></div>`,
'state = { day: 0, z: 4 };',`const s = this.state;
return { days: seg(['Oberkörper', 'Unterkörper'], s.day, day => this.setState({ day })), list: L[s.day], z: s.z, zm: () => this.setState({ z: Math.max(1, s.z - 1) }), zp: () => this.setState({ z: Math.min(7, s.z + 1) }) };`,JSEG+'\nconst L = '+JSON.stringify(['ok','uk'].map(d=>EX[d].map(e=>({n:e[1],z:/crunch|beinheben/.test(e[0])?'2 × 15–20':'2 × 8–12'}))))+';');

const setRow=(t,v,s='')=>`<div style="${row(8,'justify-content: space-between; min-height: 51px; border-top: 1px solid var(--li)')}"><span style="${col(1)}"><span style="font-size: 17px">${t}</span>${s?mut(s,14):''}</span><span style="font-size: 17px; font-weight: 600; white-space: nowrap">${v}</span></div>`;
board('Uebung-anpassen','Übung anpassen',`${back('Plan.dc.html','Mein Plan')}
<div style="${row(10,'justify-content: space-between')}">${h1('Latzug')}${foto('latzug')}</div>
${seg('kind','Art der Übung')}
<p style="margin: 0; font-size: 15px; color: ${MU}">{{ hint }}</p>
<div style="${col(0)}">${setRow('Arbeitssätze','2')}${setRow('Wiederholungen','8 bis 12')}${setRow('Aufwärmsätze','1')}<div style="${row(8,'justify-content: space-between; min-height: 54px; border-top: 1px solid var(--li)')}"><span style="font-size: 17px">Pause nach jedem Satz</span><span style="${row(0)}"><button type="button" onClick="{{ pm }}" aria-label="Pause 15 Sekunden kürzer" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px">${ic('minus',20)}</button><span style="font-size: 17px; font-weight: 700; width: 42px; text-align: center">{{ pt }}</span><button type="button" onClick="{{ pp }}" aria-label="Pause 15 Sekunden länger" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px; margin-right: -12px">${ic('plus',20)}</button></span></div>${setRow('Nächster Schritt','+2,5 kg','wenn alle Sätze 12 Wdh. haben')}</div>
<sc-if value="{{ isMachine }}" hint-placeholder-val="{{ true }}">${h2('Gewicht und Einstellung je Gym')}
<div style="${col(0)}">${setRow('Gym 1','70 kg','Sitz 4, breiter Griff')}${setRow('Gym 2','35 kg','Sitz 6')}${setRow('Gym 3','55 kg','noch keine Notiz')}</div></sc-if>
${sp}
<button type="button" style="${BTN}; min-height: 48px; text-align: center; font-size: 16px; color: var(--tx)">Aus dem Plan entfernen</button>`,'state = { k: 0, p: 120 };',`const k = this.state.k, p = this.state.p; return { pt: Math.floor(p / 60) + ':' + String(p % 60).padStart(2, '0'), pm: () => this.setState({ p: Math.max(30, p - 15) }), pp: () => this.setState({ p: Math.min(300, p + 15) }), isMachine: k === 0, hint: k ? 'Ein Gewicht und ein Verlauf für alle Gyms.' : 'Eigenes Gewicht und eigener Verlauf in jedem Gym.', kind: seg(['Gerät', 'Freie Gewichte'], k, v => this.setState({ k: v })) };`,JSEG);

const sw=k=>`<button type="button" role="switch" aria-checked="{{ ${k}.on }}" aria-label="{{ ${k}.label }}" onClick="{{ ${k}.flip }}" style="${BTN}; ${row(0,'width: 56px; height: 44px; flex: none')}"><span style="box-sizing: border-box; display: flex; width: 56px; height: 32px; padding: 3px; border-radius: 16px; background: {{ ${k}.bg }}; justify-content: {{ ${k}.at }}"><span style="width: 26px; height: 26px; border-radius: 13px; background: {{ ${k}.kn }}"></span></span></button>`;
const swJs=(o)=>[`state = { ${o.map(([k,,v])=>`${k}: ${v}`).join(', ')} };
sw(k, label) { const on = this.state[k]; return { on, label, bg: on ? '${PB}' : 'var(--fe)', kn: on ? '${DK}' : '#ffffff', at: on ? 'flex-end' : 'flex-start', flip: () => this.setState({ [k]: !on }) }; }`,`return { ${o.map(([k,l])=>`${k}: this.sw('${k}', '${l}')`).join(', ')} };`];
const swRow=(k,t,s)=>`<div style="${row(10,'justify-content: space-between; min-height: 58px; border-top: 1px solid var(--li)')}"><span style="${col(1,'flex: 1')}"><span style="font-size: 17px">${t}</span>${s?mut(s,14):''}</span>${sw(k)}</div>`;
for(const [f,t,fa] of [['Gyms','Gyms und Farben','0, 1, 2'],['Gyms-schwarzweiss','Gyms und Farben in Schwarz-Weiß','2, 0, 1']])board(f,t,`${back('Plan.dc.html','Mein Plan')}
${h1('Gyms und Farben')}
<div style="${col(12)}">${[1,2,3].map(i=>card(`<label style="${col(6)}">${mut('Name',14)}<input type="text" value="Gym ${i}" style="font: inherit; font-size: 20px; font-weight: 500; color: ${TX}; background: transparent; border: 0; border-bottom: 1px solid ${LN}; padding: 4px 0 8px; width: 100%; box-sizing: border-box"></label><div role="group" aria-label="Farbe für Gym ${i}" style="${row(0,'justify-content: space-between; margin: 8px -8px -8px')}">${mut('Farbe',15).replace('style="','style="padding-left: 8px; ')}<span style="${row(0)}"><sc-for list="{{ w${i} }}" as="q" hint-placeholder-count="4"><button type="button" onClick="{{ q.pick }}" aria-label="{{ q.n }}" aria-pressed="{{ q.on }}" style="${BTN}; display: grid; place-items: center; width: 44px; height: 44px"><span style="width: 24px; height: 24px; border-radius: 12px; background: {{ q.c }}; border: 1.5px solid rgba(255,255,255,.75); outline: {{ q.o }}; outline-offset: 2px"></span></button></sc-for></span></div>`)).join('')}</div>
<div style="${col(0)}"><div style="${row(8,'justify-content: space-between')}"><span style="font-size: 17px">Farbintensität</span>${mut('{{ stName }}',15)}</div><input type="range" min="40" max="100" step="5" disabled="{{ stZu }}" value="{{ stWert }}" onChange="{{ stSetz }}" onInput="{{ stSetz }}" aria-label="Farbintensität" aria-valuetext="{{ stName }}"><div style="${row(8,'justify-content: space-between; margin-top: -6px')}">${mut('{{ stLinks }}',14)}${mut('{{ stRechts }}',14)}</div></div>
<div>${swRow('auto','Gym automatisch erkennen','Am Standort, sobald du die App öffnest')}</div>
${sp}`,...(([j,v])=>[j.replace('state = {','state = { gym: 0, farben: ['+fa+'],'),v.replace('return {',`const w = g => FA.map(([n, c], i) => ({ n, c, on: this.state.farben[g] === i, o: this.state.farben[g] === i ? '2px solid ${TX}' : 'none', pick: () => this.setState({ gym: g, farben: this.state.farben.map((x, y) => y === g ? i : x) }) }));\nconst st = this.state.st === undefined ? 100 : this.state.st;
const sw = this.state.farben[this.state.gym] === 2;
return { w1: w(0), w2: w(1), w3: w(2), stWert: st, stZu: sw, stName: sw ? '' : st + ' %', stLinks: sw ? 'Schwarz-Weiß hat keine Farbe zum Regeln' : 'sanft', stRechts: sw ? '' : 'kräftig', stSetz: e => { const v = Number(e.target.value); this.setState({ st: v }); try { localStorage.setItem('gym-farbstaerke', v); } catch (x) {} if (typeof window !== 'undefined') window.dispatchEvent(new CustomEvent('gym-farbstaerke', { detail: v })); },`)])(swJs([['auto','Gym automatisch erkennen','true']])),'const FA = '+JSON.stringify(F.FARBEN.map(f=>[f.n,f.pkt]))+';');

board('Verbindungen','Verbindungen',`${back('Plan.dc.html','Mein Plan')}
${h1('Verbindungen')}
${h2('Apple Health')}
<div style="${col(0,'margin-top: -6px')}">${swRow('puls','Puls lesen','Verlauf, Pausen, Erholung')}${swRow('ruhe','Ruhepuls und Schlaf lesen','Für die Zusammenhänge')}${swRow('gew','Körpergewicht lesen','')}${swRow('save','Trainings speichern','Zählt dann für deine Aktivität')}</div>
${h2('Habits')}
<div style="${col(0,'margin-top: -6px')}">${swRow('hab','Training automatisch abhaken','Datum, Ober- oder Unterkörper, Dauer')}</div>
${h2('Pulsmesser')}
<div role="radiogroup" aria-label="Pulsmesser" style="${col(0,'margin-top: -6px')}"><sc-for list="{{ src }}" as="q" hint-placeholder-count="3"><button type="button" role="radio" aria-checked="{{ q.on }}" onClick="{{ q.pick }}" style="${BTN}; ${row(10,'justify-content: space-between; min-height: 50px; border-top: 1px solid var(--li); font-size: 17px')}"><span>{{ q.n }}</span><span style="box-sizing: border-box; width: 24px; height: 24px; border-radius: 12px; border: {{ q.b }}"></span></button></sc-for></div>
${h2('Backup')}
<div style="${col(8,'margin-top: -4px')}"><div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px">${[['sichern','Jetzt sichern'],['lesen','Einlesen']].map(([f,t])=>`<button type="button" onClick="{{ ${f} }}" style="${BTN}; min-height: 46px; border-radius: 23px; text-align: center; font-size: 16px; font-weight: 600; background: ${GL}">${t}</button>`).join('')}</div>${mut('{{ bText }}',14)}</div>
${sp}`,...(([j,v])=>[j.replace('state = {','state = { s: 0, b: 0,'),v.replace('return {',`return { sichern: () => this.setState({ b: 1 }), lesen: () => this.setState({ b: 2 }), bText: ['Alle Trainings als Datei, zuletzt am 20. Dezember', 'Gesichert, gerade eben', 'Backup eingelesen, 84 Trainings'][this.state.b], src: ['Apple Watch', 'AirPods Pro 3', 'Brustgurt'].map((n, i) => ({ n, on: i === this.state.s, b: i === this.state.s ? '7px solid ${AC}' : '2px solid ${MU}', pick: () => this.setState({ s: i }) })),`)])(swJs([['puls','Puls lesen','true'],['ruhe','Ruhepuls und Schlaf lesen','true'],['gew','Körpergewicht lesen','true'],['save','Trainings speichern','true'],['hab','Training automatisch abhaken','true']])));

const rows=[['Training',['Main','Start-Gyms','Fortsetzen','Gefuehl-vorher','Leichter','Oberkoerper','Aufwaermen','Satz','Pause','Sperrbildschirm','Gefuehl-nachher','Geschafft','Unterkoerper']],['Auswerten',['Verlauf','Uebung','Woche','Koerper','Puls','Erfolge','Auszeit']],['Einrichten',['Plan','Uebung-anpassen','Gyms','Gyms-schwarzweiss','Verbindungen']],['Weitere Farben',F.FARBEN.slice(1).flatMap(w=>['Start','Liste','Satz'].map(x=>'Farbe-'+w.id+'-'+x))],['Farbintensität ganz sanft',F.FARBEN.filter(w=>w.id!=='schwarzweiss').flatMap(w=>['Start','Satz'].map(x=>'Sanft-'+w.id+'-'+x))]];
const boards={},order=[],notes={};rows.forEach(([t,l],r)=>{const y=r*1240;notes['t'+r]={x:0,y:y-250,text:t,kind:'title1',maxW:l.length*470-80};l.forEach((f,i)=>{boards[f+'.dc.html']={x:i*470,y,w:390,h:844,title:files[f].match(/<title>(.*?)</)[1],is_interactive:true,radius:44};order.push(f+'.dc.html')})});
notes.hinweis={x:13*470,y:0,w:300,text:'Alle Zahlen sind Beispiele.'};
fs.writeFileSync(OUT+'canvas.json',JSON.stringify({v:3,createdOnFiles:{v:1,at:'2026-12-25T23:00:00Z'},title:'Gym-Tracker: Layout aller Seiten',launch:{view:'canvas'},pages:[],boards,order,notes,designSystems:[{title:'Gym-Tracker',namespace:'gym-tracker',artifact:'https://claude.ai/artifact/AH4W4H5bXYrGnBmUxV38Nr',version:null,copiedAt:'2026-12-25T23:00:00Z'}]},null,1));
for(const f in files){fs.writeFileSync(OUT+f+'.dc.html',files[f].replace(/(["L MCc-]\d*\.\d)00(?=["\s])/g,'$1').replace(/1\.500px/g,'1.5px'));
 const js=files[f].match(/data-dc-script[^>]*>([\s\S]*?)<\/script>/)[1];new vm.Script('class DCLogic{};'+js)}
console.log(Object.keys(files).length,avg);
