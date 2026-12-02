#!/usr/bin/env python3
"""Desce (ou sobe) as articulações do pescoço e da cabeça de um corpo próprio, sem mexer na malha.

Quando a malha tem coque, chifre ou penteado alto, a altura total engana o gabarito de juntas e o osso
Head fica no meio do rosto: o queixo passa a pertencer ao pescoço e o rosto estica. Aqui só os ossos
neck_01 e Head mudam de lugar (posição de repouso e matriz inversa); depois rode pesos_cabeca.py --topo.
Uso: python3 descer_cabeca.py entrada.glb saida.glb --pescoco Y --cabeca Y   (alturas em metros, na malha)
"""
import sys, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from glb_io import Glb


def quat_m(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def local(nd):
    M = np.eye(4)
    M[:3, :3] = quat_m(nd.get('rotation', [0, 0, 0, 1])) * np.array(nd.get('scale', [1, 1, 1]))[None, :]
    M[:3, 3] = nd.get('translation', [0, 0, 0])
    return M


def main(src, dst, y_pescoco, y_cabeca):
    g = Glb(src); js = g.js; nodes = js['nodes']
    pai = {}
    for i, nd in enumerate(nodes):
        for c in nd.get('children', []): pai[c] = i
    def mundo(i):
        M = local(nodes[i])
        return mundo(pai[i]) @ M if i in pai else M
    sk = js['skins'][0]; nomes = [nodes[j]['name'] for j in sk['joints']]
    IB = g.ler(sk['inverseBindMatrices']).reshape(-1, 4, 4).astype(np.float64)
    for nome, y in (('neck_01', y_pescoco), ('Head', y_cabeca)):
        i = sk['joints'][nomes.index(nome)]
        W = mundo(i); antes = W[1, 3]
        Wp = mundo(pai[i])
        alvo = W.copy(); alvo[1, 3] = y
        L = np.linalg.inv(Wp) @ alvo
        nodes[i]['translation'] = [float(v) for v in L[:3, 3]]
        IB[nomes.index(nome)] = np.linalg.inv(mundo(i)).T
        print(f'{nome}: y {antes:.3f} -> {mundo(i)[1, 3]:.3f}')
    g.escrever(sk['inverseBindMatrices'], IB.reshape(-1, 16))
    g.salvar(dst)


if __name__ == '__main__':
    a = sys.argv
    main(a[1], a[2], float(a[a.index('--pescoco') + 1]), float(a[a.index('--cabeca') + 1]))
