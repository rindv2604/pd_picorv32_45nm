import re,sys
from pathlib import Path
net=Path(sys.argv[1]+'/outputs/pnr/picorv32_final.v').read_text()
check=Path(sys.argv[2]+'/check.rpt').read_text()
mods=dict(re.findall(r'\bmodule\s+(\w+)\s*\((.*?)endmodule', net, re.S))
def resolve(pin):
 body=mods['picorv32']
 parts=pin.split('/')
 while len(parts)>2:
  inst=parts.pop(0)
  child=re.search(r'\b(\w+)\s+'+re.escape(inst)+r'\s*\(',body)
  if not child: return 'REVIEW'
  body=mods[child.group(1)]
 if len(parts)==1:
  signal=parts[0]
 else:
  inst,port=parts
  cell=re.search(r'\s'+re.escape(inst)+r'\s*\(([^;]+)\);',body)
  if not cell: return 'REVIEW'
  match=re.search(r'\.'+port+r'\(([^)]+)\)',cell.group(1))
  if not match: return 'REVIEW'
  signal=match.group(1)
 tie=re.search(r'\b(TIELO|TIEHI)\s+\S+\s+\(\.Y\('+re.escape(signal)+r'\)\)',body)
 return tie.group(1) if tie else 'REVIEW'
pins=[line.split('|')[1].strip() for line in check.splitlines() if 'Unconstrained signal' in line and 'view_setup' in line]
print('endpoint,driver')
for pin in pins: print(pin+','+resolve(pin))
