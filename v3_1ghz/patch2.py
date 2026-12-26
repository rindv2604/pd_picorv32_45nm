from pathlib import Path
import re
txt=Path('speed_eco/outputs/pnr/picorv32.def').read_text()
header=txt[txt.index('VERSION 5.8'):txt.index('PROPERTYDEFINITIONS')]
mods=[
('Metal6 ( 110200 277210 ) ( * 323190 ) M6_M5_2x1_HV_E','Metal6 ( 110200 277210 ) ( * 323190 )\n    NEW Metal6 ( 110200 323190 ) ( 110340 * ) M6_M5_2x1_HV_E'),
('Metal6 ( 175400 100510 ) ( * 114950 ) M6_M5_1x2_HV_N','Metal6 ( 175400 100510 ) ( * 115090 ) M6_M5_1x2_HV_N'),
('Metal6 ( 200600 151430 ) M6_M5_1x2_HV_N','Metal6 ( 200600 151570 ) M6_M5_1x2_HV_N'),
('Metal6 ( 292600 89490 ) M6_M5_1x2_HV_N','Metal6 ( 292600 89630 ) M6_M5_1x2_HV_N')]
nets=[]
for n in txt.split('\nNETS ')[-1].split('END NETS')[0].split('\n- ')[1:]:
 for old,new in mods:
  if old in n:
   assert n.count(old)==1
   if '200600 151430' in old: n=n.replace('Metal6 ( 200600 151430 ) ( * 314830 )','Metal6 ( 200600 151570 ) ( * 314830 )')
   if '292600 89490' in old: n=n.replace('Metal6 ( 292600 89490 ) ( * 167010 )','Metal6 ( 292600 89630 ) ( * 167010 )')
   nets.append('- '+n.replace(old,new).strip())
assert len(nets)==4
Path('via2.def').write_text(header+'NETS 4 ;\n'+'\n'.join(nets)+'\nEND NETS\nEND DESIGN\n')
