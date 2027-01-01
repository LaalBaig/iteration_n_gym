import io,contextlib,datetime as D
with contextlib.redirect_stdout(io.StringIO()): exec(open('2_colours.py').read())
T['s1d']=dict(O['1d'],heata='#4B4390',heatb='#7A6DCB',heatc='#A99CFF',green='#4ADE80')
T['s1l']=dict(O['1l'],heata='#BDB4F0',heatb='#8072DC',heatc='#4C3BC9',green='#15803D')
W=19; first=D.date(2026,8,24); today=D.date(2027,1,1); GOAL=3
# sets-per-day level 0-3 for Mon..Sun, one string per week
wk=['1010000','0200000','2010100','0100020','0000000','1020000','0201030','2000100','0102000','3010200','0100000','0020100',
    '2010300','0203010','3020100','1020030','2030100','0302010','2300000']
assert len(wk)==W
met=[sum(c!='0' for c in w)>=GOAL for w in wk]; s=0
for m in reversed(met[:-1]):
    if not m: break
    s+=1
print('streak',s,'this week',sum(c!='0' for c in wk[-1]))
assert s==6 and first+D.timedelta(weeks=W-1)==D.date(2026,12,28)
X0,Y0,P_,C_=28,20,15,12
g=''
for i,w in enumerate(wk):
    for j,c in enumerate(w):
        d=first+D.timedelta(days=7*i+j)
        if d>today: continue
        f=['$raised','$heata','$heatb','$heatc'][int(c)]
        ring=f' stroke="$text" stroke-width="1.5"' if d==today else ''
        g+=f'<rect x="{X0+i*P_}" y="{Y0+j*P_}" width="{C_}" height="{C_}" rx="3" fill="{f}"{ring}></rect>'
seen=set()
for i in range(W):
    d=first+D.timedelta(weeks=i)
    if d.day<=7 and d.month not in seen:
        seen.add(d.month); g+=f'<text x="{X0+i*P_}" y="11" font-size="12" font-weight="500" fill="$sec">{d:%b}</text>'
for j,n in ((0,'M'),(2,'W'),(4,'F')): g+=f'<text x="0" y="{Y0+j*P_+10}" font-size="12" font-weight="500" fill="$sec">{n}</text>'
a=W-1-s; g+=f'<rect x="{X0+a*P_}" y="{Y0+7*P_+3}" width="{s*P_-3}" height="4" rx="2" fill="$text"></rect>'
SH=Y0+7*P_+8
heat=f'''<section aria-label="Training streak" style="margin-top: 14px; border-radius: 16px; background: $card; padding: 14px 16px; display: flex; flex-direction: column; gap: 10px">
<div style="display: flex; align-items: baseline; justify-content: space-between"><span style="font-size: 20px; line-height: 26px; font-weight: 700">{s} week streak</span><span style="font-size: 14px; line-height: 18px; font-weight: 500; color: $sec">2 of {GOAL} days this week</span></div>
<svg width="318" height="{SH}" viewBox="0 0 318 {SH}" role="img" aria-label="Days trained in the last {W} weeks. Stronger colour means more sets. The line marks the {s} weeks of the streak." style="display: block; font-family: 'DM Sans', system-ui, sans-serif">{g}</svg>
</section>'''
a0=M.index('<section aria-label="This week"'); a1=M.index('</section>',a0)+10
S=M[:a0]+heat+M[a1:]
i=S.index('<li style',0); k=[m.start() for m in re.finditer(r'<li style="display: flex; align-items: center; height: 68px',S)]
S=S[:k[3]]+S[S.index('</ul>',k[3]):]          # three routines
def blk(src,name): x=src.index(f'<sc-if value="{{{{{name}}}}}"'); return x,src.index('</sc-if>',x)+8
idle=A[slice(*blk(A,'idle'))].replace('$acc','$dock').replace('$on','$dockon').replace('margin-top: 20px','margin-top: 14px')
run=A[slice(*blk(A,'running'))].replace('background: $acc; color: $on','background: $dock; color: $dockon').replace('margin-top: 20px','margin-top: 14px')
S2=S
for n in('idle','running'):
    x,y=blk(S2,n); S2=S2[:x]+S2[y:]
S2=S2.replace(heat,heat+'\n'+idle+'\n'+run)
top=56+40+14+28+26+10+SH; rest=16+44+8+204+14+64
print('bottom version ends',top+rest,'(dock starts 684); top version ends',top+rest+70,'running',top+rest+86,'(tabs start 760)')
idx=json.load(open('project/canvas.json')); new=[]
for i,(k,f,t,b) in enumerate([('s1d','S1-Bottom-Dark','Start at the bottom: dark',S),('s1l','S1-Bottom-Light','Start at the bottom: light',S),('s1d','S2-Top-Dark','Start at the top: dark',S2),('s1l','S2-Top-Light','Start at the top: light',S2)]):
    f+='.dc.html'; x=page(b,k,t,0,0); open('project/'+f,'w').write(x); new.append(f)
    idx['boards'][f]=dict(x=i*470,y=3672,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st; assert not re.search(r'\$(?!preview)[a-z]',x)
    print(f,len(x))
for k in('s1d','s1l'): t=T[k]; print(k,'steps',[C(t[a],t[b]) for a,b in(('raised','card'),('heata','raised'),('heatb','heata'),('heatc','heatb'))])
idx['notes']['ts']={"x":0,"y":3412,"text":"Heatmap and weekly streak, with two places for Start","kind":"title1","maxW":1800}
json.dump(idx,open('project/canvas.json','w'),indent=1)
