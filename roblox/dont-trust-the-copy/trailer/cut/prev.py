import sys; a=sys.argv[1:]; sys.argv=['cut',a[0],'fr']; sys.path.insert(0,'.')
import cut,subprocess,numpy as np
from PIL import Image
G=[]; k=(640,360) if a[0]=='long' else (270,480)
for t in map(float,a[2:]):
    q=[x for x in cut.st if x[0]<=t+1e-6][-1]; f=f'{cut.FILM}/{cut.SRC}/{q[1]}.mp4'; vf=cut.grade(q[4],q[1]); u=t-q[0]
    b=subprocess.run(['ffmpeg','-v','error','-i',f,'-filter_complex',f'[0:v]trim=start={q[2]},setpts=PTS-STARTPTS,{vf},trim=start={max(0,u-.01)},setpts=PTS-STARTPTS','-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    im=np.frombuffer(b,'u1').reshape(cut.H,cut.W,3).copy(); cut.draw(im,t,int(t*30)); G.append(Image.fromarray(im).resize(k,Image.LANCZOS))
n=3 if a[0]=='long' else 7; S=Image.new('RGB',(k[0]*n,k[1]*((len(G)+n-1)//n))); [S.paste(g,((i%n)*k[0],i//n*k[1])) for i,g in enumerate(G)]; S.save(a[1])
