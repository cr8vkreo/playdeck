# The arming sword of Vigil: the CC0 model "Arming Sword" by Vairek, turned to the way our weapons stand
# (grip in the middle, blade up, edges to the sides) and written small enough for a game package.
#   python sword.py arming_sword.glb TEXTURE_FOLDER games/vigil
import sys, json, struct, base64, zlib, glob, numpy as np
from PIL import Image
src, tex, out = sys.argv[1:4]; b = open(src, 'rb').read(); m = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + m]); B = b[28 + m:]
def acc(k):
    a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]; t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    return np.frombuffer(B, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
p = j['meshes'][0]['primitives'][0]; at = p['attributes']; turn = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float); BIG = 1.1
P = (acc(at['POSITION']) @ turn.T * BIG).astype('<f4'); N = (acc(at['NORMAL']) @ turn.T).astype('<f4'); T = acc(at['TEXCOORD_0']).astype('<f4'); I = acc(p['indices']).reshape(-1, 3)[:, ::-1].astype('<i4')
raw = P.tobytes() + N.tobytes() + T.tobytes() + I.tobytes()
open(out + '/arming.txt', 'w').write(json.dumps([len(P), len(I), len(raw)]) + '\n' + base64.b64encode(zlib.compress(raw, 9)).decode() + '\n')
pic = lambda n: Image.open(glob.glob(tex + '/*' + n + '.png')[0]); size = (256, 1024)
pic('Color').convert('RGB').resize(size, Image.LANCZOS).save(out + '/art/arming.jpg', quality=90)
pic('Normal').convert('RGB').resize(size, Image.LANCZOS).save(out + '/art/arming_n.jpg', quality=92, subsampling=0)
Image.merge('RGB', [pic(n).convert('L').resize(size, Image.LANCZOS) for n in ('Occlusion', 'Roughness', 'Metallic')]).save(out + '/art/arming_m.jpg', quality=90, subsampling=0)
print(len(P), len(I), P.min(0), P.max(0), pic('Color').size, [round(float(np.asarray(pic(n).convert('L')).mean()), 1) for n in ('Color', 'Roughness', 'Metallic')])
