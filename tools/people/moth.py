"""Phalènes du Ténor : blender -b -P moth.py -- SORTIE. Quatre modèles, une planche commune.
Couleur de sommet : r aile (1 avant, .5 arrière), g œil, b patte, a occlusion peinte."""
import bpy, bmesh, sys, math, os
from mathutils import Vector as V, Matrix as M
OUT=sys.argv[sys.argv.index("--")+1]
class B:
    def __init__(s): s.v=[]; s.f=[]; s.uv=[]; s.c=[]
    def add(s,vs,fs,uvs,cs):
        o=len(s.v); s.v+=vs; s.uv+=uvs; s.c+=cs; s.f+=[[i+o for i in f] for f in fs]
    def blob(s,path,rad,quad,n=8,flat=1.0,col=(0,0,0),rep=2.0):
        """Tube de section elliptique le long d'un chemin."""
        vs=[];uv=[];cs=[];fs=[]; L=len(path)
        for i,(p,r) in enumerate(zip(path,rad)):
            p=V(p); d=(V(path[min(i+1,L-1)])-V(path[max(i-1,0)])).normalized()
            x=d.cross(V((0,0,1))); x=x.normalized() if x.length>.01 else V((1,0,0)); z=x.cross(d)
            for k in range(n+1):
                a=k/n*math.tau; vs.append(p+x*math.cos(a)*r+z*math.sin(a)*r*flat)
                q=((k/n*rep)%1.0001,(i/(L-1)*rep*1.0)%1.0001) if rep<=1 else (abs((k/n*rep)%2-1),abs((i/(L-1)*rep)%2-1))
                uv.append((quad[0]+.01+q[0]*.48,quad[1]+.01+q[1]*.48)); cs.append((*col,.45+.55*(math.sin(a)*.5+.5)))
        for i in range(L-1):
            for k in range(n): a=i*(n+1)+k; fs.append([a,a+1,a+n+2,a+n+1])
        s.add(vs,fs,uv,cs)
    def wing(s,root,span,lead,trail,quad,m,sweep,droop,side,nu=7,nv=4):
        """lead/trail : corde avant et arrière selon l'envergure."""
        vs=[];uv=[];cs=[];fs=[]
        for i in range(nu+1):
            u=i/nu; a,b=lead(u),trail(u)
            for j in range(nv+1):
                w=j/nv; y=a+(b-a)*w
                p=V((u*span,y+sweep*u,droop*u*u+.05*math.sin(w*math.pi)*(1-u)*span*.6))
                vs.append(V(root)*1.0+V((p.x,p.y,p.z))); uv.append((quad[0]+.004+u*.492,quad[1]+.496-w*.492)); cs.append((m,0,0,1))
        for i in range(nu):
            for j in range(nv): a=i*(nv+1)+j; fs.append([a,a+1,a+nv+2,a+nv+1])
        if side<0: vs=[V((-p.x,p.y,p.z)) for p in vs]; fs=[f[::-1] for f in fs]
        s.add(vs,fs,uv,cs)
    def eye(s,p,r):
        vs=[];fs=[];n=6
        for i in range(5):
            t=i/4*math.pi
            for k in range(n): a=k/n*math.tau; vs.append(V(p)+V((math.sin(t)*math.cos(a),math.sin(t)*math.sin(a),math.cos(t)))*r)
        for i in range(4):
            for k in range(n): fs.append([i*n+k,(i+1)*n+k,(i+1)*n+(k+1)%n,i*n+(k+1)%n])
        s.add(vs,fs,[(.02,.02)]*len(vs),[(0,1,0,1)]*len(vs))
    def make(s,n):
        me=bpy.data.meshes.new(n); me.from_pydata(s.v,[],s.f); me.update()
        ul=me.uv_layers.new(name="UVMap"); ca=me.color_attributes.new("Col","FLOAT_COLOR","POINT")
        for l in me.loops: ul.data[l.index].uv=s.uv[l.vertex_index]
        for i,c in enumerate(s.c): ca.data[i].color=c
        me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0
        for p in me.polygons: p.use_smooth=True
        ob=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(ob); mt=bpy.data.materials.new(n); me.materials.append(mt)
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,n+".glb"),use_selection=True,export_format="GLB",export_materials="NONE",export_vertex_color="ACTIVE",export_yup=True)
        print(n,"triangles",sum(len(p.vertices)-2 for p in me.polygons)); bpy.data.objects.remove(ob)
FW,HW,CH,FU=(0,.5),(.5,.5),(0,0),(.5,0)      # quarts de la planche
def legs(b,k,ys,z,L,r,col=(0,0,1)):
    for i,y in enumerate(ys):
        for sd in (-1,1):
            f=(1-i)*.35; a=V((sd*.05*k,y,z)); m=a+V((sd*L*.55,f*L,L*.35)); e=a+V((sd*L*1.0,f*L*1.7,-z+.02 if z<.5 else -L*.5))
            b.blob([a,m,e],[r,r*.8,r*.25],CH,4,1,col,1)
def moth(n,s,hw,horn=0,tail=0,armor=False):
    b=B(); k=s
    b.blob([(0,-.62*k,-.06*k),(0,-.48*k,-.04*k),(0,-.33*k,-.01*k),(0,-.18*k,.02*k),(0,-.06*k,.03*k)],[.015*k,.075*k,.10*k,.105*k,.07*k],CH,8,.9,(0,0,0),2)
    b.blob([(0,-.12*k,.04*k),(0,-.02*k,.07*k),(0,.11*k,.07*k),(0,.22*k,.05*k),(0,.27*k,.03*k)],[.06*k,.135*k,.15*k,.10*k,.05*k],FU,9,.95,(0,0,0),2)
    b.blob([(0,.21*k,.05*k),(0,.27*k,.05*k),(0,.34*k,.03*k),(0,.38*k,.0)],[.05*k,.085*k,.07*k,.02*k],CH,7,.9,(0,0,0),1)
    for sd in (-1,1):
        b.eye((sd*.07*k,.315*k,.06*k),.042*k)
        # antennes plumeuses
        p=[(sd*.03*k,.33*k,.08*k),(sd*.12*k,.45*k,.14*k),(sd*.24*k,.52*k,.12*k)]; b.blob(p,[.014*k,.03*k,.006*k],FU,4,.35,(0,0,0),1)
        w=1.0*k
        b.wing((.05*k,.0,.09*k),w,lambda u:(.17+.20*math.sin(u*1.7)-.16*u**4)*k,lambda u:(-.05-.16*math.sin(u*2.2)+.24*u**3+.03*math.sin(u*19)*u)*k,FW,1,.10*k,.05*k,sd)
        b.wing((.05*k,-.10*k,.06*k),w*hw,lambda u:(.12+.10*u-.22*u**3)*k,lambda u:(-.12-.42*math.sin(u*2.0)*(1+tail*(1 if .35<u<.55 else 0))+.50*u**3+.03*math.sin(u*16)*u)*k,HW,.5,-.10*k,-.02*k,sd)
        if horn: b.blob([(sd*.04*k,.35*k,.0),(sd*.10*k,.47*k,-.02*k),(sd*.03*k,.56*k,-.03*k)],[.03*k,.024*k,.004*k],CH,5,1,(0,0,0),1)
    if armor:
        for y,r in ((-.04,.165),(.09,.175),(.20,.125)): b.blob([(0,(y-.055)*k,.075*k),(0,y*k,.10*k),(0,(y+.05)*k,.085*k)],[r*.8*k,r*k,r*.7*k],CH,9,.85,(0,0,0),1)
        b.eye((0,.09*k,.235*k),.05*k)
    legs(b,k,[.12*k,.02*k,-.08*k],-.04*k,.24*k,.018*k)
    b.make(n)
def crawler(n,k):
    b=B(); seg=[(-.62,.10),(-.46,.17),(-.27,.215),(-.06,.225),(.14,.20)]
    for y,r in seg: b.blob([(0,(y-.13)*k,.22*k),(0,(y-.05)*k,.255*k),(0,(y+.05)*k,.25*k),(0,(y+.10)*k,.21*k)],[r*.72*k,r*1.06*k,r*k,r*.6*k],CH,9,.82,(0,0,0),1)
    b.blob([(0,.20*k,.22*k),(0,.30*k,.24*k),(0,.41*k,.20*k),(0,.46*k,.17*k)],[.10*k,.15*k,.11*k,.03*k],CH,8,.8,(0,0,0),1)
    b.blob([(0,.17*k,.25*k),(0,.22*k,.27*k),(0,.27*k,.25*k)],[.13*k,.19*k,.12*k],FU,9,.8,(0,0,0),2)
    for sd in (-1,1):
        b.eye((sd*.09*k,.39*k,.27*k),.04*k); b.eye((sd*.045*k,.435*k,.25*k),.025*k)
        b.blob([(sd*.07*k,.42*k,.18*k),(sd*.15*k,.54*k,.17*k),(sd*.04*k,.66*k,.15*k)],[.035*k,.03*k,.004*k],CH,5,.8,(0,0,0),1)
        # moignons d'ailes qui luisent
        b.wing((.10*k,-.02*k,.40*k),.34*k,lambda u:(.08-.10*u)*k,lambda u:(-.30+.20*u)*k,FW,.0,-.22*k,-.05*k,sd,3,2)
    for y in (-.45,-.25): b.eye((0,y*k,.44*k),.035*k)
    legs(b,k,[.12*k,-.06*k,-.26*k],.20*k,.36*k,.032*k)
    b.make(n)
bpy.ops.wm.read_factory_settings(use_empty=True)
moth("phalene",.95,.72); moth("sphinx",2.3,.62,1,0,True); moth("saturnie",5.2,.86,1,.55,True); crawler("rampante",1.15)
