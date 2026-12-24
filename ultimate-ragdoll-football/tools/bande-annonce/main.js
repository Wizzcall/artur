const FPS=30,L=TL[FMT];let acc=0;let lastSc='0 - 1';for(const c of L){c.sc=lastSc=c.sc||lastSc;c.t0=acc;acc+=c.d}const DUR=acc,NF=Math.round(DUR*FPS);
function spaced(t,x,y,f,sp,al,fam='BS',w=600,c='#fff'){X.font=`${w} ${f}px ${fam}`;X.letterSpacing=sp+'px';X.textAlign='center';X.globalAlpha=al;X.shadowColor='rgba(0,0,0,.8)';X.shadowBlur=f*.35;X.fillStyle=c;X.fillText(t,x+sp/2,y);X.shadowBlur=0;X.globalAlpha=1;X.letterSpacing='0px'}
/* seul texte pendant la bande-annonce : le score, en fondu */
function score2(c,t){if(!c.x)return;const q=t-.32,al=ss(0,.22,q)*(1-ss(c.d-.32,c.d-.05,t));if(al<=0)return;const f=(VERT?300:330)*Z*(1+.05*q),y=VERT?H*(c.n=='sol'?.12:.27):H*.6;X.save();X.globalAlpha=al;X.font=`900 ${f}px BC`;X.textAlign='center';X.shadowColor='rgba(0,8,40,.65)';X.shadowBlur=60*Z;X.fillStyle='#fff';X.fillText(c.x,W/2,y+f*.33);X.shadowBlur=0;X.restore()}
/* image de fin : titre en fondu, reflet qui passe, puis « Bientôt sur Roblox » */
const LG=mk(W,H);function affiche(t,c){const k=ss(0,1.2,t);let g=X.createLinearGradient(0,0,0,H);g.addColorStop(0,`rgba(6,16,60,${.5*k})`);g.addColorStop(.5,`rgba(6,16,60,${.0*k})`);g.addColorStop(1,`rgba(4,10,40,${.6*k})`);X.fillStyle=g;X.fillRect(0,0,W,H);
 const sl=c.d<6?.6:1,a=ss(.9*sl,1.9*sl,t),f=(VERT?252:225)*Z*(1+.12*Math.pow(1-a,2)+t*.003),L=LG;L.clearRect(0,0,W,H);L.font=`900 ${f}px BC`;L.lineJoin='round';const put=(tx,x,y,col1,col2)=>{const gr=L.createLinearGradient(0,y-f*.72,0,y);gr.addColorStop(0,col1);gr.addColorStop(1,col2);L.fillStyle=gr;L.fillText(tx,x,y)};let y0;
 if(VERT){L.textAlign='center';y0=H*.2;put('FOOTBALL',W/2,y0,'#fff','#cfe2ff');put('ULTIMATE',W/2,y0+f*.84,'#ffe27a','#ffb21e')}else{L.textAlign='left';const A='FOOTBALL ',B='ULTIMATE',wa=L.measureText(A).width,wb=L.measureText(B).width,x0=(W-wa-wb)/2;y0=H*.255;put(A,x0,y0,'#fff','#cfe2ff');put(B,x0+wa,y0,'#ffe27a','#ffb21e')}
 const s1=(t-2.2*sl)/1.0;if(s1>0&&s1<1){L.save();L.globalCompositeOperation='source-atop';const x=mix(-.2,1.2,s1)*W;const q=L.createLinearGradient(x-W*.09,0,x+W*.09,W*.05);q.addColorStop(0,'rgba(255,255,255,0)');q.addColorStop(.5,'rgba(255,255,255,.95)');q.addColorStop(1,'rgba(255,255,255,0)');L.fillStyle=q;L.fillRect(0,0,W,H);L.restore()}
 X.save();X.globalAlpha=a;X.filter=a<1?`blur(${(1-a)*22*Z}px)`:'none';X.shadowColor='rgba(2,8,40,.75)';X.shadowBlur=44*Z;X.shadowOffsetY=8*Z;X.drawImage(L.canvas,0,0);X.restore();
 const b=ss(3.1*sl,4.1*sl,t);spaced('BIENTÔT SUR ROBLOX',W/2,H*(VERT?.845:.915),(VERT?62:58)*Z,(VERT?12:20)*Z*(1+.5*(1-b)),b,'BS',600,'#fff');spaced('Rendu 3D réalisé avec les stades du jeu, non capturé en jeu',W/2,H*(VERT?.885:.955),(VERT?28:23)*Z,1*Z,ss(4.2*sl,5.2*sl,t)*.75)}
const SAVE=mk(W,H),ACC=mk(W,H);
function plan(c,t,T,fr){if(c.n=='noir'||t<0&&c.n=='noir'){X.globalCompositeOperation='source-over';X.globalAlpha=1;X.filter='none';X.fillStyle='#000';X.fillRect(0,0,W,H);return}setScore(c.sc);const sh=c.e?{...SH[c.n],env:c.e}:SH[c.n],n=c.mb?4:1;for(let i=0;i<n;i++){const d=i*.45/FPS/n;frame(sh,t+(c.o||0)+d,T+d,fr);if(n>1){ACC.globalAlpha=1/(i+1);ACC.drawImage(out,0,0)}}if(n>1){X.globalAlpha=1;X.globalCompositeOperation='source-over';X.filter='none';X.drawImage(ACC.canvas,0,0)}X.globalAlpha=1;score2(c,t);if(c.n=='affiche')affiche(t,c)}
function fin(T){const o=DUR-T;if(o<.35){X.globalAlpha=1;X.fillStyle=`rgba(0,0,0,${1-o/.35})`;X.fillRect(0,0,W,H)}}
function draw(fr){const T=(fr+.001)/FPS;let ix=L.findIndex(c=>T<c.t0+c.d);if(ix<0)ix=L.length-1;const c=L[ix],t=T-c.t0,p=L[ix-1],D=c.td||.3;
 if(c.tr=='fondu'&&t<D&&p){plan({...p,x:null},p.d+t,T,fr);SAVE.globalAlpha=1;SAVE.drawImage(out,0,0);plan(c,t,T,fr);X.globalAlpha=1-ss(0,D,t);X.drawImage(SAVE.canvas,0,0);X.globalAlpha=1}
 else plan(c,t,T,fr);
 if(c.tr=='noir'&&t<D){X.fillStyle=`rgba(0,0,0,${1-ss(0,D,t)})`;X.fillRect(0,0,W,H)}
 if(c.tr=='flash'&&t<.28){X.fillStyle=`rgba(255,250,235,${.95*Math.pow(1-t/.28,1.6)})`;X.fillRect(0,0,W,H)}
 /* raccord zoom : la fin du plan accélère vers l'avant, le suivant arrive de loin */
 const nx=L[ix+1],zo=nx&&nx.tr=='zoom'&&c.d-t<.14?1-(c.d-t)/.14:0,zi=c.tr=='zoom'&&t<.2?1-t/.2:0;if(zo||zi){SAVE.globalAlpha=1;SAVE.drawImage(out,0,0);for(let i=0;i<7;i++){const k=1+(zo?zo*zo*.5:zi*zi*.45)*(i+1)/7;X.globalAlpha=1/(i+1.4);X.drawImage(SAVE.canvas,W/2*(1-k),H/2*(1-k),W*k,H*k)}X.globalAlpha=1}
 /* fermeture au noir avant un plan « noir » */
 if(nx&&(nx.tr=='noir'||nx.n=='noir')&&c.d-t<.35){X.fillStyle=`rgba(0,0,0,${1-(c.d-t)/.35})`;X.fillRect(0,0,W,H)}
 const of=DUR-T;if(of<1.2){X.fillStyle=`rgba(0,0,0,${1-ss(0,1.2,of-.1)})`;X.fillRect(0,0,W,H)}grain(fr)}
window.grab=async(fr)=>{draw(fr);const b=await new Promise(k=>out.toBlob(k,'image/jpeg',.95));const u=new Uint8Array(await b.arrayBuffer());let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode.apply(null,u.subarray(i,i+32768));return btoa(s)};
Promise.all([document.fonts.load('900 50px BC'),document.fonts.load('600 50px BS')]).then(()=>{cast();mkBall();lueur(trail.material);lueur(fire.material);document.title='pret'});
