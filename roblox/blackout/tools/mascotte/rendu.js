const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');const V=__dirname,R=path.join(V,'..','vue');
const H=`<body style="margin:0;background:#000"><canvas id=c></canvas><script type="importmap">{"imports":{"three":"/node_modules/three/build/three.module.js","three/addons/":"/node_modules/three/examples/jsm/"}}</script><script type=module>
import * as T from 'three';import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
const L=new GLTFLoader(),D={};
window.rendre=async(o)=>{const W=o.w,H=o.h,r=new T.WebGLRenderer({canvas:document.getElementById('c'),antialias:true,preserveDrawingBuffer:true});r.setSize(W,H);r.toneMapping=T.ACESFilmicToneMapping;
const s=new T.Scene();s.background=new T.Color(o.fond||0x07060a);s.add(new T.AmbientLight(o.jour?0xffffff:0x443c38,o.jour?1.2:.7));
if(o.sol){const q=new T.Mesh(new T.PlaneGeometry(40,40),new T.MeshStandardMaterial({color:0x3a2a20,roughness:.8}));q.rotation.x=-Math.PI/2;s.add(q);const w=new T.Mesh(new T.PlaneGeometry(40,20),new T.MeshStandardMaterial({color:0x4a3830,roughness:.9}));w.rotation.y=Math.PI;w.position.set(0,10,4);s.add(w)}
const noeuds={};for(const n of o.os){const g=await L.loadAsync('/m/'+n.m+'.glb');const G=new T.Group();G.position.set(...n.p);G.rotation.set(...n.r.map(x=>x*Math.PI/180),'XYZ');G.add(g.scene);g.scene.traverse(q=>{if(q.isMesh){q.castShadow=q.receiveShadow=true;q.material.side=T.DoubleSide}});(n.d?noeuds[n.d]:s).add(G);noeuds[n.m]=G}
for(const l of o.lum){const q=new T.PointLight(l[3],l[4],40,1.6);q.position.set(l[0],l[1],l[2]);s.add(q)}
const cam=new T.PerspectiveCamera(o.fov||50,W/H,.05,200);cam.position.set(...o.de);cam.lookAt(...o.vers);r.render(s,cam);return 1};window.pret=1</script>`;
http.createServer((q,a)=>{if(q.url=='/')return a.setHeader('content-type','text/html'),a.end(H);const u=q.url.split('?')[0],f=u.startsWith('/m/')?path.join(V,u.slice(3)):path.join(R,u);if(!fs.existsSync(f)){a.statusCode=404;return a.end()}if(f.endsWith('.js'))a.setHeader('content-type','text/javascript');a.end(fs.readFileSync(f))}).listen(8123,async()=>{
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});
const pose=(k)=>{const c=k=='chasse';const o=[{m:'Corps',p:[0,4.5,0],r:[c?-12:-5,0,0]},{m:'Tete',d:'Corps',p:[0,2.6,-.35],r:[c?14:6,0,c?-8:16]},{m:'Machoire',d:'Tete',p:[0,.25,-.2],r:[c?-24:-9,0,0]},{m:'OreilleG',d:'Tete',p:[-.4,1.9,.1],r:[14,20,-26]},{m:'OreilleD',d:'Tete',p:[.36,1.85,.12],r:[24,0,-168]}];
for(const[n,x]of[['G',-1],['D',1]]){o.push({m:'Bras'+n,d:'Corps',p:[.98*x,1.98,-.13],r:[c?62+x*14:4,0,(c?14:9)*x]},{m:'AvantBras'+n,d:'Bras'+n,p:[0,-1.92,0],r:[c?48:12,0,-4*x]},{m:'Cuisse'+n,d:'Corps',p:[.34*x,-.42,0],r:[c?25*x+12:5,0,3*x]},{m:'Tibia'+n,d:'Cuisse'+n,p:[0,-1.98,0],r:[c?-28:0,0,-3*x]})}return o};
const M=[{nom:'r1',jour:1,sol:1,fond:0x777780,k:'repos',lum:[[-5,9,-7,0xffffff,60]],de:[1.5,6,-14.5],vers:[0,5.4,0],w:520,h:820,fov:44},
{nom:'r2',jour:1,sol:0,fond:0x777780,k:'repos',lum:[[-3,9,-5,0xffffff,40]],de:[-.6,8,-6.4],vers:[0,8.5,0],w:760,h:820,fov:48},
{nom:'r3',sol:1,k:'repos',lum:[[2.5,3,-4,0xffb070,26],[-5,8,2,0xff9050,10]],de:[0,5,-11],vers:[0,5.4,0],w:520,h:820,fov:56},
{nom:'r4',sol:1,k:'chasse',lum:[[.5,4.5,-6,0xffe0b8,30]],de:[.6,5.2,-7],vers:[0,5.8,0],w:760,h:820,fov:62}];
await Promise.all(M.map(async m=>{m.os=pose(m.k);const p=await b.newPage({viewport:{width:m.w,height:m.h}});p.on('pageerror',e=>console.log(m.nom,e.message));await p.goto('http://localhost:8123/');await p.waitForFunction('window.pret');await p.evaluate(o=>rendre(o),m);await p.screenshot({path:V+'/'+m.nom+'.png'})}));await b.close();process.exit()});
