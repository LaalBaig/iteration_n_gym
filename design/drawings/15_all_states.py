import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('14_always_open.py').read())
# Active workout, all states, in one drawing: weighted, bodyweight and timed sets, rest, start time, and the save screen.
B=lambda act,label,style,inner,extra='': f'<button type="button" onClick="{{{{{act}}}}}" aria-label="{label}"{extra} style="{style}">{inner}</button>'
IF=lambda c,x: f'<sc-if value="{{{{{c}}}}}" hint-placeholder-val="{{{{ false }}}}">{x}</sc-if>'
MID='display: flex; align-items: center; justify-content: center'
PENS=i2('<path d="M4 20h4L19 9l-4-4L4 16v4z"></path>',14); RIGHT=i2('<path d="M9 5l7 7-7 7"></path>',16)
PLAYS=PLAY.replace('width="20" height="20"','width="16" height="16"'); STOP='<svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="5" y="5" width="14" height="14" rx="3"></rect></svg>'
DARK='background: $dock; color: $dockon; font-size: 17px; font-weight: 800'
def cols(k): return '32px minmax(0, 1fr) 72px 64px 44px' if k=='w' else '32px minmax(0, 1fr) 144px 44px'
def gr(k): return f'display: grid; grid-template-columns: {cols(k)}; column-gap: 8px; align-items: center; padding: 0 16px; text-align: center'
def cell(h,act,al): return B(act,f'{{{{r.{al}}}}}','height: 44px; border-radius: 12px; background: {{r.cell}}; color: {{r.ink}}; font-size: 20px; font-weight: 700; font-variant-numeric: tabular-nums',f'{{{{r.{h}}}}}')
def ex(v,name,k):
    row=f'''<div style="position: relative; overflow: hidden"><div style="transform: translateX({{{{r.shift}}}}); {gr(k)}; height: 52px">{B('r.open','Set {{r.n}}, show remove','width: 44px; height: 44px; margin-left: -12px; display: flex; flex-direction: column; align-items: center; justify-content: center; font-size: 17px; line-height: 20px; font-weight: 700; color: {{r.ink}}','{{r.n}}'+IF('r.rec',f'<span role="img" aria-label="Record" style="display: flex; color: $gold">{MEDAL}</span>'))}<span style="display: flex; flex-direction: column; font-size: 14px; line-height: 18px; color: $sec; white-space: nowrap">{{{{r.prev}}}}{IF('r.skip','<span style="font-size: 12px; line-height: 16px; font-weight: 600">Skipped</span>')}</span>'''
    row+=cell('a','r.editA','al')+(cell('b','r.editB','bl') if k=='w' else '')
    icon=CK if k!='t' else IF('r.ck',CK)+IF('r.pl',PLAYS)
    row+=B('r.tick','{{r.label}}','width: 44px; height: 44px; border-radius: 12px; background: {{r.bg}}; color: {{r.mark}}; '+MID,icon)+'</div>'
    row+=IF('r.sw',B('r.del','Remove set {{r.n}}','position: absolute; right: 16px; top: 4px; width: 88px; height: 44px; border-radius: 22px; background: $red; color: $page; font-size: 15px; font-weight: 700','Remove'))+'</div>'
    if k=='t': row=IF('r.still',row)+IF('r.run','<div style="margin: 4px 16px; border-radius: 12px; background: $raised; padding: 12px 16px 16px; display: flex; flex-direction: column; gap: 8px"><div style="display: flex; align-items: center; justify-content: space-between; font-size: 14px; line-height: 18px"><span style="font-weight: 700">Set {{r.n}}</span><span style="color: $sec">Previous {{r.prev}}</span></div><div style="display: flex; align-items: baseline; gap: 8px"><span style="font-size: 56px; line-height: 56px; font-weight: 800; letter-spacing: -1px; font-variant-numeric: tabular-nums">0:42</span><span style="font-size: 17px; font-weight: 600; color: $sec">of {{r.a}}</span></div><div role="progressbar" aria-label="Time in this set" aria-valuemin="0" aria-valuemax="60" aria-valuenow="42" style="height: 8px; border-radius: 4px; background: $card; overflow: hidden"><div style="width: 70%; height: 8px; border-radius: 4px; background: $acc"></div></div></div>')
    heads=['Set','Previous']+(['kg','Reps'] if k=='w' else ['Reps'] if k=='b' else ['Time'])+['']
    return f'''<section aria-label="{name}" style="flex: none; order: {{{{{v}.order}}}}; border-radius: 24px; background: $card; display: flex; flex-direction: column">
<div style="display: flex; align-items: center; padding: 4px 4px 0 16px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{name}</h2>{B(v+'.options',name+' options','width: 44px; height: 44px; color: $sec; '+MID,DOTS)}</div>
{notef(v+'.note',0,v+'.noteBtn',v+'.openNote',(v+'.own',v+'.notOwn'))}
<div aria-hidden="true" style="{gr(k)}; margin-top: 4px; height: 24px; font-size: 12px; font-weight: 600; color: $sec">{''.join(f'<span>{h}</span>' for h in heads)}</div>
<sc-for list="{{{{{v}.rows}}}}" as="r" hint-placeholder-count="3">{row}</sc-for>
<div style="padding: 4px 16px 16px; display: flex; gap: 8px">{B(v+'.less','Remove the last set of '+name,f'width: 44px; height: 44px; border-radius: 22px; background: {{{{{v}.lessBg}}}}; color: {{{{{v}.lessInk}}}}; '+MID,MINUS,f' aria-disabled="{{{{{v}.noLess}}}}"')}{ADDB(v+'.add')}</div></section>'''
EX=[('a','Bench Press','w'),('b','Pull-Ups','b'),('c','Plank','t')]
HEAD=f'''<header style="position: absolute; left: 0; right: 0; top: 0; height: 104px; box-sizing: border-box; padding: 52px 16px 0; display: grid; grid-template-columns: 84px minmax(0, 1fr) 84px; align-items: center"><button type="button" aria-label="Minimize workout" style="width: 44px; height: 44px; {MID}">{DOWN}</button>{B('openStart','Workout time {{clock}}, change start time','height: 44px; display: flex; flex-direction: column; align-items: center; justify-content: center','<span style="position: relative; font-size: 20px; line-height: 24px; font-weight: 700; font-variant-numeric: tabular-nums">{{clock}}<span style="position: absolute; left: 100%; top: 4px; margin-left: 4px; display: flex; color: $sec">'+PENS+'</span></span><span style="font-size: 14px; line-height: 18px; color: $sec; white-space: nowrap">{{totals}}</span>')}{B('finish','Finish workout','justify-self: end; height: 44px; padding: 0 16px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700','Finish')}</header>'''
def sheet(c,close,label,inner): return IF(c,f'<div style="position: absolute; z-index: 2; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end">{B(close,"Close","flex: 1; width: 100%","")}<section role="dialog" aria-modal="true" aria-label="{label}" style="background: $sheet; border-radius: 32px 32px 0 0; padding: 24px 16px 34px; display: flex; flex-direction: column">{inner}</section></div>')
# one wheel for clock time, target time and workout length
WHEEL='<div style="position: relative; margin-top: 16px; display: flex; justify-content: center"><span aria-hidden="true" style="position: absolute; left: 0; right: 0; top: 88px; height: 44px; border-radius: 12px; background: $raised"></span><sc-for list="{{wheel}}" as="c" hint-placeholder-count="3"><div role="group" aria-label="{{c.name}}" style="position: relative; width: 80px; display: flex; flex-direction: column"><sc-for list="{{c.items}}" as="o" hint-placeholder-count="5"><button type="button" onClick="{{o.pick}}" aria-label="{{c.name}} {{o.t}}" style="height: 44px; font-size: 20px; font-weight: {{o.w}}; color: {{o.ink}}; opacity: {{o.op}}; font-variant-numeric: tabular-nums">{{o.t}}</button></sc-for></div></sc-for></div>'
TIMES=sheet('wheelOpen','closeWheel','Choose time',f'<h2 style="{H2}">{{{{wTitle}}}}</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{{{wSub}}}}</p>{WHEEL}<div style="margin-top: 16px; display: flex; gap: 8px">{B("wLeft","{{wLeftText}}","width: 128px; height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700","{{wLeftText}}")}{B("wSave","{{wSaveText}}","flex: 1; height: 56px; border-radius: 28px; "+DARK,"{{wSaveText}}")}</div>')
OPTS=sheet('optOpen','closeOpt','Exercise options',f'<h2 style="{H2}; margin-bottom: 8px">{{{{optName}}}}</h2>'+''.join(B('closeOpt',t,f'height: 52px; display: flex; align-items: center; gap: 12px; font-size: 17px; font-weight: 600{c}',ic_+t) for ic_,t,c in((MOVE,'Reorder exercises',''),(SWAP,'Replace exercise',''),(TRASH,'Remove exercise','; color: $red'))))
def line_(act,l,hole,last=False): return B(act,f'{l} {{{{{hole}}}}}, edit','height: 52px; display: flex; align-items: center; gap: 8px; font-size: 17px; text-align: left'+('' if last else f'; background: {LN2}'),f'<span style="flex: 1">{l}</span><span style="color: $sec; font-size: 15px">{{{{{hole}}}}}</span><span style="display: flex; color: $sec">{RIGHT}</span>')
LN2='linear-gradient($raised, $raised) 0 100% / 100% 1px no-repeat'
STAT=lambda l,h: f'<div style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 34px; line-height: 40px; font-weight: 800; letter-spacing: -1px; white-space: nowrap">{{{{{h}}}}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{l}</span></div>'
SAVE=IF('saving',f'''<div style="position: absolute; z-index: 1; inset: 0; background: $page"><header style="position: absolute; left: 4px; top: 52px">{B('back','Back to the workout','width: 44px; height: 44px; '+MID,BACK)}</header>
<main style="position: absolute; left: 0; right: 0; top: 100px; bottom: 102px; overflow-y: auto; box-sizing: border-box; padding: 0 16px 24px; display: flex; flex-direction: column; gap: 16px"><h1 style="margin: 0; font-size: 34px; line-height: 40px; font-weight: 800; letter-spacing: -1px">Save workout</h1>
<section aria-label="Totals" style="flex: none; border-radius: 24px; background: $card; padding: 16px"><div style="display: flex; gap: 16px">{STAT('Sets','nSets')}{STAT('kg volume','kgs')}</div>{IF('hasLeft','<p style="margin: 12px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{leftText}}</p>')}{IF('hasTyped','<p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{typedText}}</p>')}</section>
<section aria-label="Time" style="flex: none; border-radius: 24px; background: $card; padding: 4px 16px; display: flex; flex-direction: column">{line_('openStart','Start','startText')}{line_('openEnd','End','endText')}{line_('openLength','Duration','lengthText',True)}</section>
<section aria-label="Description" style="flex: none; border-radius: 24px; background: $card; padding: 16px"><h2 style="{H2}">Description</h2><div role="textbox" aria-label="Description" style="margin-top: 8px; min-height: 100px; box-sizing: border-box; border-radius: 12px; background: $none; padding: 12px; font-size: 15px; line-height: 20px; color: $sec">How did your workout go?</div></section>
<button type="button" style="height: 44px; flex: none; color: $red; font-size: 15px; font-weight: 600">Discard workout</button></main>
<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 102px; box-sizing: border-box; padding: 12px 16px 0; background: $page; display: flex"><button type="button" style="flex: 1; height: 56px; border-radius: 28px; {DARK}">Save workout</button></div></div>''')
TOAST=IF('hasToast','<div role="status" style="position: absolute; z-index: 1; left: 16px; right: 16px; bottom: 110px; height: 52px; border-radius: 26px; background: $raised; padding: 0 20px; display: flex; align-items: center; font-size: 15px; font-weight: 600">Nothing to save yet. Complete a set first.</div>')
ALL_=f'''{WRAP}
{HEAD}
<main style="position: absolute; left: 0; right: 0; top: 108px; bottom: 102px; overflow-y: auto; box-sizing: border-box; padding: 4px 16px 24px; display: flex; flex-direction: column; gap: 8px">
{chr(10).join(ex(*e) for e in EX)}
<div style="order: 9; display: flex; flex-direction: column; gap: 8px">{FOOT}</div>
</main>
{UNDO}{TOAST}
{DK}<sc-if value="{{{{ready}}}}" hint-placeholder-val="{{{{ true }}}}"><div style="flex: 1; display: flex; gap: 8px">{RESTB}{big('{{bigLabel}}','{{bigSub}}','onClick="{{complete}}"')}</div></sc-if><sc-if value="{{{{resting}}}}" hint-placeholder-val="{{{{ false }}}}">{RB}</sc-if></div>
{SAVE}{NSH}{TIMES}{OPTS}
</div>'''
JALL='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    // one set: d = ticked, t = typed by the user, v = values. Sets that are not d or t are suggestions.
    const S = (d, v, t) => ({ d, t: t || 0, v });
    this.state = { now: 'a', order: 'abc', rest: false, sw: null, un: null, notes: {}, ns: null, opt: null, run: null, save: false, toast: false, w: null, start: 812, yesterday: false, end: 836,
      a: [S(1, [80, 8]), S(1, [80, 8]), S(0, [80, 8]), S(0, [80, 8])], b: [S(0, [9]), S(0, [9]), S(0, [9])], c: [S(0, [60]), S(0, [60]), S(0, [60])], ...@S0 };
  }
  renderVals() {
    const s = this.state, put = (o) => this.setState(o);
    const INFO = { a: ['Bench Press', 'w', ['77.5 × 8', '77.5 × 8', '77.5 × 7', '75 × 8'], 'Pause at the chest', 'Elbows closer. The right shoulder felt better.'], b: ['Pull-Ups', 'b', ['8', '8', '7'], '', 'Full stop at the bottom'], c: ['Plank', 't', ['0:50', '0:45', '0:45'], '', 'Hips lower'] };
    const ALL = s.order.split(''), p2 = (n) => String(n).padStart(2, '0'), mmss = (n) => Math.floor(n / 60) + ':' + p2(n % 60);
    const say = (k, v) => INFO[k][1] === 'w' ? v[0] + ' kg × ' + v[1] : INFO[k][1] === 'b' ? v[0] + ' reps' : mmss(v[0]);
    const next = (k, st) => st[k].findIndex((x) => !x.d && !(x.s && !x.t));
    const after = (k, st) => ALL.find((j) => j !== k && st[j].some((x) => x.d) && next(j, st) >= 0) || (next(k, st) >= 0 ? k : ALL.find((j) => next(j, st) >= 0) || k);
    const upd = (k, i, o) => s[k].map((x, j) => (j === i ? { ...x, ...o } : x));
    const done = (k, i, v) => { const sets = upd(k, i, { d: 1, v: v || s[k][i].v }); put({ [k]: sets, now: after(k, { ...s, [k]: sets }), rest: true, run: null, sw: null, un: null, toast: false, w: null }); };
    const tick = (k, i) => () => s[k][i].d ? put({ [k]: upd(k, i, { d: 0, t: 1 }), now: k }) : INFO[k][1] === 't' && !s[k][i].t ? put({ run: k + i, now: k, rest: false, toast: false }) : done(k, i);
    const del = (k, i) => () => { if (s[k].length < 2) return; const sets = s[k].filter((x, j) => j !== i), st = { ...s, [k]: sets }; put({ [k]: sets, sw: null, run: null, now: next(s.now, st) >= 0 ? s.now : after(s.now, st), un: { k, sets: s[k], n: i + 1, now: s.now } }); };
    const card = (k) => {
      const q = INFO[k], L = s[k], cur = next(k, s), end = L[L.length - 1], can = L.length > 1 && !end.d;
      return {
        order: ALL.indexOf(k), options: () => put({ opt: k }),
        own: !!s.notes[k], notOwn: !s.notes[k], note: s.notes[k] || (q[3] ? 'Last time: ' + q[3] : 'No note yet'), noteBtn: s.notes[k] ? 'Edit' : 'Add note', openNote: () => put({ ns: k }),
        add: () => put({ [k]: [...L, { d: 0, t: 0, v: end.v }], sw: null, un: null }), less: can ? del(k, L.length - 1) : () => {}, noLess: !can, lessBg: can ? '$raised' : '$none', lessInk: can ? '$text' : '$line',
        rows: L.map((x, i) => {
          const hot = i === cur && s.now === k, d = !!x.d, t = !d && !!x.t, sw = s.sw === k + i, run = s.run === k + i, tm = q[1] === 't';
          const more = (j, by) => () => put({ [k]: upd(k, i, { t: 1, v: x.v.map((y, m) => (m === j ? y + by : y)) }), now: d ? s.now : k });
          return { n: i + 1, skip: !!x.s && !d && !t, rec: !!x.r && d, prev: q[2][i] || '–', a: tm ? mmss(x.v[0]) : x.v[0], b: x.v[1], run, still: !run, sw, shift: sw ? '-96px' : '0px', open: () => put({ sw: sw || L.length < 2 ? null : k + i }), del: del(k, i),
            ink: d || t || hot ? '$text' : '$sec', cell: d ? 'transparent' : hot ? '$raised' : '$none', bg: d ? '$acc' : hot ? '$raised' : '$none', mark: d ? '$on' : t ? '$acc' : hot ? '$text' : '$sec', ck: d || t, pl: !d && !t,
            editA: tm ? () => put({ w: { kind: d ? 'fix' : 'target', k, i, v: [Math.floor(x.v[0] / 60), x.v[0] % 60] } }) : more(0, q[1] === 'w' ? 2.5 : 1), editB: more(1, 1),
            al: (tm ? (d ? 'Time ' : 'Target ') + mmss(x.v[0]) : q[1] === 'w' ? 'Weight ' + x.v[0] + ' kg' : x.v[0] + ' reps') + ', edit', bl: x.v[1] + ' reps, edit',
            label: 'Set ' + (i + 1) + (d ? ' done' : t ? ' is logged, mark as done' : tm ? ', start' : ', mark as done'), tick: tick(k, i) };
        })
      };
    };
    const flat = ALL.flatMap((k) => s[k].map((x) => [k, x])), logged = flat.filter((f) => f[1].d || f[1].t), left = flat.length - logged.length, typed = logged.filter((f) => !f[1].d).length;
    const kg = Math.round(logged.reduce((t, [k, x]) => t + (k === 'a' ? x.v[0] * x.v[1] : k === 'b' ? 75 * x.v[0] : 0), 0)).toLocaleString('en-US'), sets = (n) => n + (n === 1 ? ' set' : ' sets');
    const k = s.now, i = next(k, s), tm = INFO[k][1] === 't', running = s.run !== null;
    // clock times are minutes after midnight; now is 1:56 PM
    const NOW = 836, clock = (m) => { const h = Math.floor(m / 60) % 24; return (h % 12 || 12) + ':' + p2(m % 60) + (h < 12 ? ' AM' : ' PM'); };
    const length = s.end - s.start + (s.yesterday ? 1440 : 0), hm = (n) => (n >= 60 ? Math.floor(n / 60) + ' h ' : '') + (n % 60) + ' min';
    const w = s.w, K = w && w.kind, C = w && w.v, clk = K === 'start' || K === 'end';
    const col = (name, j, n, f) => ({ name, items: [-2, -1, 0, 1, 2].map((o) => { const v = n === 2 ? C[j] + o : (C[j] + o + n) % n; const ok = v >= 0 && v < n; return { t: ok ? f(v) : '', w: o ? 500 : 700, ink: o ? '$sec' : '$text', op: Math.abs(o) === 2 ? 0.6 : 1, pick: () => ok && put({ w: { ...w, v: C.map((y, m) => (m === j ? v : y)) } }) }; }) });
    const at = clk ? (C[0] + C[2] * 12) * 60 + C[1] : 0, late = at > NOW, span = clk ? (K === 'start' ? (s.save ? 0 : NOW - at + (late ? 1440 : 0)) : (at - s.start + 1440) % 1440) : 0;
    const openClock = (kind, m) => () => put({ w: { kind, v: [Math.floor(m / 60) % 12, m % 60, m >= 720 ? 1 : 0] } });
    const shut = () => put({ w: null }), sec = w && !clk ? C[0] * 60 + C[1] : 0, day = (y) => (y ? 'Thu, Dec 31, ' : 'Fri, Jan 1, ');
    return {
      a: card('a'), b: card('b'), c: card('c'), clock: length < 60 ? length + ':18' : Math.floor(length / 60) + ':' + p2(length % 60) + ':18', totals: sets(logged.length) + ' · ' + kg + ' kg',
      noteOpen: !!s.ns, noteName: s.ns ? INFO[s.ns][0] : '', noteLast: s.ns && INFO[s.ns][3] ? 'Last time: ' + INFO[s.ns][3] : 'No note from last time', noteDraft: s.ns ? s.notes[s.ns] || INFO[s.ns][4] : '',
      closeNote: () => put({ ns: null }), clearNote: () => put({ notes: { ...s.notes, [s.ns]: '' }, ns: null }), saveNote: () => put({ notes: { ...s.notes, [s.ns]: s.notes[s.ns] || INFO[s.ns][4] }, ns: null }),
      optOpen: !!s.opt, optName: s.opt ? INFO[s.opt][0] : '', closeOpt: () => put({ opt: null }),
      hasUndo: !!s.un, undoText: s.un ? INFO[s.un.k][0] + ': set ' + s.un.n + ' removed' : '', undo: () => put({ [s.un.k]: s.un.sets, now: s.un.now, un: null }), hasToast: s.toast,
      ready: !s.rest, resting: s.rest, startRest: () => put({ rest: true }), endRest: () => put({ rest: false }),
      bigLabel: i < 0 ? 'All sets done' : (running ? 'Stop ' : tm && !s[k][i].t ? 'Start ' : '') + INFO[k][0] + ', set ' + (i + 1), bigSub: i < 0 ? 'Finish workout' : running ? 'Stops by itself at ' + mmss(s[k][i].v[0]) : tm && !s[k][i].t ? 'Stops at ' + mmss(s[k][i].v[0]) : 'Complete ' + say(k, s[k][i].v),
      complete: i < 0 ? () => put({ save: true, toast: false, un: null }) : running ? () => done(s.run[0], +s.run[1], [42]) : tick(k, i),
      finish: () => put(logged.length ? { save: true, toast: false, un: null, run: null } : { toast: true }), saving: s.save, back: () => put({ save: false }),
      nSets: logged.length, kgs: kg, hasLeft: left > 0, leftText: sets(left) + (left === 1 ? ' is' : ' are') + ' not done. ' + (left === 1 ? 'It' : 'They') + ' will not be saved.', hasTyped: typed > 0, typedText: sets(typed) + ' without a tick ' + (typed === 1 ? 'is' : 'are') + ' saved, because you typed the numbers.',
      startText: day(s.yesterday) + clock(s.start), endText: clock(s.end), lengthText: hm(length),
      openStart: openClock('start', s.start), openEnd: openClock('end', s.end), openLength: () => put({ w: { kind: 'length', v: [Math.floor(length / 60), length % 60] } }),
      wheelOpen: !!w, closeWheel: shut, wheel: !w ? [] : clk ? [col('Hour', 0, 12, (v) => v || 12), col('Minute', 1, 60, p2), col('AM or PM', 2, 2, (v) => (v ? 'PM' : 'AM'))] : [col(K === 'length' ? 'Hours' : 'Minutes', 0, K === 'length' ? 24 : 60, (v) => v + (K === 'length' ? ' h' : ' min')), col(K === 'length' ? 'Minutes' : 'Seconds', 1, 60, (v) => (K === 'length' ? v + ' min' : p2(v) + ' sec'))],
      wTitle: !w ? '' : K === 'start' ? 'Workout started at' : K === 'end' ? 'Workout ended at' : K === 'length' ? 'Workout duration' : (K === 'fix' ? 'Time for ' : 'Target for ') + INFO[w.k][0] + ', set ' + (w.i + 1),
      wSub: !w ? '' : K === 'start' ? (s.save ? 'The duration stays ' + hm(length) + '. The end moves too.' : (late ? 'Yesterday. ' : '') + 'Workout time: ' + hm(span)) : K === 'end' ? 'Duration: ' + hm(span) : K === 'length' ? 'The end changes, the start stays.' : K === 'fix' ? 'Correct the time of this set.' : 'The timer stops at the target. Already done? Log it.',
      wLeftText: K === 'target' ? 'Log as done' : 'Cancel', wLeft: K === 'target' ? () => sec && done(w.k, w.i, [sec]) : shut, wSaveText: K === 'target' ? 'Set target' : 'Save',
      wSave: () => {
        if (K === 'start') put(s.save ? { start: at, end: at + length, w: null } : { start: at, yesterday: late, w: null });
        else if (K === 'end') put({ end: s.start + span - (s.yesterday ? 1440 : 0), w: null });
        else if (K === 'length') put({ end: s.start + C[0] * 60 + C[1] - (s.yesterday ? 1440 : 0), w: null });
        else if (w) put({ [w.k]: upd(w.k, w.i, { v: [sec || 1] }), w: null });
      }
    };
  }
}'''
def allp(k,t,st='{}',h=844):
    z=system(pg(ALL_,JALL.replace('@S0',st),k,t),k)
    return z if h==844 else z.replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
DONEA="a: [{ ...S(1, [80, 8]), r: 1 }, S(1, [80, 8]), S(0, [82.5, 6], 1), S(0, [80, 8])]"
MIX="{ "+DONEA+", b: [S(1, [9]), S(0, [9]), S(0, [9])], now: 'b' }"
RUN="{ "+DONEA.replace('S(0, [82.5, 6], 1), S(0, [80, 8])','S(1, [80, 8]), S(1, [80, 7])')+", b: [S(1, [9]), S(1, [9]), S(1, [8])], c: [S(1, [60]), S(0, [60]), S(0, [60])], order: 'cba', now: 'c'%s }"
WH="{ kind: '%s', v: [1, 32, 1] }"
Y15=24340; H15=1442
B15=[('N13-Full-Dark','Weighted, bodyweight, timed: full page','f1d',MIX,H15),('N13-Full-Light','Full page: light','f1l',MIX,H15),('N13-Active-Dark','Try it: all buttons work','f1d',MIX,844),('N13-Rest-Dark','Resting','f1d',MIX[:-2].replace('S(0, [80, 8])]','{ ...S(0, [80, 8]), s: 1 }]')+", rest: true }",844),
('N13-Timed-Dark','Timed set running','f1d',RUN%", run: 'c1'",844),('N13-Target-Dark','Target time for a timed set','f1d',RUN%", w: { kind: 'target', k: 'c', i: 1, v: [1, 0] }",844),('N13-Start-Time-Dark','Tap the workout time','f1d',MIX[:-2]+", w: "+WH%'start'+" }",844),
('N13-Save-Dark','Finish: save workout','f1d',MIX[:-2]+", save: true }",844),('N13-Save-Light','Save workout: light','f1l',MIX[:-2]+", save: true }",844)]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st,h) in enumerate(B15):
    z=allp(k,t,st,h); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y15,w=390,h=h,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb5']={"x":0,"y":Y15-260,"text":'Active workout: all states, and save',"kind":"title1","maxW":4150,"w":240}; idx['noteOrder'].append('tb5')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
