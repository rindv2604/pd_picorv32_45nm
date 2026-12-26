import struct,json,hashlib
from pathlib import Path
raw=Path('correct.gds').read_bytes()
lines=Path('checkvt/drc/CELLNAME.db').read_text().splitlines()
rects=[]
def rec(k,data=b''):
 return struct.pack('>HH',len(data)+4,k)+data
body=[]
for rule,layer in [('NHVT',18),('PHVT',23),('NLVT',26),('PLVT',27)]:
 idx=lines.index(rule+'.SP.1')
 count,actual,n=map(int,lines[idx+1].split()[:3])
 assert count==actual
 i=idx+2+n
 for j in range(count):
  assert lines[i].split()[::2]==['p','4']
  p=[tuple(map(int,s.split())) for s in lines[i+1:i+5]]
  i+=5
  x,y=zip(*p)
  assert len(set(x))==len(set(y))==2 and len(set(p))==4
  assert min(max(x)-min(x),max(y)-min(y))<240
  rects.append((layer,min(x),min(y),max(x),max(y)))
  body.extend([rec(0x0800),rec(0x0d02,struct.pack('>H',layer)),rec(0x0e02,bytes(2)),rec(0x1003,b''.join(struct.pack('>ii',a,b) for a,b in p+[p[0]])),rec(0x1100)])
 print(rule,count)
tag=rec(0x0606,b'picorv32')
assert raw.count(tag)==1
with open('signoff.gds','xb') as f:f.write(raw.replace(tag,tag+b''.join(body)))
Path('vt_eco.json').write_text(json.dumps(dict(input_sha256=hashlib.sha256(raw).hexdigest(),vt_rectangles=rects,via_moves=[])))
