import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('6_new_user.py').read())
CH14=CHEV.replace('width="20" height="20"','width="16" height="16"')
# digit tops sit on the heatmap's top edge (-6px), the last line on its bottom edge
link=f'<span style="margin-bottom: -5px; display: flex; align-items: center; gap: 2px; font-size: 15px; line-height: 20px; font-weight: 600; color: $acc">View history{CH14}</span>'
pill3=f'<span style="align-self: flex-start; height: 32px; box-sizing: border-box; padding: 0 10px 0 14px; border-radius: 16px; background: $raised; display: flex; align-items: center; gap: 2px; font-size: 14px; line-height: 18px; font-weight: 600">View history{CH14}</span>'
def tile7(act): return f'''<button type="button" aria-label="View history. {s} week streak, 3 records this month." style="width: 100%; margin-top: 14px; border-radius: 16px; background: $card; padding: 16px; display: flex; align-items: stretch; gap: 20px; text-align: left">
{hm5}
<span style="flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: space-between"><span style="margin-top: -6px; display: flex; flex-direction: column; gap: 6px"><span style="display: flex; align-items: baseline; gap: 6px"><span style="font-size: 40px; line-height: 40px; font-weight: 700; letter-spacing: -1px">{s}</span><span style="font-size: 17px; line-height: 22px; font-weight: 600">week streak</span></span><span style="display: flex; align-items: center; gap: 6px; font-size: 14px; line-height: 18px; font-weight: 600; white-space: nowrap; color: $gold">{MEDAL}3 records this month</span></span>{act}</span>
</button>
'''
tile70=f'''<section aria-label="Training days" style="margin-top: 14px; border-radius: 16px; background: $card; padding: 16px; display: flex; align-items: center; gap: 20px">
{hm0}<p style="margin: 0; flex: 1; font-size: 15px; line-height: 21px; color: $sec"><strong style="color: $text; font-weight: 600">Your training days show here.</strong> Finish a workout to fill today&#39;s square.</p>
</section>
'''
rest7=head('My Routines',explore+'\n'+create,16)+M[u0:u1]+'\n'+M[e:]
H1=M[:a0]+tile7(link)+rest7; H2=M[:a0]+tile7(pill3)+rest7
H0=M[:a0]+tile70+head('My Routines',create,16)+new+M[e:]
print('link column',34+6+18,'+ link 15 of 102; button column',34+6+18+32,'of 102; page ends',96+14+134+16+44+8+272)
idx=json.load(open('project/canvas.json')); fs=[]
for i,(k,b,f,t) in enumerate([('f1d',H1,'H1-Link-Dark','Text link: dark'),('f1l',H1,'H1-Link-Light','Text link: light'),('f1d',H2,'H2-Button-Dark','Small button: dark'),('f1l',H2,'H2-Button-Light','Small button: light'),('f1d',H0,'H3-New-User','New user, same tile')]):
    f+='.dc.html'; x=page(b,k,t,0,0); open('project/'+f,'w').write(x); fs.append(f)
    idx['boards'][f]=dict(x=i*470,y=8568,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st; assert not re.search(r'\$(?!preview)[a-z]',x); print(f,len(x))
idx['notes']['th']={"x":0,"y":8308,"text":"Balanced tile: View history as a link or a small button","kind":"title1","maxW":2270,"w":240}
idx['noteOrder'].append('th')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']),idx['noteOrder'])
