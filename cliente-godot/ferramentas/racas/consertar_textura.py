#!/usr/bin/env python3
"""Conserta a textura assada de um corpo próprio (.glb), sem mexer em malha, UV ou pesos.

1. Manchas de "sola": a assadura pintava de couro escuro (58,48,42) toda face virada para baixo, e não só a
   sola da bota. Daí as manchas escuras sob o busto, nas axilas, na virilha, atrás do joelho e sob o queixo.
   Esses texels (acima do tornozelo) recebem a cor da superfície pintada mais próxima EM 3D.
2. Estouro de branco: roupas claras (elfos, gigantes) passavam do ponto na luz do jogo; --p95 N baixa o
   ganho até o percentil 95 da luminância ficar em N.
3. Borda das ilhas: empurra a cor para fora (padding), para o filtro da placa não puxar fundo.
Grava a textura (2048) dentro do .glb e no arquivo extraído ao lado; o Godot regrava o extraído a partir
da cópia embutida sempre que o .glb muda, por isso as duas têm de ser iguais.
Uso: python3 consertar_textura.py <chave> [--p95 160] [--tol 34] [--ny -0.30] [--y-min 0.06]      (ex.: elfo_f)
"""
import io, sys, numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from glb_io import Glb

AQUI = __file__.rsplit('/ferramentas/', 1)[0] + '/'
SOLA = np.array([58, 48, 42], float)


def arg(nome, padrao):
    return float(sys.argv[sys.argv.index(nome) + 1]) if nome in sys.argv else padrao


def raster(UV, P, F, T):
    """posição 3D (e o que mais vier em P) de cada texel dentro das ilhas (NaN fora)"""
    pos = np.full((T, T, P.shape[1]), np.nan, np.float32)
    PX = UV * T
    for f in F:
        p = PX[f]
        x0 = max(int(np.floor(p[:, 0].min())), 0); x1 = min(int(np.ceil(p[:, 0].max())), T - 1)
        y0 = max(int(np.floor(p[:, 1].min())), 0); y1 = min(int(np.ceil(p[:, 1].max())), T - 1)
        if x1 < x0 or y1 < y0: continue
        d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
        if abs(d) < 1e-12: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        l0 = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
        l1 = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
        l2 = 1 - l0 - l1
        k = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
        if not k.any(): continue
        L = np.stack([l0[k], l1[k], l2[k]], 1)
        pos[(gy[k] - 0.5).astype(int), (gx[k] - 0.5).astype(int)] = L @ P[f]
    return pos


def main(chave):
    arq = AQUI + f'assets/chars/body_{chave}.glb'
    ext = AQUI + f'assets/chars/body_{chave}_{chave}_cor.jpg'
    g = Glb(arq); js = g.js
    pr = js['meshes'][0]['primitives'][0]; at = pr['attributes']
    P = g.ler(at['POSITION']).astype(np.float32); UV = g.ler(at['TEXCOORD_0']).astype(np.float64); F = g.ler(pr['indices']).reshape(-1, 3).astype(int)
    a = np.asarray(Image.open(ext).convert('RGB')).astype(np.float32)
    T = a.shape[0]
    N = g.ler(at['NORMAL']).astype(np.float32)
    pn = raster(UV, np.concatenate([P, N], 1), F, T)
    pos = pn[..., :3]; ny = pn[..., 4] / (np.linalg.norm(pn[..., 3:6], axis=2) + 1e-9)
    ilha = ~np.isnan(pos[..., 0])
    alt = P[:, 1].max() - P[:, 1].min()
    acima = pos[..., 1] > P[:, 1].min() + arg('--y-min', 0.06) * alt
    # a regra da assadura era normal.y < -0.35: só face virada para baixo pode ser mancha de sola
    mancha = ilha & acima & (ny < arg('--ny', -0.30)) & (np.abs(a - SOLA).sum(2) < arg('--tol', 34))
    mancha = ndimage.binary_dilation(mancha, iterations=2) & ilha & acima  # leva junto o anel do JPEG
    bom = ilha & ~mancha & ~ndimage.binary_dilation(mancha, iterations=3) & ~(ilha & (ny < -0.30) & (np.abs(a - SOLA).sum(2) < 34))
    ys, xs = np.where(bom); passo = 3
    sel = (ys % passo == 0) & (xs % passo == 0)
    arv = cKDTree(pos[ys[sel], xs[sel]]); cores = a[ys[sel], xs[sel]]
    my, mx = np.where(mancha)
    if len(my):
        d, i = arv.query(pos[my, mx], k=8)
        w = 1.0 / (d + 0.004) ** 2
        a[my, mx] = (cores[i] * w[..., None]).sum(1) / w.sum(1, keepdims=True)
        # desfaz o degrau entre o remendo e a vizinhança
        suave = ndimage.gaussian_filter(a, (2.0, 2.0, 0))
        borda = ndimage.binary_dilation(mancha, iterations=3) & ilha
        a[borda] = suave[borda]
    if '--despill' in sys.argv:  # sobra de luz verde do fundo chroma key nas imagens do Gemini
        a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]) + 2)
    p95 = arg('--p95', 0)
    lum = a[ilha].mean(1); antes = float(np.percentile(lum, 95))
    if p95 > 0 and antes > p95:
        a *= p95 / antes
    # padding: cor da ilha empurrada para fora
    ii = ndimage.distance_transform_edt(~ilha, return_distances=False, return_indices=True)
    a = a[ii[0], ii[1]]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    img.save(ext, quality=90)
    # cópia embutida no .glb (mesmo tamanho que já tinha)
    mat = js['materials'][pr['material']]
    im = js['images'][js['textures'][mat['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]
    ivb = im['bufferView']; bv = js['bufferViews'][ivb]
    velha = Image.open(io.BytesIO(bytes(g.bin[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']])))
    # embute no tamanho cheio: ao reimportar, o Godot regrava o arquivo extraído a partir desta cópia
    buf = io.BytesIO(); img.save(buf, 'JPEG', quality=90); novo = buf.getvalue()
    ini = bv.get('byteOffset', 0); fim = ini + bv['byteLength']
    novo += b'\0' * ((-len(novo)) % 4)
    delta = len(novo) - (fim - ini)
    g.bin[ini:fim] = novo
    bv['byteLength'] = len(novo)
    for k, v in enumerate(js['bufferViews']):
        if k != ivb and v.get('byteOffset', 0) >= fim:
            v['byteOffset'] = v.get('byteOffset', 0) + delta
    g.salvar(arq)
    print(f'{chave}: manchas {mancha.sum() / ilha.sum() * 100:.1f}% das ilhas refeitas; luminância p95 {antes:.0f} -> {min(antes, p95) if p95 > 0 else antes:.0f}')


main(sys.argv[1])
