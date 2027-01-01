import io,contextlib,os
with contextlib.redirect_stdout(io.StringIO()): exec(open('19_history.py').read())
# A routine (new and edit), and the page to add exercises. The exercise list is the app's own: copy gym_app_winter/assets/exercises.json next to the scripts.
CATA=[[x['name'],x['category'],', '.join(x['muscles']),'t' if x['trackingType']=='Time Based' else 'b' if x['exerciseType']=='Bodyweight' else 'w'] for x in json.load(open('exercises.json'))]
CATA.append(['Cable Hip Abduction','Legs','Glutes','w',1])     # one of the user's own exercises
last={}
for x in LOG:
    L=last.setdefault(x['n'],[x['d'],[]])
    if L[0]!=x['d']: L[0],L[1]=x['d'],[]
    L[1].append([x['kg'],x['reps']] if KIND(x['n'])=='w' else [x['reps'] or x['sec']])
names={c[0] for c in CATA}; LAST_={n:[f"{v[0]:%b} {v[0].day}",v[1]] for n,v in last.items() if n in names}
RECENT=[n for n,_ in sorted(((n,v[0]) for n,v in last.items() if n in names),key=lambda q:q[1],reverse=True)][:5]
print(len(CATA),RECENT,[n for n in last if n not in names])
SM='font-size: 14px; line-height: 18px; color: $sec'
FIELDBOX='flex: none; border-radius: 12px; background: $card; display: flex; align-items: center'
DOCK2=lambda act,hole: f'{DK}{B(act,"{{"+hole+"}}","flex: 1; height: 56px; border-radius: 28px; "+DARK,"{{"+hole+"}}")}</div>'
EDR=f'''{bar(B('leaveR','Close',IB,X22),'')}
<main style="{SCR.replace('bottom: 0','bottom: 102px').replace('0 16px 34px','0 16px 24px')}"><h1 style="{H1}">{{{{rTitle}}}}</h1>
{B('typeName','Routine name, {{nameText}}',FIELDBOX+'; min-height: 56px; padding: 0 16px; font-size: 20px; line-height: 26px; font-weight: 700; text-align: left; color: {{nameInk}}','{{nameText}}')}
{IF('empty',f'<section style="flex: none; border-radius: 24px; background: $card; padding: 24px 16px; text-align: center"><h2 style="{H2}">No exercises yet</h2><p style="margin: 8px 0 0; font-size: 15px; line-height: 20px; color: $sec">A routine is a plan that you can start again and again. Add the exercises, set your targets, and save.</p></section>')}
<sc-for list="{{{{eds}}}}" as="e" hint-placeholder-count="3"><section aria-label="{{{{e.n}}}}" style="flex: none; border-radius: 24px; background: $card; padding: 4px 16px 16px"><div style="display: flex; align-items: center"><h2 style="{H2}; flex: 1">{{{{e.n}}}}</h2>{B('e.options','{{e.n}} options',IB+'; margin-right: -12px; color: $sec',DOTS)}</div>{IF('e.hasFrom',f'<p style="margin: -4px 0 4px; {SM}">{{{{e.from}}}}</p>')}
<div aria-hidden="true" style="{GE}; height: 24px; font-size: 12px; font-weight: 600; color: $sec"><sc-for list="{{{{e.heads}}}}" as="h" hint-placeholder-count="4"><span>{{{{h.t}}}}</span></sc-for></div>
<sc-for list="{{{{e.sets}}}}" as="s" hint-placeholder-count="3"><div style="{GE}; height: 52px"><span style="font-size: 17px; font-weight: 700">{{{{s.n}}}}</span>{fld('{{s.a}}','s.addA','{{s.al}}')}{IF('e.two',fld('{{s.b}}','s.addB','{{s.b}} reps, edit'))}{B('s.del','Remove set {{s.n}}',IB+'; color: {{e.delInk}}',MINUS)}</div></sc-for>
<div style="margin-top: 4px; display: flex">{ADDB('e.add')}</div></section></sc-for>
{IF('filled',B('openAdd','Add exercises',f'width: 100%; height: 52px; flex: none; border-radius: 26px; background: $card; font-size: 17px; font-weight: 700; {MID}; gap: 4px',PLUS+'Add exercises'))}</main>
{DOCK2('main','mainText')}'''
PLUSS=i2('<path d="M12 5v14M5 12h14"></path>',20)
ROWX=f'''<div style="display: flex; align-items: center; background: {{{{x.line}}}}">{B('x.pick','{{x.al}}','flex: 1; min-width: 0; min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 12px; text-align: left',f'<span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600; color: {{{{x.ink}}}}">{{{{x.n}}}}</span><span style="{SM}">{{{{x.sub}}}}</span></span>'+IF('x.free',f'<span style="width: 36px; height: 36px; border-radius: 12px; background: {{{{x.bg}}}}; color: {{{{x.mark}}}}; {MID}">{IF("x.on",CK)}{IF("x.off",PLUSS)}</span>'),' aria-pressed="{{x.on}}"')}{IF('x.mine',B('x.more','{{x.n}} options',IB+'; margin-right: -12px; color: $sec',DOTS))}</div>'''
ADDP=IF('adding',f'''<div style="position: absolute; z-index: 1; inset: 0; background: $page">{bar(B('closeAdd','Back to the routine',IB,BACK),B('noop','Create your own exercise',f'height: 44px; padding: 0 16px 0 12px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700; display: flex; align-items: center; gap: 4px',PLUS+'Create'))}
<main style="{SCR.replace('bottom: 0','bottom: {{addB}}').replace('0 16px 34px','0 16px 24px')}"><h1 style="{H1}">{{{{addTitle}}}}</h1>{IF("isRep",f'<p style="margin: -8px 0 0; {SM}">Instead of {{{{repName}}}}. Your sets stay if you log both in the same way.</p>')}
<div style="{FIELDBOX}; height: 44px; padding-left: 12px">{B('search','Search exercises','flex: 1; height: 44px; display: flex; align-items: center; gap: 8px; font-size: 17px; text-align: left; color: {{qInk}}',f'<span style="display: flex; color: $sec">{SRCH}</span>{{{{qText}}}}')}{IF('hasQ',B('clearQ','Clear search',IB+'; color: $sec',X22))}</div>
{B('openMus','Show: {{musText}}','flex: none; align-self: flex-start; height: 44px; margin: -8px 0; display: flex; align-items: center; gap: 4px; font-size: 15px; font-weight: 600; color: $acc','{{musText}}'+i2('<path d="M6 9l6 6 6-6"></path>',16))}
<sc-for list="{{{{groups}}}}" as="g" hint-placeholder-count="2"><section aria-label="{{{{g.name}}}}" style="flex: none; margin-top: 8px"><h2 style="{H2}; margin-bottom: 12px">{{{{g.name}}}}</h2><div style="border-radius: 24px; background: $card; padding: 4px 16px"><sc-for list="{{{{g.rows}}}}" as="x" hint-placeholder-count="5">{ROWX}</sc-for></div></section></sc-for>
{IF('none',f'<section style="flex: none; border-radius: 24px; background: $card; padding: 24px 16px 16px; text-align: center"><h2 style="{H2}">No “{{{{q}}}}” in the list</h2><p style="margin: 8px 0 16px; font-size: 15px; line-height: 20px; color: $sec">Make it your own exercise. You choose its muscles and how you log it.</p>{B("noop","Create it","width: 100%; height: 56px; border-radius: 28px; "+DARK,"Create “{{q}}”")}</section>')}</main>
{IF('hasSel',DOCK2('addSel','addText'))}</div>''')
MUS=sheet('musOpen','closeMus','Show',f'<h2 style="{H2}; margin-bottom: 8px">Show</h2><sc-for list="{{{{musList}}}}" as="m" hint-placeholder-count="9">'+B('m.pick','{{m.t}}','height: 52px; display: flex; align-items: center; gap: 8px; font-size: 17px; font-weight: 600; text-align: left',f'<span style="flex: 1">{{{{m.t}}}}</span><span style="{SM}">{{{{m.c}}}}</span><span style="width: 20px; display: flex; color: $acc">{IF("m.on",CK)}</span>',' aria-pressed="{{m.on}}"')+'</sc-for>')
OPR=sheet('optOpen','closeOpt','Exercise options',f'<h2 style="{H2}; margin-bottom: 8px">{{{{optName}}}}</h2>'+''.join(B(a,t,f'height: 52px; display: flex; align-items: center; gap: 12px; font-size: 17px; font-weight: 600{c}',ic_+t) for ic_,t,c,a in((MOVE,'Change the order','','openOrder'),(SWAP,'Replace exercise','','startRep'),(TRASH,'Remove exercise','; color: $red','removeEx'))))
OWN=sheet('ownOpen','closeOwn','Your exercise',f'<h2 style="{H2}">{{{{ownName}}}}</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">Your own exercise. Past workouts keep their sets in both cases.</p>'+''.join(B('closeOwn',t,'min-height: 60px; margin-top: 8px; display: flex; flex-direction: column; justify-content: center; text-align: left',f'<span style="font-size: 17px; line-height: 22px; font-weight: 600{c}">{t}</span><span style="{SM}">{u}</span>') for t,u,c in(('Move to Recently deleted','You can bring it back from the Exercises tab',''),('Delete for good','It shows as “(Deleted)” in your history','; color: $red'))))
ORDS=sheet('ordOpen','closeOrd','Change the order',f'<h2 style="{H2}; margin-bottom: 8px">Change the order</h2><sc-for list="{{{{ord}}}}" as="o" hint-placeholder-count="3"><div style="height: 52px; display: flex; align-items: center; background: {{{{o.line}}}}"><span style="flex: 1; font-size: 17px; line-height: 22px; font-weight: 600">{{{{o.n}}}}</span>{B("o.move","Move {{o.n}}",IB+"; margin-right: -12px; color: $sec",GRIP)}</div></sc-for>{B("closeOrd","Done","margin-top: 16px; height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700","Done")}')
LVR=sheet('leaveOpen','closeLeave','Leave without saving',f'<h2 style="{H2}">{{{{leaveTitle}}}}</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">If you leave without saving, your changes are lost.</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B("saveLeave","Save routine","height: 56px; border-radius: 28px; "+DARK,"Save routine")}{B("closeLeave","Keep editing","height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700","Keep editing")}{B("drop","Discard","height: 56px; border-radius: 28px; background: $raised; color: $red; font-size: 17px; font-weight: 700","Discard")}</div>')
RES=sheet('resOpen','closeRes','Deleted exercise',f'<h2 style="{H2}">You deleted Squat recently</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">Bring it back with its history, or start new? If you start new, past sets show as “Squat (Deleted)”. Nothing changes until you log a set.</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B("closeRes","Bring back with history","height: 56px; border-radius: 28px; "+DARK,"Bring back with history")}{B("closeRes","Start new","height: 56px; border-radius: 28px; background: $raised; color: $red; font-size: 17px; font-weight: 700","Start new")}</div>')
MSG=IF('hasMsg','<div role="status" style="position: absolute; z-index: 1; left: 16px; right: 16px; bottom: 110px; height: 52px; border-radius: 26px; background: $raised; padding: 0 20px; display: flex; align-items: center; font-size: 15px; font-weight: 600">{{msg}}</div>')
ROU=f'{WRAP}\n{EDR}\n{MSG}{ADDP}{MUS}{OPR}{OWN}{ORDS}{LVR}{RES}\n</div>'
JR='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { edit: false, name: '', ex: [], add: false, sel: [], q: '', mus: '', musOpen: false, opt: null, own: null, ord: false, leave: false, rep: null, restore: false, fresh: false, msg: '', dirty: false, ...@S0 };
  }
  renderVals() {
    const CAT = @CATA.filter((c) => !this.state.fresh || !c[4]), LAST = @LAST, RECENT = @RECENT;
    const s = this.state, put = (o) => this.setState({ msg: '', ...o }), LN = '@LN';
    const mmss = (n) => Math.floor(n / 60) + ':' + String(n % 60).padStart(2, '0'), kind = (n) => CAT.find((c) => c[0] === n)[3];
    const make = (n) => (LAST[n] ? { n, from: LAST[n][0], s: LAST[n][1] } : { n, from: '', s: [[]] });
    const upd = (k, f) => put({ dirty: true, ex: s.ex.map((e, j) => (j === k ? { ...e, s: f(e.s) } : e)) });
    const swap = (k) => () => { const L = s.ex.slice(), j = k === L.length - 1 ? k - 1 : k + 1; if (j < 0) return; [L[k], L[j]] = [L[j], L[k]]; put({ ex: L, dirty: true }); };
    const inR = (n) => s.ex.some((e) => e.n === n), q = s.q.toLowerCase();
    const row = (c, i) => { const on = s.sel.includes(c[0]), used = inR(c[0]); return { n: c[0], sub: used ? 'Already in this routine' : (c[4] ? 'Yours · ' : '') + c[2], on, off: !on, free: !used, mine: !!c[4], more: () => put({ own: c[0] }), ink: used ? '$sec' : '$text', bg: on ? '$acc' : '$none', mark: on ? '$on' : '$text', line: i ? LN : 'transparent',
      al: c[0] + (used ? ', already in this routine' : on ? ', selected' : ', select'), pick: used ? () => {} : s.rep !== null ? () => put({ dirty: true, rep: null, add: false, q: '', mus: '', ex: s.ex.map((e, j) => (j !== s.rep ? e : kind(e.n) === kind(c[0]) ? { ...e, n: c[0], from: '' } : make(c[0]))) }) : () => put({ sel: on ? s.sel.filter((n) => n !== c[0]) : [...s.sel, c[0]] }) }; };
    const hits = CAT.filter((c) => (!q || c[0].toLowerCase().includes(q) || c[2].toLowerCase().includes(q)) && (!s.mus || c[1] === s.mus));
    const cats = [...new Set(CAT.map((c) => c[1]))].sort(), groups = [];
    if (!q && !s.mus && RECENT.length && !s.fresh) groups.push({ name: 'Used recently', rows: RECENT.map((n) => CAT.find((c) => c[0] === n)).map(row) });
    cats.forEach((g) => { const L = hits.filter((c) => c[1] === g); if (L.length) groups.push({ name: g, rows: L.map(row) }); });
    const count = (n) => n + (n === 1 ? ' exercise' : ' exercises'), typed = 'Push day';
    const save = () => (!s.ex.length ? put({ msg: 'Add an exercise first', leave: false }) : s.name ? put({ msg: 'Routine saved', dirty: false, leave: false }) : put({ msg: 'Give the routine a name first', leave: false }));
    return {
      noop: () => {}, rTitle: s.edit ? 'Edit routine' : 'New routine', nameText: s.name || 'Routine name', nameInk: s.name ? '$text' : '$sec', typeName: () => put({ name: typed, dirty: true }),
      empty: !s.ex.length, filled: s.ex.length > 0, mainText: s.ex.length ? 'Save routine' : 'Add exercises', main: s.ex.length ? save : () => put({ add: true }), openAdd: () => put({ add: true }),
      hasMsg: !!s.msg, msg: s.msg, leaveR: () => (s.dirty ? put({ leave: true }) : put({})), leaveOpen: s.leave, closeLeave: () => put({ leave: false }), leaveTitle: s.edit ? 'Save your changes?' : 'Save this routine?', saveLeave: save, drop: () => put({ leave: false, ex: [], name: '', edit: false, dirty: false }),
      eds: s.ex.map((e, k) => { const t = kind(e.n), two = t === 'w'; return { n: e.n, two, hasFrom: !!e.from, from: 'Filled from your last time, ' + e.from, cols: two ? '32px minmax(0, 1fr) minmax(0, 1fr) 44px' : '32px minmax(0, 1fr) 44px', heads: (two ? ['Set', 'kg', 'Reps', ''] : ['Set', t === 't' ? 'Time' : 'Reps', '']).map((h) => ({ t: h })),
        delInk: e.s.length > 1 ? '$sec' : '$line', options: () => put({ opt: k }), add: () => upd(k, (S) => [...S, S[S.length - 1]]),
        sets: e.s.map((x, j) => { const a = x[0] === undefined ? '–' : t === 't' ? mmss(x[0]) : x[0]; const ch = (m, by) => () => upd(k, (S) => S.map((z, i) => (i === j ? (two ? [0, 1] : [0]).map((p) => (z[p] || 0) + (p === m ? by : 0)) : z)));
          return { n: j + 1, a, b: x[1] === undefined ? '–' : x[1], al: a + (two ? ' kg' : t === 't' ? '' : ' reps') + ', edit', addA: ch(0, two ? 2.5 : t === 't' ? 30 : 1), addB: ch(1, 1), del: () => e.s.length > 1 && upd(k, (S) => S.filter((z, i) => i !== j)) }; }) }; }),
      adding: s.add, addTitle: s.rep === null ? 'Add exercises' : 'Replace exercise', isRep: s.rep !== null, repName: s.rep === null ? '' : s.ex[s.rep].n, startRep: () => put({ rep: s.opt, opt: null, add: true }), resOpen: s.restore, closeRes: () => put({ restore: false }), closeAdd: () => put({ rep: null, add: false, sel: [], q: '', mus: '' }), q: s.q, hasQ: !!s.q, qText: s.q || 'Search', qInk: s.q ? '$text' : '$sec', search: () => put({ q: 'curl' }), clearQ: () => put({ q: '' }), groups, none: !hits.length,
      musText: s.mus || 'All muscles', openMus: () => put({ musOpen: true }), closeMus: () => put({ musOpen: false }), musOpen: s.musOpen, musList: [''].concat(cats).map((m) => ({ t: m || 'All muscles', c: CAT.filter((c) => !m || c[1] === m).length, on: m === s.mus, pick: () => put({ mus: m, musOpen: false }) })),
      addB: s.sel.length ? '102px' : '0', hasSel: s.sel.length > 0, addText: 'Add ' + count(s.sel.length), addSel: () => put({ ex: s.ex.concat(s.sel.map(make)), sel: [], add: false, q: '', mus: '', dirty: true }),
      optOpen: s.opt !== null, optName: s.opt !== null && s.ex[s.opt] ? s.ex[s.opt].n : '', closeOpt: () => put({ opt: null }), openOrder: () => put({ opt: null, ord: true }), removeEx: () => put({ dirty: true, ex: s.ex.filter((e, j) => j !== s.opt), opt: null }),
      ownOpen: !!s.own, ownName: s.own || '', closeOwn: () => put({ own: null }), ordOpen: s.ord, closeOrd: () => put({ ord: false }), ord: s.ex.map((e, k) => ({ n: e.n, line: k ? LN : 'transparent', move: swap(k) }))
    };
  }
}'''
def rou(k,t,st='{}',h=844):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'; J=lambda v:json.dumps(v,ensure_ascii=False,separators=(',',':'))
    z=system(pg(ROU,JR.replace('@S0',st).replace('@LN',ln),k,t),k).replace('@CATA',J(CATA)).replace('@LAST',J(LAST_)).replace('@RECENT',J(RECENT))
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
PUSH=['Bench Press','Overhead Press','Dips']; EXS=json.dumps([dict(n=n,**{'from':LAST_[n][0]},s=LAST_[n][1]) for n in PUSH])
EXO=json.dumps([dict(n=n,**{'from':''},s=LAST_[n][1]) for n in PUSH])
Y20=31610; H20=1356
B20=[('N20-Routine-New-Dark','New routine: try it','f1d','{}',844),('N20-Routine-Full-Dark','New routine: filled in','f1d',"{ name: 'Push day', dirty: true, ex: %s }"%EXS,H20),('N20-Routine-Edit-Light','Edit routine: light','f1l',"{ edit: true, name: 'Push day', ex: %s }"%EXO,844),('N20-Order-Dark','Change the order','f1d',"{ edit: true, name: 'Push day', ord: true, ex: %s }"%EXO,844),('N20-Leave-Dark','Close without saving','f1d',"{ edit: true, name: 'Push day', dirty: true, leave: true, ex: %s }"%EXO,844),
('N21-Add-Dark','Add exercises','f1d','{ add: true }',844),('N21-Add-Selected-Dark','Pick several at once','f1d',"{ name: 'Push day', ex: %s, add: true, mus: 'Chest', sel: ['Incline Bench Press', 'Cable Crossover'] }"%EXO,844),('N21-Add-Light','Add exercises: light','f1l',"{ add: true, sel: ['Plank'] }",844),
('N21-Muscles-Dark','Show one muscle group','f1d','{ add: true, musOpen: true }',844),('N21-Search-Dark','Search: curl','f1d',"{ add: true, q: 'curl' }",844),('N21-Not-Found-Dark','Not in the list','f1d',"{ add: true, q: 'Zercher Squat' }",844),
('N21-Replace-Dark','Replace one exercise','f1d',"{ edit: true, name: 'Push day', rep: 0, add: true, mus: 'Chest', ex: %s }"%EXO,844),('N21-Own-Dark','Options of your own exercise','f1d',"{ add: true, mus: 'Legs', own: 'Cable Hip Abduction' }",844),('N21-Restore-Dark','In a workout: an exercise you deleted','f1d',"{ add: true, mus: 'Legs', restore: true }",844),('N21-New-User-Light','Add exercises: new user','f1l','{ add: true, fresh: true }',844)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st,h) in enumerate(B20):
    z=rou(k,t,st,h); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y20,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tc1']={"x":0,"y":Y20-260,"text":'Routine, and add exercises',"kind":"title1","maxW":4600,"w":240}; idx['noteOrder'].append('tc1')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
