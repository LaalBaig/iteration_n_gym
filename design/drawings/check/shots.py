import subprocess,os,sys
from PIL import Image
CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; d=os.getcwd(); F=sys.argv[2:]; H=int(sys.argv[1])
ps=[subprocess.Popen([CH,'--headless=new','--disable-gpu','--hide-scrollbars',f'--user-data-dir={d}/prof_sh{i}','--force-device-scale-factor=2','--virtual-time-budget=3000',f'--window-size=500,{H}',f'--screenshot={d}/v{i}.png',f'file://{d}/project/{f}.dc.html'],stderr=subprocess.DEVNULL) for i,f in enumerate(F)]
for p in ps:
    try: p.wait(45)
    except subprocess.TimeoutExpired: p.kill(); print('slow')
n=min(3,len(F)); r=-(-len(F)//n); c=Image.new('RGB',(800*n,(2*H+24)*r),'#777')
for i in range(len(F)): c.paste(Image.open(f'v{i}.png').crop((0,0,780,2*H)),(800*(i%n),(2*H+24)*(i//n)))
c.resize((c.width*5//8,c.height*5//8)).save('s.png')
