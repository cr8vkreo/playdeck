import gzip, json, struct, numpy as np
TYPES={'Float32Array':np.float32,'Uint32Array':np.uint32,'Int32Array':np.int32,'Uint16Array':np.uint16,'Int16Array':np.int16,'Uint8Array':np.uint8,'Int8Array':np.int8,'Float64Array':np.float64}
def read(path):
    b=open(path,'rb').read()
    if b[:2]==b'\x1f\x8b': b=gzip.decompress(b)
    magic,n=struct.unpack_from('<II',b,0)
    assert magic==827344973, 'not a pack'
    head=json.loads(b[8:8+n]); data=b[8+n:]
    arrays={}
    for a in head['arrays']:
        t=TYPES[a['type']]
        arrays[a['name']]=np.frombuffer(data,dtype=t,count=a['length'],offset=a['offset'])
    return head['meta'],arrays
def targets(meta,arr):
    if meta.get('format')!=2: return meta,arr
    n=len(arr['xlo']); out=[np.zeros(n,np.int16) for _ in range(3)]
    pairs=[(arr['xlo'],arr['xhi']),(arr['ylo'],arr['yhi']),(arr['zlo'],arr['zhi'])]
    for start,count,*_ in meta["targets"].values():
        for k in range(3):
            lo,hi=pairs[k]
            v=(lo[start:start+count].astype(np.uint32)|(hi[start:start+count].astype(np.uint32)<<8)).astype(np.uint16)
            c=np.cumsum(v.astype(np.uint32))&0xFFFF
            out[k][start:start+count]=c.astype(np.uint16).view(np.int16)
    return meta,{'idx':arr['idx'],'dx':out[0],'dy':out[1],'dz':out[2]}
