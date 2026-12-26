from pathlib import Path
import csv,gzip,sys,re
def timing(folder):
 files=list(folder.glob('*.summary.gz'))
 if len(files)!=1: raise RuntimeError(str(folder))
 with gzip.open(files[0],'rt') as f:
  s=f.read()
 rows=[line.split('|')[2].strip() for line in s.splitlines() if line.startswith('|') and any(k in line for k in ['WNS (ns)','TNS (ns)','Violating Paths','All Paths'])]
 assert len(rows)==4 and int(rows[3])>0, rows
 return rows
w=csv.writer(sys.stdout,lineterminator='\n')
w.writerow(['variant','MHz','period_ns']+[m+'_'+k for m in ['setup','hold'] for k in ['WNS_ns','TNS_ns','violations','paths']]+['timing'])
for name in sys.argv[1:]:
 d=Path(name)
 for f in sorted([int(x.stem) for x in d.glob('[0-9]*.sdc')]):
  both=timing(d/(str(f)+'_setup'))+timing(d/(str(f)+'_hold'))
  ok=all(float(both[i])>=0 and float(both[i+1])==0 and int(both[i+2])==0 for i in (0,4))
  w.writerow([name,f,round(1000/f,9)]+both+['PASS' if ok else 'FAIL'])
