"""Compare visible chapter props against neighbours in the runtime placement trace.
AABB broad phase only, not a mesh intersection or visual proof. Requires deck086.py.
"""
import numpy as np
import subprocess
from pathlib import Path
from release088 import old as now,extract
old=extract(Path('dist/Mechfight-v0.8.6.rbxl').read_bytes())

def inspect_layout(file,version):
    rows=[l.split('\t') for l in file.read_text().splitlines() if l.startswith('P\t'+version+'\t')]
    visible=[p for p in rows if float(p[7])<1]
    def vector(s):return np.fromstring(s,sep=' ')
    centres=np.array([vector(p[9]) for p in visible])
    extents=np.array([vector(p[8])@np.abs([vector(p[10]),vector(p[11]),vector(p[12])])*.5 for p in visible])
    gaps=[]
    for i,p in enumerate(visible):
        if not (0<centres[i,1]<40):continue
        gap=np.max(np.abs(centres[i]-centres)-extents-extents[i],axis=1)
        gap[i]=np.inf
        if gap.min()>.075:
            gaps.append((p[2],p[5],centres[i].tolist(),round(float(gap.min()),3)))
    print(version,len(rows),'parts',len(gaps),'isolated',sum(g[-1]>1 for g in gaps),'with >1 stud gap')
    return gaps
src=Path('build/trace086.luau').read_text()
assert src.count(old['CargoDeck'].decode())==2
src=src.replace(old['CargoDeck'].decode(),now['CargoDeck'].decode()).replace("'086'","'087'")
trace=Path('build/trace087.luau')
trace.write_text(src)
out=Path('build/Deck087.tsv')
with out.open('w') as handle:
    subprocess.run(['luau',str(trace)],check=True,stdout=handle)
before=inspect_layout(Path('build/Deck086.tsv'),'086')
after=inspect_layout(out,'087')
assert before and not after,after[:15]
print('PASS visible chapter background parts with a gap > 0.075 studs:',len(before),'->',len(after))
