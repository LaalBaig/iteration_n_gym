import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('5_three_parts.py').read())
def cardhead(more): return f'<span style="display: flex; align-items: center; justify-content: space-between"><span style="font-size: 20px; line-height: 26px; font-weight: 700">History</span>{more}</span>'
more=f'<span style="display: flex; align-items: center; gap: 2px; font-size: 15px; font-weight: 600; color: $sec">See all{CHEV}</span>'
inner=tile5[tile5.index('>')+1:tile5.rindex('</button>')]
tile6=f'''<button type="button" aria-label="History, see all. {s} week streak, 3 records this month." style="width: 100%; margin-top: 14px; border-radius: 16px; background: $card; padding: 14px 16px 16px; display: flex; flex-direction: column; align-items: stretch; gap: 14px; text-align: left">
{cardhead(more)}
<span style="display: flex; align-items: center; gap: 20px">{inner}</span>
</button>
'''
G=M[:a0]+tile6+head('My Routines',explore+'\n'+create,16)+M[u0:u1]+'\n'+M[e:]
# new user: no workouts, no routines. Nothing invented: empty squares, today marked.
g=''
for i in range(N):
    for j in range(7):
        d=first+D.timedelta(days=7*(W-N+i)+j)
        if d>today: continue
        g+=f'<rect x="{i*15}" y="{j*15}" width="12" height="12" rx="3" fill="$faint"'+(' stroke="$text" stroke-width="1.5"' if d==today else '')+'></rect>'
hm0=f'<svg width="133" height="102" viewBox="0 0 133 102" role="img" aria-label="No training days yet. Today is marked." style="display: block; flex: none">{g}</svg>'
tile0=f'''<section style="margin-top: 14px; border-radius: 16px; background: $card; padding: 14px 16px 16px; display: flex; flex-direction: column; gap: 14px">
<h2 style="margin: 0; font-size: 20px; line-height: 26px; font-weight: 700">History</h2>
<div style="display: flex; align-items: center; gap: 20px">{hm0}<p style="margin: 0; flex: 1; font-size: 15px; line-height: 21px; font-weight: 500; color: $sec">Finish your first workout to fill today&#39;s square.</p></div>
</section>
'''
RM=[('Full Body Beginner','4 exercises','Squat, Bench Press, Bent Over Row, Overhead Press'),('Push Day','5 exercises','Bench Press, Incline Bench Press, Overhead Press, Lateral Raise, Triceps Extension')]
RM[1]=('Push Day (PPL)',)+RM[1][1:]
li=''.join(f'''<li style="display: flex; align-items: center; gap: 8px; height: 68px; padding: 0 12px 0 16px; border-bottom: 1px solid $line"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 17px; line-height: 22px; font-weight: 600; {TR}">{n}</span><span style="font-size: 14px; line-height: 18px; color: $sec; {TR}">{c} · {x}</span></span><button type="button" aria-label="Add {n}" style="height: 44px; padding: 0 18px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700">Add</button></li>
''' for n,c,x in RM)
new=f'''<p style="margin: 2px 0 12px; font-size: 14px; line-height: 20px; color: $sec">None yet. Add a ready-made one, or create your own.</p>
<ul style="margin: 0; padding: 0; list-style: none; background: $card; border-radius: 16px; overflow: hidden">
{li}<li><button type="button" style="width: 100%; height: 52px; padding: 0 12px 0 16px; display: flex; align-items: center; justify-content: space-between; font-size: 15px; font-weight: 600">See all ready-made routines{CHEV}</button></li>
</ul>
'''
NU=M[:a0]+tile0+head('My Routines',create,16)+new+M[e:]
print('ends',96+14+30+26+14+102+16+44+8+272,'new',96+14+172+60+34+136+2+52,'dock 684')
idx=json.load(open('project/canvas.json')); i0=len(idx['boards']); fs=[]
for i,(k,b,f,t) in enumerate([('f1d',G,'G1-History-Inside-Dark','History inside the tile: dark'),('f1l',G,'G1-History-Inside-Light','History inside the tile: light'),('f2d',G,'G1-History-Inside-Copper','History inside the tile: copper'),('f1d',NU,'G2-New-User-Dark','New user: dark'),('f1l',NU,'G2-New-User-Light','New user: light')]):
    f+='.dc.html'; x=page(b,k,t,0,0); open('project/'+f,'w').write(x); fs.append(f)
    idx['boards'][f]=dict(x=i*470,y=7344,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st; assert not re.search(r'\$(?!preview)[a-z]',x)
    holes=set(re.findall(r'\{\{\s*([a-zA-Z0-9]+)\s*\}\}',x))-{'true','false'}; assert all(re.search(r'\b'+h+':',x.split('renderVals()')[1]) for h in holes); print(f,len(x))
idx['notes']['tg']={"x":0,"y":7084,"text":"History inside the tile, and a new user","kind":"title1","maxW":2270,"w":240}; idx['noteOrder'].append('tg')
def srt(o): return {k:srt(o[k]) for k in sorted(o)} if isinstance(o,dict) else o
idx['attachments']={}
for k in idx['notes']: idx['notes'][k].setdefault('w',240)
idx['noteOrder']=['ta','tb','tc','ts','tr','tf','tg']
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']),idx['noteOrder'])
