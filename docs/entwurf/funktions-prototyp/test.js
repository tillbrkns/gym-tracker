const {chromium}=require('/opt/node-tools/node_modules/playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:844}});const errs=[];p.setDefaultTimeout(5000);p.on('pageerror',e=>errs.push(e.message));
await p.route(/fonts\./,r=>r.abort());
const url='file://'+process.cwd()+'/index.html';
const D=864e5,now=Date.now();
const S=(n,g,ex)=>['s-'+n,{t:1,v:{id:n+'',day:'ok',g,start:now-(20-n)*D,last:now-(20-n)*D+36e5,ex}}];
const E=(w,r,g,m)=>({id:'latzug',n:'Latzug',pic:'latzug',v:'',...(g!=null&&{g}),...(m&&{m}),sets:[{k:'w',w,r,d:1},{k:'w',w,r,d:1}]});
const seed=async(list,extra={})=>{await p.goto(url);await p.evaluate(([l,x])=>localStorage.setItem('gym-tracker-v1',JSON.stringify({docs:{...Object.fromEntries(l),...x},ui:{tab:'log',key:'latzug|'}})),[list,extra]);await p.reload()};
const gy={gyms:{t:1,v:{l:[{id:'',n:'Gym 1'},{id:'b',n:'Gym 2'}]}}};
const txt=()=>p.locator('#app').innerText();
// A Tills Beispiel; erste Sitzung ohne g (Altdaten)
await seed([S(1,undefined,[E(70,10)]),S(2,'b',[E(35,10,'b',1)]),S(3,'b',[E(37.5,10,'b',1)])],gy);console.log('A',(await txt()).split('Wie wird')[0]);await p.screenshot({path:'a.png',fullPage:true});
// B müde an Maschine 2, später frisch
await seed([S(1,'',[E(70,10),E(40,8,'',2)]),S(2,'',[E(40,10,'',2)])]);console.log('B',(await txt()).split('Wie wird')[0]);
// C Ablauf per Hand: Gym 2, danach andere Maschine im selben Training
await seed([S(1,undefined,[E(70,10)]),S(2,'b',[E(35,10,'b',1)]),S(3,'',[E(75,10,'',1)])],gy);
await p.click('#tab-train');await p.click('#gym1');console.log('gym2 aktiv',await p.getAttribute('#gym1','aria-pressed'));await p.click('#start-ok');await p.click('#mood3');await p.click('#ex-latzug');console.log('C',(await txt()).slice(0,420));await p.screenshot({path:'c.png'});
const undoneWarm=async()=>{await p.click('#done')};
await p.click('#done');console.log('toast',await p.locator('#toast').innerText());
await p.click('#andere');console.log('C2',(await txt()).slice(0,420));await p.fill('#mname','Hammer');await p.locator('#mname').blur();
await p.click('#s1');await p.fill('#iw','50');await p.fill('#ir','10');await p.click('#done');await p.screenshot({path:'c2.png'});
await p.click('#ma1');console.log('C3',(await txt()).slice(0,300));
await p.click('text=Alle Übungen');console.log('C4',(await p.locator('#ex-latzug').innerText()));
await p.click('text=Training beenden');await p.click('#mood4');console.log('C5',await txt());
await p.click('text=Fertig');await p.click('#tab-log');await p.click('.minis button');console.log('C6',(await txt()).split('Wie wird')[0]);await p.screenshot({path:'c6.png',fullPage:true});
await p.click('#tab-plan');await p.click('text=Gym hinzufügen');await p.click('#p-ok-schraeg summary');await p.click('#fr-ok-0-0');console.log('frei',await p.getAttribute('#fr-ok-0-0','aria-pressed'));console.log('gyms',await p.locator('[data-gn]').count());await p.screenshot({path:'plan.png',fullPage:true});
await p.click('#tab-woche');await p.click('#tab-erfolge');
// D leer + Beispieldaten
await p.evaluate(()=>localStorage.clear());await p.goto('about:blank');await p.goto(url);await p.evaluate(()=>localStorage.clear());await p.reload();
await p.click('#tab-log');await p.click('text=Mit Beispieldaten');await p.click('#ld-ok');await p.click('.minis button:has-text("Latzug")');console.log('D',(await txt()).split('Wie wird')[0]);await p.screenshot({path:'d.png',fullPage:true});
console.log('Fehler',errs);await b.close()})().catch(e=>{console.error(e);process.exit(1)})
