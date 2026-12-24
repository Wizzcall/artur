/* ---------- textes : t = titre de mode, m = mot d'action, p = phrase ---------- */
const TX=mk(W,H);
function texte(c,t){if(!c.x)return;const kk=c.k||'m',k=kk=='t0'?'t':kk,t0=Math.max(c.at??(k=='t'?.12:.1),c.tr=='verre'?.3:0),end=(c.fin??c.d)-.04,fi=k=='p'?.55:k=='t'?.3:.16,fo=k=='p'?.4:.2,a=ss(0,fi,t-t0),b=1-ss(end-fo,end,t),al=a*b;if(al<=.003)return;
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
