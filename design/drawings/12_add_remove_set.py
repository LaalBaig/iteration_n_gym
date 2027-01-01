import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('11_exercise_page.py').read())
# Active workout: "Add set" is a filled button, and a set can be removed again (the app can do this, rows N3 and N9 could not).
def sub(x,a,b,n=1):
    assert x.count(a)==n,(a[:90],x.count(a)); return x.replace(a,b)
MINUS=i2('<path d="M6 12h12"></path>',20,2.5)
ADDB=lambda fn:f'<button type="button" onClick="{{{{{fn}}}}}" style="flex: 1; height: 44px; border-radius: 22px; background: $raised; display: flex; align-items: center; justify-content: center; gap: 4px; font-size: 15px; font-weight: 700">{PLUS}Add set</button>'
def opn2(v,name):
    x=opn(v,name); i=x.index(f'<button type="button" onClick="{{{{{v}.add}}}}"')
    x=x[:i]+f'''<div style="padding: 8px 16px 16px; display: flex; gap: 8px"><button type="button" onClick="{{{{{v}.less}}}}" aria-label="Remove the last set of {name}" aria-disabled="{{{{{v}.noLess}}}}" style="width: 44px; height: 44px; border-radius: 22px; background: {{{{{v}.lessBg}}}}; color: {{{{{v}.lessInk}}}}; display: flex; align-items: center; justify-content: center">{MINUS}</button>{ADDB(v+'.add')}</div></section>'''
    x=sub(x,'<div style="display: grid; grid-template-columns: 32px minmax(0, 1fr) 72px 64px 44px;','<div style="position: relative; overflow: hidden"><div style="transform: translateX({{r.shift}}); display: grid; grid-template-columns: 32px minmax(0, 1fr) 72px 64px 44px;')
    x=sub(x,'<span style="font-size: 17px; font-weight: 700; color: {{r.ink}}">{{r.n}}</span>','<button type="button" onClick="{{r.open}}" aria-label="Set {{r.n}}, show remove" aria-expanded="{{r.sw}}" style="width: 44px; height: 44px; margin-left: -12px; font-size: 17px; font-weight: 700; color: {{r.ink}}">{{r.n}}</button>')
    return sub(x,'</div></sc-for>','</div><sc-if value="{{r.sw}}" hint-placeholder-val="{{ false }}"><button type="button" onClick="{{r.del}}" aria-label="Remove set {{r.n}}" style="position: absolute; right: 12px; top: 8px; width: 88px; height: 44px; border-radius: 22px; background: $red; color: $page; font-size: 15px; font-weight: 700">Remove</button></sc-if></div></sc-for>')
UNDO='''<sc-if value="{{hasUndo}}" hint-placeholder-val="{{ false }}"><div role="status" style="position: absolute; z-index: 1; left: 16px; right: 16px; bottom: 110px; height: 52px; border-radius: 26px; background: $raised; padding: 0 4px 0 20px; display: flex; align-items: center; justify-content: space-between; font-size: 15px; font-weight: 600"><span>{{undoText}}</span><button type="button" onClick="{{undo}}" style="height: 44px; padding: 0 16px; font-size: 15px; font-weight: 700; color: $acc">Undo</button></div></sc-if>'''
TWO2=TWO
for v,n in(('a','Bench Press'),('b','Barbell Row')): TWO2=sub(TWO2,opn(v,n),opn2(v,n))
TWO2=sub(TWO2,'\n</main>','\n</main>\n'+UNDO)
J2=sub(JST,"this.state = { now: 'a', rest: false, show: {}, a: [1, 1, 0, 0], b: [1, 0, 0] };","this.state = { now: 'a', rest: false, show: {}, a: @A, b: [1, 0, 0], sw: @W, un: @U };")
J2=sub(J2,"this.setState({ [k]: sets, now: go, rest: done });\n    };","""this.setState({ [k]: sets, now: go, rest: done, sw: null, un: null });
    };
    const del = (k, i) => () => {
      if (s[k].length < 2) return;
      const sets = s[k].filter((d, j) => j !== i), st = { ...s, [k]: sets }, here = next(s.now, st) >= 0;
      this.setState({ [k]: sets, sw: null, now: here ? s.now : other[s.now], un: { k, sets: s[k], n: i + 1, now: s.now } });
    };""")
J2=sub(J2,"add: () => this.setState({ [k]: [...s[k], 0] }),","add: () => this.setState({ [k]: [...s[k], 0], sw: null, un: null }), less: can ? del(k, s[k].length - 1) : () => {}, noLess: !can, lessBg: can ? '$raised' : '$none', lessInk: can ? '$text' : '$line',")
J2=sub(J2,"show = !!s.show[k];","show = !!s.show[k], can = s[k].length > 1 && !s[k][s[k].length - 1];")
J2=sub(J2,"return { n: i + 1, done: !!d,","const sw = s.sw === k + i;\n          return { n: i + 1, sw, shift: sw ? '-96px' : '0px', open: () => this.setState({ sw: sw || s[k].length < 2 ? null : k + i }), del: del(k, i), done: !!d,")
J2=sub(J2,"      ready: !s.rest,","      hasUndo: !!s.un, undoText: s.un ? INFO[s.un.k][0] + ': set ' + s.un.n + ' removed' : '', undo: () => this.setState({ [s.un.k]: s.un.sets, now: s.un.now, un: null }),\n      ready: !s.rest,")
def act(k,t,a='[1, 1, 0, 0]',w='null',u='null',wide=False):
    j=J2.replace('@A',a).replace('@W',w).replace('@U',u); b=TWO2
    if wide:   # only to compare: the cards go to the screen edges
        b=sub(b,'padding: 4px 16px 24px','padding: 4px 0 24px'); i=b.index('<main'); e=b.index('</main>'); m=FOOT.join(re.sub(r'border-radius: (16|24)px;? ?','',q) for q in b[i:e].split(FOOT))
        b=b[:i]+sub(m,FOOT,f'<div style="padding: 0 16px; display: flex; flex-direction: column; gap: 8px">{FOOT}</div>')+b[e:]
    return system(pg(b,j,k,t),k)
LOGOLD=f'<button type="button" onClick="{{{{addSet}}}}" style="height: 52px; display: flex; align-items: center; justify-content: center; gap: 4px; font-size: 15px; font-weight: 600">{PLUS}Add set</button>'
LOGS=sub(LOGS,LOGOLD.replace('{{','{{'),f'<div style="display: flex; margin-top: 8px">{ADDB("addSet")}</div>')
LOGS=sub(LOGS,'<div style="margin-top: 8px; display: flex; gap: 8px">','<div style="margin-top: 16px; display: flex; gap: 8px">')
Y12=19850
B12=[('N10-Sets-Dark','Recommended: dark',lambda t:act('f1d',t)),('N10-Sets-Light','Recommended: light',lambda t:act('f1l',t)),
('N10-Remove-One-Dark','Swipe a row, or tap its number',lambda t:act('f1d',t,w="'a2'")),('N10-Undo-Dark','After a set is removed',lambda t:act('f1d',t,a='[1, 1, 0]',u="{ k: 'a', sets: [1, 1, 0, 0], n: 3, now: 'a' }")),
('N10-Log-Sets-Dark','Exercise page: log sets',lambda t:pge(XB,'f1d',t,log=True)),('N10-Full-Width-Dark','To compare: full width, not recommended',lambda t:act('f1d',t,wide=True))]
idx=json.load(open('project/canvas.json'))
for i,(f,t,mk) in enumerate(B12):
    z=mk(t); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y12,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb2']={"x":0,"y":Y12-260,"text":'Active workout: add and remove a set',"kind":"title1","maxW":2740,"w":240}; idx['noteOrder'].append('tb2')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
for k in('f1d','f1l'): t=T[k]; print(k,'Add set text',C(t['text'],t['raised']),'fill/card',C(t['raised'],t['card']),'Remove',C(t['page'],t['red']),'Undo',C(t['acc'],t['raised']))
