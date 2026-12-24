# aperçu : comment la bannière et le profil s'affichent sur ordinateur et sur téléphone
from PIL import Image,ImageDraw
im=Image.open('profil.png').convert('RGB');B=Image.open('banniere.png').convert('RGB')
o=Image.new('RGB',(1700,1000),'#0f0f0f');d=ImageDraw.Draw(o)
def c(sz,x,y):
    a=im.resize((sz,sz),Image.LANCZOS);m=Image.new('L',(sz*4,sz*4));ImageDraw.Draw(m).ellipse((0,0,sz*4,sz*4),fill=255);o.paste(a,(x,y),m.resize((sz,sz)))
o.paste(B.crop((0,508,2560,931)).resize((1660,274),Image.LANCZOS),(20,20));c(200,40,320);c(88,280,350);c(48,400,370);c(32,480,378)
o.paste(B.crop((507,508,2053,931)).resize((620,170),Image.LANCZOS),(20,560));c(110,30,750);c(600,960,350)
o.save('apercu.png')
