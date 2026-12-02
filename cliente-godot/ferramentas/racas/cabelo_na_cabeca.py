#!/usr/bin/env python3
"""Prende à cabeça (osso Head) o cabelo solto que a pele automática deixou no tronco.

Rabo de cavalo, mechas e tranças que descem ao lado do pescoço ficam, na pele automática, com o peito ou
o ombro. Quando a cabeça vira, o rosto entra na mecha e ela aparece atravessada na cara.
O cabelo é reconhecido pela cor na textura (claro e pouco saturado, ou a cor dada) dentro de uma caixa em
volta da cabeça; quem está no cilindro do pescoço fica de fora.
Uso: python3 cabelo_na_cabeca.py entrada.glb saida.glb --y-min 1.28 [--claro 165] [--sat 40] [--raio 0.30] [--pescoco 0.055]
"""
import io, sys, numpy as np
from PIL import Image
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from glb_io import Glb


def arg(nome, padrao):
    return float(sys.argv[sys.argv.index(nome) + 1]) if nome in sys.argv else padrao


def main(src, dst):
    g = Glb(src); js = g.js
    pr = js['meshes'][0]['primitives'][0]; at = pr['attributes']
    P = g.ler(at['POSITION']).astype(float); UV = g.ler(at['TEXCOORD_0']).astype(float)
    J = g.ler(at['JOINTS_0']).astype(int); W = g.ler(at['WEIGHTS_0']).astype(float)
    F = g.ler(pr['indices']).reshape(-1, 3).astype(int)
    sk = js['skins'][0]; nomes = [js['nodes'][j]['name'] for j in sk['joints']]
    IB = g.ler(sk['inverseBindMatrices']).reshape(-1, 4, 4)
    pos = lambda n: np.linalg.inv(IB[nomes.index(n)].T)[:3, 3]
    H, N = pos('Head'), pos('neck_01'); iH = nomes.index('Head')
    mat = js['materials'][pr['material']]
    im = js['images'][js['textures'][mat['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]
    bv = js['bufferViews'][im['bufferView']]
    tex = np.asarray(Image.open(io.BytesIO(bytes(g.bin[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']]))).convert('RGB')).astype(float)
    u = np.clip((UV[:, 0] % 1) * tex.shape[1], 0, tex.shape[1] - 1).astype(int); v = np.clip((UV[:, 1] % 1) * tex.shape[0], 0, tex.shape[0] - 1).astype(int)
    c = tex[v, u]
    claro = c.mean(1) > arg('--claro', 165); pouco = (c.max(1) - c.min(1)) < arg('--sat', 40)
    perto = (np.hypot(P[:, 0] - H[0], P[:, 2] - H[2]) < arg('--raio', 0.30)) & (P[:, 1] > arg('--y-min', 1.28))
    no_pescoco = (np.hypot(P[:, 0] - N[0], P[:, 2] - N[2]) < arg('--pescoco', 0.055)) & (P[:, 1] < H[1])
    cab = claro & pouco & perto & ~no_pescoco
    # espalha por vizinhança 2 vezes para pegar as bordas escuras da mecha, sem entrar no pescoço nem sair da caixa
    for _ in range(2):
        viz = np.zeros(len(P), bool)
        m = cab[F].any(1)
        viz[F[m].ravel()] = True
        cab |= viz & perto & ~no_pescoco & (c.mean(1) > arg('--claro', 165) - 45)
    wh = (W * (J == iH)).sum(1)
    mud = cab & (wh < 0.999)
    J[mud] = [iH, iH, iH, iH]; W[mud] = [1, 0, 0, 0]
    g.escrever(at['JOINTS_0'], J)
    if js['accessors'][at['WEIGHTS_0']]['componentType'] == 5126:
        g.escrever(at['WEIGHTS_0'], W)
    else:
        raise SystemExit('pesos não são float; converta antes')
    g.salvar(dst)
    print(f'cabelo: {int(cab.sum())} vértices, {int(mud.sum())} passaram para a cabeça; y {P[mud, 1].min() if mud.any() else 0:.2f}..{P[mud, 1].max() if mud.any() else 0:.2f}')


main(sys.argv[1], sys.argv[2])
