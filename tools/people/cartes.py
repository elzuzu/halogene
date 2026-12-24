"""Détoure les planches de vignettes : python cartes.py SOURCE SORTIE. Le noir relié au bord devient transparent."""
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
a=np.asarray(Image.open(sys.argv[1]).convert("RGB").resize((1024,1024),Image.LANCZOS)).astype(float); o=np.zeros((1024,1024,4),"uint8")
for y in range(4):
    for x in range(4):
        c=a[y*256:y*256+256,x*256:x*256+256]; m=c.max(2); l,n=nd.label(m<26); e=set(l[0])|set(l[-1])|set(l[:,0])|set(l[:,-1]); e.discard(0)
        out=np.isin(l,list(e)); k=np.where(nd.binary_dilation(out,iterations=7),np.clip((m-6)/70,0,1),1.0); k[out]=np.clip((m[out]-6)/70,0,1)
        k=nd.gaussian_filter(k,.6); rgb=np.clip(c/np.maximum(np.where(k<1,np.maximum(k,.25),1),.25)[...,None],0,255)
        o[y*256:y*256+256,x*256:x*256+256]=np.dstack([rgb,k*255])
Image.fromarray(o).save(sys.argv[2])
