from pathlib import Path
import subprocess,os
os.chdir(Path(__file__).resolve().parent)
prefix=os.getenv('CROSS_COMPILE') or str(Path.home()/'.platformio/packages/toolchain-riscv32-esp/bin/riscv32-esp-elf-')
sources=sorted(f for f in Path(os.getenv('TESTS','../picorv32/tests')).glob('*.S') if not f.stem.startswith(('mul','div','rem')))
assert len(sources)==37, 'Set TESTS to the upstream tests directory'
def run(*args):
 subprocess.run(args,check=True)
flags=['-march=rv32i','-mabi=ilp32','-mno-relax']
start='.section .text.start,"ax"\n.global _start\n_start:\n'
objs=[]
for src in sources:
 name=src.stem
 obj=name+'.o'
 start+=f'j test_{name}\n.global ret_{name}\nret_{name}:\n'
 run(prefix+'gcc',*flags,'-c',str(src),'-o',obj,'-DTEST_FUNC_NAME=test_'+name,'-DTEST_FUNC_RET=ret_'+name,'-DTEST_FUNC_TXT="'+name+'"')
 objs.append(obj)
Path('start.S').write_text(start+'li a0,0x20000000\nli a1,1\nsw a1,0(a0)\nj .\n')
Path('link.ld').write_text('SECTIONS { . = 0; .text : { *(.text.start) *(.text*) } .data : { *(.data*) } }')
run(prefix+'gcc',*flags,'-nostdlib','-T','link.ld','start.S',*objs,'-o','suite.elf')
run(prefix+'objcopy','-O','binary','suite.elf','suite.bin')
data=Path('suite.bin').read_bytes()
assert len(data)<262144
data=data.ljust(262144,b'\0')
Path('suite.hex').write_text(''.join(f"{int.from_bytes(data[i:i+4],'little'):08x}\n" for i in range(0,len(data),4)))
print(len(sources),'tests')
