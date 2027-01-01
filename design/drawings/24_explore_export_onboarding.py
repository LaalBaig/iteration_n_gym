import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('23_profile.py').read())
# Explore routines (the app's own ready-made routines), export, and onboarding. app_icon.json is the app's icon without background, cut to its edges.
ICON=json.load(open('app_icon.json')); INFO={c[0]:c for c in CATA}
# The app's routines use 15 names that are not in its exercise list ("Bench Press (Barbell)"). Here each one has the name from the list.
BP,BR,SP,SQ,LP,BC,TX,RD,CR='Bench Press','Barbell Row','Dumbbell Shoulder Press','Squat','Lat Pulldown','Bicep Curls','Tricep Extensions','Romanian Deadlift','Calf Raise'
READY=[['Full body','One workout for the whole body. A good start.',[['Full Body Beginner','A great starting point for beginners to build foundational strength.',[(SQ,3,10),(BP,3,10),(BR,3,10),(SP,3,10)]]]],
['Push, pull, legs','Three workouts. Do them in turn.',[['Push Day','Chest, shoulders and triceps.',[(BP,3,8),('Incline Dumbbell Press',3,10),(SP,3,10),('Lateral Raise',3,15),(TX,3,12)]],['Pull Day','Back and biceps.',[('Deadlift',3,5),(LP,3,10),('Seated Cable Row',3,10),(BC,3,12),('Hammer Curls',3,12)]],['Leg Day','Quads, hamstrings and calves.',[(SQ,3,8),('Leg Press',3,10),(RD,3,10),('Leg Extension',3,12),(CR,4,15)]]]],
['Upper and lower body','Two workouts. Do them in turn.',[['Upper Body Focus','All major muscle groups of the upper body.',[(BP,3,8),(BR,3,8),(SP,3,10),(LP,3,10),(BC,3,12),(TX,3,12)]],['Lower Body Focus','Leg strength and development.',[(SQ,4,8),(RD,3,10),('Walking Lunges',3,12),('Leg Curl',3,12),(CR,3,15)]]]]]
RDATA=[dict(t=t,d=d,r=[dict(n=n,d=e,x=[[a,INFO[a][2],f'{s} × {r}'] for a,s,r in L],sub=f'{len(L)} exercises · '+', '.join(dict.fromkeys(INFO[a][1] for a,_,_ in L))) for n,e,L in R]) for t,d,R in READY]
CK16=CK
RROW=f'''<div style="display: flex; align-items: center; gap: 8px; background: {{{{r.line}}}}">{B('r.open','{{r.n}}, {{r.sub}}, see the exercises','flex: 1; min-width: 0; min-height: 68px; box-sizing: border-box; padding: 12px 0; text-align: left',f'<span style="display: block; font-size: 17px; line-height: 22px; font-weight: 600">{{{{r.n}}}}</span><span style="display: block; {SM}">{{{{r.sub}}}}</span>')}{IF('r.free',B('r.add','Add {{r.n}} to your routines','flex: none; height: 44px; padding: 0 16px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700','Add'))}{IF('r.done',f'<span style="flex: none; height: 44px; display: flex; align-items: center; gap: 4px; font-size: 15px; font-weight: 600; color: $sec"><span style="display: flex; color: $acc">{CK}</span>Added</span>')}</div>'''
EXPL=f'''{WRAP}{bar(B('noop','Back to the Workout tab',IB,BACK),'')}
<main style="{SCR}"><div style="flex: none"><h1 style="{H1}">Explore routines</h1><p style="margin: 4px 0 0; {SECT}">Add one to your routines. You can change everything in it later.</p></div>
<sc-for list="{{{{gs}}}}" as="g" hint-placeholder-count="3"><section aria-label="{{{{g.t}}}}" style="flex: none; margin-top: 8px"><div style="display: flex; align-items: center; gap: 8px; margin-bottom: 12px"><div style="flex: 1"><h2 style="{H2}">{{{{g.t}}}}</h2><p style="margin: 0; {SECT}">{{{{g.d}}}}</p></div>{IF('g.many',B('g.all','{{g.allText}}: {{g.t}}','flex: none; height: 44px; font-size: 15px; font-weight: 600; color: $acc','{{g.allText}}'))}</div><div style="{CARD4}"><sc-for list="{{{{g.rows}}}}" as="r" hint-placeholder-count="2">{RROW}</sc-for></div></section></sc-for>
</main>{TOAST4.replace('@TB','34px')}
{sheet('open','close','{{on}}',f'<h2 style="{H2}">{{{{on}}}}</h2><p style="margin: 4px 0 8px; {SECT}">{{{{od}}}}</p><sc-for list="{{{{ox}}}}" as="x" hint-placeholder-count="5"><div style="min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px; background: {{{{x.line}}}}"><span style="flex: 1; min-width: 0"><span style="display: block; font-size: 17px; line-height: 22px; font-weight: 600">{{{{x.n}}}}</span><span style="display: block; {SM}">{{{{x.m}}}}</span></span><span style="flex: none; font-size: 15px; line-height: 20px; color: $sec">{{{{x.s}}}}</span></div></sc-for><p style="margin: 8px 0 24px; {SM}">Sets × reps. You choose the weights when you train.</p>{B("addOpen","{{addText}}","height: 56px; border-radius: 28px; "+DARK,"{{addText}}")}')}
</div>'''
JE='''class Component extends DCLogic {
  constructor(props) { super(props); this.state = { mine: [], open: '', msg: '', undo: null, ...@S0 }; }
  renderVals() {
    const s = this.state, G = @READY, put = (o) => this.setState({ msg: '', undo: null, ...o }), all = G.flatMap((g) => g.r), o = all.find((r) => r.n === s.open);
    const add = (L) => put({ open: '', mine: s.mine.concat(L), undo: s.mine, msg: L.length === 1 ? L[0] + ' added to your routines' : L.length + ' routines added' });
    return {
      noop: () => {}, close: () => put({ open: '' }),
      gs: G.map((g) => { const left = g.r.map((r) => r.n).filter((n) => !s.mine.includes(n)); return { t: g.t, d: g.d, many: g.r.length > 1 && left.length > 1, left: left.length, allText: left.length === 2 && g.r.length === 2 ? 'Add both' : 'Add all ' + left.length, all: () => add(left), rows: g.r.map((r, i) => ({ n: r.n, sub: r.sub, line: i ? '@LN' : 'transparent', free: !s.mine.includes(r.n), done: s.mine.includes(r.n), open: () => put({ open: r.n }), add: () => add([r.n]) })) }; }),
      open: !!o, on: o ? o.n : '', od: o ? o.d : '', ox: o ? o.x.map((x, i) => ({ n: x[0], m: x[1], s: x[2], line: i ? '@LN' : 'transparent' })) : [], addText: o && s.mine.includes(o.n) ? 'Add it again' : 'Add to your routines', addOpen: () => add([s.open]),
      hasMsg: !!s.msg, msg: s.msg, hasUndo: !!s.undo, undo: () => put({ mine: s.undo })
    };
  }
}'''

# ---------- Export
cnt={}
for x in LOG: cnt[x['n']]=cnt.get(x['n'],0)+1
cnt['Bicep Curls']+=2; EXS=[[n,cnt[n]] for n in sorted(cnt)]
def choices(h,l,holes): return f'<section aria-label="{l}" style="flex: none; margin-top: 8px"><h2 style="{H2}; margin-bottom: 12px">{l}</h2><div style="{CARD4}"><sc-for list="{{{{{h}}}}}" as="o" hint-placeholder-count="2">{TYR}</sc-for></div></section>'
SHARE=i2('<path d="M12 15V4M8 7.500L12 3.500l4 4M6 11H5v9h14v-9h-1"></path>',22)
EXPO=f'''{WRAP}{bar(B('noop','Back to Profile',IB,BACK),'')}
<main style="{SCR.replace('bottom: 0','bottom: 102px').replace('0 16px 34px','0 16px 24px')}"><div style="flex: none"><h1 style="{H1}">Export</h1><p style="margin: 4px 0 0; {SECT}">Get your workouts as a file, to keep or to open in another app.</p></div>
{choices('what','What to export','')}{choices('how','File','')}
<p style="flex: none; margin: -8px 0 0; {SM}">{{{{note}}}} The app cannot read the file back in.</p></main>
{DK}{B('go','{{goText}}','flex: 1; height: 56px; border-radius: 28px; '+DARK+f'; {MID}; gap: 8px',IF('ready',SHARE)+'{{goText}}')}</div>
{sheet('pick','closePick','Which exercise?',f'<h2 style="{H2}; margin-bottom: 12px">Which exercise?</h2><div style="flex: none; border-radius: 12px; background: $raised; display: flex; align-items: center; height: 44px; padding-left: 12px">{B("find","Search your exercises","flex: 1; height: 44px; display: flex; align-items: center; gap: 8px; font-size: 17px; text-align: left; color: {{qInk}}",f"""<span style="display: flex; color: $sec">{SRCH}</span>{{{{qText}}}}""")}{IF("hasQ",B("clearQ","Clear search",IB+"; color: $sec",X22))}</div><div style="height: 468px; margin-top: 8px; overflow-y: auto"><sc-for list="{{{{exs}}}}" as="x" hint-placeholder-count="8">{B("x.pick","{{x.n}}, {{x.c}}","width: 100%; min-height: 52px; display: flex; align-items: center; gap: 8px; text-align: left; background: {{x.line}}",f"""<span style="flex: 1; font-size: 17px; line-height: 22px; font-weight: 600">{{{{x.n}}}}</span><span style="{SM}">{{{{x.c}}}}</span><span style="width: 20px; display: flex; color: $acc">{IF("x.on",CK)}</span>""",chr(32)+"aria-pressed="+chr(34)+"{{x.on}}"+chr(34))}</sc-for></div>')}
{sheet('shared','closeShare','Share',f'<h2 style="{H2}; overflow-wrap: anywhere">{{{{file}}}}</h2><p style="margin: 4px 0 24px; {SECT}">Here the iPhone shows its own share sheet: AirDrop, Mail, Save to Files and other apps.</p>{B("closeShare","Close",BTN2,"Close")}')}
</div>'''
JO='''class Component extends DCLogic {
  constructor(props) { super(props); this.state = { ex: '', csv: true, pick: false, q: '', busy: false, shared: false, ...@S0 }; }
  renderVals() {
    const s = this.state, put = (o) => this.setState(o), X = @EXS, n = (X.find((x) => x[0] === s.ex) || [])[1], opt = (t, u, on, i, pick) => ({ t, u, on, ink: '$text', line: i ? '@LN' : 'transparent', pick });
    return {
      noop: () => {},
      what: [opt('All workouts', '@NW workouts since @SINCE', !s.ex, 0, () => put({ ex: '' })), opt('One exercise', s.ex ? s.ex + ' · ' + n + ' sets' : 'Choose which one', !!s.ex, 1, () => put({ pick: true, q: '' }))],
      how: [opt('Spreadsheet (CSV)', 'For Excel, Numbers and Google Sheets', s.csv, 0, () => put({ csv: true })), opt('Data (JSON)', 'For other apps and your own scripts', !s.csv, 1, () => put({ csv: false }))],
      note: s.csv ? 'One line for each set, with the date, the exercise, weight, reps, time and notes.' : 'Each workout with its exercises, sets and notes.',
      ready: !s.busy, goText: s.busy ? 'Preparing your file…' : s.ex ? 'Export ' + n + ' sets' : 'Export @NW workouts', go: () => { if (s.busy) return; put({ busy: true }); setTimeout(() => this.setState({ busy: false, shared: true }), 900); },
      pick: s.pick, closePick: () => put({ pick: false }), qText: s.q || 'Search', qInk: s.q ? '$text' : '$sec', hasQ: !!s.q, find: () => put({ q: 'curl' }), clearQ: () => put({ q: '' }),
      exs: X.filter((x) => x[0].toLowerCase().includes(s.q)).map((x, i) => ({ n: x[0], c: x[1] + ' sets', on: x[0] === s.ex, line: i ? '@LN' : 'transparent', pick: () => put({ ex: x[0], pick: false }) })),
      shared: s.shared, closeShare: () => put({ shared: false }), file: 'workout_export_' + (s.ex ? s.ex.toLowerCase().replace(/[^a-z0-9]+/g, '_') : 'all_workouts') + '_20270101_183000.' + (s.csv ? 'csv' : 'json')
    };
  }
}'''

# ---------- Onboarding. The keyboard is a plain picture of the iPhone's own.
key=lambda t,w='1': f'<span style="flex: {w}; height: 44px; border-radius: 4px; background: $raised; font-size: 20px; {MID}">{t}</span>'
rowk=lambda ks,pad=0: f'<div style="display: flex; gap: 4px{f"; padding: 0 {pad}px" if pad else ""}">{"".join(ks)}</div>'
KB=lambda rows: f'<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; height: 260px; box-sizing: border-box; padding: 12px 4px 34px; background: $card; display: flex; flex-direction: column; gap: 8px">{rows}</div>'
KBT=KB(rowk(map(key,'QWERTYUIOP'))+rowk(map(key,'ASDFGHJKL'),16)+rowk(map(key,'ZXCVBNM'),52)+rowk([key('123'),key('space','3'),key('done')]))
KBN=KB(''.join(rowk(map(key,r)) for r in('123','456','789',('.','0','⌫'))))
CAR='<span aria-hidden="true" style="width: 2px; height: 26px; background: $acc"></span>'
def obfield(act,lab,hole,ink,has,clear,unit=''): return f'<div style="margin-top: 24px; border-radius: 12px; background: $card; display: flex; align-items: center">{B(act,lab,"flex: 1; min-height: 56px; padding: 12px 16px; display: flex; align-items: center; font-size: 20px; line-height: 26px; font-weight: 700; text-align: left; color: {{"+ink+"}}",IF("no"+has,CAR)+"{{"+hole+"}}"+IF(has,CAR))}{IF(has,(f"""<span style="font-size: 17px; color: $sec">{unit}</span>""" if unit else "")+B(clear,"Clear",IB+"; color: $sec",X22))}</div>'
def obpage(c,icon,title,sub,body,bottom,kb): return IF(c,f'<main style="position: absolute; left: 0; right: 0; top: 100px; bottom: {bottom}px; box-sizing: border-box; padding: 16px 16px 0; overflow-y: auto">{icon}<h1 style="{H1}">{title}</h1><p style="margin: 8px 0 0; font-size: 17px; line-height: 24px; color: $sec">{sub}</p>{body}</main>{kb}')
IMG='<img src="@ICO" alt="" width="80" height="64" style="display: block; margin-bottom: 24px" />'
DAYB=f'<div role="group" aria-label="Days in a week" style="margin-top: 24px; display: flex; justify-content: space-between"><sc-for list="{{{{days}}}}" as="o" hint-placeholder-count="7">{B("o.pick","{{o.al}}","width: 44px; height: 44px; border-radius: 22px; background: {{o.bg}}; color: {{o.ink}}; font-size: 17px; font-weight: 700","{{o.t}}",chr(32)+"aria-pressed="+chr(34)+"{{o.on}}"+chr(34))}</sc-for></div>'
WEEK0=week(set(),4,'Start a streak','Train {{goalDays}} in a week to start it.','0 of {{goalDays}}').replace('<section','<section role="group"',1)
OB=f'''{WRAP}{IF('steps',f'<header style="position: absolute; left: 0; right: 0; top: 0; height: 100px; box-sizing: border-box; padding: 52px 4px 0; display: flex; align-items: center; justify-content: space-between"><span style="width: 68px">{IF("canBack",B("back","Back",IB,BACK))}</span><span role="img" aria-label="Step {{{{stepN}}}} of 3" style="display: flex; gap: 4px"><sc-for list="{{{{dots}}}}" as="d" hint-placeholder-count="3"><span style="width: 24px; height: 4px; border-radius: 4px; background: {{{{d.c}}}}"></span></sc-for></span><span style="width: 68px; display: flex; justify-content: flex-end">{IF("canSkip",B("skip","Skip this step","height: 44px; padding: 0 12px; font-size: 15px; font-weight: 600; color: $sec","Skip"))}</span></header>')}
{obpage('p1',IMG,'Welcome','What should we call you?',obfield('typeName','Your name','nameText','nameInk','hasName','clearName')+f'<p style="margin: 8px 0 0; {SM}">No account. Your workouts stay on your iPhone.</p>',340,KBT)}
{obpage('p2','','Your body weight','For the volume of pull-ups, dips and the like. You can change it in Profile.',obfield('typeBw','Your body weight in kilograms','bwText','bwInk','hasBw','clearBw','kg'),340,KBN)}
{obpage('p3','','Your weekly goal','How many days a week do you want to train? You can change it in Profile.',DAYB+f'<p role="status" style="margin: 24px 0 0; {SECT}">Reach {{{{goalDays}}}} in a week to build your streak.</p>',102,'')}
{obpage('p4',IMG,'You’re all set{{comma}}','Your profile is ready. Time to train.',f'<div style="margin-top: 24px">{WEEK0}</div>',102,'')}
<div style="position: absolute; left: 16px; right: 16px; bottom: {{{{btnB}}}}; display: flex">{B('next','{{nextText}}','flex: 1; height: 56px; border-radius: 28px; '+DARK,'{{nextText}}')}</div></div>'''
JB2='''class Component extends DCLogic {
  constructor(props) { super(props); this.state = { p: 1, name: '', bw: '', goal: 3, ...@S0 }; }
  renderVals() {
    const s = this.state, put = (o) => this.setState(o), d = (n) => n + (n === 1 ? ' day' : ' days'), last = s.p === 4;
    return {
      steps: !last, canBack: s.p > 1, back: () => put({ p: s.p - 1 }), stepN: Math.min(s.p, 3), dots: [1, 2, 3].map((i) => ({ c: i <= s.p ? '$acc' : '$line' })), canSkip: (s.p === 1 && !s.name) || (s.p === 2 && !s.bw), skip: () => put({ p: s.p + 1 }),
      p1: s.p === 1, p2: s.p === 2, p3: s.p === 3, p4: last, btnB: s.p < 3 ? '272px' : '34px', next: () => (last ? null : put({ p: s.p + 1 })), nextText: last ? 'Start training' : 'Continue',
      nameText: s.name || 'Your name', nameInk: s.name ? '$text' : '$sec', hasName: !!s.name, nohasName: !s.name, typeName: () => put({ name: s.name || 'Alex' }), clearName: () => put({ name: '' }), comma: s.name ? ', ' + s.name.split(' ')[0] : '',
      bwText: s.bw || '70 kg', bwInk: s.bw ? '$text' : '$sec', hasBw: !!s.bw, nohasBw: !s.bw, typeBw: () => put({ bw: s.bw || '78.5' }), clearBw: () => put({ bw: '' }),
      goalDays: d(s.goal), days: [1, 2, 3, 4, 5, 6, 7].map((n) => ({ t: n, al: d(n) + ' a week', on: s.goal === n, bg: s.goal === n ? '$acc' : '@DAYBG', ink: s.goal === n ? '$on' : '$text', pick: () => put({ goal: n }) }))
    };
  }
}'''.replace('@DAYBG','$card')
Y24=38130
B24=[('N27-Explore-Dark','Explore routines: try it',EXPL,JE,'f1d','{}'),('N27-Explore-Light','Explore routines: light',EXPL,JE,'f1l','{}'),('N27-Routine-Dark','See one routine',EXPL,JE,'f1d',"{ open: 'Push Day' }"),('N27-Added-Dark','After “Add all 3”',EXPL,JE,'f1d',"{ mine: ['Push Day', 'Pull Day', 'Leg Day'], undo: [], msg: '3 routines added' }"),
('N28-Export-Dark','Export: try it',EXPO,JO,'f1d','{}'),('N28-Export-Light','Export: light',EXPO,JO,'f1l','{}'),('N28-Choose-Dark','Choose one exercise',EXPO,JO,'f1d',"{ pick: true }"),('N28-One-Dark','One exercise, JSON',EXPO,JO,'f1d',"{ ex: 'Bench Press', csv: false }"),('N28-Busy-Dark','The file is being made',EXPO,JO,'f1d',"{ busy: true }"),
('N29-Name-Dark','Onboarding: try it',OB,JB2,'f1d','{}'),('N29-Name-Light','Onboarding: light',OB,JB2,'f1l',"{ name: 'Alex' }"),('N29-Weight-Dark','Body weight',OB,JB2,'f1d',"{ p: 2, name: 'Alex' }"),('N29-Goal-Dark','Weekly goal',OB,JB2,'f1d',"{ p: 3, name: 'Alex', bw: '78.5' }"),('N29-Goal-Light','Weekly goal: light',OB,JB2,'f1l',"{ p: 3, name: 'Alex', bw: '78.5' }"),('N29-Ready-Dark','Ready',OB,JB2,'f1d',"{ p: 4, name: 'Alex', bw: '78.5' }"),('N29-Ready-Light','Ready: light',OB,JB2,'f1l',"{ p: 4, name: 'Alex', bw: '78.5' }")]
if __name__=='__main__':
    idx=json.load(open('project/canvas.json'))
    for i,(f,t,x,js,k,st) in enumerate(B24):
        js=js.replace('@READY',json.dumps(RDATA,ensure_ascii=False)).replace('@EXS',json.dumps(EXS))
        z=scr4(x,js,k,t,st); check(f,z); z=z.replace('@ICO',ICON['light' if k=='f1l' else 'dark']); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
        p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
        f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y24,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
    idx['notes']['tg9']={"x":0,"y":Y24-260,"text":'Explore routines, export, and onboarding',"kind":"title1","maxW":4600,"w":240}; assert 'tg9' not in idx['noteOrder']; idx['noteOrder'].append('tg9')
    v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
