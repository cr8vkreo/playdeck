# Builds Ringside's fighter bodies from CC0 MakeHuman data (via ara3d-data).
# Output: one raw file per fighter for tools/bake_bodies.gd to turn into .res.
# Usage: python3 build.py ASSETS_DIR RAW_OUT_DIR fighters.json
# ASSETS_DIR is the assets/ folder of the npm package ara3d-data (CC0).
import sys, os, json, struct, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import packfile as pack
A=sys.argv[1].rstrip('/')+'/'
OUT=sys.argv[2]
os.makedirs(OUT,exist_ok=True)
mb,ab=pack.read(A+'base.pack')
BASE=ab['positions'].reshape(-1,3).astype(np.float64)
BONES=[b['name'] for b in mb['bones']]
mt,at=pack.targets(*pack.read(A+'targets.pack'))
def target(name):
    s,c,sc=mt['targets'][name]
    d=np.stack([at['dx'][s:s+c],at['dy'][s:s+c],at['dz'][s:s+c]],1).astype(np.float64)*sc
    return at['idx'][s:s+c].astype(np.int64),d
def oo(e,a,b,c): return [(a,1-e*2),(b,e*2)] if e<.5 else [(b,2-e*2),(c,e*2-1)]
def shape(eth,muscle,weight,height=0.5):
    P=BASE.copy()
    def add(name,w):
        if abs(w)<1e-5 or name not in mt['targets']: return
        i,d=target(name); P[i]+=d*w
    for e,w in eth.items(): add(f'macrodetails/{e}-male-young',w)
    for m,mw in oo(muscle,'minmuscle','averagemuscle','maxmuscle'):
        for wn,ww in oo(weight,'minweight','averageweight','maxweight'):
            add(f'macrodetails/universal-male-young-{m}-{wn}',mw*ww)
            h=height*2-1
            if h: add(f'macrodetails/height/male-young-{m}-{wn}-'+('minheight' if h<0 else 'maxheight'),mw*ww*abs(h))
    # A boxer's build on top of the macro shape; "bulk" scales it per fighter.
    b=bulk_of(muscle,weight)
    mods={'torso/torso-muscle-pectoral-incr':0.9,'torso/torso-muscle-dorsi-incr':1.0,'torso/torso-vshape-incr':0.7,
          'torso/torso-scale-depth-incr':0.35,'torso/torso-scale-horiz-incr':0.45,'neck/neck-scale-horiz-incr':0.7,
          'neck/neck-scale-depth-incr':0.6,'neck/neck-scale-vert-decr':0.4}
    for side in 'lr':
        mods.update({f'armslegs/{side}-upperarm-muscle-incr':1.0,f'armslegs/{side}-upperarm-shoulder-muscle-incr':1.0,
            f'armslegs/{side}-upperarm-scale-horiz-incr':0.45,f'armslegs/{side}-upperarm-scale-depth-incr':0.45,
            f'armslegs/{side}-lowerarm-muscle-incr':0.8,f'armslegs/{side}-lowerarm-scale-horiz-incr':0.35,
            f'armslegs/{side}-upperleg-muscle-incr':0.7,f'armslegs/{side}-lowerleg-muscle-incr':0.7})
    for k,w in mods.items(): add(k,w*b)
    return P
def bulk_of(muscle,weight): return 0.55+0.6*muscle+0.25*weight
# Skin weights of base vertices, CSR.
wOff,wBone,wVal=ab['wOff'],ab['wBone'],ab['wVal']
def ours(name):
    side=0 if name.endswith('.L') else 1
    n=name.split('.')[0]
    if n.startswith(('upperarm',)): return 4+side*5
    if n.startswith(('lowerarm','wrist','finger','metacarpal')): return 5+side*5
    if n.startswith('upperleg'): return 6+side*5
    if n.startswith('lowerleg'): return 7+side*5
    if n.startswith(('foot','toe')): return 8+side*5
    if n in ('root','spine05','pelvis') or n.startswith('pelvis'): return 0
    if n.startswith(('spine02','spine01','clavicle','shoulder','breast')): return 14
    if n.startswith('spine'): return 1
    if n.startswith('neck'): return 2
    return 3   # head, jaw, eyes, face
MAP=np.array([ours(b) for b in BONES])
HAND={i for i,b in enumerate(BONES) if b.split('.')[0].startswith(('wrist','finger','metacarpal'))}
FOOT={i for i,b in enumerate(BONES) if b.split('.')[0].startswith(('foot','toe'))}
def base_weights(v):
    out={}
    for k in range(wOff[v],wOff[v+1]): out[int(wBone[k])]=out.get(int(wBone[k]),0)+float(wVal[k])
    return out
def joint(P,name,end='head'):
    return P[mb['joints'][name+'____'+end]].mean(0)
def fit(proxy,P):
    m,a=pack.read(A+'proxies/'+proxy+'.pack')
    n=m['vertexCount']; refs=a['refs'].reshape(n,3).astype(np.int64); w=a['weights'].reshape(n,3); off=a['offsets'].reshape(n,3)
    sc=np.array([abs(P[s[0],k]-P[s[1],k])/s[2] if s else 1 for k,s in enumerate(m['scale'])])
    pos=(P[refs]*w[...,None]).sum(1)+off*sc
    bones=[];hand=[];foot=[]
    for v in range(n):
        acc={};h=f=0.0
        for r,ww in zip(refs[v],np.abs(w[v])):
            if not ww: continue
            for b,bw in base_weights(int(r)).items():
                acc[MAP[b]]=acc.get(MAP[b],0)+bw*ww
                if b in HAND: h+=bw*ww
                if b in FOOT: f+=bw*ww
        tot=sum(acc.values()) or 1
        bones.append({k:v_/tot for k,v_ in acc.items()}); hand.append(h/tot); foot.append(f/tot)
    sizes=a['faceSizes']; fv=a['faceVerts']; fu=a['faceUVs']; uvs=a['uvs'].reshape(-1,2)
    return pos,bones,np.array(hand),np.array(foot),sizes,fv,fu,uvs
def to_ours(p,s): return np.stack([p[:,2],p[:,1],-p[:,0]],1)*s
def surface(proxy,P,s,drop_ends):
    pos,bones,hand,foot,sizes,fv,fu,uvs=fit(proxy,P)
    pos=to_ours(pos,s)
    verts={};V=[];UV=[];BI=[];BW=[];idx=[]
    c=0
    for f,sz in enumerate(sizes.tolist()):
        corners=list(range(c,c+sz)); c+=sz
        vs=[int(fv[k]) for k in corners]
        if drop_ends and (min(hand[v] for v in vs)>0.5 or min(foot[v] for v in vs)>0.5): continue
        ids=[]
        for k in corners:
            key=(int(fv[k]),int(fu[k]))
            if key not in verts:
                verts[key]=len(V); v=key[0]
                V.append(pos[v]); u=uvs[key[1]]; UV.append((u[0],1-u[1]))
                top=sorted(bones[v].items(),key=lambda t:-t[1])[:4]
                tot=sum(t[1] for t in top) or 1
                top=top+[(0,0.0)]*(4-len(top))
                BI.append([t[0] for t in top]); BW.append([t[1]/tot for t in top])
            ids.append(verts[key])
        for t in range(1,len(ids)-1): idx+=[ids[0],ids[t+1],ids[t]]
    return np.array(V,np.float32),np.array(UV,np.float32),np.array(BI,np.int32),np.array(BW,np.float32),np.array(idx,np.int32)
def rest(P,s):
    J=lambda n,e='head': to_ours(joint(P,n,e)[None],s)[0]
    g=lambda side:(J('wrist.'+side)+J('finger3-1.'+side))*0.5
    eyes=(J('eye.L')+J('eye.R'))*0.5
    chest=(J('upperarm01.L')+J('upperarm01.R'))*0.5+np.array([0,-0.03,0])
    out=[(J('upperleg01.L')+J('upperleg01.R'))*0.5, chest, eyes+np.array([-0.06,-0.05,0])]
    for side in 'LR':
        out+=[J('upperarm01.'+side),J('lowerarm01.'+side),g(side),J('upperleg01.'+side),J('lowerleg01.'+side),J('foot.'+side)]
    return np.array(out,np.float32)
FIGHTERS=json.load(open(sys.argv[3]))
for name,spec in FIGHTERS.items():
    P=shape(spec['eth'],spec['muscle'],spec['weight'],spec.get('height',0.5))
    ground=P[:,1].min()
    P[:,1]-=ground
    s=1.82/P[:,1].max()*spec.get('scale',1.0)
    surfs=[surface('body_male1591',P,s,True),surface('eyes_low-poly',P,s,False),surface('eyebrows_eyebrow001',P,s,False)]
    R=rest(P,s)
    with open(f'{OUT}/{name}.raw','wb') as f:
        f.write(struct.pack('<I',len(surfs)))
        f.write(R.astype('<f4').tobytes())
        for V,UV,BI,BW,I in surfs:
            f.write(struct.pack('<II',len(V),len(I)))
            for arr in (V,UV,BW): f.write(arr.astype('<f4').tobytes())
            f.write(BI.astype('<i4').tobytes()); f.write(I.astype('<i4').tobytes())
    print(name,[ (len(x[0]),len(x[4])//3) for x in surfs],'height',round(float(P[:,1].max()*s),3),'rest',np.round(R[[0,1,2,3,5,8]],3).tolist())
