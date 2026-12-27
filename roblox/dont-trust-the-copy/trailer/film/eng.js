import * as T from '/view/three.module.js';
const J=async u=>(await fetch(u)).json();
const srgb=(r,g,b)=>new T.Color().setRGB(r,g,b,T.SRGBColorSpace);
export const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),ss=x=>{x=clamp(x);return x*x*(3-2*x)},mix=(a,b,k)=>a+(b-a)*k,V=(x,y,z)=>new T.Vector3(x,y,z);
export const noise=(t,s=0)=>Math.sin(t*1.7+s)*.5+Math.sin(t*3.1+s*2.3)*.3+Math.sin(t*5.3+s*4.1)*.2;
let R,looks,TX={},flesh;const W=+new URLSearchParams(location.search).get('w')||1920,H=+new URLSearchParams(location.search).get('h')||1080;
export async function init(){
 R=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});R.setSize(W,H);R.toneMapping=T.ACESFilmicToneMapping;R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;document.body.append(R.domElement);
 looks=await J('/view/looks.json');const L=new T.TextureLoader();
 await Promise.all(Object.keys(looks).map(async k=>{const t=await L.loadAsync('/view/'+looks[k].c+'.png');t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=4;t.colorSpace=T.SRGBColorSpace;TX[k]=t}));
 const P=await J('/view/flesh.json');flesh={};
 for(const k in P){const q=P[k],g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(q.v.flat(),3));g.setAttribute('normal',new T.Float32BufferAttribute(q.n.flat(),3));const c=[];for(const v of q.c){const l=srgb(...v);c.push(l.r,l.g,l.b)}g.setAttribute('color',new T.Float32BufferAttribute(c,3));g.setIndex(q.f.flat());g.center();g.computeBoundingBox();g.sz=g.boundingBox.getSize(V());flesh[k]=g}
 flesh.LeftHand=flesh.Hand.clone();flesh.LeftHand.scale(-1,1,1);flesh.LeftHand.sz=flesh.Hand.sz;
}
const box=new T.BoxGeometry(1,1,1),ball=new T.SphereGeometry(.5,20,14),cyl=new T.CylinderGeometry(.5,.5,1,18);cyl.rotateZ(Math.PI/2);
const USUAL={Wood:'Wood',WoodPlanks:'Board',Fabric:'Cloth',Leather:'Leather',Metal:'Metal',CorrodedMetal:'Rust',Slate:'BlackBrick'};
const BYNAME={TrialFloor:'Slabs',TrialWall:'BlackBrick',TrialRoof:'BlackBrick',LobbyFloor:'OldPlanks',LobbyWall:'Wallpaper',LobbyRoof:'DarkPlanks'};
function surface(key,al,mat){
 if(mat=='Neon')return new T.MeshBasicMaterial({vertexColors:true,transparent:al>0,opacity:1-al});
 const m=new T.MeshStandardMaterial({vertexColors:true,roughness:mat=='Metal'?.42:mat=='Marble'?.34:mat=='Glass'?.1:.82,metalness:mat=='Metal'?.35:0,transparent:al>0,opacity:1-al,depthWrite:al==0});
 if(key){m.onBeforeCompile=q=>{q.uniforms.pm={value:TX[key]};q.uniforms.ps={value:1/looks[key].t};
  q.vertexShader=q.vertexShader.replace('#include <common>','#include <common>\nattribute vec3 lp;attribute vec3 ln;varying vec3 vP;varying vec3 vN;').replace('#include <begin_vertex>','#include <begin_vertex>\nvP=lp;vN=ln;');
  q.fragmentShader=q.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vP;varying vec3 vN;uniform sampler2D pm;uniform float ps;vec3 texel;').replace('#include <color_fragment>','#include <color_fragment>\nvec3 an=abs(vN);vec2 tu=an.y>an.x&&an.y>an.z?vP.xz:(an.x>an.z?vP.zy:vP.xy);texel=texture2D(pm,tu*ps).rgb;diffuseColor.rgb*=texel;')
  .replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nfloat lum=dot(texel,vec3(.35,.5,.15));roughnessFactor=clamp(roughnessFactor+.18-lum*.45,.3,1.);')
  .replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\n{float hh=lum*.11*smoothstep(38.,6.,vViewPosition.z);vec3 sx=dFdx(-vViewPosition),sy=dFdy(-vViewPosition);vec3 r1=cross(sy,normal),r2=cross(normal,sx);float dt=dot(sx,r1);vec3 gr=sign(dt)*(dFdx(hh)*r1+dFdy(hh)*r2);normal=normalize(abs(dt)*normal-gr);}')};m.customProgramCacheKey=()=>'tri'}
 return m}
const worlds={};
export async function world(id){if(worlds[id])return worlds[id];const P=await J(id=='lobby'?'/view/lobby.json':`/view/n_${id}.json`);const G={};
 const M=new T.Matrix4(),N=new T.Matrix3(),v=V(),c=new T.Color();
 // Les ferrures suivent leur battant quand la porte est ouverte
 const leaves=P.filter(p=>p[13]=='DoorLeaf'&&Math.abs(Math.abs(p[3])%34-17)>1&&Math.abs(Math.abs(p[5]+17)%34)>1);
 for(const p of P)if(p[13]=='DoorDetail'){let b=null,bd=9;for(const l of leaves){const wx=Math.sign(l[3])*17,zc=Math.round(l[5]/34)*34,sd=Math.sign(l[5]-zc),hz=zc+sd*4;if(Math.abs(p[3]-wx)<1.2&&Math.abs(p[4]-l[4])<6&&(p[5]-zc)*sd>-.05&&Math.abs(p[5]-zc)<4.3){b=[wx,hz,sd,l];bd=0}}
  if(b){const [wx,hz,sd,l]=b,dir=Math.sign(l[3]-wx),dx=p[3]-wx,dz=p[5]-hz;const c=-sd*dir;p[3]=wx+c*dz+(l[3]-(wx+dir*2));p[5]=hz-c*dx+(l[5]-hz);const r=p[6];p[6]=[c*r[6],c*r[7],c*r[8],r[3],r[4],r[5],-c*r[0],-c*r[1],-c*r[2]]}}
 for(const p of P){let [sx,sy,sz,x,y,z,r,cr,cg,cb,sh,mat,al,name,li,look]=p;if(al>=1||name=='Ground'&&0)continue;if(!look)look=BYNAME[name];
  let k=looks[look]&&(id=='lobby'||looks[look].b==mat)?look:USUAL[mat],t=looks[k];if(t&&!looks[look]&&Math.max(cr/t.m[0],cg/t.m[1],cb/t.m[2])*255>1.7)t=null;
  const f=(q,i)=>t?Math.min(1,q/(t.m[i]/255)):q;c.setRGB(f(cr,0),f(cg,1),f(cb,2),T.SRGBColorSpace);if(mat=='Neon')c.multiplyScalar(name=='RingA'||name=='RingB'?1.4:2.2);
  const id2=(t?k:'')+'|'+mat+'|'+al;const g=G[id2]||={p:[],n:[],lp:[],ln:[],c:[],i:[],k:t?k:null,mat,al};
  const geo=sh=='Ball'?ball:sh=='Cylinder'?cyl:box,a=geo.attributes.position,b=geo.attributes.normal,o=g.p.length/3;
  for(let i=0;i<a.count;i++){const lx=a.getX(i)*sx,ly=a.getY(i)*sy,lz=a.getZ(i)*sz;g.lp.push(lx+x*.37,ly+y*.21,lz+z*.29);g.p.push(r[0]*lx+r[1]*ly+r[2]*lz+x,r[3]*lx+r[4]*ly+r[5]*lz+y,r[6]*lx+r[7]*ly+r[8]*lz+z);
   v.set(b.getX(i)/sx,b.getY(i)/sy,b.getZ(i)/sz).normalize();g.ln.push(v.x,v.y,v.z);g.n.push(r[0]*v.x+r[1]*v.y+r[2]*v.z,r[3]*v.x+r[4]*v.y+r[5]*v.z,r[6]*v.x+r[7]*v.y+r[8]*v.z);g.c.push(c.r,c.g,c.b)}
  for(const q of geo.index.array)g.i.push(q+o)}
 const root=new T.Group();for(const k in G){const g=G[k];
  // découpé par pièce pour ne dessiner que le visible
  const cells={};for(let i=0;i<g.i.length;i+=3){const q=g.i[i]*3,key=Math.round(g.p[q]/34)+','+Math.round(g.p[q+2]/34)+','+(g.p[q+1]<-1.5?0:1);(cells[key]||=[]).push(g.i[i],g.i[i+1],g.i[i+2])}
  const mt=surface(g.k,g.al,g.mat);for(const key in cells){const map=new Map(),ix=[],A={p:[],n:[],lp:[],ln:[],c:[]};for(const q of cells[key]){let w=map.get(q);if(w===undefined){w=map.size;map.set(q,w);for(const n in A)A[n].push(g[n][q*3],g[n][q*3+1],g[n][q*3+2])}ix.push(w)}
   const e=new T.BufferGeometry();for(const [n,m] of [['position','p'],['normal','n'],['lp','lp'],['ln','ln'],['color','c']])e.setAttribute(n,new T.Float32BufferAttribute(A[m],3));e.setIndex(ix);const m=new T.Mesh(e,mt);m.castShadow=g.al==0&&g.mat!='Neon';m.receiveShadow=true;root.add(m)}}
 const lights=id=='lobby'?[]:(await J(`/film/l_${id}.json`)).filter(l=>!(l.n=='Lamp'&&l.s));
 if(id=='lobby'){for(const p of P){if(p[13]=='Prop'&&p[11]=='Neon'&&p[4]==9)lights.push({n:'Fire',p:[p[3],9.6,p[5]],c:[1,.47,.2],r:26,b:1.7});if(p[13]=='Lamp')lights.push({n:'Lamp',p:[p[3],p[4]-.8,p[5]],c:[1,.93,.84],r:30,b:p[5]>400?1.6:1.3})}}
 const neon=[];root.traverse(o=>{if(o.isMesh&&o.material.isMeshBasicMaterial)neon.push(o.material)});return worlds[id]={root,lights,neon}}
// ===== Acteurs =====
function rbox(w,h,d,r=.12){const s=new T.Shape(),a=w/2-r,b=h/2-r;s.absarc(a,b,r,0,Math.PI/2);s.absarc(-a,b,r,Math.PI/2,Math.PI);s.absarc(-a,-b,r,Math.PI,1.5*Math.PI);s.absarc(a,-b,r,1.5*Math.PI,2*Math.PI);const g=new T.ExtrudeGeometry(s,{depth:d-2*r*.7,bevelEnabled:true,bevelSize:r*.0+.0001,bevelThickness:r*.7,bevelSegments:3,curveSegments:5});g.translate(0,0,-(d-2*r*.7)/2);return g}
function face(kind){const c=document.createElement('canvas');c.width=c.height=256;const x=c.getContext('2d');x.fillStyle='#16120f';x.strokeStyle='#16120f';x.lineCap='round';
 if(kind=='fake'){for(const s of[80,176]){x.beginPath();x.ellipse(s,108,17,25,0,0,7);x.fill()}x.fillStyle='#fff';for(const s of[80,176]){x.beginPath();x.arc(s,110,4,0,7);x.fill()}x.lineWidth=7;x.beginPath();x.moveTo(62,168);x.quadraticCurveTo(128,214,194,168);x.stroke()}
 else{for(const s of[84,172]){x.beginPath();x.ellipse(s,110,11,18,0,0,7);x.fill()}x.fillStyle='#fff';for(const s of[80,168]){x.beginPath();x.arc(s,103,4,0,7);x.fill()}x.lineWidth=8;x.beginPath();if(kind=='scared')x.ellipse(128,178,16,19,0,0,7);else{x.moveTo(92,168);x.quadraticCurveTo(128,196,164,168)}kind=='scared'?x.fill():x.stroke()}
 const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;return t}
const SK='#d9a27c';
export function player(o={}){const g=new T.Group(),m=c=>new T.MeshStandardMaterial({color:c,roughness:.72}),shirt=m(o.shirt||'#2f7a45'),pants=m(o.pants||'#262b3a'),skin=m(o.skin||SK),hair=m(o.hair||'#2a1b12'),shoe=m('#17171a');
 const add=(par,geo,mt,x,y,z)=>{const e=new T.Mesh(geo,mt);e.position.set(x,y,z);e.castShadow=e.receiveShadow=true;par.add(e);return e},joint=(par,x,y,z)=>{const q=new T.Group();q.position.set(x,y,z);par.add(q);return q};
 const hip=joint(g,0,2.35,0);add(hip,rbox(1.95,.45,1),pants,0,0,0);const waist=joint(hip,0,.2,0);add(waist,rbox(2,1.62,1.02,.16),shirt,0,.82,0);
 if(o.hood!==false){add(waist,rbox(1.5,.5,.5,.2),shirt,0,1.62,.42)}add(waist,rbox(.16,1.3,.06,.02),m('#d8d4cc'),0,.8,-.52);
 const neck=joint(waist,0,1.62,0);const hg=rbox(1.18,1.18,1.14,.34);add(neck,hg,skin,0,.62,0);const fc=new T.Mesh(new T.PlaneGeometry(1,1),new T.MeshStandardMaterial({map:face(o.face),transparent:true,roughness:.7}));fc.position.set(0,.6,-.585);fc.rotation.y=Math.PI;neck.add(fc);
 add(neck,rbox(1.28,.5,1.26,.22),hair,0,1.12,.03);add(neck,rbox(1.26,.85,.42,.18),hair,0,.72,.46);for(let i=0;i<4;i++){const e=add(neck,rbox(.36,.36,.24,.1),hair,-.45+i*.3,.99,-.54);e.rotation.z=(i-1.5)*.18}
 const A={hip,waist,neck,face:fc};for(const [n,s] of [['L',1],['R',-1]]){const sh=joint(waist,s*1.48,1.42,0);add(sh,rbox(.92,1.1,.92,.16),shirt,0,-.42,0);const el=joint(sh,0,-.95,0);add(el,rbox(.86,.95,.86,.16),shirt,0,-.38,0);add(el,rbox(.8,.36,.82,.14),skin,0,-1,0);
  const th=joint(hip,s*.5,-.1,0);add(th,rbox(.94,1.15,.94,.14),pants,0,-.5,0);const kn=joint(th,0,-1.05,0);add(kn,rbox(.9,1,.9,.14),pants,0,-.45,0);add(kn,rbox(.94,.36,1.14,.12),shoe,0,-1.04,-.08);Object.assign(A,{['s'+n]:sh,['e'+n]:el,['t'+n]:th,['k'+n]:kn})}
 g.A=A;g.scale.setScalar(o.size||1.12);
 g.walk=(ph,e=1)=>{const w=Math.sin(ph);A.tL.rotation.x=w*.75*e;A.tR.rotation.x=-w*.75*e;A.kL.rotation.x=-Math.max(0,Math.cos(ph))*.9*e;A.kR.rotation.x=-Math.max(0,-Math.cos(ph))*.9*e;A.sL.rotation.x=-w*.6*e;A.sR.rotation.x=w*.6*e;A.eL.rotation.x=.35*e;A.eR.rotation.x=.35*e;A.waist.rotation.x=-.12*e;A.hip.position.y=2.35+Math.abs(Math.cos(ph))*.08*e;A.sL.rotation.z=.05;A.sR.rotation.z=-.05};
 g.idle=(t,s=0)=>{g.walk(0,0);A.waist.rotation.x=Math.sin(t*1.6+s)*.02;A.neck.rotation.set(noise(t*.5,s)*.06,noise(t*.4,s+3)*.25,0);A.sL.rotation.x=Math.sin(t*1.3+s)*.04;A.sR.rotation.x=-A.sL.rotation.x};
 return g}
const fl=(c,neon,al)=>neon?new T.MeshBasicMaterial({color:new T.Color(c).multiplyScalar(3)}):new T.MeshStandardMaterial({color:c,roughness:.52,vertexColors:true,transparent:al>0,opacity:1-al});
const mset=(e,r,x,y,z,sx,sy,sz)=>{e.matrix.set(r[0]*sx,r[1]*sy,r[2]*sz,x,r[3]*sx,r[4]*sy,r[5]*sz,y,r[6]*sx,r[7]*sy,r[8]*sz,z,0,0,0,1);e.matrixWorldNeedsUpdate=true};
const R15=/^(Head|(Upper|Lower)Torso|(Left|Right)(Upper|Lower)?(Arm|Leg|Hand|Foot))$/;const rb=rbox(1,1,1,.12);const faceT=face();
export function puppet(){const g=new T.Group(),pool={};let n={};
 g.set=parts=>{n={};for(const k in pool)for(const e of pool[k])e.visible=false;
  for(const [k,x,y,z,r,s,c,kind,al,neon] of parts){if(al>.97)continue;const key=k+kind+c+neon,l=pool[key]||=[];const i=n[key]=(n[key]??-1)+1;let e=l[i];
   if(!e){const hum=kind==0&&R15.test(k);const mt=kind==2?fl(c,neon,al):neon?new T.MeshBasicMaterial({color:new T.Color(c).multiplyScalar(3)}):new T.MeshStandardMaterial({color:hum&&(c=='#3c8c50'||c=='#c83c3c')?'#2f7a45':c,roughness:.7,transparent:al>0,opacity:1-al});if(k=='LeftHand'&&kind==2)mt.side=2;
    e=new T.Mesh(kind==2?flesh[k]:kind==1?ball:hum?rb:box,mt);e.matrixAutoUpdate=false;e.castShadow=!neon&&al<.5;e.receiveShadow=true;e.frustumCulled=false;g.add(e);l[i]=e;
    if(hum&&k=='Head'){const f=new T.Mesh(new T.PlaneGeometry(.86,.86),new T.MeshStandardMaterial({map:faceT,transparent:true}));f.position.z=-.53;f.rotation.y=Math.PI;e.add(f);const h=new T.MeshStandardMaterial({color:'#2a1b12',roughness:.8});for(const [a,b,c2,q,w,u] of [[1.08,.4,1.1,0,.42,.02],[1.08,.8,.34,0,.1,.42]]){const m=new T.Mesh(rbox(a,b,c2,.16),h);m.position.set(q,w,u);e.add(m)}}}
   e.visible=true;e.material.opacity=1-al;const q=kind==2?flesh[k].sz:null;mset(e,r,x,y,z,q?s[0]/q.x:s[0],q?s[1]/q.y:s[1],q?s[2]/q.z:s[2])}};return g}
export const film={cyc:null,scenes:{}};
export async function scene(n){return film.scenes[n]||=await J(`/film/s_${n}.json`)}
export async function cycles(){return film.cyc||=await J('/film/cyc.json')}
export function beast(look){const p=puppet();p.play=(name,k)=>{const f=film.cyc[look+'_'+name];p.set(f[((Math.floor(k*f.length)%f.length)+f.length)%f.length])};return p}
// ===== Un plan =====
let cur=null,S,cam,torch,cone,dust,rnd;
export async function begin(sh){const w=await world(sh.map);S=new T.Scene();S.background=new T.Color(sh.sky||'#05070c');S.fog=new T.FogExp2(sh.fogc||'#07090f',sh.fog??.012);S.add(w.root);cam=new T.PerspectiveCamera(sh.fov||62,W/H,.08,320);S.add(cam);
 const amb=new T.HemisphereLight(sh.sky2||'#7d8db0','#2a2018',sh.amb??.5);S.add(amb);const ls=[];const at=sh.at||[0,5,0];
 const near=[...w.lights].filter(l=>sh.dark?(l.n=='Moon'):true).map(l=>[Math.hypot(l.p[0]-at[0],(l.p[1]-at[1])*1.3,l.p[2]-at[2]),l]).filter(l=>l[0]<(sh.reach||40)).sort((a,b)=>a[0]-b[0]).slice(0,sh.n??7);
 for(const [,l] of near){const k=l.n=='Lamp'?230:l.n=='Practical'?48:l.n=='Moon'?170:l.n=='Fire'?46:22;const q=l.n=='Moon'?new T.SpotLight(srgb(...l.c),l.b*k*(sh.moon??1),48,l.a*Math.PI/360,.6,1.4):new T.PointLight(srgb(...l.c),l.b*k*(sh.lamp??1),l.r*1.5,1.6);q.position.set(l.p[0],l.p[1]-(l.n=='Lamp'?.9:0),l.p[2]);if(l.n=='Moon'){q.target.position.set(l.p[0]+l.d[0]*10,l.p[1]+l.d[1]*10,l.p[2]+l.d[2]*10);S.add(q.target)}q.base=q.intensity;q.kind=l.n;S.add(q);ls.push(q)}
 if(sh.torch!==undefined){torch=new T.SpotLight('#fff1d8',0,85,sh.wide||.56,.8,1.1);torch.castShadow=true;torch.shadow.mapSize.set(1024,1024);torch.shadow.bias=-.0006;torch.shadow.normalBias=.03;torch.shadow.camera.near=.6;S.add(torch,torch.target);
  const cg=new T.ConeGeometry(9,24,40,1,true);cg.translate(0,-12,0);cg.rotateX(-Math.PI/2);cg.rotateX(Math.PI);cone=null;
  const n=500,p=new Float32Array(n*3);let s=7;const r=()=>(s=(s*16807)%2147483647)/2147483647;for(let i=0;i<n;i++){p[i*3]=(r()-.5)*22;p[i*3+1]=(r()-.5)*13;p[i*3+2]=(r()-.5)*30}const dg=new T.BufferGeometry();dg.setAttribute('position',new T.BufferAttribute(p,3));dust=new T.Points(dg,new T.PointsMaterial({color:'#cfc3ab',size:.035,transparent:true,opacity:.42,depthWrite:false,blending:T.AdditiveBlending}));S.add(dust)}else torch=dust=null;
 for(const m of w.neon)m.color.setScalar(sh.dark?.05:1);if(torch){const b=new T.PointLight('#e8dcc4',0,30,1.2);S.add(b);torch.bounce=b}cur={sh,ls,amb,w,neon:w.neon};const api={T,S,cam,ls,amb,V,neon:w.neon,add:o=>(S.add(o),o),light:(c,i,d,x,y,z,sh2)=>{const l=new T.PointLight(c,i,d,1.5);l.position.set(x,y,z);if(sh2){l.castShadow=true;l.shadow.mapSize.set(512,512);l.shadow.bias=-.003}S.add(l);return l},spot:(c,i,a,p,t,sh2)=>{const l=new T.SpotLight(c,i,60,a,.6,1.3);l.position.set(...p);l.target.position.set(...t);if(sh2){l.castShadow=true;l.shadow.mapSize.set(1024,1024);l.shadow.bias=-.0008;l.shadow.normalBias=.03}S.add(l,l.target);return l}};
 cur.api=api;cur.step=await sh.make(api);}
export function look(p,t,roll=0,fov){cam.matrixAutoUpdate=true;cam.position.set(...p);cam.up.set(0,1,0);cam.lookAt(...t);if(roll)cam.rotateZ(roll);if(fov||W<H){cam.fov=Math.min(96,(fov||cur?.sh.fov||62)*(W<H?1.32:1));cam.updateProjectionMatrix()}}
export function frame(t){const sh=cur.sh;cur.step(t,t/sh.d);
 cam.updateMatrixWorld(true);
 if(torch){const on=typeof sh.torch=='function'?sh.torch(t):sh.torch;const e=cam.matrixWorld;torch.position.set(.7,-.75,.1).applyMatrix4(e);torch.target.position.set(noise(t*.8,2)*.7+(sh.aim?.[0]||0),noise(t*.7,5)*.5+(sh.aim?.[1]||0),-16).applyMatrix4(e);torch.target.updateMatrixWorld();torch.intensity=on*(sh.power||150);{const e=V(0,0,-9).applyMatrix4(cam.matrixWorld);e.y=Math.max(e.y,sh.floor??1.2);torch.bounce.position.copy(e);torch.bounce.intensity=on*7}dust.position.set(cam.position.x+Math.sin(t*.13)*.4,cam.position.y-t*.05+.2,cam.position.z+Math.cos(t*.1)*.4);dust.material.opacity=.06+.36*on}
 R.render(S,cam)}
export const shot=q=>R.domElement.toDataURL('image/jpeg',q||.95);
