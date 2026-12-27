"""Ecrit un fichier .ztyp de zero : il ne decrit qu'une seule piece, celle du mod.
Aucun fichier du jeu n'est lu ni recopie.

Utilisation : python creer_ztyp.py points.txt nom_de_la_piece sortie.ztyp
(points.txt : un sommet "x y z" par ligne, en metres)

Demande map_types.py, rhash.py et rsc8.py de VISE (licence MIT, scripts/stream-prop)
dans le meme dossier : ils fournissent les empreintes de noms et l'en-tete RSC8.
"""
import math
import struct
import sys

from map_types import meta_hash as H, BASE, GTA6_TAG
from rhash import joaat, mm3_64
import rsc8
A,C='CBaseArchetypeDef','CMapTypes'
# (nom ou empreinte, position, type, info, reference)
ARCH=[(0x8bfb6095,8,79,5,0),(0x3594390a,16,79,2,0),(0x4101ba4d,24,79,6,0),(0x99d56b7b,32,79,3,0),(0xd76ac020,40,79,7,0),(0xc067a638,48,23,0,0),
 ('lodDist',56,33,0,0),('specialAttribute',60,21,0,0),('bbMin',64,50,0,0),('bbMax',76,50,0,0),('bsCentre',88,50,0,0),('bsRadius',100,33,0,0),('flags',104,21,0,0),
 (0x8f215e15,108,21,0,0),('hdTextureDist',112,33,0,0),(0x66d9cb52,116,74,0,0),('name',120,74,0,0),('clipDictionary',124,74,0,0),('physicsDictionary',128,74,0,0),
 ('assetType',132,98,0,0x76baf7c7),('assetName',136,74,0,0),(0x96b4753e,140,74,0,0),(0x100,0,7,0,0),('extensions',144,82,22,0),(0x9a7b6e6d,160,23,0,0),(0x1b60404d,168,8,0,0),(0x07d164a8,176,98,0,0x079525da)]
ROOT=[(0x100,0,7,0,0),('extensions',8,82,0,0),(0x100,0,7,0,0),('archetypes',24,82,2,0),('name',40,74,0,0),(0x100,0,74,0,0),('dependencies',48,82,5,0),(0x100,0,5,0,0x46ad5fbf),('compositeEntityTypes',64,82,7,0)]


def ecrire(nom,lo,hi,c,r, lod=6000.):
    b=bytearray(0x60); b[0x10:0x18]=GTA6_TAG
    def put(d):
        b.extend(bytes(-len(b)%16)); a=len(b); b.extend(d); return a
    n64,n32=mm3_64(nom),joaat(nom); guid=mm3_64('invasion:'+nom)
    a=bytearray(184); p=lambda f,o,*v:struct.pack_into('<'+f,a,o,*v)
    p('Q',8,n64); p('Q',32,n64); p('Q',48,0x1d20000); p('f',56,lod); p('10f',64,*lo,*hi,*c,r); p('I',104,0x1d20000); p('I',108,0x10); p('f',112,5.)
    p('I',120,n32); p('I',132,2); p('I',136,n32); p('Q',160,guid); p('Q',168,guid); p('I',176,3)
    ia=put(a); il=put(struct.pack('<Q',1)); r_=bytearray(80); struct.pack_into('<QHH',r_,24,2,1,1); ir=put(r_)
    def champs(l): return put(b''.join(struct.pack('<IiBBHI',n if isinstance(n,int) else H(n),o,t,i if t==79 else 0,i if t!=79 else 0,x) for n,o,t,i,x in l))
    ea,er=champs(ARCH),champs(ROOT)
    def st(n,k,e,t,nb): return struct.pack('<IIIIQIHH',H(n),k[0],k[1],0,BASE+e,t,0,nb)
    ks={C:(0x5f69e035,0x300),A:(0x5ea0eac2,0x300)}
    s=put(st(C,ks[C],er,80,len(ROOT))+st(A,ks[A],ea,184,len(ARCH)))
    bl=put(struct.pack('<IIQ',H(A),184,BASE+ia)+struct.pack('<IIQ',7,8,BASE+il)+struct.pack('<IIQ',H(C),80,BASE+ir))
    struct.pack_into('<Q',b,0x20,3); struct.pack_into('<3Q',b,0x28,BASE+s,0,BASE+bl); struct.pack_into('<3H',b,0x48,2,0,3)
    b.extend(bytes(-len(b)%16)); return rsc8.resource(bytes(b),b'',len(b),3)


if __name__ == '__main__':
    points, nom, sortie = sys.argv[1:4]
    v = [tuple(map(float, l.split()[:3])) for l in open(points) if l.strip()]
    lo = [min(p[k] for p in v) - .01 for k in range(3)]
    hi = [max(p[k] for p in v) + .01 for k in range(3)]
    c = [(lo[k] + hi[k]) / 2 for k in range(3)]
    r = max(math.dist(p, c) for p in v) + .02
    with open(sortie, 'wb') as f:
        f.write(ecrire(nom, lo, hi, c, r))
