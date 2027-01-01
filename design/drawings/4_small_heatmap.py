import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('3_heatmap_start.py').read())
N=9; g=''
for i,w in enumerate(wk[-N:]):
    for j,c in enumerate(w):
        d=first+D.timedelta(days=7*(W-N+i)+j)
        if d>today: continue
        ring=' stroke="$text" stroke-width="1.5"' if d==today else ''
        g+=f'<rect x="{i*15}" y="{j*15}" width="12" height="12" rx="3" fill="{["$raised","$heata","$heatb","$heatc"][int(c)]}"{ring}></rect>'
hm=f'<svg width="133" height="102" viewBox="0 0 133 102" role="img" aria-label="Days trained in the last {N} weeks. Stronger colour means more sets." style="display: block; flex: none">{g}</svg>'
seg=''.join(f'<span style="flex: 1; height: 6px; border-radius: 3px; background: {"$acc" if i<s else "$raised"}"></span>' for i in range(8))
rew={'medal':f'<span aria-hidden="true" style="margin-top: 10px; display: flex; gap: 3px">{seg}</span><span style="margin-top: 6px; display: flex; align-items: center; gap: 6px; font-size: 14px; line-height: 18px; font-weight: 600">{MEDAL}Medal at 8 weeks</span>',
'records':f'<span style="margin-top: 10px; height: 30px; box-sizing: border-box; padding-top: 11px; border-top: 1px solid $line; display: flex; align-items: center; gap: 6px; font-size: 14px; line-height: 18px; font-weight: 700; color: $gold">{MEDAL}3 records this month</span>'}
def tile(r): return f'''<section aria-label="Training streak" style="margin-top: 14px; border-radius: 16px; background: $card; padding: 14px 16px; display: flex; align-items: center; justify-content: space-between">
{hm}
<div style="width: 165px; display: flex; flex-direction: column"><span style="display: flex; align-items: baseline; gap: 6px"><span style="font-size: 40px; line-height: 40px; font-weight: 700; letter-spacing: -1px">{s}</span><span style="font-size: 17px; line-height: 22px; font-weight: 700">week streak</span></span><span style="margin-top: 4px; font-size: 14px; line-height: 18px; color: $sec">2 of {GOAL} days this week</span>{rew[r]}</div>
</section>'''
print('content ends',56+40+14+28+102+16+44+8+272+14+64,'dock starts 684')
idx=json.load(open('project/canvas.json'))
for i,(k,r,f,t) in enumerate([('s1d','medal','R1-Medal-Dark','Next medal: dark'),('s1l','medal','R1-Medal-Light','Next medal: light'),('s1d','records','R2-Records-Dark','Records this month: dark'),('s1l','records','R2-Records-Light','Records this month: light')]):
    f+='.dc.html'; x=page(M[:a0]+tile(r)+M[a1:],k,t,0,0); open('project/'+f,'w').write(x)
    idx['boards'][f]=dict(x=i*470,y=4896,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st; assert not re.search(r'\$(?!preview)[a-z]',x); print(f,len(x))
idx['notes']['tr']={"x":0,"y":4636,"text":"Small heatmap with a streak and a reward","kind":"title1","maxW":1800}
json.dump(idx,open('project/canvas.json','w'),indent=1); print(len(idx['boards']),list(idx['notes']))
