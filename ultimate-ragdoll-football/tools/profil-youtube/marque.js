/* Profil et bannière YouTube de Wizzcall : le créateur en joueur du jeu, avec son casque de gamer */
const GOLD='#ffc531',NAVY='#050d33';
const lisse=(c,ro=.3,me=0)=>new THREE.MeshStandardMaterial({color:col(c),roughness:ro,metalness:me});
/* cheveux courts bouclés : petites boucles posées sur la surface du crâne, plus courtes sur les côtés */
function boucles(g){const h=g.userData.j.head,M=lisse('#1c1412',.62),M2=lisse('#2b1e19',.55),C=V(0,.66,.02),D=[.6,.65,.59],R=.44;
 const sdf=p=>{const q=[p.x,p.y,p.z].map((v,i)=>Math.abs(v)-D[i]+R);return Math.hypot(...q.map(v=>Math.max(v,0)))+Math.min(Math.max(...q),0)-R};
 const base=new THREE.SphereGeometry(1,18,12),tor=[0,1,2].map(i=>new THREE.TorusGeometry(1,.52+.06*i,10,18,PI*(1.55+.2*i))),N=900;
 for(let i=0;i<N;i++){const y=1-2*(i+.5)/N,a=i*2.399963,q=Math.sqrt(1-y*y),d=V(Math.cos(a)*q,y,Math.sin(a)*q);let t=0;for(let k=0;k<30;k++)t+=-sdf(d.clone().multiplyScalar(t));const p=d.clone().multiplyScalar(t),Y=p.y+.66,av=ss(-.1,.35,p.z),j=(hash(i*3.1)-.5)*.07;
  const bas=mix(.42,1.05-.05*Math.cos(p.x*7)+Math.max(0,Math.abs(p.x)-.38)*-.75,av);if(Y<bas+j)continue;
  const haut=ss(.85,1.2,Y),r=mix(.05,.082,haut)*(.88+.3*hash(i*1.7)),n=d.clone();const e=.01;n.set(sdf(p.clone().add(V(e,0,0)))-sdf(p.clone().add(V(-e,0,0))),sdf(p.clone().add(V(0,e,0)))-sdf(p.clone().add(V(0,-e,0))),sdf(p.clone().add(V(0,0,e)))-sdf(p.clone().add(V(0,0,-e)))).normalize();
  const b=new THREE.Mesh(base,M);b.position.copy(p).add(C).addScaledVector(n,-.02);b.scale.setScalar(r*1.15);b.castShadow=b.receiveShadow=true;h.add(b);
  const c=new THREE.Mesh(tor[i%3],i%4?M:M2);c.position.copy(p).add(C).addScaledVector(n,mix(.015,.06,haut)+.03*hash(i*5.3)*haut);c.quaternion.setFromUnitVectors(V(0,0,1),n.clone().add(V(hash(i)-.5,hash(i+.3)-.5,hash(i+.7)-.5).multiplyScalar(1.1)).normalize());c.rotateZ(hash(i*9.7)*6.28);c.scale.setScalar(r*.72);c.castShadow=c.receiveShadow=true;h.add(c)}}
function casque(g){const h=g.userData.j.head,P=(geo,m,x,y,z,rx=0,ry=0,rz=0)=>{const a=new THREE.Mesh(geo,m);a.position.set(x,y,z);a.rotation.set(rx,ry,rz);a.castShadow=a.receiveShadow=true;h.add(a);return a};
 const B=lisse('#161b2e',.35),O=lisse(GOLD,.28,.1),C=lisse('#2a3150',.8);
 P(new THREE.TorusGeometry(.76,.085,16,60,PI),B,0,.66,.02).scale.set(1.02,1.17,1.9);
 P(new THREE.TorusGeometry(.79,.03,10,60,PI),O,0,.69,.02).scale.set(1.02,1.17,2.2);
 for(const q of[-1,1]){P(new THREE.CylinderGeometry(.3,.3,.16,40),C,q*.7,.6,.02,0,0,PI/2);P(new THREE.CylinderGeometry(.33,.36,.2,40),B,q*.83,.6,.02,0,0,-q*PI/2);P(new THREE.TorusGeometry(.24,.035,12,40),O,q*.935,.6,.02,0,PI/2,0);P(new THREE.CylinderGeometry(.1,.1,.03,24),O,q*.94,.6,.02,0,0,PI/2)}
 /* micro, côté gauche de l'image */
 const c=new THREE.CatmullRomCurve3([V(-.86,.42,.12),V(-.86,.12,.45),V(-.66,.0,.74),V(-.36,.03,.86)]);P(new THREE.TubeGeometry(c,40,.03,10),B,0,0,0);P(new THREE.SphereGeometry(.085,20,16),B,-.34,.035,.865).scale.set(1.5,1,1)}
const CR={chest:[-.04,0,0],armL:[-.35,0,-.2],armR:[-.35,0,.2],foreL:[-1.45,0,.95],foreR:[-1.5,0,-.95],legL:[0,0,-.13],legR:[0,0,.13]};
function wizz(){if(!CAST.wizz){CAST.wizz=man({shirt:'#1246d8',trim:GOLD,shorts:'#f2f4f8',sock:'#1246d8',boot:GOLD,skin:'#b5764a',num:'W'});boucles(CAST.wizz);casque(CAST.wizz)}}
const texteOr=(c,t,x,y,f,sp=0,a='#ffe98a',b='#ffab14')=>{c.font=`900 ${f}px BC`;c.letterSpacing=sp+'px';const g=c.createLinearGradient(0,y-f*.72,0,y);g.addColorStop(0,a);g.addColorStop(1,b);c.fillStyle=g;c.fillText(t,x,y)};
const MODE=Q.get('m')||'banniere';
const DROITE={armL:[.12,0,-.62],armR:[.12,0,.62],foreL:[-.75,0,1.15],foreR:[-.75,0,-1.15],chest:[-.05,0,0],head:[.03,0,0]};
const DX=-41;SH.banniere={env:'Nova',f(t){wizz();
 const eq=[['b1','BRA',-8.7,-1.2,.3,'#8d5534','cri'],['b2','FRA',-11.3,-3.6,.36,'#e6b48c','calme'],['b3','ARG',-13.6,-7,.4,'#e6b48c','calme'],['b5','ESP',10.6,-3.2,-.34,'#d29a70','calme'],['b4','GER',8.4,-1.1,-.3,'#5c3a28','fier'],['b6','MAR',12.6,-6,-.4,'#c6865c','calme']];
 for(const[n,k,x,z,f,sk,m]of eq){SPEC[n]=SPEC[n]||{kit:KITS[k]?k:NAT[eq.findIndex(e=>e[0]==n)],skin:sk,num:{b1:'9',b2:'7',b3:'11',b4:'5',b5:'8',b6:'2'}[n],boot:'#f4f4f4',hair:{b1:'Crete',b2:'Brosse',b3:'Boucles',b4:'Dreads',b5:'Meche'}[n],beard:{b2:'Courte',b5:'Bouc'}[n],tint:{b1:'Black',b2:'Blond',b4:'Black'}[n]};act(n,{at:[x+DX,0,z],face:f,mood:m,pose:n=='b1'||n=='b4'?{chest:[-.05,0,0],armL:[-.35,0,-.12],armR:[-.35,0,.12],foreL:[-1.55,0,.75],foreR:[-1.55,0,-.75],legL:[0,0,-.12],legR:[0,0,.12]}:{...STAND,chest:[-.03,0,0]}})}
 act('wizz',{at:[4.15+DX,0,0],face:-.16,mood:'fier',pose:{...DROITE,legR:[0,0,.1],legL:[-.62,0,-.16],shinL:[.95,0,0],footL:[-.25,0,0]}});
 const p=wp('wizz','footL',0,-.33,.35);putBall(V(p.x,G+BR,p.z+.1),[.4,.7,.2]);
 confetti(V(DX,0,-17),2,260,[44,24,18]);
 camera([DX,3.9,28.5],[DX,5.55,0],24.2);return{F:[DX+3,3.5,0],E:SOIR,cheer:1.6,exp:1.08,dof:5,bloom:.75,vig:.2,key:1.05}}};
function faisceaux(){/* projecteurs du stade */X.save();X.globalCompositeOperation='screen';X.filter='blur(14px)';for(const[x,a]of[[180,.42],[620,.2],[1960,-.2],[2390,-.42]]){X.save();X.translate(x,-60);X.rotate(-a);const g=X.createLinearGradient(0,0,0,1250);g.addColorStop(0,'rgba(190,220,255,.55)');g.addColorStop(1,'rgba(120,170,255,0)');X.fillStyle=g;X.beginPath();X.moveTo(-26,0);X.lineTo(26,0);X.lineTo(210,1250);X.lineTo(-210,1250);X.fill();X.restore();const q=X.createRadialGradient(x,0,0,x,0,260);q.addColorStop(0,'rgba(255,255,255,.9)');q.addColorStop(.25,'rgba(200,225,255,.4)');q.addColorStop(1,'rgba(160,200,255,0)');X.fillStyle=q;X.fillRect(x-260,0,520,300)}X.restore()}
function banniere(){const x0=545,cy=722,_=0;X.save();X.filter='blur(70px)';const vg=X.createLinearGradient(420,0,1620,0);vg.addColorStop(0,'rgba(6,20,92,.86)');vg.addColorStop(.7,'rgba(6,20,92,.72)');vg.addColorStop(1,'rgba(6,20,92,0)');X.fillStyle=vg;X.fillRect(470,500,1150,440);X.restore();
 const ombre=(b=26,y=6)=>{X.shadowColor='rgba(2,6,34,.85)';X.shadowBlur=b;X.shadowOffsetY=y};
 X.textAlign='left';X.textBaseline='alphabetic';X.save();ombre();
 X.font='700 50px BN';X.letterSpacing='9px';X.fillStyle='#ffffff';X.fillText('JE CRÉE MON JEU SUR ROBLOX',x0+4,cy-134);
 let f=300;X.font=`900 ${f}px BC`;X.letterSpacing='0px';f*=850/X.measureText('WIZZCALL').width;texteOr(X,'WIZZCALL',x0,cy+66,f,0,'#ffffff','#cfe0ff');
 texteOr(X,'FOOTBALL ULTIMATE',x0,cy+168,98,1);X.restore();
 X.font='700 38px BN';X.letterSpacing='3px';const t='BIENTÔT',w=X.measureText(t).width,a=x0+590,h=62;X.font='900 98px BC';X.letterSpacing='1px';const x1=x0+X.measureText('FOOTBALL ULTIMATE').width+26;X.font='700 38px BN';X.letterSpacing='3px';X.fillStyle='#fff';X.beginPath();X.roundRect(x1,cy+103,w+40,h,h/2);X.fill();X.fillStyle='#0b2aa0';X.fillText(t,x1+21,cy+148)}
function rayonsFond(cx,cy,R,n,a,b){let g=X.createRadialGradient(cx,cy,0,cx,cy,R);g.addColorStop(0,a);g.addColorStop(1,b);X.fillStyle=g;X.fillRect(0,0,W,H);X.save();X.translate(cx,cy);for(let i=0;i<n;i++){const q=i/n*PI*2;X.beginPath();X.moveTo(0,0);X.lineTo(Math.cos(q)*R*2,Math.sin(q)*R*2);X.lineTo(Math.cos(q+PI/n)*R*2,Math.sin(q+PI/n)*R*2);X.closePath();g=X.createRadialGradient(0,0,0,0,0,R*1.1);g.addColorStop(0,'rgba(255,255,255,.34)');g.addColorStop(1,'rgba(255,255,255,.1)');X.fillStyle=g;X.fill()}X.restore()}
/* photo de profil : fond dessiné, joueur rendu seul par-dessus, lisible en tout petit */
function profil(){env('Nova');for(const o of Object.values(CAST))o.visible=false;for(const o of[cup,cones,trail,rain,bits,fire,sky,ball,...EXTRA])o.visible=false;for(const k in built)built[k].visible=false;ST={T:0};wizz();s.fog=null;
 act('wizz',{at:[0,0,0],face:-.3,mood:'fier',pose:{chest:[0,0,0],head:[.02,.14,-.05],armL:[0,0,-.2],armR:[0,0,.2],legL:[0,0,0]}});camera([0,5.75,13],[0,5.98,0],13.6);
 light({...ENV.Nova,...SOIR,hemi:[.42,'#d4e6ff','#5a6cc0'],rim:'#ffd27a'},[0,5,0],{key:1.1,rim:1.5});r.toneMappingExposure=.98;r.setClearColor(0,0);r.render(s,cam);
 rayonsFond(W/2,H*.46,W*.74,18,'#ffe060','#ff9a10');
 X.save();X.shadowColor='rgba(120,50,0,.55)';X.shadowBlur=50;X.drawImage(r.domElement,0,0);X.restore();}
window.image=async(nom)=>{if(nom=='profil')profil();else{setScore('10 - 0');frame(SH.banniere,1,1,0);faisceaux();banniere()}return out.toDataURL('image/png').split(',')[1]};
Promise.all([document.fonts.load('900 50px BC'),document.fonts.load('600 50px BS'),document.fonts.load('700 50px BN'),...Object.entries(KITS).map(([k,v])=>{const i=new Image();i.src=v.img;IMG[k]=i;return i.decode()})]).then(()=>{cast();objets();mkBall();lueur(trail.material);lueur(fire.material);document.title='pret'});
