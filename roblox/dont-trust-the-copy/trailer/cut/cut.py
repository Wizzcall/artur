# python3 cut.py long|short [fr|en] : plans → étalonnage → textes → vidéo finale avec le son
import os,sys,subprocess,math,numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from edl import *
name=sys.argv[1]; lang=sys.argv[2] if len(sys.argv)>2 else 'fr'; prev='--draft' in sys.argv
FILM=os.environ.get('FILM','../film'); long=name=='long'
E,TT=(LONG,TL) if long else (SHORT,TS); W,H=(1920,1080) if long else (1080,1920); SRC='H' if long else 'V'; F=30
st=starts(E); T=st[-1][0]+st[-1][3]; fr=lambda t:int(round(t*F+1e-6))
os.makedirs(f'seg_{name}',exist_ok=True)
VERT=not long
# ---- étalonnage : noirs profonds, lumières qui bavent un peu, vignette, grain fin
GAM={'n6':1.35,'n7':1.55,'o1':1.15,'n1':1.1,'n5':1.0,'r_detective':1.4,'r_ghost':1.15,'w1':1.12}
def grade(shake,s0=''):
    s=''
    if shake is not None: # coup de caméra : la secousse retombe en une seconde
        e=f"if(lt(t,{shake}),0,exp(-(t-{shake})*3.2))"
        s=f",scale=w='trunc({W}*(1.07+0.10*{e})/2)*2':h=-2:eval=frame:flags=bicubic,crop={W}:{H}:x='(iw-ow)/2+{W*.022}*{e}*sin(t*71)':y='(ih-oh)/2+{H*.022}*{e}*sin(t*89+1)'"
    return f"format=gbrp,split[a][b];[b]scale=iw/6:ih/6,curves=all='0/0 0.45/0 0.8/0.55 1/1',gblur=sigma=9,scale={W}:{H}:flags=bicubic[g];[a][g]blend=all_mode=screen:all_opacity=0.55,format=yuv420p,eq=contrast=1.07:gamma={GAM.get(s0,1.04)}:saturation=1.06{s},unsharp=5:5:0.35,vignette=PI/5.2,noise=c0s=5:c0f=t"
def seg(j):
    i,(t,s,a,d,c)=j; n=fr(t+d)-fr(t); o=f'seg_{name}/{i:02}.mp4'; enc=['-frames:v',str(n),'-r','30','-c:v','libx264','-preset','veryfast','-crf','13','-pix_fmt','yuv420p','-threads','2',o]
    src=[f'{FILM}/S/t2.mp4',f'{FILM}/S/t3.mp4'] if s=='split' else [f'{FILM}/{SRC}/{s}.mp4'] if s else []
    if os.path.exists(o) and all(os.path.getmtime(o)>os.path.getmtime(q) for q in src) and '--force' not in sys.argv: return
    if not s: cmd=['-f','lavfi','-i',f'color=black:s={W}x{H}:r=30']; vf=['-vf','format=yuv420p']
    elif s=='split':
        cmd=['-i',src[0],'-i',src[1]]; vf=['-filter_complex',f"[0:v]trim=start={a},setpts=PTS-STARTPTS[p];[1:v]trim=start={a},setpts=PTS-STARTPTS[q];[p][q]vstack=shortest=1,drawbox=y={H//2-4}:h=8:c=black:t=fill,{grade(None)}"]
    else: cmd=['-i',src[0]]; vf=['-filter_complex',f"[0:v]trim=start={a},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration=1,{grade(c,s)}"]
    subprocess.run(['ffmpeg','-y','-v','error',*cmd,*vf,*enc],check=True)
# ---- textes
def font(sz,w): 
    p,i=subprocess.run(['fc-match','-f','%{file}|%{index}',f'Inter Display:style={w}'],capture_output=True,text=True).stdout.split('|'); return ImageFont.truetype(p,int(sz),index=int(i)&0xffff)
def line(txt,sz,w,tr,col): # texte espacé, avec ombre douce
    txt=txt.replace("'",'’')
    f=font(sz,w); ws=[f.getlength(ch) for ch in txt]; L=int(sum(ws)+tr*sz*(len(txt)-1)); p=int(sz*.6); im=Image.new('L',(L+2*p,int(sz*1.3)+2*p)); d=ImageDraw.Draw(im); x=p
    for ch,q in zip(txt,ws): d.text((x,p),ch,font=f,fill=255); x+=q+tr*sz
    m=np.asarray(im,'f4')/255; sh=np.asarray(im.filter(ImageFilter.GaussianBlur(sz*.16)),'f4')/255; return m,np.clip(sh*1.6,0,.8),np.array(col,'f4')
WH,RED,GR=(240,236,228),(222,30,34),(176,172,166); K=1 if long else .92
ROLE=[(222,30,34),(236,92,40),(80,176,255),(255,70,60),(96,160,255),(170,205,240)]
def fit(txt,sz,w,tr,lim): 
    f=font(sz,w); L=f.getlength(txt)+tr*sz*(len(txt)-1); return sz*min(1,lim/L)
def lay(style,txt,ri): # liste de (couches, x centre ou gauche, y centre)
    q=txt.split('|'); S=W*.86; o=[]
    def add(t,sz,w,tr,col,y,left=None): sz=fit(t,sz,w,tr,S); o.append((line(t,sz,w,tr,col),left,y))
    if style=='low': add(q[0],58*K if long else 74,'SemiBold',.01,WH,H*(.86 if long else .69))
    elif style=='card': add(q[0],76,'Medium',.03,WH,H*.5)
    elif style=='place': add(q[0],118,'Light',.3,WH,H*.82)
    elif style=='role': add(q[0],96,'Black',.02,ROLE[ri],H*.775,W*.06); add(q[1],46,'Medium',.005,WH,H*.865,W*.06)
    elif style=='slam':
        sz=168 if long else min(fit(x,190,'Black',0,S) for x in q); y0=H*(.83 if long else .462 if q[0][:2]=='A ' else .7); 
        for i,x in enumerate(q): add(x,sz,'Black',.02,WH if i<len(q)-1 or len(q)==1 and x in('A OU B ?','A OR B?') else RED,y0+(i-(len(q)-1)/2)*sz*1.02)
    elif style=='logo':
        sz=158 if long else 132; y=H*(.2 if long and ri==99 else .5 if long else .2)
        add(q[0],sz*.62,'Light',.2,WH,y-sz*.62); add(q[1],sz*1.28,'Black',.0,RED,y+sz*.5)
    elif style=='by': add(q[0],50,'Light',.4,WH,H*.27); add(q[1],140,'Bold',.02,WH,H*.4)
    elif style=='sig': add(q[0],62,'SemiBold',.02,WH,H*.305)
    elif style=='soon': add(q[0],64 if long else 66,'Bold',.1,WH,H*(.86 if long else .74)); add(q[1],36 if long else 44,'Medium',0,GR,H*(.92 if long else .785))
    return o
from functools import lru_cache
@lru_cache(None)
def layers(k): 
    t,d,s,a,b=TT[k]; ri=sum(x[2]=='role' for x in TT[:k]) if s=='role' else 99 if s=='logo' and t>100 else 0; return lay(s,a if lang=='fr' else b,min(ri,99))
pad=lambda m:m.shape[0]*.6/2.5
def paste(img,m,sh,col,cx,cy,al,sc=1,dx=0,dy=0,rgb=None):
    if abs(sc-1)>.002:
        z=(max(2,int(m.shape[1]*sc)),max(2,int(m.shape[0]*sc))); m=np.asarray(Image.fromarray(m).resize(z,Image.BILINEAR)); sh=np.asarray(Image.fromarray(sh).resize(z,Image.BILINEAR)) if sh is not None else None
    h,w=m.shape; x=int(round(cx-w/2+dx)); y=int(round(cy-h/2+dy)); x0,y0,x1,y1=max(0,x),max(0,y),min(W,x+w),min(H,y+h)
    if x1<=x0 or y1<=y0: return
    m=m[y0-y:y1-y,x0-x:x1-x,None]*al; R=img[y0:y1,x0:x1].astype('f4')
    if sh is not None: R*=1-sh[y0-y:y1-y,x0-x:x1-x,None]*al
    R=R+m*(col-R) if rgb is None else np.maximum(R,m*col*rgb)
    img[y0:y1,x0:x1]=np.clip(R,0,255).astype('u1')
def draw(img,t,fi):
    if not long and t>=26.5: img[:360]=(img[:360]*(np.clip((np.arange(360)-190)/170,0,1)**1.5)[:,None,None]).astype('u1') # les lampes du plafond
    for k,(t0,d,s,_,_) in enumerate(TT):
        u=t-t0
        if u<0 or u>=d: continue
        last=t0+d>=T-.1
        a=min(1,u/(.05 if s=='slam' else .3)); a*=1 if last else min(1,(d-u)/(.04 if s=='slam' else .22))
        for n,((m,sh,col),left,y) in enumerate(layers(k)):
            sc=1+.035*u/d; cx=W/2 if left is None else left+m.shape[1]/2-pad(m); al=a
            if s=='role': al=a if n==0 else min(a,max(0,(u-.35)/.3)); cx+=-(1-min(1,u/.35))**3*90; sc=1
            if s=='slam': sc=1+.35*max(0,1-u/.13)**2+.03*u/d
            if s=='logo' and n==1: # le mot se dédouble : la copie
                j=min(1,max(0,u-.25)/1.1); e=(1-(1-j)**3); g=(math.sin(fi*12.9)*43758.5)%1
                off=e*(26 if long else 18)+(g>.93)*22; paste(img,m,None,np.array((120,14,18),'f4'),cx,y,al*.9,sc,off,off*.32,1.)
            if s in('slam','logo') and u<.22: 
                q=(1-u/.22)*16; paste(img,m,None,np.array((255,0,30),'f4'),cx,y,al,sc,-q,0,1.); paste(img,m,None,np.array((0,190,255),'f4'),cx,y,al,sc,q,0,1.)
            paste(img,m,sh,col,cx,y,al,sc)
    if not long and 21.5<=t<23.7:
        for y,l in((H*.075,'A'),(H*.555,'B')): m,sh,c=LET[l]; paste(img,m,sh,c,W*.13,y,1)
    if last_fade(t)<1: img[:]=(img*last_fade(t)).astype('u1')
def last_fade(t): return min(1,max(0,(T-t)/.7)) if long else 1
LET={} if long else {l:line(l,150,'Black',0,WH) for l in 'AB'}
def chunk(j):
    c,a,b=j; N=W*H*3; o=f'seg_{name}/c{c}_{lang}.mp4'
    I=subprocess.Popen(['ffmpeg','-v','error','-ss',str(a/F),'-i',f'seg_{name}/base.mp4','-frames:v',str(b-a),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE,bufsize=N)
    O=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','30','-i','-','-c:v','libx264','-preset','medium' if not prev else 'veryfast','-crf','17','-maxrate','28M','-bufsize','40M','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-vf','scale=out_color_matrix=bt709','-threads','2',o],stdin=subprocess.PIPE,bufsize=N)
    for i in range(a,b):
        x=I.stdout.read(N)
        if len(x)<N: print('image manquante',i); break
        im=np.frombuffer(x,'u1').reshape(H,W,3).copy(); draw(im,i/F,i); O.stdin.write(im.tobytes())
    O.stdin.close(); O.wait(); I.wait(); return o
if __name__=='__main__':
    with ThreadPoolExecutor(3) as p: list(p.map(seg,enumerate(st)))
    open(f'seg_{name}/l.txt','w').write(''.join(f"file '{i:02}.mp4'\n" for i in range(len(st))))
    subprocess.run(['ffmpeg','-y','-v','error','-f','concat','-i',f'seg_{name}/l.txt','-c','copy',f'seg_{name}/base.mp4'],check=True)
    n=fr(T); from multiprocessing import Pool
    B=[0,1125,2250,3375,4125,n] if long else [round(i*n/4) for i in range(5)]
    with Pool(4) as p: C=p.map(chunk,[(i,B[i],B[i+1]) for i in range(len(B)-1) if '--fin' not in sys.argv or i>2]); C=[f'seg_{name}/c{i}_{lang}.mp4' for i in range(len(B)-1)]
    open(f'seg_{name}/k.txt','w').write(''.join(f"file '{os.path.basename(c)}'\n" for c in C))
    out=f'{name}_{lang}.mp4'
    subprocess.run(['ffmpeg','-y','-v','error','-f','concat','-i',f'seg_{name}/k.txt','-i',f'{name}.wav','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','320k','-movflags','+faststart','-shortest',out],check=True); print(out,os.path.getsize(out)//2**20,'Mo')
