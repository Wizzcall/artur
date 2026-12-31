// node ecran_rendu.js <dossier> <s_debut> <s_fin> <fps> : capture l'interface image par image
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
(async()=>{const [d,a,b,f]=process.argv.slice(2);fs.mkdirSync(d,{recursive:true});
const br=await chromium.launch(),p=await br.newPage({viewport:{width:1600,height:1000},deviceScaleFactor:1.5});
await p.goto('file://'+path.resolve(__dirname,'ecran.html'));await p.evaluate(()=>document.fonts.ready);let last='',lk='';
const N=Math.round((b-a)*f);for(let i=0;i<N;i++){const s=+a+i/f+1e-6;const k=s<1.6?'c'+Math.floor(s):'f'+i,o=`${d}/${String(i).padStart(4,'0')}.jpg`;
if(k===lk)fs.copyFileSync(last,o);else{await p.evaluate(s=>set(s),s);await p.screenshot({path:o,type:'jpeg',quality:94})}last=o;lk=k}
await br.close();console.log(N)})()
