/* fiche d'un stade : numéro, nom, mode joué, description ; reste à l'écran pendant les deux plans */
function fiche(T){const c=L.find(c=>c.fs&&T>=c.t0&&T<c.t0+c.d*2);if(!c)return;const q=c.fs,t=T-c.t0,D=c.d*2,t0=c.tr=='verre'?.35:.22,o=1-ss(D-.42,D-.2,t),a=ss(t0,t0+.3,t)*o;if(a<=.003)return;
 const x0=110*Z,yb=H-96*Z;let g=X.createLinearGradient(0,H*.45,0,H);X.save();X.globalAlpha=a;g.addColorStop(0,'rgba(3,8,30,0)');g.addColorStop(.6,'rgba(3,8,30,.6)');g.addColorStop(1,'rgba(3,8,30,.86)');X.fillStyle=g;X.fillRect(0,H*.45,W,H*.55);X.restore();
 const put=(tx,y,font,sp,cc,d,sh=20)=>{const k=eo((t-t0-d)/.4);if(k<=0)return;X.save();X.globalAlpha=cl(k)*o;X.font=font;X.letterSpacing=sp*Z+'px';X.textAlign='left';X.textBaseline='alphabetic';X.fillStyle=cc;X.shadowColor='rgba(2,8,40,.85)';X.shadowBlur=sh*Z;X.fillText(tx,x0-(1-k)*90*Z,y);X.restore()};
 put('STADE '+q.i+' SUR 7   ·   '+q.m,yb-240*Z,`700 ${50*Z}px BN`,5,'#ffc531',.1);
 let f=178*Z;X.font=`900 ${f}px BC`;X.letterSpacing='0px';const w=X.measureText(q.n).width;if(w>W-2*x0)f*=(W-2*x0)/w;put(q.n,yb-84*Z,`900 ${f}px BC`,0,'#ffffff',0,30);
 const u=eo((t-t0-.2)/.6);X.save();X.globalAlpha=a;X.fillStyle='#ffc531';X.fillRect(x0,yb-50*Z,W*.3*u,7*Z);X.restore();
 put(q.d,yb+30*Z,`600 ${58*Z}px BS`,.5,'#ffffff',.3)}
