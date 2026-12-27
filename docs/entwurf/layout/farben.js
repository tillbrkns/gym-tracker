/* Tills vier Farben als CSS-Variablen. Werte aus Design/Farben/build.js (Liste FAV, Seite "Deine Farben") */
const lg=(aura,a,b,c)=>`radial-gradient(270px 330px at 50% 46%, rgba(${aura}), rgba(255,255,255,0)), linear-gradient(180deg, ${a} 0%, ${b} 48%, ${c} 100%)`;
const K='linear-gradient(160deg, rgba(255,255,255,.16), rgba(255,255,255,.04) 60%, rgba(255,255,255,.1))';
const tief=(id,n,aura,a,b,c,gl,sch,o,u,pf)=>({id,n,pkt:b,v:{bg:lg(aura,a,b,c),tx:'#ffffff',mu:'#f3f8f4',ac:'#ffffff',pb:'rgba(255,255,255,.92)',pf,gl:`rgba(${gl},.34)`,gk:K,gb:'rgba(255,255,255,.42)',gs:`inset 0 0 12px rgba(255,255,255,.2), inset 2px 3px 5px -3px rgba(255,255,255,.9), 0 12px 24px -14px rgba(${sch},.6)`,li:'rgba(255,255,255,.22)',ln:'rgba(255,255,255,.5)',hi:`rgba(${gl},.5)`,fe:'rgba(255,255,255,.26)',ov:`rgba(${sch},.62)`,dl:`linear-gradient(165deg, ${a}, ${b} 75%)`,c:b,sh:sch,ts:`0 1px 10px rgba(${sch},.55)`,
of:`linear-gradient(160deg, rgba(${o},.5), rgba(${o},.42))`,ok:`rgba(${o},.3)`,uf:`linear-gradient(170deg, rgba(${u},.62), rgba(${u},.5))`,uk:`rgba(${u},.35)`}});
const warm=(id,n,aura,a,b,c,tx,mu,sch,o,u,da,db)=>({id,n,pkt:b,v:{bg:lg(aura,a,b,c),tx,mu,ac:tx,pb:'rgba(255,255,255,.86)',pf:tx,gl:'rgba(255,255,255,.36)',gk:'linear-gradient(160deg, rgba(255,255,255,.4), rgba(255,255,255,.2) 60%, rgba(255,255,255,.32))',gb:'rgba(255,255,255,.62)',gs:`inset 0 0 12px rgba(255,255,255,.3), inset 2px 3px 5px -3px rgba(255,255,255,.95), 0 12px 24px -14px rgba(${sch},.6)`,li:'rgba(51,21,0,.2)',ln:'rgba(51,21,0,.45)',hi:'rgba(255,255,255,.55)',fe:'rgba(255,255,255,.62)',ov:'rgba(110,44,0,.55)',dl:`linear-gradient(165deg, ${da}, ${db} 75%)`,c:b,sh:sch,ts:'0 1px 10px rgba(255,206,110,.6)',
of:`linear-gradient(160deg, rgba(${o},.26), rgba(${o},.06) 60%, rgba(${o},.18))`,ok:`rgba(${o},.18)`,uf:`linear-gradient(170deg, rgba(${u},.62), rgba(${u},.4))`,uk:`rgba(${u},.3)`}});
const FARBEN=[
tief('atlantik','Atlantik','0,44,96,.5','#2f6fab','#154a80','#2c6a9f','4,38,78','0,38,82','12,72,122','32,100,154','#0b3a68'),
tief('burgunder','Burgunder','120,0,30,.5','#a63c4b','#8a2436','#9c404c','84,6,24','56,0,16','112,14,36','140,34,52','#5a0c1e'),
tief('schwarzweiss','Schwarz-Weiß','0,0,0,.6','#3b3b3c','#111112','#2c2c2d','0,0,0','0,0,0','16,16,17','62,62,64','#111112'),
warm('orangegelb','Orange-Gelb','232,92,0,.55','#f9a63a','#f08422','#ffd24a','#331500','#402000','150,62,0','255,160,60','255,222,110','#ffc765','#ffb04a')];
/* Muskelbilder: zwei graue Ebenen je Übung, darunter der Körper (k: dunkel, hell), darüber die aktiven Muskeln (m: dunkel, voll, hell).
   Jede Ebene bekommt je Farbe ihren Verlauf. Werte aus Design/Übungen/Quellen/tpl.html, Objekt TH */
const MUSKEL={atlantik:{k:[[20,64,112],[122,162,202]],m:[[88,134,180],[172,202,230],[222,236,249]]},
burgunder:{k:[[98,28,42],[198,124,132]],m:[[176,100,110],[232,186,188],[250,226,225]]},
schwarzweiss:{k:[[26,26,28],[108,108,112]],m:[[88,88,92],[166,166,170],[218,218,221]]},
orangegelb:{k:[[190,96,18],[247,184,96]],m:[[226,140,58],[252,214,154],[255,241,212]]}};
const stufen=([a,b,c],j)=>Array.from({length:21},(_,i)=>{const h=i/20;return ((h<.55?a[j]+(b[j]-a[j])*h/.55:b[j]+(c[j]-b[j])*(h-.55)/.45)/255).toFixed(3)}).join(' ');
const filter=(id,w)=>`<filter id="${id}" color-interpolation-filters="sRGB"><feComponentTransfer>${['R','G','B'].map((c,j)=>`<feFunc${c} type="table" tableValues="${w(j)}"></feFunc${c}>`).join('')}</feComponentTransfer></filter>`;
const FILTER='<svg width="0" height="0" aria-hidden="true" style="position: absolute">'+FARBEN.map(({id})=>filter('mk-'+id,j=>MUSKEL[id].k.map(x=>(x[j]/255).toFixed(3)).join(' '))+filter('mm-'+id,j=>stufen(MUSKEL[id].m,j))).join('')+'</svg>';
FARBEN.forEach(f=>{f.v.mk=`url(#mk-${f.id})`;f.v.mm=`url(#mm-${f.id})`});
/* Bild einer Übung: k Körper, a aktive Muskeln */
const bild=(k,a,alt,x)=>{const i=(u,alt,y)=>`<img ${y} src="${u}" alt="${alt}" style="position: absolute; inset: 0; width: 100%; height: 100%; object-fit: contain; filter: var(--m${y?'m':'k'})">`;return `<span style="position: relative; display: block; ${x}">${i(k,alt,'')}${i(a,'','class="glut"')}</span>`};
/* Farbintensität: das sanfte Ende je Farbe bei 40 % Sättigung, gleicher Farbton, gleiche Reihenfolge wie FARBEN.
   Werte aus Design/Farben/farbintensitaet-40.json. Schwarz-Weiß hat keine Farbe zum Regeln und bleibt gleich.
   --st (100% kräftig, 0% sanft) mischt jeden Farbwert zwischen beiden Enden, die Übungsbilder bleiben gleich */
const SANFT=[
tief('atlantik','Atlantik','23,41,61,.5','#506981','#30465b','#4c647a','22,35,51','20,35,53','42,66,86','66,94,115','#233648'),
tief('burgunder','Burgunder','65,17,29,.5','#754a50','#5b3239','#714c51','48,17,24','30,8,14','67,27,36','91,48,56','#36171e'),
FARBEN[2],
warm('orangegelb','Orange-Gelb','186,122,79,.55','#ecc694','#d4a376','#fff1b3','#291c12','#372819','122,81,53','237,193,147','255,255,203','#ffe8bb','#f5d1a2')];
const FARBWERT=/#[0-9a-f]{6}|rgba\([^)]*\)/g;
const misch=(k,s)=>{const y=s.match(FARBWERT)||[];let i=0;return k.replace(FARBWERT,x=>{const z=y[i++];return x===z?x:`color-mix(in srgb, ${x} var(--st), ${z})`})};
const css=(v,i)=>Object.entries(v).map(([k,x])=>`--${k}:${misch(x,SANFT[i].v[k]||x)}`).join(';');
const CSS=`:root{--st:100%;${css(FARBEN[0].v,0)}}\n`+FARBEN.map((f,i)=>`.t${i}{${css(f.v,i)}}`).join('\n');
/* Glaskarte: Der Rand zeichnet den Hintergrund vergrößert noch einmal, das bricht das Licht ohne backdrop-filter */
const RAND='-webkit-mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0); -webkit-mask-composite: xor; mask: linear-gradient(#000 0 0) content-box exclude, linear-gradient(#000 0 0)';
const LICHT='linear-gradient(135deg, rgba(255,255,255,1) 0%, rgba(255,255,255,.35) 30%, rgba(255,255,255,.12) 55%, rgba(255,255,255,.9) 100%)';
const szene=(u,top=98,x='')=>`<img class="f" src="${u}" alt="" style="position: absolute; left: -55px; top: ${top}px; width: 500px; height: 754px; max-width: none; ${x}">`;
const glas=(u,fn,t,s,top,k,hell=0)=>{const H=118,R=38,b=1,ebene=f=>`<span style="position: absolute; left: -22px; top: ${-top}px; width: 390px; height: 844px; background: var(--bg); transform-origin: 195px ${top+H/2}px; ${f}">${szene(u)}</span>`;return `<button type="button" onClick="{{ ${fn} }}" style="font: inherit; padding: 0; border: 0; cursor: pointer; position: absolute; left: 22px; top: ${top}px; width: 346px; height: ${H}px; border-radius: ${R}px; background: none; color: inherit; text-align: left; box-shadow: 0 18px 36px -14px rgba(var(--sh),.38), 0 2px 6px rgba(var(--sh),.08)">
<span aria-hidden="true" style="position: absolute; inset: 0; border-radius: ${R}px; overflow: hidden">${ebene(`filter: blur(${b}px) saturate(1.2)`)}<span style="position: absolute; inset: 0; background: var(--${k}f); opacity: ${k==='o'?.6:.55}"></span></span>
<span aria-hidden="true" style="position: absolute; inset: 0; border-radius: ${R}px; background: rgba(255,255,255,.13); box-shadow: 0 0 34px 2px rgba(255,255,255,.45), inset 0 0 42px rgba(255,255,255,.38); opacity: ${hell}"></span>
<span aria-hidden="true" style="position: absolute; inset: 0; border-radius: ${R}px; box-shadow: inset 0 0 14px rgba(255,255,255,.55), inset 0 -8px 18px -8px rgba(255,255,255,.7), inset 3px 4px 7px -3px rgba(255,255,255,.95)"></span>
<span aria-hidden="true" style="position: absolute; inset: 0; border-radius: ${R}px; padding: 1.5px; background: ${LICHT}; ${RAND}"></span>
<span style="position: relative; display: flex; align-items: center; height: 100%; padding: 0 28px"><span style="flex: 1; display: flex; flex-direction: column; gap: 5px"><span style="font-family: var(--fh); font-size: 33px; font-weight: 700; letter-spacing: -.035em; line-height: 1.1">${t}</span><span style="font-size: 16px; color: var(--mu)">${s}</span></span><svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="flex: none; opacity: .7"><path d="M9 5l7 7-7 7"></path></svg></span>
</button>`};
module.exports={bild,SANFT,FILTER,FARBEN,CSS,szene,glas};
