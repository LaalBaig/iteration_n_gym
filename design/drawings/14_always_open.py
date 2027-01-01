import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('13_keep_sets_and_notes.py').read())
# Active workout: no exercise is ever closed or made smaller. All sets of all exercises are on the page.
def opn4(v,name):
    x=opn3(v,name)
    i=x.index(f'<button type="button" onClick="{{{{{v}.toggle}}}}" aria-label="Close'); x=x[:i]+x[x.index('</button>',i)+9:]
    i=x.index(f'<sc-if value="{{{{{v}.closed}}}}"'); x=x[:i]+x[x.index('</sc-if>',i)+8:]
    x=sub(x,f'<sc-if value="{{{{{v}.open}}}}" hint-placeholder-val="{{{{ true }}}}">',''); k=x.rindex('</sc-if>'); return x[:k]+x[k+8:]
NAMES=[('a','Bench Press'),('b','Barbell Row'),('c','Incline Press'),('d','Triceps Pushdown')]
i=TWO3.index(opn3('a','Bench Press')); j=TWO3.index(FOOT,i)
TWO4=TWO3[:i]+'\n'.join(opn4(v,n) for v,n in NAMES)+TWO3[j:]
J4=sub(J3,"b: [1, 0, 0], sw","b: [1, 0, 0], c: [0, 0, 0], d: [0, 0, 0], sw"); J4=sub(J4,", closed: @C","")
J4=sub(J4,"['67.5 × 9', '67.5 × 9', '67.5 × 8']] };","['67.5 × 9', '67.5 × 9', '67.5 × 8']], c: ['Incline Press', '60', '10', ['57.5 × 10', '57.5 × 10', '57.5 × 9']], d: ['Triceps Pushdown', '25', '12', ['25 × 12', '25 × 11', '25 × 10']] };")
J4=sub(J4,"    const other = { a: 'b', b: 'a' };\n","    const ALL = ['a', 'b', 'c', 'd'];\n")
J4=sub(J4,"    const tick = (k, i)","    // the other exercise that is in progress, then this one, then the next one in the list\n    const after = (k, st) => ALL.find((j) => j !== k && st[j].includes(1) && next(j, st) >= 0) || (next(k, st) >= 0 ? k : ALL.find((j) => next(j, st) >= 0) || k);\n    const tick = (k, i)")
i=J4.index("const go = done &&"); j=J4.index("\n",i); J4=J4[:i]+"const go = done ? after(k, st) : k;"+J4[j:]
J4=sub(J4,"now: here ? s.now : other[s.now]","now: here ? s.now : after(s.now, st)")
i=J4.index("open: !s.closed[k]"); j=J4.index("own: !!s.notes",i); J4=J4[:i]+J4[j:]
J4=sub(J4,"b: 'Use straps next time' }","b: 'Use straps next time', c: 'Bench at 30 degrees', d: 'Rope, not bar' }")
J4=sub(J4,"n = s.a.concat(s.b).filter(Boolean).length","n = ALL.reduce((t, j) => t + s[j].filter(Boolean).length, 0), kg = ALL.reduce((t, j) => t + s[j].filter(Boolean).length * INFO[j][1] * INFO[j][2], 0)")
J4=sub(J4,"(s.a.filter(Boolean).length * 640 + s.b.filter(Boolean).length * 630).toLocaleString","kg.toLocaleString")
J4=sub(J4,"a: card('a'), b: card('b'),","a: card('a'), b: card('b'), c: card('c'), d: card('d'),")
J4=sub(J4,"'Next exercise' : INFO","'All sets done' : INFO"); J4=sub(J4,"? 'Dips' :","? 'Finish workout' :")
def act4(k,t,h=844):
    j=J4.replace('@A','[1, 1, 0, 0]').replace('@W','null').replace('@U','null').replace('@N','{}').replace('@S','null'); z=system(pg(TWO4,j,k,t),k)
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
Y14=22230; H14=1790
B14=[('N12-Open-Dark','All exercises open: dark (scrolls)','f1d',844),('N12-Open-Light','All exercises open: light (scrolls)','f1l',844),('N12-Full-Dark','Full page: dark','f1d',H14),('N12-Full-Light','Full page: light','f1l',H14)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,h) in enumerate(B14):
    z=act4(k,t,h); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y14,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb4']={"x":0,"y":Y14-260,"text":'Active workout: exercises always stay open',"kind":"title1","maxW":1800,"w":240}; idx['noteOrder'].append('tb4')
for b in idx['boards'].values():
    if b.get('is_interactive') is False: del b['is_interactive']
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
