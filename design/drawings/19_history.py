import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('18_rewards.py').read())
# History and one past workout, from the example log of script 9 (the last three months).
def workouts(since=D.date(2026,10,1)):
    by={}
    for x in LOG:
        if x['d']>=since: by.setdefault((x['d'],x['w']),[]).append(x)
    DESC={D.date(2026,12,28):'Good energy today. Bench felt light.',D.date(2026,12,12):'Short on time.'}; NT={(D.date(2026,12,28),'Bench Press'):'Pause at the chest',(D.date(2026,12,29),'Pull-Ups'):'Full stop at the bottom'}
    def clock(m): return f'{m//60%12 or 12}:{m%60:02d} '+('AM' if m<720 else 'PM')
    out=[]
    for (d,w),L in sorted(by.items(),reverse=True):
        ex=[]
        for x in L:
            k=KIND(x['n'])
            if not ex or ex[-1]['n']!=x['n']: ex.append(dict(n=x['n'],k=k,note=NT.get((d,x['n']),''),s=[]))
            ex[-1]['s'].append([one(k,x),1 if x['pr'] else 0]+([x['kg'],x['reps']] if k=='w' else [x['reps'] or x['sec']]))
        for e in ex: e['t']=sets_text(e['k'],[x for x in L if x['n']==e['n']])
        st=1000+(d.toordinal()*37)%130; mn=len(L)*3+(d.toordinal()*13)%11
        out.append(dict(d=d.day,wd=f'{d:%a}',day=f'{d:%A}',full=f'{d:%B} {d.day}, {d.year}',ym=[d.year,d.month],m=f'{d:%B} {d.year}',t=clock(st),e=clock(st+mn),min=mn,vol=f'{round(sum(vol(x) for x in L)):,}',desc=DESC.get(d,''),sa=0,ex=ex))
    # one exercise logged from its own page: no length
    L=[dict(n='Bicep Curls',k='w',note='',t='14 kg × 10, 10',s=[['14 kg × 10',0,14,10],['14 kg × 10',0,14,10]])]
    i=next(i for i,x in enumerate(out) if x['ym']==[2026,12] and x['d']<20)
    out.insert(i,dict(d=20,wd='Sun',day='Sunday',full='December 20, 2026',ym=[2026,12],m='December 2026',t='11:05 AM',e='',min=0,vol='280',desc='',sa=1,ex=L))
    return out
WK=workouts()
X22=i2('<path d="M6 6l12 12M18 6L6 18"></path>',22); SRCH=i2('<circle cx="11" cy="11" r="6.5"></circle><path d="M16 16l4.500 4.500"></path>',20); CAL=i2('<rect x="4" y="5.500" width="16" height="14.500" rx="3"></rect><path d="M4 10h16M8.500 3.500v4M15.500 3.500v4"></path>',24)
LFT=i2('<path d="M15 5l-7 7 7 7"></path>',20); RGT=i2('<path d="M9 5l7 7-7 7"></path>',20)
IB='width: 44px; height: 44px; '+MID; SCR='position: absolute; left: 0; right: 0; top: 100px; bottom: 0; overflow-y: auto; box-sizing: border-box; padding: 0 16px 34px; display: flex; flex-direction: column; gap: 16px'
H1='margin: 0; font-size: 34px; line-height: 40px; font-weight: 800; letter-spacing: -1px'
def bar(l,r): return f'<header style="position: absolute; left: 0; right: 0; top: 0; height: 100px; box-sizing: border-box; padding: 52px 16px 0 4px; display: flex; justify-content: space-between">{l}{r}</header>'
ROWH=f'''<button type="button" onClick="{{{{w.open}}}}" aria-label="{{{{w.label}}}}" style="width: 100%; min-height: 68px; box-sizing: border-box; padding: 12px 0; display: flex; align-items: center; gap: 12px; text-align: left; background: {{{{w.line}}}}"><span style="width: 32px; flex: none; display: flex; flex-direction: column; align-items: center"><span style="font-size: 20px; line-height: 24px; font-weight: 700">{{{{w.d}}}}</span><span style="font-size: 12px; line-height: 16px; font-weight: 600; color: $sec">{{{{w.wd}}}}</span></span><span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{{{{w.title}}}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{w.sub}}}}</span>{IF('w.hasDesc','<span style="margin-top: 4px; font-size: 14px; line-height: 18px; color: $sec">“{{w.desc}}”</span>')}</span>{IF('w.hasRec',f'<span role="img" aria-label="{{{{w.recs}}}} records" style="display: flex; align-items: center; gap: 4px; font-size: 14px; font-weight: 700; color: $gold">{MEDAL}{{{{w.recs}}}}</span>')}<span style="display: flex; color: $sec">{RIGHT}</span></button>'''
LISTP=f'''{bar(B('noop','Back',IB,BACK),IF('some',B('openCal','Find a day',IB+'; margin-right: -12px',CAL)))}
<main style="{SCR}"><h1 style="{H1}">History</h1>
{IF('some',f'<div style="flex: none; height: 44px; border-radius: 12px; background: $card; display: flex; align-items: center; padding: 0 0 0 12px">'+B('search','Search exercises or descriptions','flex: 1; height: 44px; display: flex; align-items: center; gap: 8px; font-size: 17px; text-align: left; color: {{qInk}}','<span style="display: flex; color: $sec">'+SRCH+'</span>{{qText}}')+IF('hasQ',B('clearQ','Clear search',IB+'; color: $sec',X22))+'</div>')}
<sc-for list="{{{{months}}}}" as="m" hint-placeholder-count="2"><section aria-label="{{{{m.name}}}}" style="flex: none; display: flex; flex-direction: column"><div style="display: flex; align-items: baseline; justify-content: space-between; padding: 8px 16px"><h2 style="{H2}">{{{{m.name}}}}</h2><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{m.count}}}}</span></div><div style="border-radius: 24px; background: $card; padding: 4px 16px"><sc-for list="{{{{m.rows}}}}" as="w" hint-placeholder-count="5">{ROWH}</sc-for></div></section></sc-for>
{IF('none','<section style="flex: none; border-radius: 24px; background: $card; padding: 24px 16px; text-align: center"><h2 style="'+H2+'">{{noneTitle}}</h2><p style="margin: 8px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{noneText}}</p></section>')}
</main>'''
CALS=sheet('calOpen','closeCal','Find a day',f'''<div style="display: flex; align-items: center; justify-content: space-between"><h2 style="{H2}">{{{{calName}}}}</h2><div style="display: flex; margin-right: -12px">{B('calPrev','Month before',IB+'; color: {{prevInk}}',LFT)}{B('calNext','Month after',IB+'; color: {{nextInk}}',RGT)}</div></div>
<div aria-hidden="true" style="margin-top: 8px; display: grid; grid-template-columns: repeat(7, 1fr); text-align: center; font-size: 12px; line-height: 16px; font-weight: 600; color: $sec">{''.join(f'<span>{c}</span>' for c in 'MTWTFSS')}</div>
<div style="margin-top: 4px; display: grid; grid-template-columns: repeat(7, 1fr)"><sc-for list="{{{{days}}}}" as="d" hint-placeholder-count="31"><button type="button" onClick="{{{{d.go}}}}" aria-label="{{{{d.label}}}}" style="height: 44px; {MID}"><span style="width: 36px; height: 36px; border-radius: 12px; background: {{{{d.bg}}}}; color: {{{{d.ink}}}}; font-size: 15px; font-weight: {{{{d.w}}}}; {MID}">{{{{d.n}}}}</span></button></sc-for></div>
<p style="margin: 12px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{{{calText}}}}</p>''')
STATS3='<section aria-label="Totals" style="flex: none; border-radius: 24px; background: $card; padding: 16px; display: flex; gap: 8px"><sc-for list="{{nums}}" as="n" hint-placeholder-count="3"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 20px; line-height: 26px; font-weight: 700">{{n.v}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{n.l}}</span></span></sc-for></section>'
DET=IF('detail',f'''<div style="position: absolute; z-index: 1; inset: 0; background: $page">{bar(B('closeW','Back to history',IB,BACK),B('edit','Edit workout','height: 44px; padding: 0 16px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700','Edit'))}
<main style="{SCR}"><div style="flex: none"><h1 style="{H1}">{{{{day}}}}</h1><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{{{when}}}}</p></div>{STATS3}
{IF('hasDesc','<section aria-label="Description" style="flex: none; border-radius: 24px; background: $card; padding: 16px; font-size: 17px; line-height: 22px">{{desc}}</section>')}
<sc-for list="{{{{exs}}}}" as="e" hint-placeholder-count="4"><section aria-label="{{{{e.n}}}}" style="flex: none; border-radius: 24px; background: $card; padding: 4px 16px 12px">{B('noop','{{e.n}}, open exercise','width: 100%; min-height: 44px; display: flex; align-items: center; gap: 8px; text-align: left','<span style="flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{{e.n}}</span><span style="display: flex; color: $sec">'+RIGHT+'</span>')}{IF('e.hasNote',f'<p style="margin: 0 0 8px; display: flex; align-items: center; gap: 4px; font-size: 14px; line-height: 18px; color: $sec">{NOTE}{{{{e.note}}}}</p>')}<sc-for list="{{{{e.sets}}}}" as="s" hint-placeholder-count="3"><div style="min-height: 30px; display: flex; align-items: center"><span style="width: 24px; font-size: 14px; color: $sec">{{{{s.n}}}}</span><span style="flex: 1; font-size: 17px; line-height: 22px; font-weight: 600">{{{{s.t}}}}</span>{IF('s.rec',f'<span style="display: flex; align-items: center; gap: 4px; font-size: 14px; font-weight: 700; color: $gold">{MEDAL}Record</span>')}</div></sc-for></section></sc-for>
{B('askDel','Delete workout','height: 44px; flex: none; color: $red; font-size: 15px; font-weight: 600','Delete workout')}</main></div>''')
def fld(h,act,al): return B(act,al,'height: 44px; border-radius: 12px; background: $raised; font-size: 20px; font-weight: 700',h)
GE='display: grid; grid-template-columns: {{e.cols}}; column-gap: 8px; align-items: center; text-align: center'
EDT=IF('editing',f'''<div style="position: absolute; z-index: 1; inset: 0; background: $page">{bar(B('cancel','Cancel, leave without saving',IB,X22),'')}
<main style="{SCR.replace('bottom: 0','bottom: 102px').replace('0 16px 34px','0 16px 24px')}"><h1 style="{H1}">Edit workout</h1>
<section aria-label="Time" style="flex: none; border-radius: 24px; background: $card; padding: 4px 16px; display: flex; flex-direction: column">{line_('noop','Start','startText')}{line_('noop','End','endText')}{line_('noop','Duration','lenText',True)}</section>
<section aria-label="Description" style="flex: none; border-radius: 24px; background: $card; padding: 16px"><h2 style="{H2}">Description</h2><div role="textbox" aria-label="Description" style="margin-top: 8px; min-height: 44px; box-sizing: border-box; border-radius: 12px; background: $none; padding: 12px; font-size: 15px; line-height: 20px; color: {{{{descInk}}}}">{{{{descField}}}}</div></section>
<sc-for list="{{{{eds}}}}" as="e" hint-placeholder-count="3"><section aria-label="{{{{e.n}}}}" style="flex: none; border-radius: 24px; background: $card; padding: 4px 16px 16px"><div style="display: flex; align-items: center"><h2 style="{H2}; flex: 1">{{{{e.n}}}}</h2>{B('e.remove','Remove {{e.n}}','height: 44px; color: $red; font-size: 15px; font-weight: 600','Remove')}</div>
{B('noop','Note for {{e.n}}','width: 100%; min-height: 44px; box-sizing: border-box; padding: 8px 12px; border-radius: 12px; background: $none; display: flex; align-items: center; gap: 8px; text-align: left; font-size: 15px; line-height: 20px','<span style="display: flex; color: $sec">'+NOTE+'</span><span style="flex: 1; color: {{e.noteInk}}">{{e.note}}</span><span style="font-weight: 600; color: $acc">{{e.noteBtn}}</span>')}
<div aria-hidden="true" style="{GE}; margin-top: 4px; height: 24px; font-size: 12px; font-weight: 600; color: $sec"><sc-for list="{{{{e.heads}}}}" as="h" hint-placeholder-count="4"><span>{{{{h.t}}}}</span></sc-for></div>
<sc-for list="{{{{e.sets}}}}" as="s" hint-placeholder-count="3"><div style="{GE}; height: 52px"><span style="font-size: 17px; font-weight: 700">{{{{s.n}}}}</span>{fld('{{s.a}}','s.addA','{{s.al}}')}{IF('e.two',fld('{{s.b}}','s.addB','{{s.b}} reps, edit'))}{B('s.del','Remove set {{s.n}}',IB+'; color: {{e.delInk}}',MINUS)}</div></sc-for>
<div style="margin-top: 4px; display: flex">{ADDB('e.add')}</div></section></sc-for>
<button type="button" style="width: 100%; height: 52px; flex: none; border-radius: 26px; background: $card; font-size: 17px; font-weight: 700; {MID}; gap: 4px">{PLUS}Add exercise</button></main>
{DK}{B('save','Save changes','flex: 1; height: 56px; border-radius: 28px; '+DARK,'Save changes')}</div></div>''')
def ask(c,close,label,title,text,l1,a1,l2): return sheet(c,close,label,f'<h2 style="{H2}">{title}</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{text}</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B(a1,l1,"height: 56px; border-radius: 28px; background: $raised; color: $red; font-size: 17px; font-weight: 700",l1)}{B(close,l2,"height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700",l2)}</div>')
DELS=ask('delOpen','closeDel','Delete workout','Delete this workout?','Its sets leave your history. Your records and stats are counted again without them.','Delete workout','del','Keep workout')
LEAVE=ask('leaveOpen','closeLeave','Discard changes','Discard changes?','Your edits to this workout will be lost.','Discard changes','leave','Keep editing')
GONE=IF('gone','<div role="status" style="position: absolute; left: 16px; right: 16px; bottom: 34px; height: 52px; border-radius: 26px; background: $raised; padding: 0 4px 0 20px; display: flex; align-items: center; justify-content: space-between; font-size: 15px; font-weight: 600"><span>Workout deleted</span>'+B('undoDel','Undo','height: 44px; padding: 0 16px; font-size: 15px; font-weight: 700; color: $acc','Undo')+'</div>')
HIS=f'{WRAP}\n{LISTP}\n{GONE}\n{DET}{EDT}{CALS}{DELS}{LEAVE}\n</div>'
JH='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { q: '', cal: false, cm: 1, w: null, ed: null, dirty: false, ask: false, leave: false, off: null, ...@S0 };
  }
  renderVals() {
    const ALL = @DATA;
    const s = this.state, put = (o) => this.setState(o), LN = '@LN';
    const sets = (n) => n + (n === 1 ? ' set' : ' sets'), count = (w) => w.ex.reduce((t, e) => t + e.s.length, 0), hm = (n) => (n >= 60 ? Math.floor(n / 60) + ' h ' : '') + (n % 60) + ' min';
    const L = ALL.map((w, i) => ({ ...w, i })).filter((w) => w.i !== s.off && (!s.q || w.ex.some((e) => e.n.toLowerCase().includes(s.q))));
    const months = [];
    L.forEach((w) => {
      if (!months.length || months[months.length - 1].name !== w.m) months.push({ name: w.m, rows: [] });
      const M = months[months.length - 1], names = w.ex.map((e) => e.n), recs = w.ex.reduce((t, e) => t + e.s.filter((x) => x[1]).length, 0), hit = s.q && w.ex.find((e) => e.n.toLowerCase().includes(s.q));
      const sub = hit ? hit.t : w.t + (w.sa ? '' : ' · ' + hm(w.min)) + ' · ' + sets(count(w));
      const title = hit ? hit.n : names.length > 3 ? names.slice(0, 2).join(', ') + ' and\u00a0' + (names.length - 2) + '\u00a0more' : names.join(', ');
      M.rows.push({ d: w.d, wd: w.wd, title, sub, hasDesc: !!w.desc && !hit, desc: w.desc, hasRec: recs > 0 && !hit, recs, line: M.rows.length ? LN : 'transparent', label: w.day + ', ' + w.full + ': ' + title + ', ' + sub, open: () => put({ w: w.i, off: null }) });
    });
    months.forEach((m) => { m.count = m.rows.length + (m.rows.length === 1 ? ' workout' : ' workouts'); });
    // the calendar: months with a workout, and this month (January 2027)
    const CM = [[2027, 1], [2026, 12], [2026, 11], [2026, 10]], MN = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    const [y, mo] = CM[s.cm], lead = (new Date(y, mo - 1, 1).getDay() + 6) % 7, len = new Date(y, mo, 0).getDate(), inM = ALL.map((w, i) => ({ ...w, i })).filter((w) => w.i !== s.off && w.ym[0] === y && w.ym[1] === mo);
    const days = Array.from({ length: lead + len }, (_, j) => {
      const n = j - lead + 1, w = inM.find((x) => x.d === n), now = s.cm === 0 && n === 1;
      return n < 1 ? { n: '', bg: 'transparent', ink: '$sec', w: 500, label: 'empty', go: () => {} } : { n, bg: w ? '$acc' : now ? '$raised' : 'transparent', ink: w ? '$on' : now ? '$text' : '$sec', w: w || now ? 700 : 500, label: MN[mo - 1] + ' ' + n + (w ? ', open workout' : ', no workout') + (now ? ', today' : ''), go: w ? () => put({ cal: false, w: w.i, off: null }) : () => {} };
    });
    const W = s.w === null ? null : ALL[s.w], E = s.ed;
    const upd = (k, f) => put({ dirty: true, ed: E.map((e, j) => (j === k ? { ...e, s: f(e.s) } : e)) });
    const mmss = (n) => Math.floor(n / 60) + ':' + String(n % 60).padStart(2, '0');
    return {
      noop: () => {}, some: ALL.length > 0, months, hasQ: !!s.q, qText: s.q || 'Search', qInk: s.q ? '$text' : '$sec', search: () => put({ q: 'squat' }), clearQ: () => put({ q: '' }),
      none: L.length === 0, noneTitle: ALL.length ? 'No workout found' : 'No workouts yet', noneText: ALL.length ? 'Try another exercise name.' : 'Finish your first workout and it shows up here.',
      calOpen: s.cal, openCal: () => put({ cal: true }), closeCal: () => put({ cal: false }), calName: MN[mo - 1] + ' ' + y, days, calText: inM.length ? inM.length + ' workouts. Tap a day to open it.' : 'No workouts in this month yet.',
      calPrev: () => put({ cm: Math.min(CM.length - 1, s.cm + 1) }), calNext: () => put({ cm: Math.max(0, s.cm - 1) }), prevInk: s.cm < CM.length - 1 ? '$text' : '$line', nextInk: s.cm ? '$text' : '$line',
      detail: !!W && !E, editing: !!W && !!E, closeW: () => put({ w: null }), day: W ? W.day : '', when: W ? W.full + ', ' + W.t + (W.sa ? '' : ' to ' + W.e) : '',
      nums: !W ? [] : (W.sa ? [] : [{ v: hm(W.min), l: 'Duration' }]).concat({ v: count(W), l: 'Sets' }, { v: W.vol + ' kg', l: 'Volume' }), hasDesc: !!W && !!W.desc, desc: W ? W.desc : '',
      exs: W ? W.ex.map((e) => ({ n: e.n, hasNote: !!e.note, note: e.note, sets: e.s.map((x, j) => ({ n: j + 1, t: x[0], rec: !!x[1] })) })) : [],
      edit: () => put({ ed: W.ex.map((e) => ({ ...e })), dirty: false }), startText: W ? W.wd + ', ' + W.full.split(',')[0] + ', ' + W.t : '', endText: W ? W.e || W.t : '', lenText: W ? hm(W.min) : '', descField: W && W.desc ? W.desc : 'How did your workout go?', descInk: W && W.desc ? '$text' : '$sec',
      eds: E ? E.map((e, k) => ({ n: e.n, two: e.k === 'w', cols: e.k === 'w' ? '32px minmax(0, 1fr) minmax(0, 1fr) 44px' : '32px minmax(0, 1fr) 44px', heads: (e.k === 'w' ? ['Set', 'kg', 'Reps', ''] : ['Set', e.k === 't' ? 'Time' : 'Reps', '']).map((t) => ({ t })),
        note: e.note || 'No note', noteInk: e.note ? '$text' : '$sec', noteBtn: e.note ? 'Edit' : 'Add note', delInk: e.s.length > 1 ? '$sec' : '$line', remove: () => put({ dirty: true, ed: E.filter((x, j) => j !== k) }), add: () => upd(k, (S) => [...S, S[S.length - 1]]),
        sets: e.s.map((x, j) => ({ n: j + 1, a: e.k === 't' ? mmss(x[2]) : x[2], b: x[3], al: (e.k === 't' ? mmss(x[2]) : x[2] + (e.k === 'w' ? ' kg' : ' reps')) + ', edit', addA: () => upd(k, (S) => S.map((z, m) => (m === j ? [z[0], z[1], z[2] + (e.k === 'w' ? 2.5 : 1), z[3]] : z))), addB: () => upd(k, (S) => S.map((z, m) => (m === j ? [z[0], z[1], z[2], z[3] + 1] : z))), del: () => e.s.length > 1 && upd(k, (S) => S.filter((z, m) => m !== j)) })) })) : [],
      save: () => put({ ed: null, dirty: false }), cancel: () => put(s.dirty ? { leave: true } : { ed: null }), leaveOpen: s.leave, closeLeave: () => put({ leave: false }), leave: () => put({ leave: false, ed: null, dirty: false }),
      delOpen: s.ask, askDel: () => put({ ask: true }), closeDel: () => put({ ask: false }), del: () => put({ ask: false, off: s.w, w: null }), gone: s.off !== null, undoDel: () => put({ off: null })
    };
  }
}'''
def his(k,t,st='{}',data=None,h=844):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'
    js=JH.replace('@S0',st).replace('@LN',ln); z=system(pg(HIS,js,k,t),k).replace('@DATA',json.dumps(WK if data is None else data,ensure_ascii=False,separators=(',',':')))
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
I28=next(i for i,x in enumerate(WK) if x['d']==28 and x['ym']==[2026,12]); ED="ed: JSON.parse('%s')"%json.dumps(WK[I28]['ex'],ensure_ascii=False).replace("'","")
Y19=29970; H19=1276
B19=[('N18-History-Dark','History: try it','f1d','{}',None,844),('N18-History-Light','History: light','f1l','{}',None,844),('N18-Calendar-Dark','Find a day','f1d','{ cal: true, cm: 1 }',None,844),('N18-Search-Dark','Search: squat','f1d',"{ q: 'squat' }",None,844),('N18-New-Dark','No workouts yet','f1d','{}',[],844),
('N19-Workout-Dark','Past workout: full page','f1d','{ w: %d }'%I28,None,H19),('N19-Workout-Light','Past workout: light','f1l','{ w: %d }'%I28,None,H19),('N19-Edit-Dark','Edit a past workout','f1d','{ w: %d, %s }'%(I28,ED),None,844),('N19-Delete-Dark','Delete a workout','f1d','{ w: %d, ask: true }'%I28,None,844)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st,da,h) in enumerate(B19):
    z=his(k,t,st,da,h); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y19,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb9']={"x":0,"y":Y19-260,"text":'History, and one past workout',"kind":"title1","maxW":4150,"w":240}; idx['noteOrder'].append('tb9')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']),len(WK))
