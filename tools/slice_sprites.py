"""Découpe assets/sheets/*.png en atlas réguliers assets/spr/*.png (pieds alignés, échelle homogène)."""
import cv2, numpy as np, pathlib, sys
R=pathlib.Path(__file__).resolve().parent.parent; O=R/"assets"/"spr"; O.mkdir(exist_ok=True)
SPEC={"drone":(5,2,256),"boss":(3,5,512),"props":(4,2,384)}
VEH=("berline","fourgon","glisseur","rhino")
for v in VEH: SPEC[v]=(5,2,384)
for f in sorted((R/"assets"/"sheets").glob("*.png")):
    k=f.stem
    if sys.argv[1:] and k not in sys.argv[1:]: continue
    C,L,S=SPEC.get(k,(4,6,256))
    im=cv2.imread(str(f),cv2.IMREAD_UNCHANGED)
    if im.shape[2]==3: sys.exit(f"{k}: pas de transparence")
    H,W=im.shape[:2]; m=(im[:,:,3]>40).astype(np.uint8)
    n,lab,st,ce=cv2.connectedComponentsWithStats(cv2.dilate(m,np.ones((5,5),np.uint8)))
    big=[i for i in range(1,n) if st[i,4]>W*H/(C*L)*.02]
    # lignes et colonnes réelles : regroupement 1D des centres
    def cl(v,num):
        c=np.linspace(min(v),max(v),num)
        for _ in range(30):
            a=np.argmin(abs(np.array(v)[:,None]-c),1); c=np.array([np.mean(np.array(v)[a==j]) if (a==j).any() else c[j] for j in range(num)])
        return c
    main=[i for i in big if st[i,4]>np.median([st[j,4] for j in big])*.35]
    cx=cl([ce[i][0] for i in main],C); cy=cl([ce[i][1] for i in main],L)
    cells={}
    for i in big:
        a,b=int(np.argmin(abs(cx-ce[i][0]))),int(np.argmin(abs(cy-ce[i][1])))
        cells.setdefault((b,a),[]).append(i)
    miss=[(b,a) for b in range(L) for a in range(C) if (b,a) not in cells]
    box={}
    for q,ids in cells.items():
        mk=np.isin(lab,ids); ys,xs=np.where(mk&(m>0)); box[q]=(xs.min(),ys.min(),xs.max()+1,ys.max()+1,mk)
    std=[box[q][3]-box[q][1] for q in box if L!=6 or q[0]<5]
    sc=(S*.84)/max(np.percentile(std,90),1) if k!="props" else None
    if k in VEH: sc=S*.96/max(max(b[2]-b[0],b[3]-b[1]) for b in box.values())
    at=np.zeros((L*S,C*S,4),np.uint8)
    for (b,a),(x0,y0,x1,y1,mk) in box.items():
        s=sc or min(S*.94/(y1-y0),S*.94/(x1-x0)); s=min(s,S*.98/(y1-y0),S*.98/(x1-x0))
        p=im[y0:y1,x0:x1].astype(np.float32); p[~mk[y0:y1,x0:x1]]=0
        al=p[:,:,3:]/255; p[:,:,:3]*=al
        w,h=max(1,round((x1-x0)*s)),max(1,round((y1-y0)*s)); p=cv2.resize(p,(w,h),interpolation=cv2.INTER_AREA)
        p[:,:,:3]/=np.maximum(p[:,:,3:]/255,1e-3)
        X=a*S+(S-w)//2; Y=b*S+(int(S*.96)-h if k!="drone" and k not in VEH else (S-h)//2); Y=max(Y,b*S)
        at[Y:Y+h,X:X+w]=np.clip(p,0,255)
    # couleur propagée sous les bords transparents : évite les franges sombres des mipmaps
    rgb=cv2.inpaint(at[:,:,:3],((at[:,:,3]<30)&(cv2.dilate(at[:,:,3],np.ones((9,9)))>30)).astype(np.uint8),3,cv2.INPAINT_TELEA)
    at[:,:,:3]=rgb; cv2.imwrite(str(O/f"{k}.png"),at); print(k,im.shape,"comp",len(big),"manquants",miss)
