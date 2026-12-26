import struct,collections,os,re
from pathlib import Path
def records(data):
 i=0
 while i+4<=len(data):
  n,k=struct.unpack_from('>HH',data,i)
  if n<4:break
  yield k,data[i:i+n]
  i+=n
def cells(data):
 for k,r in records(data):
  if k==0x0502: block=[]
  if k==0x0606: name=r[4:].rstrip(b'\0').decode()
  if k==0x0700:
   yield name,b''.join(block+[r])
   del block
  elif k>=0x0500: block.append(r)
lib=Path(os.environ['PDK_DIR'])/'gsclib045_svt_v4.8'

import sys
src=Path(sys.argv[1])
dst=Path(sys.argv[2])
raw=src.read_bytes()
orig=dict(cells(raw))
def refs(block):
 return [r[4:].rstrip(b'\0').decode() for k,r in records(block) if k==0x1206]
used=collections.Counter(refs(orig['picorv32']))
repl={}
for v in ['hvt','lvt']:
 base=lib/('gsclib045_'+v)
 gds=(base/'gds'/('gsclib045_'+v+'.gds')).read_bytes()
 def unit(b):
  a=next(r for k,r in records(b) if k==0x305)[-8:]
  return int.from_bytes(a[1:],"big")/2**56*16**(a[0]-64)
 assert abs(unit(gds)-5e-10)<1e-19 and abs(unit(raw)-5e-10)<1e-19
 db=dict(cells(gds))
 lef=next((base/'lef').glob('*macro.lef')).read_text()
 names=[n for n in used if n.endswith(v.upper())]
 for n in names:
  assert refs(orig[n])==[n[:-3]] and not refs(db[n]), n
  macro=lef.split('MACRO '+n+'\n')[1].split('END '+n)[0]
  assert re.search(r'FOREIGN\s+'+n[:-3]+r'\s+0\s+0\s*;',macro),n
  assert all(r[4:]==bytes(8) for k,r in records(orig[n]) if k==0x1003)
  repl[n]=db[n]
 print(v,len(names),'masters',sum(used[n] for n in names),'instances')
header=b''
for k,r in records(raw):
 if k==0x502:break
 header+=r
assert set(used)<=set(orig)
assert not dst.exists()
dst.write_bytes(header+b''.join(repl.get(n,b) for n,b in orig.items())+b'\x00\x04\x04\x00')
assert dict(cells(dst.read_bytes()))['picorv32']==orig['picorv32']
print('Unchanged top, missing references 0')
