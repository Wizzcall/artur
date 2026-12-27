import subprocess,sys,numpy as np
f=sys.argv[1]; C=list(map(float,sys.argv[2:]))
for c in C:
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',str(c-1),'-t','2','-i',f,'-ac','1','-ar','48000','-f','f32le','-'],capture_output=True).stdout,'f4')
    e=np.array([np.sqrt((a[i:i+480]**2).mean()) for i in range(0,len(a)-480,480)]); r=np.array([e[i:i+6].mean()/(e[max(0,i-6):i].mean()+1e-3) for i in range(6,len(e)-6)]); s=c-1+(r.argmax()+6)*.01
    v=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',str(c-.5),'-t','1','-i',f,'-vf','scale=96:54','-pix_fmt','gray','-f','rawvideo','-'],capture_output=True).stdout,'u1').reshape(-1,54,96).astype(float)
    d=np.abs(np.diff(v,axis=0)).mean((1,2)); print(c,'son %.2f'%s,'image',' '.join('%.2f'%(c-.5+(i+1)/30) for i in sorted(d.argsort()[-3:])),'cri %.1f dB au-dessus'%(20*np.log10(e[int((s-c+1)*100)+2:][:40].mean()/(e[:80].mean()+1e-4))))
