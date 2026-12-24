const FPS=30,L=TL[FMT];let acc=0;let lastSc='0 - 1';for(const c of L){c.sc=lastSc=c.sc||lastSc;c.t0=acc;acc+=c.d}const DUR=acc,NF=Math.round(DUR*FPS);
function spaced(t,x,y,f,sp,al,fam='BS',w=600,c='#fff'){X.font=`${w} ${f}px ${fam}`;X.letterSpacing=sp+'px';X.textAlign='center';X.globalAlpha=al;X.shadowColor='rgba(0,0,0,.8)';X.shadowBlur=f*.35;X.fillStyle=c;X.fillText(t,x+sp/2,y);X.shadowBlur=0;X.globalAlpha=1;X.letterSpacing='0px'}
/* ---------- textes : t = titre de mode, m = mot d'action, p = phrase ---------- */
const TX=mk(W,H);
function texte(c,t){if(!c.x)return;const kk=c.k||'m',k=kk=='t0'?'t':kk,t0=c.at??(k=='t'?.12:.1),end=(c.fin??c.d)-.04,fi=k=='p'?.55:k=='t'?.3:.16,fo=k=='p'?.4:.2,a=ss(0,fi,t-t0),b=1-ss(end-fo,end,t),al=a*b;if(al<=.003)return;
 const L=TX;L.setTransform(1,0,0,1,0,0);L.clearRect(0,0,W,H);L.textAlign='center';L.textBaseline='alphabetic';const col=c.c||'#ffffff';
 let f=(k=='t'?(VERT?250:270):k=='m'?(VERT?200:190):(VERT?104:104))*Z,fam=k=='p'?'700 ':'900 ',fn=k=='p'?'BN':'BC',sp=(k=='p'?.16:k=='t'?.01:.015)*f*(1+.35*(1-a)*(k=='p'?1:0));
 const lines=(VERT&&c.xv?c.xv:c.x).split('|'),set=()=>{L.font=fam+f+'px '+fn;L.letterSpacing=sp+'px'};set();const w=Math.max(...lines.map(s=>L.measureText(s).width)),mx=W*(VERT?.85:.88);if(w>mx){f*=mx/w;sp*=mx/w;set()}
 const lh=f*.9,sub=c.s,cy=k=='t'?H*(VERT?.46:.55):H*(c.y??(VERT?.74:.885)),y0=cy-(lines.length-1)*lh+(k=='t'?f*.2:0);
 /* voile sombre derrière le texte : toujours lisible */
 X.save();X.globalAlpha=al;if(kk=='t0'){}else if(k=='t'){X.fillStyle='rgba(3,8,30,.42)';X.fillRect(0,0,W,H)}else{const g=X.createLinearGradient(0,y0-f*1.7,0,Math.min(H,cy+f*.9));g.addColorStop(0,'rgba(3,8,30,0)');g.addColorStop(.6,'rgba(3,8,30,.5)');g.addColorStop(1,'rgba(3,8,30,'+(cy>H*.8?.72:0)+')');X.fillStyle=g;X.fillRect(0,y0-f*1.7,W,H)}X.restore();
 lines.forEach((s,i)=>{const y=y0+i*lh;L.fillStyle=col;if(k!='p'&&col=='#ffffff'){const g=L.createLinearGradient(0,y-f*.72,0,y);g.addColorStop(0,'#ffffff');g.addColorStop(1,'#cfe0ff');L.fillStyle=g}L.fillText(s,W/2+sp/2,y)});
 if(kk=='t'){/* filet doré qui s'ouvre, sous-titre */const u=eo((t-t0-.18)/.5),yl=y0+(lines.length-1)*lh+f*.24;L.fillStyle='#ffc531';L.fillRect(W/2-W*.17*u,yl,W*.34*u,7*Z);if(sub){L.font=`700 ${(VERT?66:64)*Z}px BN`;L.letterSpacing=(VERT?9:14)*Z+'px';L.globalAlpha=ss(.3,.7,t-t0);L.fillStyle='#ffc531';L.fillText(sub,W/2+6*Z,yl+(VERT?92:88)*Z);L.globalAlpha=1}}
 /* reflet qui traverse les titres */
 if(k!='p'){const q=(t-t0-(k=='t'?.55:.25))/.7;if(q>0&&q<1){L.globalCompositeOperation='source-atop';const x=mix(-.1,1.1,q)*W,g=L.createLinearGradient(x-W*.07,0,x+W*.07,W*.03);g.addColorStop(0,'rgba(255,255,255,0)');g.addColorStop(.5,'rgba(255,255,255,.9)');g.addColorStop(1,'rgba(255,255,255,0)');L.fillStyle=g;L.fillRect(0,0,W,H);L.globalCompositeOperation='source-over'}}
 /* arrivée : le texte tombe de près avec un flou, dédoublement coloré très bref ; sortie en fondu flou */
 const z=1+(k=='p'?.03*(t-t0)*.35:(k=='t'?.55:.4)*Math.pow(1-cl((t-t0)/fi),2)+.012*(t-t0)),bl=((1-a)*(k=='p'?10:16)+(1-b)*12)*Z,ox=W/2*(1-z),oy=(cy-f*.3)*(1-z);
 X.save();const ab=k=='p'?0:(1-cl((t-t0-fi*.4)/.28))*16*Z;if(ab>.6){for(const[cc,dx]of[['#ff2a4a',-ab],['#23c8ff',ab]]){X.globalAlpha=al*.75;X.globalCompositeOperation='screen';X.filter=`blur(${bl}px) drop-shadow(0 0 0 ${cc})`;const TT=TMP;TT.globalCompositeOperation='copy';TT.drawImage(L.canvas,0,0);TT.globalCompositeOperation='source-in';TT.fillStyle=cc;TT.fillRect(0,0,W,H);X.filter=bl>.4?`blur(${bl}px)`:'none';X.drawImage(TT.canvas,ox+dx,oy,W*z,H*z)}X.globalCompositeOperation='source-over'}
 X.globalAlpha=al;X.filter=bl>.4?`blur(${bl}px)`:'none';X.shadowColor=col=='#ffffff'?'rgba(2,8,40,.8)':col;X.shadowBlur=(col=='#ffffff'?26:46)*Z;X.drawImage(L.canvas,ox,oy,W*z,H*z);X.restore()}
/* image de fin : titre en fondu, reflet qui passe, puis « Bientôt sur Roblox » */
const LG=mk(W,H);function affiche(t,c){const k=ss(0,1.2,t);let g=X.createLinearGradient(0,0,0,H);g.addColorStop(0,`rgba(6,16,60,${.5*k})`);g.addColorStop(.5,`rgba(6,16,60,${.0*k})`);g.addColorStop(1,`rgba(4,10,40,${.6*k})`);X.fillStyle=g;X.fillRect(0,0,W,H);
 const sl=c.d<6?.6:1,a=ss(.9*sl,1.9*sl,t),f=(VERT?252:225)*Z*(1+.12*Math.pow(1-a,2)+t*.003),L=LG;L.clearRect(0,0,W,H);L.font=`900 ${f}px BC`;L.lineJoin='round';const put=(tx,x,y,col1,col2)=>{const gr=L.createLinearGradient(0,y-f*.72,0,y);gr.addColorStop(0,col1);gr.addColorStop(1,col2);L.fillStyle=gr;L.fillText(tx,x,y)};let y0;
 if(VERT){L.textAlign='center';y0=H*.2;put('FOOTBALL',W/2,y0,'#fff','#cfe2ff');put('ULTIMATE',W/2,y0+f*.84,'#ffe27a','#ffb21e')}else{L.textAlign='left';const A='FOOTBALL ',B='ULTIMATE',wa=L.measureText(A).width,wb=L.measureText(B).width,x0=(W-wa-wb)/2;y0=H*.255;put(A,x0,y0,'#fff','#cfe2ff');put(B,x0+wa,y0,'#ffe27a','#ffb21e')}
 const s1=(t-2.2*sl)/1.0;if(s1>0&&s1<1){L.save();L.globalCompositeOperation='source-atop';const x=mix(-.2,1.2,s1)*W;const q=L.createLinearGradient(x-W*.09,0,x+W*.09,W*.05);q.addColorStop(0,'rgba(255,255,255,0)');q.addColorStop(.5,'rgba(255,255,255,.95)');q.addColorStop(1,'rgba(255,255,255,0)');L.fillStyle=q;L.fillRect(0,0,W,H);L.restore()}
 X.save();X.globalAlpha=a;X.filter=a<1?`blur(${(1-a)*22*Z}px)`:'none';X.shadowColor='rgba(2,8,40,.75)';X.shadowBlur=44*Z;X.shadowOffsetY=8*Z;X.drawImage(L.canvas,0,0);X.restore();
 const b=ss(3.1*sl,4.1*sl,t);spaced('BIENTÔT SUR ROBLOX',W/2,H*(VERT?.845:.915),(VERT?62:58)*Z,(VERT?12:20)*Z*(1+.5*(1-b)),b,'BS',600,'#fff');spaced('Rendu 3D réalisé avec les stades du jeu, non capturé en jeu',W/2,H*(VERT?.885:.955),(VERT?28:23)*Z,1*Z,ss(4.2*sl,5.2*sl,t)*.75)}
const SAVE=mk(W,H),ACC=mk(W,H);
function plan(c,t,T,fr){if(c.n=='noir'||t<0&&c.n=='noir'){X.globalCompositeOperation='source-over';X.globalAlpha=1;X.filter='none';X.fillStyle='#000';X.fillRect(0,0,W,H);return}setScore(c.sc);const sh=c.e?{...SH[c.n],env:c.e}:SH[c.n],n=c.mb?4:1;for(let i=0;i<n;i++){const d=i*.45/FPS/n;frame(sh,t+(c.o||0)+d,T+d,fr);if(n>1){ACC.globalAlpha=1/(i+1);ACC.drawImage(out,0,0)}}if(n>1){X.globalAlpha=1;X.globalCompositeOperation='source-over';X.filter='none';X.drawImage(ACC.canvas,0,0)}X.globalAlpha=1;if(c.n=='affiche')affiche(t,c)}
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
 texte(c,t);const of=DUR-T;if(of<1.2){X.fillStyle=`rgba(0,0,0,${1-ss(0,1.2,of-.1)})`;X.fillRect(0,0,W,H)}grain(fr)}
window.grab=async(fr)=>{draw(fr);const b=await new Promise(k=>out.toBlob(k,'image/jpeg',.95));const u=new Uint8Array(await b.arrayBuffer());let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode.apply(null,u.subarray(i,i+32768));return btoa(s)};
Promise.all([document.fonts.load('900 50px BC'),document.fonts.load('600 50px BS'),document.fonts.load('700 50px BN'),...Object.entries(KITS).map(([k,v])=>{const i=new Image();i.src=v.img;IMG[k]=i;return i.decode()})]).then(()=>{cast();objets();mkBall();lueur(trail.material);lueur(fire.material);document.title='pret'});
