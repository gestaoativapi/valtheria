import json, struct, numpy as np
COMP={5126:'f4',5123:'u2',5121:'u1',5125:'u4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s,p):
        raw=open(p,'rb').read(); n=struct.unpack('<I',raw[12:16])[0]
        s.js=json.loads(raw[20:20+n]); b0=20+n+8; bl=struct.unpack('<I',raw[20+n:24+n])[0]
        s.bin=bytearray(raw[b0:b0+bl])
    def ler(s,i):
        a=s.js['accessors'][i]; bv=s.js['bufferViews'][a['bufferView']]
        dt=np.dtype(COMP[a['componentType']]); nc=NC[a['type']]
        o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0) or nc*dt.itemsize
        m=np.frombuffer(bytes(s.bin),dtype=np.uint8,count=st*(a['count']-1)+nc*dt.itemsize,offset=o)
        idx=(np.arange(a['count'])[:,None]*st+np.arange(nc*dt.itemsize)[None,:])
        return m[idx].copy().view(dt).reshape(a['count'],nc)
    def escrever(s,i,arr):
        a=s.js['accessors'][i]; bv=s.js['bufferViews'][a['bufferView']]
        dt=np.dtype(COMP[a['componentType']]); nc=NC[a['type']]
        o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0) or nc*dt.itemsize
        b=np.ascontiguousarray(arr.astype(dt)).view(np.uint8).reshape(a['count'],nc*dt.itemsize)
        for k in range(a['count']): s.bin[o+k*st:o+k*st+nc*dt.itemsize]=b[k].tobytes()
    def salvar(s,p):
        j=json.dumps(s.js,separators=(',',':')).encode(); j+=b' '*((-len(j))%4)
        b=bytes(s.bin); b+=b'\0'*((-len(b))%4)
        s.js['buffers'][0]['byteLength']=len(b)
        j=json.dumps(s.js,separators=(',',':')).encode(); j+=b' '*((-len(j))%4)
        open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(j)+8+len(b))+struct.pack('<I',len(j))+b'JSON'+j+struct.pack('<I',len(b))+b'BIN\0'+b)
