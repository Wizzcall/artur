// node run.js SORTIE plan[,plan] [ips] [w] [h] [t,t,t]
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path'),{spawn}=require('child_process');
(async()=>{const [,,out,names,fps0,w0,h0,ts]=process.argv,fps=+fps0||30,w=+w0||1920,h=+h0||1080,root=path.resolve(__dirname,'..');fs.mkdirSync(out,{recursive:true});
const M={'.js':'text/javascript','.html':'text/html','.png':'image/png','.json':'application/json'};
const s=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,b)=>{if(e){r.statusCode=404;return r.end()}r.setHeader('content-type',M[path.extname(f)]||'text/plain');r.end(b)})});await new Promise(k=>s.listen(0,k));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const p=await b.newPage({viewport:{width:w,height:h}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log('CON',m.text()));
await p.goto(`http://localhost:${s.address().port}/film/eng.html?w=${w}&h=${h}`);await p.waitForFunction('window.ready',null,{timeout:60000});
for(const n of names=='all'?await p.evaluate('list'):names.split(',')){const t0=Date.now(),d=await p.evaluate(n=>begin(n),n);
 const times=ts?ts.split(',').map(x=>x*d):Array.from({length:Math.round(d*fps)},(_,i)=>i/fps);
 if(ts){let i=0;for(const t of times)fs.writeFileSync(`${out}/${n}_${i++}.jpg`,Buffer.from((await p.evaluate(t=>grab(t),t)).split(',')[1],'base64'))}
 else{const f=spawn('ffmpeg',['-y','-v','error','-f','image2pipe','-framerate',fps,'-c:v','mjpeg','-i','-','-c:v','libx264','-preset','veryfast','-crf','12','-pix_fmt','yuv420p',`${out}/${n}.tmp.mp4`],{stdio:['pipe','inherit','inherit']});for(const t of times){const u=Buffer.from((await p.evaluate(t=>grab(t),t)).split(',')[1],'base64');if(!f.stdin.write(u))await new Promise(k=>f.stdin.once('drain',k))}f.stdin.end();await new Promise(k=>f.on('close',k));fs.renameSync(`${out}/${n}.tmp.mp4`,`${out}/${n}.mp4`)}
 console.log(n,times.length,'images',((Date.now()-t0)/times.length|0)+' ms/image')}
await b.close();s.close()})()
