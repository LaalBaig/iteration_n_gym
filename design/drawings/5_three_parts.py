import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('4_small_heatmap.py').read())
T['f1d']=dict(T['s1d'],faint='#303037'); T['f1l']=dict(T['s1l'],faint='#EDEDF3')
T['f2d']=dict(O['2d'],heata='#6E442A',heatb='#AE6B42',heatc='#F29A66',faint='#35312E',green='#4ADE80')
T['f2l']=dict(O['2l'],heata='#EBC4AC',heatb='#CF8055',heatc='#AD4B17',faint='#F0ECE9',green='#15803D')
hm5=hm.replace('fill="$raised"','fill="$faint"')
def head(name,btn,mt): return f'<div style="margin-top: {mt}px; height: 44px; display: flex; align-items: center; gap: 8px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{name}</h2>\n{btn}</div>\n'
seeall=f'<button type="button" aria-label="See all history" style="height: 44px; padding: 0 0 0 16px; color: $sec; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 2px">See all{CHEV}</button>'
explore='<button type="button" style="height: 44px; padding: 0 10px; color: $sec; font-size: 15px; font-weight: 600">Explore</button>'
OUT='border: 1.5px solid $text; box-sizing: border-box; font-size: 15px; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 6px'
create=f'<button type="button" style="height: 44px; padding: 0 16px 0 12px; border-radius: 22px; {OUT}">{PLUS}Create</button>'
tile5=f'''<button type="button" aria-label="Open history. {s} week streak, 3 records this month." style="width: 100%; margin-top: 4px; border-radius: 16px; background: $card; padding: 16px; display: flex; align-items: center; gap: 20px; text-align: left">
{hm5}
<span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 48px; line-height: 48px; font-weight: 700; letter-spacing: -2px">{s}</span><span style="font-size: 17px; line-height: 22px; font-weight: 600">week streak</span><span style="margin-top: 12px; display: flex; align-items: center; gap: 6px; font-size: 14px; line-height: 18px; font-weight: 600; white-space: nowrap; color: $gold">{MEDAL}3 records this month</span></span>
</button>
'''
u0=M.index('<ul style="margin: 8px 0 0',a1); u1=M.index('</ul>',u0)+5; e=M.index('</main>')
top5=M[:a0]+head('History',seeall,12)+tile5
F=top5+head('My Routines',explore+'\n'+create,16)+M[u0:u1]+'\n'+M[e:]
empty=f'''<section style="margin-top: 4px; height: 264px; box-sizing: border-box; border-radius: 16px; background: $card; padding: 24px; display: flex; flex-direction: column; justify-content: center; text-align: center">
<h3 style="margin: 0; font-size: 17px; line-height: 22px; font-weight: 700">No routines yet</h3>
<p style="margin: 6px 0 20px; font-size: 14px; line-height: 20px; color: $sec">Save your exercises once, then start them with one tap.</p>
<button type="button" style="height: 52px; border-radius: 26px; {OUT.replace("15px","17px")}">{PLUS}Create routine</button>
<button type="button" style="margin-top: 4px; height: 44px; color: $sec; font-size: 15px; font-weight: 600">Explore ready-made routines</button>
</section>
'''
E=top5+head('My Routines','',16)+empty+M[e:]
print('ends',56+40+12+44+4+32+102+16+44+8+272,'empty',56+40+12+44+4+134+16+44+4+264,'dock 684; header',118+8+(20+55)+8+(28+20+6+50),'of 350; right col',350-32-133-28)
idx=json.load(open('project/canvas.json'))
for i,(k,b,f,t) in enumerate([('f1d',F,'F1-Purple-Dark','Purple: dark'),('f1l',F,'F1-Purple-Light','Purple: light'),('f2d',F,'F2-Copper-Dark','Copper: dark'),('f2l',F,'F2-Copper-Light','Copper: light'),('f1d',E,'F3-No-Routines','No routines yet')]):
    f+='.dc.html'; x=page(b,k,t,0,0); open('project/'+f,'w').write(x)
    idx['boards'][f]=dict(x=i*470,y=6120,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st; assert not re.search(r'\$(?!preview)[a-z]',x); assert x.count('Last workout')==0
    t=T[k]; print(f,len(x),[C(t[a],t[c]) for a,c in(('sec','card'),('sec','page'),('gold','card'),('faint','card'),('heata','faint'),('heatb','heata'),('heatc','heatb'))])
idx['notes']['tf']={"x":0,"y":5860,"text":"Three parts: History, My Routines and Start","kind":"title1","maxW":2270}
idx['attachments']={}
idx['noteOrder']=['ta','tb','tc','ts','tr','tf']
for k in idx['notes']: idx['notes'][k].setdefault('w',240)
json.dump(idx,open('project/canvas.json','w'),indent=1); print(len(idx['boards']))
