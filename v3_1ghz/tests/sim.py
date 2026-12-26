from pathlib import Path
import subprocess,os
os.chdir(Path(__file__).resolve().parent)
for design,rtl in [('v2','../../v2_300mhz/rtl/picorv32.v'),('base','base.v'),('speed','../rtl/picorv32.v')]:
 subprocess.run(['iverilog','-g2012','-s','tb','-o',design+'.vvp','tb.v',rtl],check=True)
 for mode in ['fast','stalls']:
  result=subprocess.run(['vvp',design+'.vvp','+'+mode],stdout=subprocess.PIPE,text=True)
  Path(design+'_'+mode+'.log').write_text(result.stdout)
  print(design,mode,result.stdout[-145:])
  assert result.returncode==0 and result.stdout.count('..OK')==37 and 'PASS cycles=' in result.stdout
