import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('10_one_system.py').read())
# ---------- numbers for one exercise, from the example log of script 9
mmss=lambda s:f'{s//60}:{s%60:02d}'
KIND=lambda n:'w' if n in LIFT else 't' if n in('Plank','Rowing Machine') else 'b'
def sets_text(k,S):
    if k=='t': return ', '.join(mmss(x['sec']) for x in S)
    if k=='b': return ', '.join(str(x['reps']) for x in S)+' reps'
    o=[]
    for x in S:
        if o and o[-1][0]==x['kg']: o[-1][1].append(x['reps'])
        else: o.append([x['kg'],[x['reps']]])
    return ', '.join(f"{g1(a)} kg × {', '.join(map(str,b))}" for a,b in o)
def one(k,x): return mmss(x['sec']) if k=='t' else f"{x['reps']} reps" if k=='b' else f"{g1(x['kg'])} kg × {x['reps']}"
def exercise(n,notes=(),only=None,custom=False,title=None,sub=None):
    k=KIND(n); by={}
    for x in LOG:
        if x['n']==n: by.setdefault(x['d'],[]).append(x)
    ses=sorted(by.items())
    if only: ses=ses[-only:]; [x.update(pr=i==0) for i,x in enumerate(ses[0][1])]
    key=lambda x:(x['kg'],x['reps']) if k=='w' else x['sec'] or x['reps']
    bd,bx=max(((d,x) for d,S in ses for x in S),key=lambda e:(key(e[1]),-e[0].toordinal()))
    big={'w':(g1(bx['kg']),f"kg × {bx['reps']}"),'b':(str(bx['reps']),'reps'),'t':(mmss(bx['sec']),'min')}[k]
    MET={'w':[('best','Heaviest set',lambda S:max(x['kg'] for x in S),lambda v:g1(v)+' kg'),('vol','Volume',lambda S:sum(map(vol,S)),lambda v:num(v)+' kg'),('reps','Total reps',lambda S:sum(x['reps'] for x in S),lambda v:f'{v} reps')],
    'b':[('best','Best set',lambda S:max(x['reps'] for x in S),lambda v:f'{v} rep'+'s'*(v!=1)),('reps','Total reps',lambda S:sum(x['reps'] for x in S),lambda v:f'{v} rep'+'s'*(v!=1)),('vol','Volume',lambda S:sum(map(vol,S)),lambda v:num(v)+' kg')],
    't':[('best','Longest set',lambda S:max(x['sec'] for x in S),lambda v:mmss(v))]}[k]
    PD=[('m','4 weeks',TODAY-D.timedelta(27),TODAY-D.timedelta(55)),('y','12 months',D.date(2026,1,2),D.date(2025,1,2)),('a','All time',ses[0][0],None)]
    ch={}
    for mk,ml,f,fmt in MET:
        for pk_,pl,a,pa in PD:
            pts=[(d,f(S)) for d,S in ses if d>=a]; prev=[f(S) for d,S in ses if pa and pa<=d<a]
            if not pts: ch[mk+pk_]=dict(pts=[],poly='',cmp='No sets in this period',up=False,hi='',lo='',x0='',x1='',base=''); continue
            t0,t1=(a if pk_!='a' else pts[0][0]),TODAY; hi=max(v for _,v in pts); lo=min(v for _,v in pts); rg_=(hi-lo) or 1
            px=[[round(6+268*(d-t0).days/max((t1-t0).days,1),1),round(104-92*(v-lo)/rg_,1) if hi!=lo else 58,f'{d:%a}, {md(d)}'+(f', {d.year}' if d.year!=2026 else '')+': '+fmt(v)] for d,v in pts]
            if pk_=='a' or not prev:
                df=hi-pts[0][1]; w_='your first day'
            else: df=hi-max(prev); w_=f'the {pl} before'
            u=(lambda v:f'{v} sec') if k=='t' else fmt
            c='Log it again to see your progress' if len(ses)==1 else f'{u(abs(df))} {"more" if df>0 else "less"} than {w_}' if df else f'The same as {w_}' if prev else 'No change yet'
            ch[mk+pk_]=dict(pts=px,poly=' '.join(f'{p_[0]},{p_[1]}' for p_ in px),cmp=c,up=df>0,hi=fmt(hi),lo='' if hi==lo else fmt(lo),x0=md(t0)+(f', {t0.year}' if t0.year!=2026 else ''),x1='Today',best=max(range(len(pts)),key=lambda i:(pts[i][1],-i)) if mk=='best' else -1)
    ld,lS=ses[-1]; ago=(TODAY-ld).days
    row=lambda d,S:[f'{d:%a}, {md(d)}',sets_text(k,S),any(x['pr'] for x in S)]
    return dict(k=k,title=title or n,sub=sub or f"{CAT[n][1][0]}"+(', also '+' and '.join(m.lower() if 0 else m for m in CAT[n][1][1:]) if len(CAT[n][1])>1 else ''),custom=custom,big=big[0],unit=big[1],bestDay=f'{bd:%a}, {md(bd)}',
      ago=f'{ago} days ago',lastDay=f'{ld:%a}, {md(ld)}',last=[[str(i+1),one(k,x),bool(x['pr'])] for i,x in enumerate(lS)],mets=[[a,b] for a,b,_,_ in MET],ch=ch,
      hist=[row(d,S) for d,S in reversed(ses[:-1])][:4],total=len(ses),notes=[list(x) for x in notes])
def nt(n,i): ds=sorted({x['d'] for x in LOG if x['n']==n}); d=ds[i]; return f'{d:%a}, {md(d)}'
XB=exercise('Bench Press',[(nt('Bench Press',-2),'Pause at the chest'),(nt('Bench Press',-5),'Elbows closer. The right shoulder felt better.'),(nt('Bench Press',-9),'Wider grip')])
XP=exercise('Pull-Ups',[(nt('Pull-Ups',-1),'Slow on the way down')]); XT=exercise('Plank')
XL=exercise('Hanging Leg Raise',only=1,custom=True,title='Single Arm Half Kneeling Cable Lateral Raise Hold',sub='Side Delt')
BACK=i2('<path d="M15 5l-7 7 7 7"></path>',24); PEN=i2('<path d="M4 20h4L19 9l-4-4L4 16v4z"></path>',22)
LN='linear-gradient($raised, $raised) 0 0 / 100% 1px no-repeat'
HEADR=f'''<header style="position: {{HP}}; left: 0; right: 0; top: 0; height: 100px; box-sizing: border-box; padding: 52px 4px 0; display: flex; justify-content: space-between; background: $page"><button type="button" aria-label="Back" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center">{BACK}</button><sc-if value="{{{{x.custom}}}}" hint-placeholder-val="{{{{ false }}}}"><button type="button" aria-label="Edit exercise" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center">{PEN}</button></sc-if></header>'''
C11='border-radius: 24px; background: $card; padding: 16px; display: flex; flex-direction: column'
NAME='<div style="display: flex; flex-direction: column; gap: 4px"><h1 style="margin: 0; font-size: {{titleSize}}; line-height: {{titleLine}}; font-weight: 700; letter-spacing: -0.5px">{{x.title}}</h1><span style="font-size: 15px; line-height: 20px; color: $sec">{{x.sub}}</span></div>'
BEST=f'''<section aria-label="Your best" style="{C11}"><span style="display: flex; align-items: center; gap: 4px; font-size: 15px; line-height: 20px; font-weight: 600; color: $gold">{MEDAL}Your best</span>
<div style="display: flex; align-items: baseline; gap: 8px"><span style="font-size: 56px; line-height: 60px; font-weight: 700; letter-spacing: -1.5px; margin-left: -2px">{{{{x.big}}}}</span><span style="font-size: 20px; line-height: 26px; font-weight: 600">{{{{x.unit}}}}</span></div>
<span style="font-size: 15px; line-height: 20px; color: $sec">{{{{x.bestDay}}}}</span></section>'''
LAST=f'''<button type="button" aria-label="Last time, {{{{x.lastDay}}}}, open workout" style="width: 100%; box-sizing: border-box; text-align: left; {C11}; gap: 12px"><span style="display: flex; align-items: center; gap: 4px"><span style="flex: 1; {H2[11:]}">Last time</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{x.ago}}}}</span><span style="display: flex; color: $sec; margin-right: -4px">{CH16}</span></span>
<span style="display: flex; flex-direction: column; gap: 8px"><sc-for list="{{{{last}}}}" as="s" hint-placeholder-count="3"><span style="display: flex; align-items: center; gap: 12px"><span style="width: 12px; font-size: 14px; line-height: 22px; color: $sec">{{{{s.n}}}}</span><span style="flex: 1; font-size: 17px; line-height: 22px; font-weight: 600">{{{{s.t}}}}</span><sc-if value="{{{{s.rec}}}}" hint-placeholder-val="{{{{ false }}}}"><span style="display: flex; align-items: center; gap: 4px; font-size: 14px; line-height: 18px; font-weight: 700; color: $gold">{MEDAL}Record</span></sc-if></span></sc-for></span></button>'''
CHEVD=i2('<path d="M6 9l6 6 6-6"></path>',16)
PROG=f'''<section aria-label="Progress" style="{C11}"><div style="display: flex; align-items: center; justify-content: space-between; height: 26px"><h2 style="{H2}">Progress</h2><sc-if value="{{{{hasMets}}}}" hint-placeholder-val="{{{{ true }}}}"><button type="button" onClick="{{{{openMet}}}}" aria-label="Measure: {{{{met}}}}, change" style="height: 44px; display: flex; align-items: center; gap: 4px; font-size: 15px; font-weight: 600; color: $acc">{{{{met}}}}{CHEVD}</button></sc-if></div>
<span style="margin-top: 4px; margin-bottom: {{{{cmpGap}}}}; font-size: 15px; line-height: 20px; font-weight: 600; color: {{{{cmpInk}}}}">{{{{c.cmp}}}}</span>
<sc-if value="{{{{many}}}}" hint-placeholder-val="{{{{ true }}}}">{seg3('pv',[('m','4 weeks'),('y','12 months'),('a','All time')],'Period')}</sc-if><sc-if value="{{{{hasPts}}}}" hint-placeholder-val="{{{{ true }}}}"><span aria-live="polite" style="margin-top: 16px; font-size: 14px; line-height: 18px; color: $sec">{{{{ptText}}}}</span>
<div style="position: relative; margin-top: 8px; height: 114px"><svg width="326" height="114" viewBox="0 0 326 114" aria-hidden="true" style="display: block; font-family: 'DM Sans', system-ui, sans-serif"><path d="M0 12H274M0 104H274" stroke="$raised" stroke-width="1"></path><text x="326" y="16" text-anchor="end" font-size="12" fill="$sec">{{{{c.hi}}}}</text><text x="326" y="108" text-anchor="end" font-size="12" fill="$sec">{{{{c.lo}}}}</text><polyline points="{{{{c.poly}}}}" fill="none" stroke="$acc" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"></polyline><circle cx="{{{{bx}}}}" cy="{{{{by}}}}" r="{{{{br}}}}" fill="$gold" stroke="$card" stroke-width="2"></circle><circle cx="{{{{sx}}}}" cy="{{{{sy}}}}" r="6" fill="{{{{dot}}}}" stroke="$card" stroke-width="2"></circle></svg>
<sc-for list="{{{{hits}}}}" as="h" hint-placeholder-count="8"><button type="button" onClick="{{{{h.pick}}}}" aria-label="{{{{h.label}}}}" style="position: absolute; top: 0; height: 114px; left: {{{{h.l}}}}; width: {{{{h.w}}}}"></button></sc-for></div>
<div style="margin-top: 4px; width: 274px; display: flex; justify-content: space-between; font-size: 12px; line-height: 16px; color: $sec"><span>{{{{c.x0}}}}</span><span>{{{{c.x1}}}}</span></div></sc-if></section>'''
def more_(t): return f'<button type="button" style="height: 44px; margin-bottom: -12px; align-self: flex-start; font-size: 15px; font-weight: 600; color: $acc">{t}</button>'
HIST=f'''<sc-if value="{{{{hasHist}}}}" hint-placeholder-val="{{{{ true }}}}"><section aria-label="History" style="{C11}"><h2 style="{H2}">Earlier</h2><sc-for list="{{{{hist}}}}" as="h" hint-placeholder-count="4"><button type="button" aria-label="{{{{h.d}}}}, {{{{h.t}}}}, open workout" style="width: 100%; min-height: 68px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px; text-align: left; background: {{{{h.line}}}}"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 4px"><span style="display: flex; align-items: center; justify-content: space-between"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{{{{h.d}}}}</span><sc-if value="{{{{h.rec}}}}" hint-placeholder-val="{{{{ false }}}}"><span style="display: flex; align-items: center; gap: 4px; font-size: 14px; line-height: 18px; font-weight: 700; color: $gold">{MEDAL}Record</span></sc-if></span><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{h.t}}}}</span></span><span style="display: flex; color: $sec; margin-right: -4px">{CH16}</span></button></sc-for>{more_('See all {{x.total}} sessions')}</section></sc-if>'''
NOTES=f'''<section aria-label="Notes" style="{C11}"><h2 style="{H2}">Notes</h2><sc-if value="{{{{noNotes}}}}" hint-placeholder-val="{{{{ false }}}}"><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">Notes you add during a workout show up here.</p></sc-if><div style="margin-bottom: {{{{notesGap}}}}"><sc-for list="{{{{notes}}}}" as="o" hint-placeholder-count="3"><button type="button" aria-label="Note, {{{{o.d}}}}, open workout" style="width: 100%; min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px; text-align: left; background: {{{{o.line}}}}"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{o.d}}}}</span><span style="font-size: 17px; line-height: 22px">{{{{o.t}}}}</span></span><span style="display: flex; color: $sec; margin-right: -4px">{CH16}</span></button></sc-for></div></section>'''
FADE='<span aria-hidden="true" style="position: absolute; left: 0; right: 0; top: -24px; height: 24px; pointer-events: none; background: linear-gradient($page00, $page)"></span>'
def dock(t,ev): return f'<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 102px; box-sizing: border-box; padding: 12px 16px 0; background: $page; display: flex; gap: 8px">{FADE}{RESTB.replace("{{startRest}}","{{noop}}")}<button type="button" onClick="{{{{{ev}}}}}" style="flex: 1; height: 56px; border-radius: 28px; background: $dock; color: $dockon; font-size: 17px; font-weight: 800">{t}</button></div>'
LG='display: grid; grid-template-columns: {{gcols}}; column-gap: 8px; align-items: center'
FIELD='height: 44px; border-radius: 12px; background: $raised; font-size: 20px; font-weight: 700; font-variant-numeric: tabular-nums'
LOGS=f'''<sc-if value="{{{{log}}}}" hint-placeholder-val="{{{{ @LOG }}}}"><div style="position: absolute; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end"><button type="button" aria-label="Close" onClick="{{{{closeLog}}}}" style="flex: 1; width: 100%"></button>
<section role="dialog" aria-modal="true" aria-label="Log sets" style="background: $sheet; border-radius: 32px 32px 0 0; padding: 12px 16px 34px; display: flex; flex-direction: column">
<div style="display: flex; align-items: center; justify-content: space-between"><h2 style="{H2}">Log sets</h2><button type="button" onClick="{{{{closeLog}}}}" aria-label="Close" style="width: 44px; height: 44px; margin-right: -12px; display: flex; align-items: center; justify-content: center; color: $sec">{i2('<path d="M6 6l12 12M18 6L6 18"></path>',22)}</button></div>
<button type="button" style="height: 44px; margin-top: -8px; display: flex; align-items: center; gap: 4px; font-size: 14px; line-height: 18px; color: $sec">{NOTE}{{{{noteText}}}}</button>
<div aria-hidden="true" style="{LG}; height: 24px; font-size: 12px; font-weight: 600; color: $sec; text-align: center"><sc-for list="{{{{heads}}}}" as="h" hint-placeholder-count="4"><span>{{{{h.t}}}}</span></sc-for></div>
<sc-for list="{{{{lrows}}}}" as="r" hint-placeholder-count="3"><div style="{LG}; height: 60px; text-align: center"><span style="font-size: 17px; font-weight: 700">{{{{r.n}}}}</span><button type="button" aria-label="Use previous: {{{{r.prev}}}}" style="height: 44px; font-size: 14px; color: $sec; white-space: nowrap">{{{{r.prev}}}}</button><button type="button" aria-label="{{{{r.al}}}}" style="{FIELD}">{{{{r.a}}}}</button><sc-if value="{{{{r.two}}}}" hint-placeholder-val="{{{{ true }}}}"><button type="button" aria-label="{{{{r.bl}}}}" style="{FIELD}">{{{{r.b}}}}</button></sc-if><button type="button" onClick="{{{{r.del}}}}" aria-label="Remove set {{{{r.n}}}}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{i2('<path d="M6 12h12"></path>',20)}</button></div></sc-for>
<button type="button" onClick="{{{{addSet}}}}" style="height: 52px; display: flex; align-items: center; justify-content: center; gap: 4px; font-size: 15px; font-weight: 600">{PLUS}Add set</button>
<div style="margin-top: 8px; display: flex; gap: 8px">{RESTB.replace("{{startRest}}","{{noop}}")}<button type="button" onClick="{{{{closeLog}}}}" style="flex: 1; height: 56px; border-radius: 28px; background: $dock; color: $dockon; font-size: 17px; font-weight: 800">{{{{saveText}}}}</button></div></section></div></sc-if>'''
METS=f'''<sc-if value="{{{{metOpen}}}}" hint-placeholder-val="{{{{ false }}}}"><div style="position: absolute; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end"><button type="button" aria-label="Close" onClick="{{{{closeMet}}}}" style="flex: 1; width: 100%"></button><section role="dialog" aria-modal="true" aria-label="Show progress by" style="background: $sheet; border-radius: 32px 32px 0 0; padding: 24px 16px 34px; display: flex; flex-direction: column"><h2 style="{H2}; margin-bottom: 8px">Show progress by</h2><sc-for list="{{{{metList}}}}" as="m" hint-placeholder-count="3"><button type="button" onClick="{{{{m.pick}}}}" aria-pressed="{{{{m.on}}}}" style="height: 52px; display: flex; align-items: center; justify-content: space-between; font-size: 17px; font-weight: 600"><span>{{{{m.t}}}}</span><sc-if value="{{{{m.on}}}}" hint-placeholder-val="{{{{ false }}}}"><span style="display: flex; color: $acc">{CK}</span></sc-if></button></sc-for></section></div></sc-if>'''
JSE='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { m: 'best', p: '@P', pt: null, log: @LOG, met: false, n: 3 };
  }
  renderVals() {
    const x = @DATA;
    const s = this.state;
    const c = x.ch[s.m + s.p];
    const set = (v) => () => this.setState(v);
    const opt = (v) => ({ on: s.p === v, bg: s.p === v ? '$segon' : 'transparent', ink: s.p === v ? '$text' : '$sec', w: s.p === v ? 700 : 500, pick: set({ p: v, pt: null }) });
    const P = c.pts, i = s.pt === null ? P.length - 1 : s.pt, at = P[i] || [0, 0, ''], b = P[c.best];
    const line = (k) => (k ? '$LINE' : 'transparent');
    const t = x.k === 't', w = x.k === 'w';
    const prev = x.last.map((l) => l[1]);
    return {
      x, c, noop: () => {},
      titleSize: x.title.length > 32 ? '20px' : '34px', titleLine: x.title.length > 32 ? '26px' : '40px',
      last: x.last.map((l) => ({ n: l[0], t: l[1], rec: l[2] })),
      pv: { m: opt('m'), y: opt('y'), a: opt('a') }, cmpGap: x.total > 1 ? '12px' : '0', cmpInk: c.up ? '$acc' : '$sec',
      many: x.total > 1, hasMets: x.mets.length > 1 && x.total > 1, met: x.mets.find((m) => m[0] === s.m)[1],
      metList: x.mets.map((m) => ({ t: m[1], on: m[0] === s.m, pick: set({ m: m[0], pt: null, met: false }) })),
      metOpen: s.met, openMet: set({ met: true }), closeMet: set({ met: false }),
      hasPts: P.length > 0 && x.total > 1, ptText: at[2], sx: at[0], sy: at[1], dot: i === c.best ? '$gold' : '$acc',
      bx: b ? b[0] : 0, by: b ? b[1] : 0, br: b ? 5 : 0,
      hits: P.map((p, k) => {
        const l = k ? (P[k - 1][0] + p[0]) / 2 : 0, r = k < P.length - 1 ? (P[k + 1][0] + p[0]) / 2 : 280;
        return { label: p[2], l: l + 'px', w: (r - l) + 'px', pick: set({ pt: k }) };
      }),
      hasHist: x.hist.length > 0, hist: x.hist.map((h, k) => ({ d: h[0], t: h[1], rec: h[2], line: line(k) })),
      noNotes: !x.notes.length, notesGap: x.notes.length ? '-8px' : '0', notes: x.notes.map((o, k) => ({ d: o[0], t: o[1], line: line(k) })),
      log: s.log, openLog: set({ log: true }), closeLog: set({ log: false }), noteText: x.notes.length ? 'Last note: ' + x.notes[0][1] : 'Add note',
      gcols: w ? '32px minmax(0, 1fr) 72px 64px 44px' : '32px minmax(0, 1fr) 144px 44px',
      heads: (w ? ['Set', 'Previous', 'kg', 'Reps', ''] : ['Set', 'Previous', t ? 'Time' : 'Reps', '']).map((h) => ({ t: h })),
      lrows: Array.from({ length: s.n }, (_, k) => {
        const q = prev[k] || '–', v = (prev[k] || prev[prev.length - 1]).replace(' kg', '').replace(' reps', '').split(' × ');
        return { n: k + 1, prev: q.replace(' kg', ''), a: v[0], b: v[1], two: w, al: (w ? 'Weight ' : t ? 'Time ' : 'Reps ') + v[0] + ', edit', bl: 'Reps ' + v[1] + ', edit', del: set({ n: Math.max(1, s.n - 1) }) };
      }),
      addSet: set({ n: Math.min(5, s.n + 1) }), saveText: 'Save ' + s.n + (s.n === 1 ? ' set' : ' sets')
    };
  }
}'''
COL=f'{NAME}\n{BEST}\n{LAST}\n{PROG}\n{HIST}\n{NOTES}'
# new exercise: which muscles it trains, from the exercise list
tr={'Chest':'$heatc','Triceps':'$heatb','FrontDelt':'$heatb'}
BODE=re.sub(r'\{\{c\.(\w+)\}\}',lambda m:tr.get(m[1],'$none'),BODY).replace('style="display: block"','style="display: block; margin: 0 auto"').replace('aria-label="Body, front and back. Stronger colour means more sets. The list below has the numbers."','aria-label="Trains the chest, and also the triceps and front delts"')
EMPTE=NAME.replace('{{titleSize}}','34px').replace('{{titleLine}}','40px').replace('{{x.title}}','Bench Press').replace('{{x.sub}}','Chest, also Triceps and Front Delt')+f'<section aria-label="No sets yet" style="{C11}; padding: 24px 16px">{BODE}<h2 style="{H2}; margin-top: 24px; text-align: center">No sets yet</h2><p style="margin: 8px 0 0; font-size: 15px; line-height: 20px; color: $sec; text-align: center">Log your first sets. Then you see your best set, your last session and your progress here.</p></section>'
def pge(x,k,title,h=844,p_='y',log=False):
    full=h!=844; empty=x is None; j=lambda v:'true' if v else 'false'
    b=WRAP.replace('height: 844px',f'height: {h}px')+'\n'+HEADR.replace('{HP}','absolute')+f'\n<main style="position: absolute; left: 0; right: 0; top: 100px; bottom: {0 if full else 102}px; overflow-y: auto; box-sizing: border-box; padding: 0 16px 24px; display: flex; flex-direction: column">\n<div style="display: flex; flex-direction: column; gap: 16px">\n{EMPTE if empty else COL}\n</div>\n</main>\n'+('' if full else dock('Log sets','noop' if empty else 'openLog')+('' if empty else LOGS+METS))+'\n</div>'
    js='class Component extends DCLogic {\n  renderVals() {\n    return { x: { custom: false }, noop: () => {} };\n  }\n}' if empty else JSE
    b+='\0'+js
    for a_,v in(('$LINE',LN),('@DATA',json.dumps(x,ensure_ascii=False,separators=(',',':'))),('@P',p_),('@LOG',j(log))): b=b.replace(a_,v)
    b=re.sub(r'\$([a-z]+)',lambda z:T[k][z[1]],b); bd,js_=b.split('\0')
    z=page(WRAP+'@@BODY</div>',k,title,0,0); hd_=z[:z.index('<div style="position: relative; width: 390px')]; tl=z[z.index('</x-dc>'):].replace('"height":844',f'"height":{h}')
    return hd_+bd+'\n'+tl[:tl.index('class Component')]+js_+'\n'+tl[tl.index('</script>'):]
# ---------- Active workout with two exercises open: finished sets fold to one line
UPI=i2('<path d="M6 15l6-6 6 6"></path>',20)
def opn(v,name): return f'''<section aria-label="{name}" style="flex: none; border-radius: 24px; background: $card; display: flex; flex-direction: column">
<div style="display: flex; align-items: center; padding: 4px 4px 0 16px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{name}</h2><button type="button" aria-label="{name} options" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{DOTS}</button><button type="button" aria-label="Close {name}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{UPI}</button></div>
<sc-if value="{{{{{v}.has}}}}" hint-placeholder-val="{{{{ true }}}}"><button type="button" onClick="{{{{{v}.fold}}}}" aria-expanded="{{{{{v}.show}}}}" style="height: 44px; margin-top: -8px; padding: 0 16px; display: flex; align-items: center; gap: 4px; font-size: 14px; line-height: 18px; color: $sec"><span style="display: flex; color: $acc">{i2('<path d="M5 12.5l4.5 4.5L19 7.5"></path>',16,2.5)}</span>{{{{{v}.sum}}}}</button></sc-if>
<sc-for list="{{{{{v}.rows}}}}" as="r" hint-placeholder-count="2"><div style="display: grid; grid-template-columns: 32px minmax(0, 1fr) 72px 64px 44px; column-gap: 8px; align-items: center; padding: 0 12px; height: 60px; text-align: center"><span style="font-size: 17px; font-weight: 700; color: {{{{r.ink}}}}">{{{{r.n}}}}</span><span style="font-size: 14px; color: $sec; white-space: nowrap">{{{{r.prev}}}}</span><button type="button" onClick="{{{{r.use}}}}" aria-label="Weight {{{{r.kg}}}} kg, edit" style="height: 44px; border-radius: 12px; background: {{{{r.cell}}}}; color: {{{{r.ink}}}}; font-size: 20px; font-weight: 700">{{{{r.kg}}}}</button><button type="button" onClick="{{{{r.use}}}}" aria-label="{{{{r.reps}}}} reps, edit" style="height: 44px; border-radius: 12px; background: {{{{r.cell}}}}; color: {{{{r.ink}}}}; font-size: 20px; font-weight: 700">{{{{r.reps}}}}</button><button type="button" onClick="{{{{r.tick}}}}" aria-label="{{{{r.label}}}}" aria-pressed="{{{{r.done}}}}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center"><span style="width: 36px; height: 36px; box-sizing: border-box; border-radius: 18px; border: 2px solid {{{{r.ring}}}}; background: {{{{r.bg}}}}; color: {{{{r.mark}}}}; display: flex; align-items: center; justify-content: center">{CK}</span></button></div></sc-for>
<button type="button" onClick="{{{{{v}.add}}}}" style="height: 52px; display: flex; align-items: center; justify-content: center; gap: 4px; font-size: 15px; font-weight: 600">{PLUS}Add set</button></section>'''
RB=MAIN[MAIN.index('<section aria-label="Rest timer"'):MAIN.index('</section>',MAIN.index('<section aria-label="Rest timer"'))+10]
TWO=f'''{WRAP}
{top('24:18','{{totals}}')}
<main style="position: absolute; left: 0; right: 0; top: 108px; bottom: 102px; overflow-y: auto; box-sizing: border-box; padding: 4px 16px 24px; display: flex; flex-direction: column; gap: 8px">
{opn('a','Bench Press')}
{opn('b','Barbell Row')}
{small('Dips','0 of 3 sets',False)}{small('Triceps Pushdown','0 of 3 sets',False)}{FOOT}
</main>
{DK}<sc-if value="{{{{ready}}}}" hint-placeholder-val="{{{{ true }}}}"><div style="flex: 1; display: flex; gap: 8px">{RESTB}{big('{{bigLabel}}','{{bigSub}}','onClick="{{complete}}"')}</div></sc-if><sc-if value="{{{{resting}}}}" hint-placeholder-val="{{{{ false }}}}">{RB}</sc-if></div>
</div>'''
JST='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { now: 'a', rest: false, show: {}, a: [1, 1, 0, 0], b: [1, 0, 0] };
  }
  renderVals() {
    const s = this.state;
    const INFO = { a: ['Bench Press', '80', '8', ['77.5 × 8', '77.5 × 8', '77.5 × 7', '75 × 8']], b: ['Barbell Row', '70', '9', ['67.5 × 9', '67.5 × 9', '67.5 × 8']] };
    const other = { a: 'b', b: 'a' };
    const next = (k, st) => st[k].indexOf(0);
    const tick = (k, i) => () => {
      const sets = s[k].map((d, j) => (j === i ? 1 - d : d)), st = { ...s, [k]: sets }, done = sets[i] === 1;
      const go = done && next(other[k], st) >= 0 ? other[k] : next(k, st) >= 0 ? k : other[k];
      this.setState({ [k]: sets, now: go, rest: done });
    };
    const card = (k) => {
      const q = INFO[k], n = s[k].filter(Boolean).length, cur = next(k, s), show = !!s.show[k];
      return {
        has: n > 0, show, sum: n + (n === 1 ? ' set' : ' sets') + ' done: ' + q[1] + ' kg × ' + Array(n).fill(q[2]).join(', '),
        fold: () => this.setState({ show: { ...s.show, [k]: !show } }), add: () => this.setState({ [k]: [...s[k], 0] }),
        rows: s[k].map((d, i) => {
          const hot = i === cur && s.now === k;
          return { n: i + 1, done: !!d, prev: q[3][i] || '–', kg: q[1], reps: q[2], ink: hot || d ? '$text' : '$sec', cell: d ? 'transparent' : hot ? '$raised' : '$none',
            ring: d ? '$acc' : hot ? '$text' : '$line', bg: d ? '$acc' : 'transparent', mark: d ? '$on' : hot ? '$text' : 'transparent',
            label: 'Set ' + (i + 1) + (d ? ' done' : ', mark as done'), use: () => this.setState({ now: k }), tick: tick(k, i) };
        }).filter((r) => show || !r.done)
      };
    };
    const k = s.now, i = next(k, s), n = s.a.concat(s.b).filter(Boolean).length;
    return {
      a: card('a'), b: card('b'), totals: n + ' sets · ' + (s.a.filter(Boolean).length * 640 + s.b.filter(Boolean).length * 630).toLocaleString('en-US') + ' kg',
      ready: !s.rest, resting: s.rest, startRest: () => this.setState({ rest: true }), endRest: () => this.setState({ rest: false }),
      bigLabel: i < 0 ? 'Next exercise' : INFO[k][0] + ', set ' + (i + 1), bigSub: i < 0 ? 'Dips' : 'Complete ' + INFO[k][1] + ' kg × ' + INFO[k][2],
      complete: i < 0 ? () => {} : tick(k, i)
    };
  }
}'''
H11={'E2-Full-Dark':1476,'E2-Full-Light':1476,'E3-Bodyweight-Dark':1368,'E4-Timed-Dark':1310}
OUT11=[(16610,'ta2','Active workout: two exercises open',[('N9-Two-Open-Dark','Two open: dark',None,'f1d',{}),('N9-Two-Open-Light','Two open: light',None,'f1l',{})]),
(17834,'te','Exercise page: my best, last time, am I improving?',[('E1-Exercise-Dark','Exercise page: dark (scrolls)',XB,'f1d',{}),('E1-Exercise-Light','Exercise page: light (scrolls)',XB,'f1l',{}),('E2-Full-Dark','Full page: weighted',XB,'f1d',{}),('E2-Full-Light','Full page: light',XB,'f1l',{}),
('E3-Bodyweight-Dark','Full page: bodyweight',XP,'f1d',{}),('E4-Timed-Dark','Full page: timed',XT,'f1d',{}),('E5-Log-Sets-Dark','Log sets',XB,'f1d',dict(log=True)),('E6-First-Session-Dark','Own exercise, long name, one session',XL,'f1d',dict(p_='a')),('E7-New-Dark','No sets yet: dark',None,'f1d',{}),('E7-New-Light','No sets yet: light',None,'f1l',{})])]
idx=json.load(open('project/canvas.json'))
for y,nid,note,bs in OUT11:
    for i,(f,t,x_,k,kw) in enumerate(bs):
        h=H11.get(f,844); z=system(pg(TWO,JST,k,t),k) if nid=='ta2' else pge(x_,k,t,h,**kw)
        check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
        p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
        f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=y,w=390,h=h,title=t,is_interactive=not f.startswith('E7'),radius=40); idx['order'].append(f); print(f,len(z))
    idx['notes'][nid]={"x":0,"y":y-260,"text":note,"kind":"title1","maxW":max(860,len(bs)*470-80),"w":240}; idx['noteOrder'].append(nid)
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
for x_ in(XB,XP,XT,XL): print(x_['title'],x_['big'],x_['unit'],x_['last'],[(q,c_['cmp']) for q,c_ in x_['ch'].items()],x_['hist'][:3],x_['total'])
