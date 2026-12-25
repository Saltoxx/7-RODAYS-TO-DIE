import sys,glob,os
from PIL import Image,ImageDraw
tag=sys.argv[1]; names=sys.argv[3:] or sorted(os.path.basename(os.path.dirname(p)) for p in glob.glob(f'out/foliage/*/*_{tag}_full.png')); c=int(sys.argv[2]); w,h=660,480
W=Image.new('RGB',(w*c,h*((len(names)+c-1)//c)))
for i,n in enumerate(names): W.paste(Image.open(f'out/foliage/{n}/{n}_{tag}_full.png').convert('RGB').resize((w,h)),(i%c*w,i//c*h)); ImageDraw.Draw(W).text((i%c*w+8,i//c*h+6),n,fill='white')
W.save(f'out/_review/foliage_{tag}.jpg',quality=92)
