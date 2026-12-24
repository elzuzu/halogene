import sys,glob
from PIL import Image,ImageDraw
fs=sorted(glob.glob('assets/img/*.png'));S=Image.new('RGB',(6*320,4*300))
for i,f in enumerate(fs):
    im=Image.open(f);print(f,im.size,im.mode);im=im.convert('RGB');im.thumbnail((316,280));p=(i%6*320,i//6*300);S.paste(im,p);ImageDraw.Draw(S).text((p[0]+4,p[1]+283),f[11:],fill='white')
S.save(sys.argv[1])
