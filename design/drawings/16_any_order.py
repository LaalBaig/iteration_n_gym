import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('15_all_states.py').read())
# Active workout in any order: no button that guesses the next set. The tick in the row logs it. The bar is for rest and for a jump to an exercise.
LISTI=i2('<path d="M9 6h11M9 12h11M9 18h11M4.500 6h.01M4.500 12h.01M4.500 18h.01"></path>',22)
QUIET='height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700'
RB2=sub(RB,RB[RB.index('<span style="position: relative; flex: 1;'):RB.index('<button')],'<span style="position: relative; flex: 1; display: flex; flex-direction: column"><span style="font-size: 20px; line-height: 24px; font-weight: 800; font-variant-numeric: tabular-nums">1:12</span><span style="font-size: 12px; line-height: 16px; font-weight: 600">Rest</span></span>\n')
RB2=sub(RB2,'>Skip rest</button>',' aria-label="Skip rest">Skip</button>')
STOPB=big('{{bigLabel}}','{{bigSub}}','onClick="{{complete}}"')
BAR=f'''{DK}{IF('idle',f'<div style="flex: 1; display: flex; gap: 8px">{B("openList","Exercises",QUIET+"; flex: 1; gap: 8px; "+MID,LISTI+"Exercises")}{B("startRest","Start rest timer",QUIET+"; flex: 1; gap: 8px; "+MID,CLOCK+"Rest")}</div>')}{IF('busy',f'<div style="flex: 1; display: flex; gap: 8px">{B("openList","Exercises","width: 56px; height: 56px; flex: none; border-radius: 28px; background: $raised; "+MID,LISTI)}{IF("resting",RB2)}{IF("running",STOPB)}</div>')}</div>'''
LIST=sheet('listOpen','closeList','Exercises',f'''<h2 style="{H2}; margin-bottom: 8px">Exercises</h2><sc-for list="{{{{list}}}}" as="e" hint-placeholder-count="3">{B('e.go','Go to {{e.name}}','width: 100%; height: 60px; display: flex; align-items: center; gap: 8px; text-align: left; background: {{e.line}}','<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{{e.name}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{e.sub}}</span></span>'+IF('e.all',f'<span style="display: flex; color: $acc">{CK}</span>'))}</sc-for><button type="button" style="margin-top: 16px; height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700; {MID}; gap: 4px">{PLUS}Add exercise</button>''')
i=ALL_.index(DK); j=ALL_.index(SAVE); ANY=ALL_[:i]+BAR+'\n'+ALL_[j:]; k=ANY.rindex('</div>'); ANY=ANY[:k]+LIST+'\n'+ANY[k:]
JANY=JALL
JANY=sub(JANY,"const hot = i === cur && s.now === k, d","const hot = i === cur, d")
JANY=sub(JANY,"cur = next(k, s), end","cur = L.findIndex((x) => !x.d && !x.t && !x.s), end")
JANY=sub(JANY,"save: false, toast","save: false, list: false, toast")
JANY=sub(JANY,"ready: !s.rest, resting: s.rest,","""idle: !s.rest && !running, busy: s.rest || running, running, resting: s.rest && !running,
      listOpen: s.list, openList: () => put({ list: true }), closeList: () => put({ list: false }),
      list: ALL.map((j, x) => { const n = s[j].filter((y) => y.d || y.t).length, all = n === s[j].length; return { name: INFO[j][0], all, line: x ? '@LN' : 'transparent', sub: all ? sets(n) + ' done' : n ? n + ' of ' + sets(s[j].length) + ' done' : sets(s[j].length) + ' planned',
        go: (ev) => { let el = ev && ev.currentTarget; while (el && !(el.querySelector && el.querySelector('main'))) el = el.parentElement; const m = el && el.querySelector('main'), c = m && [...m.children].find((y) => y.getAttribute('aria-label') === INFO[j][0]); if (c) m.scrollTop = c.offsetTop - 4; put({ list: false }); } }; }),""")
# the stop button always belongs to the set that runs
JANY=sub(JANY,"const k = s.now, i = next(k, s),","const k = s.run ? s.run[0] : s.now, i = s.run ? +s.run[1] : next(k, s),")
def anyp(k,t,st='{}',h=844):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'
    z=system(pg(ANY,JANY.replace('@S0',st).replace('@LN',ln),k,t),k)
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
# a workout out of order: the first exercise is not started yet
OUT="{ a: [S(0, [80, 8]), S(0, [80, 8]), S(0, [80, 8])], b: [{ ...S(1, [9]), r: 1 }, S(1, [9]), S(0, [9])], c: [S(1, [60]), S(0, [60]), S(0, [60])], now: 'c' }"
Y16=26050
B16=[('N14-Any-Order-Dark','Try it: any order, no guess','f1d',OUT),('N14-Any-Order-Light','Any order: light','f1l',OUT),('N14-List-Dark','Exercises: jump to any one','f1d',OUT[:-2]+", list: true }"),('N14-Rest-Dark','Resting: you can still jump','f1d',OUT[:-2]+", rest: true }"),('N14-Timed-Dark','Timed set running','f1d',RUN%", run: 'c1'")]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st) in enumerate(B16):
    z=anyp(k,t,st); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y16,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb6']={"x":0,"y":Y16-260,"text":'Active workout: train in any order',"kind":"title1","maxW":2270,"w":240}; idx['noteOrder'].append('tb6')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
