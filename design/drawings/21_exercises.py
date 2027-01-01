import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('20_routine.py').read())
# The Exercises tab, the page to add to it (the one of script 20), and your own exercise (new and edit).
LONG='Single Arm Half Kneeling Cable Lateral Raise Hold'
CAT2=CATA+[[LONG,'Shoulders','Side Delt','t',1]]
dl=lambda d: f'{d:%b} {d.day}'+('' if (TODAY-d).days<330 else f', {d.year}')
bk=lambda d: 0 if (TODAY-d).days<7 else 1 if (TODAY-d).days<28 else 2
WHEN={**{n:v[0] for n,v in last.items()},'Cable Hip Abduction':D.date(2026,11,12),LONG:D.date(2026,10,14),'Hip Thrust':D.date(2026,11,27)}
LIST=[[n,dl(d),bk(d)] for n,d in sorted(WHEN.items(),key=lambda q:q[1],reverse=True)]+[['Pec Deck','',3]]
GONE2={'Hack Squat':['Sep 3',2],'Leg Extension':['Aug 21',2]}
REGS=[[r,[m for m in ORDER if m in REG[r]]] for r in('Chest','Back','Shoulders','Arms','Core','Legs')]; REGS[4][1].append('Cardio')   # Cardio shares the line of Core, so that the sheet needs no scrolling
PARTS=sorted(set(re.findall(r'\{\{c\.(\w+)\}\}',BODY)))
NAV2='<nav aria-label="Main" style="position: absolute; left: 0; right: 0; bottom: 0; height: 84px; box-sizing: border-box; padding: 4px 8px 0; display: flex; align-items: flex-start; background: $page">\n'+''.join(f'<button type="button"{" aria-current=%spage%s"%(chr(34),chr(34)) if i==1 else ""} style="flex: 1; height: 52px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; color: {"$text" if i==1 else "$sec"}; font-size: 12px; line-height: 16px; font-weight: {700 if i==1 else 500}">{i2(d,24)}{n}</button>\n' for i,(n,d) in enumerate(TABS))+'</nav>'
PILL=f'height: 44px; padding: 0 16px 0 12px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700; display: flex; align-items: center; gap: 4px'
SECT='font-size: 15px; line-height: 20px; color: $sec'
def searchbox(v,lab): return f'<div style="{FIELDBOX}; height: 44px; padding-left: 12px">{B(v+"Search",lab,"flex: 1; height: 44px; display: flex; align-items: center; gap: 8px; font-size: 17px; text-align: left; color: {{"+v+"Ink}}",f"""<span style="display: flex; color: $sec">{SRCH}</span>{{{{{v}Text}}}}""")}{IF(v+"Has",B(v+"Clear","Clear search",IB+"; color: $sec",X22))}</div>'
TROW=f'''<div style="position: relative; overflow: hidden; background: {{{{x.line}}}}">{B('x.open','{{x.al}}','width: 100%; min-height: 60px; box-sizing: border-box; padding: 8px {{x.pad}} 8px 0; display: flex; align-items: center; gap: 8px; text-align: left',f'<span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{{{{x.n}}}}</span><span style="{SM}">{{{{x.sub}}}}</span></span>'+IF("x.still",f'<span style="flex: none; {SM}">{{{{x.d}}}}</span><span style="display: flex; color: $sec; margin-right: -4px">{RIGHT}</span>'))}{IF('x.sw',B('x.del','Delete {{x.n}}','position: absolute; right: 0; top: 8px; width: 88px; height: 44px; border-radius: 22px; background: $red; color: $page; font-size: 15px; font-weight: 700','Delete'))}</div>'''
def emptyc(c,t,x,btn): return IF(c,f'<section style="flex: none; border-radius: 24px; background: $card; padding: 24px 16px 16px; text-align: center"><h2 style="{H2}">{t}</h2><p style="margin: 8px 0 16px; {SECT}">{x}</p>{btn}</section>')
TABP=f'''<main style="position: absolute; left: 0; right: 0; top: 0; bottom: 84px; overflow-y: auto; box-sizing: border-box; padding: 56px 16px 24px; display: flex; flex-direction: column; gap: 16px">
<div style="flex: none; min-height: 44px; display: flex; align-items: center; gap: 8px"><h1 style="{H1}; flex: 1">Exercises</h1>{IF('hasGone',B('noop','Recently deleted, {{goneN}} exercises','height: 44px; padding: 0 8px; display: flex; align-items: center; gap: 4px; font-size: 15px; font-weight: 600; color: $sec',TRASH+'{{goneN}}'))}{IF('some',B('openAdd','Add exercises to your list',PILL,PLUS+'Add'))}</div>
{IF('some',searchbox('t','Search your exercises')+B('openMus','Show: {{tMusText}}','flex: none; align-self: flex-start; height: 44px; margin: -8px 0; display: flex; align-items: center; gap: 4px; font-size: 15px; font-weight: 600; color: $acc','{{tMusText}}'+CHEVD))}
<sc-for list="{{{{times}}}}" as="g" hint-placeholder-count="2"><section aria-label="{{{{g.name}}}}" style="flex: none; margin-top: 8px"><h2 style="{H2}; margin-bottom: 12px">{{{{g.name}}}}</h2><div style="border-radius: 24px; background: $card; padding: 4px 16px"><sc-for list="{{{{g.rows}}}}" as="x" hint-placeholder-count="5">{TROW}</sc-for></div></section></sc-for>
{emptyc('tNone','{{noneTitle}}','It can still be in the app’s full list.',B('findAll','Look in all exercises','width: 100%; height: 56px; border-radius: 28px; '+DARK,'Look in all exercises'))}
{emptyc('fresh','No exercises yet','Exercises that you log in a workout show up here. You can also add some now.',B('openAdd','Add exercises','width: 100%; height: 56px; border-radius: 28px; '+DARK,'Add exercises'))}
</main>
{NAV2}'''
ADD2=ADDP.replace('onClick="{{noop}}"','onClick="{{openNew}}"').replace('Back to the routine','Back to your exercises')
TYR=B('o.pick','{{o.t}}. {{o.u}}','width: 100%; min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 12px; text-align: left; background: {{o.line}}',f'<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600; color: {{{{o.ink}}}}">{{{{o.t}}}}</span><span style="{SM}">{{{{o.u}}}}</span></span><span style="width: 20px; display: flex; color: $acc">{IF("o.on",CK)}</span>',' aria-pressed="{{o.on}}"')
def pickrow(act,l,h,ink,line): return B(act,f'{l}: {{{{{h}}}}}, change',f'width: 100%; min-height: 52px; box-sizing: border-box; padding: 12px 0; display: flex; align-items: center; gap: 8px; text-align: left; font-size: 17px; line-height: 22px'+(f'; background: {line}' if line else ''),f'<span style="flex: none; font-weight: 600">{l}</span><span style="flex: 1; text-align: right; font-size: 15px; line-height: 20px; color: {ink}">{{{{{h}}}}}</span><span style="display: flex; color: $sec; margin-right: -4px">{RIGHT}</span>')
BODM=re.sub(r'aria-label="Body[^"]*"','aria-label="{{bodyText}}"',BODY).replace('style="display: block"','style="display: block; margin: 0 auto"')
NEW=IF('making',f'''<div style="position: absolute; z-index: 1; inset: 0; background: $page">{bar(B('closeNew','Close',IB,X22),'')}
<main style="{SCR.replace('bottom: 0','bottom: 102px').replace('0 16px 34px','0 16px 24px')}"><h1 style="{H1}">{{{{newTitle}}}}</h1>
<div style="flex: none">{B('typeName','Name, {{nameText}}',FIELDBOX+'; width: 100%; box-sizing: border-box; min-height: 56px; padding: 12px 16px; font-size: 20px; line-height: 26px; font-weight: 700; text-align: left; color: {{nameInk}}','{{nameText}}')}{IF('hasErr',f'<p role="alert" style="margin: 8px 0 0; font-size: 15px; line-height: 20px; color: $red">{{{{errText}}}}</p>')}{IF('canBack',B('bringBack','Bring it back','height: 44px; margin-bottom: -12px; font-size: 15px; font-weight: 600; color: $acc','Bring it back'))}</div>
<section aria-label="How you log it" style="flex: none; margin-top: 8px"><h2 style="{H2}; margin-bottom: 12px">How you log it</h2><div style="border-radius: 24px; background: $card; padding: 4px 16px"><sc-for list="{{{{types}}}}" as="o" hint-placeholder-count="3">{TYR}</sc-for></div>{IF('busy',f'<p style="margin: 8px 0 0; {SM}">This exercise is in your workout now. Finish the workout to change how you log it.</p>')}</section>
<section aria-label="Muscles" style="flex: none; margin-top: 8px"><h2 style="{H2}; margin-bottom: 12px">Muscles</h2><div style="border-radius: 24px; background: $card; padding: 4px 16px">{pickrow('openMain','Main muscle','mainText','{{mainInk}}','')}{pickrow('openAlso','Also trains','alsoText','{{alsoInk}}','@LN')}{IF('hasBody',f'<div style="padding: 12px 0">{BODM}</div>')}</div><p style="margin: 8px 0 0; {SM}">In Stats, a set counts as 1 for the main muscle and as ½ for each other muscle.</p></section>
{IF('editing',B('delOwn','Delete exercise','height: 44px; flex: none; color: $red; font-size: 15px; font-weight: 600','Delete exercise'))}</main>
{DOCK2('saveNew','saveText')}</div>''')
CHIPS='<sc-for list="{{regs}}" as="g" hint-placeholder-count="3"><div role="group" aria-label="{{g.name}}" style="display: flex; flex-wrap: wrap; gap: 8px"><sc-for list="{{g.ms}}" as="m" hint-placeholder-count="3">'+B('m.pick','{{m.t}}','height: 44px; padding: 0 16px; border-radius: 22px; background: {{m.bg}}; color: {{m.ink}}; font-size: 15px; font-weight: 600','{{m.t}}',' aria-pressed="{{m.on}}"')+'</sc-for></div></sc-for>'
PICK=sheet('pickOpen','closePick','{{pickTitle}}',f'<h2 style="{H2}">{{{{pickTitle}}}}</h2><p style="margin: 4px 0 16px; {SECT}">{{{{pickSub}}}}</p><div style="max-height: 600px; overflow-y: auto; display: flex; flex-direction: column; gap: 16px">{CHIPS}</div>{IF("multi",B("closePick","Done","margin-top: 16px; height: 56px; border-radius: 28px; "+DARK,"Done"))}')
def two(c,close,label,title,text,l1,a1,l2,a2,red2=''): return sheet(c,close,label,f'<h2 style="{H2}">{title}</h2><p style="margin: 4px 0 0; {SECT}">{text}</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B(a1,l1,"height: 56px; border-radius: 28px; "+DARK,l1)}{B(a2,l2,"height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700"+red2,l2)}</div>')
TYC=two('typeAsk','closeType','Change how you log it','{{typeTitle}}','Sets that you logged stay in your history as they were. New sets get their own records and chart. If a routine has this exercise, its planned values are cleared.','Change and save','saveType','Keep it as it was','keepType')
RES2=two('resOpen','closeRes','Deleted exercise','You deleted {{resName}} recently','Bring it back with its history, or start new? If you start new, past sets show as “{{resName}} (Deleted)”.','Bring back with history','resBack','Start new','resNew','; color: $red')
LV2=LVR.replace('Save routine','{{saveText}}')
OWN2=OWN.replace('closeOwn}}" aria-label="Move','ownSoft}}" aria-label="Move').replace('closeOwn}}" aria-label="Delete','ownHard}}" aria-label="Delete')
assert 'ownSoft' in OWN2 and 'ownHard' in OWN2
TOAST=IF('hasMsg',f'<div role="status" style="position: absolute; z-index: 1; left: 16px; right: 16px; bottom: {{{{msgB}}}}; min-height: 52px; box-sizing: border-box; border-radius: 24px; background: $raised; padding: 4px 4px 4px 20px; display: flex; align-items: center; gap: 8px; font-size: 15px; line-height: 20px; font-weight: 600"><span style="flex: 1">{{{{msg}}}}</span>{IF("hasUndo",B("undo","Undo","height: 44px; padding: 0 16px; font-size: 15px; font-weight: 700; color: $acc","Undo"))}</div>')
EXT=f'{WRAP}\n{TABP}\n{ADD2}{NEW}{TOAST}{MUS}{PICK}{OWN2}{TYC}{LV2}{RES2}\n</div>'
JX='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { L: @LIST, D: @DEL, own: [], tq: '', tmus: '', sw: '', add: false, sel: [], q: '', mus: '', musOpen: false, opt: null, c: null, pick: '', err: '', leave: false, typeAsk: false, res: '', msg: '', undo: null, ...@S0 };
  }
  renderVals() {
    const s = this.state, put = (o) => this.setState({ msg: '', undo: null, ...o }), LN = '@LN';
    const ALL = @CATA.filter((c) => !s.own.some((o) => o[0] === c[0] || o[5] === c[0])).concat(s.own).filter((c) => !c[4] || s.L.some((l) => l[0] === c[0]) || s.D[c[0]]);
    const info = (n) => ALL.find((c) => c[0] === n) || [n, '', '', 'w'], fits = (c, q, m) => (!q || (c[0] + ' ' + c[2]).toLowerCase().includes(q.toLowerCase())) && (!m || c[1] === m);
    const mine = s.L.filter((l) => fits(info(l[0]), s.tq, s.tmus)), T = ['Last 7 days', 'Last 4 weeks', 'Earlier', 'Not done yet'];
    const gone = Object.keys(s.D);
    const remove = (n, more) => { const l = s.L.find((x) => x[0] === n); put({ sw: '', L: s.L.filter((x) => x[0] !== n), D: { ...s.D, [n]: [l[1], l[2]] }, msg: 'Moved to Recently deleted', undo: { L: s.L, D: s.D }, ...more }); };
    const times = T.map((name, i) => ({ name, rows: mine.filter((l) => l[2] === i).map((l, k) => { const c = info(l[0]), sub = (c[4] ? 'Yours · ' : '') + c[2]; return { n: l[0], sub, d: l[1], sw: s.sw === l[0], still: s.sw !== l[0], pad: s.sw === l[0] ? '104px' : '0', line: k ? LN : 'transparent', al: l[0] + ', ' + sub + (l[1] ? ', last done ' + l[1] : '') + ', open', open: () => put({ sw: '' }), del: () => remove(l[0]) }; }) })).filter((g) => g.rows.length);
    // the page with all exercises
    const has = (n) => s.L.some((l) => l[0] === n), hits = ALL.filter((c) => fits(c, s.q, s.mus)), cats = [...new Set(ALL.map((c) => c[1]))].sort();
    const row = (c, i) => { const on = s.sel.includes(c[0]), used = has(c[0]); return { n: c[0], sub: used ? 'Already in your list' : (s.D[c[0]] ? 'Recently deleted · ' : '') + (c[4] ? 'Yours · ' : '') + c[2], on, off: !on, free: !used, mine: !!c[4] && used, more: () => put({ opt: c[0] }), ink: used ? '$sec' : '$text', bg: on ? '$acc' : '$none', mark: on ? '$on' : '$text', line: i ? LN : 'transparent', al: c[0] + (used ? ', already in your list' : on ? ', selected' : ', select'), pick: used ? () => {} : () => put({ sel: on ? s.sel.filter((n) => n !== c[0]) : [...s.sel, c[0]] }) }; };
    const groups = cats.map((g) => ({ name: g, rows: hits.filter((c) => c[1] === g).map(row) })).filter((g) => g.rows.length);
    const addAll = (keep) => { const D = { ...s.D }, N = s.sel.map((n) => { const d = D[n]; delete D[n]; return d && keep ? [n, d[0], d[1]] : [n, '', 3]; }); put({ L: s.L.concat(N), D, sel: [], add: false, q: '', mus: '', res: '', tq: '', tmus: '', msg: N.length === 1 ? 'Added to your list' : N.length + ' exercises added' }); };
    const which = s.add ? 'mus' : 'tmus', pool = s.add ? ALL : s.L.map((l) => info(l[0]));
    // your own exercise
    const c = s.c, set = (o) => put({ err: '', c: { ...c, ...o, dirty: true } }), KT = { w: 'weight and reps', b: 'reps only', t: 'time' }, REG = @REG, PARTS = @PARTS;
    const save = (ok) => {
      const n = c.name, low = n.toLowerCase(), old = c.old || '';
      if (!n) return put({ err: 'Give the exercise a name.', leave: false });
      if (low !== old.toLowerCase() && s.D[n]) return put({ err: 'You deleted “' + n + '” recently.', leave: false });
      if (low !== old.toLowerCase() && ALL.some((x) => x[0].toLowerCase() === low)) return put({ err: '“' + n + '” is already in the app. Use it, or choose another name.', leave: false });
      if (!c.main) return put({ msg: 'Choose the main muscle first', leave: false });
      if (old && c.type !== c.was && ok !== true) return put({ typeAsk: true, leave: false });
      const r = c.main === 'Cardio' ? 'Cardio' : (REG.find((g) => g[1].includes(c.main)) || [''])[0], rec = [n, r, [c.main, ...c.also].join(', '), c.type, 1, old];
      put({ own: s.own.filter((o) => o[0] !== old).concat([rec]), L: old ? s.L.map((l) => (l[0] === old ? [n, l[1], l[2]] : l)) : s.L.concat([[n, '', 3]]), c: null, add: false, q: '', sel: [], tq: '', tmus: '', typeAsk: false, leave: false, msg: old ? 'Changes saved' : '“' + n + '” created' });
    };
    const col = {}, WIDE = { Back: ['Lats', 'Traps', 'Rhomboids', 'Lower Back'], Shoulders: ['Front Delt', 'Side Delt', 'Rear Delt', 'Rotator Cuff'], Arms: ['Biceps', 'Triceps', 'Brachialis', 'Forearms'], Legs: ['Quads', 'Hamstrings', 'Glutes', 'Calves', 'Adductors'] };
    PARTS.forEach((p) => { col[p] = '$none'; });
    if (c) { c.also.concat(c.main || []).forEach((m) => (WIDE[m] || [m]).forEach((p) => { col[p.replace(' ', '')] = m === c.main ? '$heatc' : '$heatb'; })); }
    const also = s.pick === 'also', stop = c && c.busy;
    return {
      noop: () => {}, some: s.L.length > 0, fresh: !s.L.length, times, tNone: s.L.length > 0 && !mine.length, noneTitle: s.tq ? 'No “' + s.tq + '” in your list' : 'None in your list', hasGone: gone.length > 0, goneN: gone.length,
      tText: s.tq || 'Search', tInk: s.tq ? '$text' : '$sec', tHas: !!s.tq, tSearch: () => put({ tq: 'curl' }), tClear: () => put({ tq: '' }), tMusText: s.tmus || 'All muscles', findAll: () => put({ add: true, q: s.tq, mus: s.tmus }),
      openAdd: () => put({ add: true, sw: '' }), closeAdd: () => put({ add: false, sel: [], q: '', mus: '' }), adding: s.add, addTitle: 'Add exercises', isRep: false, repName: '', q: s.q, hasQ: !!s.q, qText: s.q || 'Search', qInk: s.q ? '$text' : '$sec', search: () => put({ q: 'curl' }), clearQ: () => put({ q: '' }), groups, none: !hits.length,
      musText: s.mus || 'All muscles', musOpen: s.musOpen, openMus: () => put({ musOpen: true }), closeMus: () => put({ musOpen: false }), musList: [''].concat(cats).map((m) => ({ t: m || 'All muscles', c: pool.filter((x) => !m || x[1] === m).length, on: m === s[which], pick: () => put({ [which]: m, musOpen: false }) })),
      addB: s.sel.length ? '102px' : '0', hasSel: s.sel.length > 0, addText: 'Add ' + s.sel.length + (s.sel.length === 1 ? ' exercise' : ' exercises'), addSel: () => { const d = s.sel.find((n) => s.D[n]); return d ? put({ res: d }) : addAll(true); },
      resOpen: !!s.res, resName: s.res, closeRes: () => put({ res: '' }), resBack: () => addAll(true), resNew: () => addAll(false),
      ownOpen: !!s.opt, ownName: s.opt || '', closeOwn: () => put({ opt: null }), ownSoft: () => remove(s.opt, { opt: null }), ownHard: () => put({ L: s.L.filter((l) => l[0] !== s.opt), opt: null, msg: 'Deleted' }),
      openNew: () => put({ err: '', pick: '', typeAsk: false, leave: false, c: { name: hits.length ? '' : s.q, type: 'w', main: '', also: [], dirty: false } }), making: !!c, editing: !!c && !!c.old, newTitle: c && c.old ? 'Edit exercise' : 'New exercise', saveText: c && c.old ? 'Save changes' : 'Create exercise', saveNew: save,
      nameText: (c && c.name) || 'Exercise name', nameInk: c && c.name ? '$text' : '$sec', typeName: () => set({ name: c.name || 'Zercher Squat' }), hasErr: !!s.err, errText: s.err, canBack: !!c && !!s.err && !!s.D[c.name], bringBack: () => { const D = { ...s.D }, d = D[c.name]; delete D[c.name]; put({ D, L: s.L.concat([[c.name, d[0], d[1]]]), c: null, add: false, q: '', err: '', msg: '“' + c.name + '” is back with its history' }); },
      types: [['w', 'Weight and reps', 'Like bench press or squats'], ['b', 'Reps only', 'Like pull-ups. Volume uses your body weight'], ['t', 'Time', 'Like a plank or rowing']].map((t, i) => ({ t: t[1], u: t[2], on: !!c && c.type === t[0], ink: stop && c.type !== t[0] ? '$sec' : '$text', line: i ? LN : 'transparent', pick: () => stop || set({ type: t[0] }) })), busy: !!stop,
      mainText: (c && c.main) || 'Choose', mainInk: c && c.main ? '$sec' : '$acc', alsoText: c && c.also.length ? c.also.join(', ') : 'None', alsoInk: '$sec', openMain: () => put({ pick: 'main' }), openAlso: () => put({ pick: 'also' }), hasBody: !!c && Object.values(col).some((v) => v !== '$none'), c: col, bodyText: c ? 'Body, front and back. Trains ' + [c.main, ...c.also].join(', ') : '',
      pickOpen: !!c && !!s.pick, closePick: () => put({ pick: '' }), multi: also, pickTitle: also ? 'Also trains' : 'Main muscle', pickSub: also ? 'Choose all that help.' : 'The muscle that works the most.',
      regs: REG.map((g) => ({ name: g[0], ms: g[1].filter((m) => !also || !c || m !== c.main).map((m) => { const on = !!c && (also ? c.also.includes(m) : c.main === m); return { t: m, on, bg: on ? '$acc' : '$raised', ink: on ? '$on' : '$text', pick: () => put({ err: '', c: also ? { ...c, dirty: true, also: on ? c.also.filter((x) => x !== m) : [...c.also, m] } : { ...c, dirty: true, main: m, also: c.also.filter((x) => x !== m) }, pick: also ? 'also' : '' }) }; }) })).filter((g) => g.ms.length),
      typeAsk: !!c && s.typeAsk, closeType: () => put({ typeAsk: false }), typeTitle: c ? 'Change to ' + KT[c.type] + '?' : '', saveType: () => save(true), keepType: () => put({ typeAsk: false, c: { ...c, type: c.was } }),
      closeNew: () => (c.dirty ? put({ leave: true }) : put({ c: null, err: '' })), leaveOpen: !!c && s.leave, closeLeave: () => put({ leave: false }), leaveTitle: c && c.old ? 'Save your changes?' : 'Save this exercise?', saveLeave: save, drop: () => put({ leave: false, c: null, err: '' }), delOwn: () => remove(c.old, { c: null, err: '' }),
      hasMsg: !!s.msg, msg: s.msg, msgB: c || s.sel.length ? '110px' : s.add ? '34px' : '92px', hasUndo: !!s.undo, undo: () => put({ ...s.undo })
    };
  }
}'''
def ext(k,t,st='{}',h=844):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'; J=lambda v:json.dumps(v,ensure_ascii=False,separators=(',',':'))
    z=system(pg(EXT.replace('@LN',ln),JX.replace('@S0',st).replace('@LN',ln),k,t),k)
    for a_,v in(('@CATA',CAT2),('@LIST',LIST),('@DEL',GONE2),('@REG',REGS),('@PARTS',PARTS)): z=z.replace(a_,J(v))
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
Z="{ name: 'Zercher Squat', type: 'w', main: 'Quads', also: ['Glutes', 'Core'], dirty: true }"
OLD="{ name: 'Cable Hip Abduction', old: 'Cable Hip Abduction', was: 'w', type: 'w', main: 'Glutes', also: [], dirty: false }"
Y21=33320; H21=1076; H22=1990
B21=[('N22-Exercises-Dark','Exercises tab: try it','f1d','{}',844),('N22-Exercises-Light','Exercises tab: light','f1l','{}',844),('N22-Full-Dark','Exercises tab: full list','f1d','{}',H22),('N22-Muscle-Dark','Show one muscle group','f1d',"{ tmus: 'Legs' }",844),('N22-Search-Dark','Search: curl','f1d',"{ tq: 'curl' }",844),('N22-Not-Found-Dark','Not in your list','f1d',"{ tq: 'Zercher Squat' }",844),('N22-Delete-Dark','Swipe left to delete, with Undo','f1d',"{ sw: 'Face Pull' }",844),
('N22-New-User-Dark','New user','f1d','{ L: [], D: {} }',844),('N22-New-User-Light','New user: light','f1l','{ L: [], D: {} }',844),('N22-Add-Dark','Add to your list','f1d',"{ add: true, mus: 'Legs', sel: ['Front Squat', 'Lunges'] }",844),('N22-Restore-Dark','Add one that you deleted','f1d',"{ add: true, mus: 'Legs', sel: ['Hack Squat'], res: 'Hack Squat' }",844),
('N23-New-Dark','Your own exercise: try it','f1d',"{ add: true, c: { name: '', type: 'w', main: '', also: [], dirty: false } }",844),('N23-Full-Dark','Filled in: full page','f1d','{ add: true, c: %s }'%Z,H21),('N23-Full-Light','Filled in: light','f1l','{ add: true, c: %s }'%Z,H21),('N23-Main-Dark','Main muscle','f1d',"{ add: true, pick: 'main', c: %s }"%Z,844),('N23-Also-Dark','Other muscles','f1d',"{ add: true, pick: 'also', c: %s }"%Z,844),
('N23-Name-Taken-Dark','The name exists','f1d',"{ add: true, err: '“Bench Press” is already in the app. Use it, or choose another name.', c: %s }"%Z.replace('Zercher Squat','Bench Press'),844),('N23-Name-Deleted-Dark','The name of a deleted exercise','f1d',"{ add: true, err: 'You deleted “Hack Squat” recently.', c: %s }"%Z.replace('Zercher Squat','Hack Squat'),844),
('N23-Edit-Light','Edit your exercise: light','f1l','{ c: %s }'%OLD,1136),('N23-Type-Dark','Change how you log it','f1d','{ typeAsk: true, c: %s }'%OLD.replace("type: 'w'","type: 't'").replace('dirty: false','dirty: true'),844),('N23-In-Workout-Dark','Edit during a workout','f1d','{ c: %s }'%OLD.replace('dirty: false','dirty: false, busy: true'),844)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st,h) in enumerate(B21):
    z=ext(k,t,st,h); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y21,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['td1']={"x":0,"y":Y21-260,"text":'Exercises tab, and your own exercise',"kind":"title1","maxW":4600,"w":240}; idx['noteOrder'].append('td1')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
