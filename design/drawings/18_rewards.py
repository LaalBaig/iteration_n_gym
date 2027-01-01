import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('17_reorder.py').read())
# FT-31: the moment of a new record, and a workout summary that starts with the best thing you did.
star=lambda n:MEDAL.replace('width="14" height="14"',f'width="{n}" height="{n}"')
CSS='<style>@keyframes pop{0%{transform:scale(0.3) rotate(-40deg);opacity:0}60%{transform:scale(1.35) rotate(8deg);opacity:1}100%{transform:none}}@keyframes rise{from{transform:translateY(16px);opacity:0}to{transform:none;opacity:1}}@media (prefers-reduced-motion:reduce){[style*="animation"]{animation:none !important}}</style>\n</helmet>'
# ---------- the moment: ticking a set that beats all earlier workouts
ANY18=ANY17
for v,n,k in EX:
    o=ex(v,n,k); a='color: {{r.mark}}; '+MID+'">'
    w=sub(o,a+(CK if k!='t' else IF('r.ck',CK)+IF('r.pl',PLAYS)),a+IF('r.cel',f'<span style="display: flex; animation: pop 600ms ease-out">{star(24)}</span>')+IF('r.calm',CK if k!='t' else IF('r.ck',CK)+IF('r.pl',PLAYS)))
    w=w.replace('color: {{r.ink}}; font-size: 20px','color: {{r.num}}; font-size: 20px'); ANY18=sub(ANY18,o,w)
REC=IF('hasRec',f'<div role="status" style="position: absolute; z-index: 1; left: 16px; right: 16px; bottom: 110px; height: 60px; border-radius: 30px; background: $raised; padding: 0 20px; display: flex; align-items: center; gap: 12px; animation: rise 300ms ease-out"><span style="display: flex; color: $gold">{star(24)}</span><span style="display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 700">{{{{recTitle}}}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{recSub}}}}</span></span></div>')
ANY18=sub(ANY18,UNDO,UNDO+REC)
J18=sub(J17,"drag: null, toast","drag: null, cel: null, toast")
J18=sub(J18,"    const done = (k, i, v) => { const sets = upd(k, i, { d: 1, v: v || s[k][i].v });","""    // the best sets of earlier workouts; a set is a record when no earlier set was at least as good (PrTracker)
    const SAVED = { a: [[80, 8]], b: [[9]], c: [[65]] };
    const isRec = (k, i, v) => !SAVED[k].concat(s[k].filter((x, j) => x.d && j !== i).map((x) => x.v)).some((b) => b.every((y, m) => y >= v[m]));
    const done = (k, i, v) => { const val = v || s[k][i].v, r = isRec(k, i, val) ? 1 : 0, first = r && !s[k].some((x) => x.r), sets = upd(k, i, { d: 1, v: val, r });
      if (first) { clearTimeout(this.timer); this.timer = setTimeout(() => this.setState({ cel: null }), 4000); }""")
J18=sub(J18,"rest: true, run: null,","rest: true, cel: first ? k + i : null, run: null,")
J18=sub(J18,"return { n: i + 1, skip:","const cel = s.cel === k + i;\n          return { n: i + 1, cel, calm: !cel, num: cel ? '$gold' : d || t || hot ? '$text' : '$sec', skip:")
J18=sub(J18,"rec: !!x.r && d,","rec: !!x.r && d && !cel,")
J18=sub(J18,"bg: d ? '$acc'","bg: cel ? '$gold' : d ? '$acc'"); J18=sub(J18,"mark: d ? '$on'","mark: cel ? '$page' : d ? '$on'")
J18=sub(J18,"      hasUndo: !!s.un,","""      hasRec: !!s.cel && !s.un, recTitle: s.cel ? 'New record: ' + say(s.cel[0], s[s.cel[0]][+s.cel[1]].v) : '', recSub: !s.cel ? '' : s.cel[0] === 'a' ? (s.a[+s.cel[1]].v[0] > 80 ? 'Your heaviest yet, ' + (s.a[+s.cel[1]].v[0] - 80) + ' kg more' : 'Your most reps at ' + s.a[+s.cel[1]].v[0] + ' kg') : s.cel[0] === 'b' ? 'Your most reps yet, ' + (s.b[+s.cel[1]].v[0] - 9) + ' more' : 'Your longest yet, ' + (s.c[+s.cel[1]].v[0] - 65) + ' sec more',
      hasUndo: !!s.un,""")
def r18(k,t,st):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'
    return sub(system(pg(ANY18,J18.replace('@S0',st).replace('@LN',ln),k,t),k),'</helmet>',CSS)
MOM="{ a: [S(1, [80, 8]), S(1, [80, 7]), S(%s, [82.5, 6]), S(0, [80, 8])], b: [S(0, [10]), S(0, [9]), S(0, [9])], now: 'a'%s }"
TRY=MOM%('0',''); NOWR=(MOM%('1',", rest: true, cel: 'a2'")).replace('S(1, [82.5, 6])','{ ...S(1, [82.5, 6]), r: 1 }')
# ---------- summary
CARD='flex: none; border-radius: 24px; background: $card; padding: 16px'
def summ(big_icon,title,sub_,cards):
    return f'''{WRAP}
<main style="position: absolute; left: 0; right: 0; top: 0; bottom: 102px; overflow-y: auto; box-sizing: border-box; padding: 56px 16px 24px; display: flex; flex-direction: column; gap: 16px">
<div style="padding-top: 16px; display: flex; flex-direction: column">{big_icon}<h1 style="margin: 0; font-size: 34px; line-height: 40px; font-weight: 800; letter-spacing: -1px">{title}</h1><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{sub_}</p></div>
{chr(10).join(cards)}
</main>
{DK}<button type="button" style="flex: 1; height: 56px; border-radius: 28px; {DARK}">Done</button></div>
</div>'''
GOLD=f'<span aria-hidden="true" style="display: flex; margin-bottom: 12px; margin-left: -4px; color: $gold; animation: pop 600ms ease-out">{star(56)}</span>'
def records(rs):
    b=''
    for i,(n,v,u,w) in enumerate(rs):
        b+=f'<div style="display: flex; flex-direction: column{"; margin-top: 12px; padding-top: 12px; background: linear-gradient($raised, $raised) 0 0 / 100% 1px no-repeat" if i else ""}"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{n}</span><span style="margin-top: 4px; display: flex; align-items: baseline; gap: 8px"><span style="font-size: 56px; line-height: 56px; font-weight: 800; letter-spacing: -2px">{v}</span><span style="font-size: 20px; line-height: 24px; font-weight: 600">{u}</span></span><span style="margin-top: 4px; font-size: 15px; line-height: 20px; font-weight: 600; color: $gold">{w}</span></div>'
    return f'<section aria-label="New records" style="{CARD}">{b}</section>'
def streak(n): return f'<p style="margin: 16px 0 0; display: flex; align-items: baseline; gap: 8px"><span style="font-size: 56px; line-height: 56px; font-weight: 800; letter-spacing: -2px">{n}</span><span style="font-size: 20px; line-height: 24px; font-weight: 600">week streak</span></p>' if isinstance(n,int) else f'<p style="margin: 16px 0 0; font-size: 17px; line-height: 22px; font-weight: 700">{n}</p>'
def week(tr,today,line1,line2,right):
    d=''.join(f'<span role="img" aria-label="{nm}, {"trained" if i in tr else "not trained"}" style="display: flex; flex-direction: column; align-items: center; gap: 4px"><span aria-hidden="true" style="font-size: 12px; line-height: 16px; font-weight: 600; color: {"$text" if i==today else "$sec"}">{nm[0]}</span><span style="width: 36px; height: 36px; border-radius: 12px; background: {"$acc" if i in tr else "$none"}; color: $on; {MID}{"; animation: pop 600ms 300ms ease-out backwards" if i==today else ""}">{CK if i in tr else ""}</span></span>' for i,nm in enumerate(['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday']))
    return f'<section aria-label="This week" style="{CARD}"><div style="display: flex; align-items: baseline; justify-content: space-between"><h2 style="{H2}">This week</h2><span style="font-size: 15px; line-height: 20px; color: $sec">{right}</span></div><div style="margin-top: 12px; display: flex; justify-content: space-between">{d}</div>{streak(line1)}<p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{line2}</p></section>'
def row(n,t,rec=False,line=True): return f'<div style="min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px{"; background: linear-gradient($raised, $raised) 0 0 / 100% 1px no-repeat" if line else ""}"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{n}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{t}</span></span>'+(f'<span role="img" aria-label="Record" style="display: flex; color: $gold">{star(20)}</span>' if rec else '')+'</div>'
def better(rs): return f'<section aria-label="Better than last time" style="{CARD}; padding-bottom: 8px"><h2 style="{H2}; margin-bottom: 4px">Better than last time</h2>'+''.join(row(n,t,line=i>0) for i,(n,t) in enumerate(rs))+'</section>'
def total(nums,rows):
    st=''.join(f'<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 20px; line-height: 26px; font-weight: 700">{a}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{b}</span></span>' for a,b in nums)
    return f'<section aria-label="Workout" style="{CARD}; padding-top: 4px; padding-bottom: 8px"><div style="display: flex; align-items: center; justify-content: space-between"><h2 style="{H2}">Workout</h2><button type="button" style="height: 44px; font-size: 15px; font-weight: 600; color: $acc">View or edit</button></div><div style="margin: 4px 0 8px; display: flex; gap: 8px">{st}</div>{"".join(row(*r) for r in rows)}</section>'
GO3=week({0,2,4},4,7,'You reached your goal of 3 days.','3 of 3 days')
GO2=week({2,4},4,6,'One more day this week makes it 7.','2 of 3 days')
GO1=week({4},4,'Start a streak','Train 3 days in a week to start it.','1 of 3 days')
NUM=lambda d,n,k:[(d,'Duration'),(n,'Sets'),(k,'Volume')]
SR=summ(GOLD,'2 new records','Friday, January 1',[records([('Bench Press','82.5','kg × 6','Your heaviest yet, 2.5 kg more'),('Pull-Ups','10','reps','Your most reps yet, 1 more')]),GO3,total(NUM('24 min','9','3,720 kg'),[('Bench Press','80 kg × 8, 7 · 82.5 kg × 6',True),('Pull-Ups','10, 9, 8 reps',True),('Plank','1:00, 1:00, 0:55')])])
SW=summ('','Weekly goal reached','Friday, January 1',[GO3,better([('Bench Press','3 more reps in total')]),total(NUM('31 min','9','3,715 kg'),[('Bench Press','80 kg × 8, 8, 7'),('Pull-Ups','9, 8, 8 reps'),('Plank','1:00, 0:55, 0:50')])])
SP=summ('','Workout done','Friday, January 1',[GO2,total(NUM('18 min','6','3,635 kg'),[('Bench Press','80 kg × 8, 7, 7'),('Pull-Ups','9, 8, 8 reps')])])
SF=summ('','First workout done','Friday, January 1',[GO1,total(NUM('22 min','6','2,320 kg'),[('Bench Press','40 kg × 10, 10, 8'),('Squat','40 kg × 10, 10, 10')])])
JS0='class Component extends DCLogic {\n  renderVals() {\n    return { noop: () => {} };\n  }\n}'
def s18(body,k,t,h=844):
    z=sub(system(pg(body,JS0,k,t),k),'</helmet>',CSS)
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
Y18=28470; H18=1180
B18=[('N16-Record-Dark','A new record: the moment',lambda t:r18('f1d',t,NOWR),844),('N16-Record-Light','A new record: light',lambda t:r18('f1l',t,NOWR),844),('N16-Record-Try','Try it: tick set 3 of Bench Press',lambda t:r18('f1d',t,TRY),844),
('N17-Records-Dark','Summary: new records',lambda t:s18(SR,'f1d',t,H18),H18),('N17-Records-Light','Summary: light',lambda t:s18(SR,'f1l',t,H18),H18),('N17-Week-Dark','Summary: weekly goal reached',lambda t:s18(SW,'f1d',t),844),('N17-Plain-Dark','Summary: a normal day',lambda t:s18(SP,'f1d',t),844),('N17-First-Dark','Summary: first workout',lambda t:s18(SF,'f1d',t),844)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,mk,h) in enumerate(B18):
    z=mk(t); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@(?!keyframes|media)[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y18,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb8']={"x":0,"y":Y18-260,"text":'Rewards: a new record, and the workout summary',"kind":"title1","maxW":3680,"w":240}; idx['noteOrder'].append('tb8')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
