import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('22_body.py').read())
# Recently deleted, and the Profile tab.
OWN1='Single Leg Landmine Romanian Deadlift'
MUSC=lambda n: next(c[2] for c in CATA if c[0]==n)
# name, muscles, last done, your own. The app does not save when an exercise was deleted, so the order is by last use.
DELS=[['Hack Squat',MUSC('Hack Squat'),'Sep 3',0],['Leg Extension',MUSC('Leg Extension'),'Aug 21',0],[OWN1,'Hamstrings, Glutes','Jul 2',1]]
NW=len({(x['d'],x['w']) for x in LOG})+1; NS=len(LOG)+2      # plus the exercise logged from its own page (script 19)
MON=TODAY-D.timedelta(TODAY.weekday()); WKN=len({(x['d'],x['w']) for x in LOG if x['d']>=MON}); WKD=len({x['d'] for x in LOG if x['d']>=MON})
SINCE=f'{min(x["d"] for x in LOG):%B %Y}'
NAV4=re.sub(r'font-weight: (500|700)','font-weight: 500',NAV2.replace(' aria-current="page"','').replace('color: $text','color: $sec'))
i_=NAV4.rindex('<button type="button"'); NAV4=NAV4[:i_]+NAV4[i_:].replace('<button type="button"','<button type="button" aria-current="page"').replace('color: $sec','color: $text').replace('font-weight: 500','font-weight: 700')
CARD4='flex: none; border-radius: 24px; background: $card; padding: 4px 16px'
UPR=i2('<path d="M8 5l7 7-7 7"></path>',18)
BTN2='height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700'

# ---------- Recently deleted
DROW=f'''<div style="min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px; background: {{{{x.line}}}}"><div style="flex: 1; min-width: 0"><div style="font-size: 17px; line-height: 22px; font-weight: 600">{{{{x.n}}}}</div><div style="{SM}">{{{{x.sub}}}}</div><div style="{SM}">{{{{x.d}}}}</div></div>{B('x.back','Bring back {{x.n}}','flex: none; height: 44px; padding: 0 4px; font-size: 15px; font-weight: 600; color: $acc','Bring back')}{B('x.kill','Delete {{x.n}} for good','flex: none; margin-right: -12px; '+IB+'; color: $sec',TRASH)}</div>'''
TOAST4=TOAST.replace('{{msgB}}','@TB')
DEL=f'''{WRAP}{bar(B('noop','Back to your exercises',IB,BACK),'')}
<main style="{SCR}"><div style="flex: none"><h1 style="{H1}">Recently deleted</h1>{IF('some',f'<p style="margin: 4px 0 0; {SECT}">Exercises stay here until you bring them back or delete them for good.</p>')}</div>
{IF('some',f'<section aria-label="Deleted exercises" style="{CARD4}"><sc-for list="{{{{rows}}}}" as="x" hint-placeholder-count="3">{DROW}</sc-for></section>')}
{emptyc('empty','Nothing here','Exercises that you delete come here first, so that you can bring them back.','').replace('margin: 8px 0 16px','margin: 8px 0')}
</main>{TOAST4.replace('@TB','34px')}
{sheet('killOpen','closeKill','Delete for good',f'<h2 style="{H2}">Delete {{{{killName}}}} for good?</h2><p style="margin: 4px 0 0; {SECT}">{{{{killText}}}}</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B("closeKill","Keep it","height: 56px; border-radius: 28px; "+DARK,"Keep it")}{B("killNow","Delete for good",BTN2+"; color: $red","Delete for good")}</div>')}
</div>'''
JD='''class Component extends DCLogic {
  constructor(props) { super(props); this.state = { D: @DELS, kill: '', msg: '', undo: null, ...@S0 }; }
  renderVals() {
    const s = this.state, put = (o) => this.setState({ msg: '', undo: null, ...o }), k = s.D.find((x) => x[0] === s.kill), less = (n) => s.D.filter((x) => x[0] !== n);
    return {
      noop: () => {}, some: s.D.length > 0, empty: !s.D.length,
      rows: s.D.map((x, i) => ({ n: x[0], sub: (x[3] ? 'Yours · ' : '') + x[1], d: 'Last done ' + x[2], line: i ? '@LN' : 'transparent', back: () => put({ D: less(x[0]), msg: x[0] + ' is back with its history', undo: s.D }), kill: () => put({ kill: x[0] }) })),
      killOpen: !!k, killName: s.kill, closeKill: () => put({ kill: '' }), killNow: () => put({ D: less(s.kill), kill: '', msg: 'Deleted for good' }),
      killText: !k ? '' : k[3] ? 'You cannot undo this. Your past workouts stay and keep its name.' : 'You cannot undo this. Your past workouts stay, and show it as “' + k[0] + ' (Deleted)”. You can still add it again from all exercises, without its history.',
      hasMsg: !!s.msg, msg: s.msg, hasUndo: !!s.undo, undo: () => put({ D: s.undo })
    };
  }
}'''

# ---------- Profile
def num4(h,l): return f'<div style="flex: 1"><div style="font-size: 20px; line-height: 26px; font-weight: 700">{{{{{h}}}}}</div><div style="{SM}">{l}</div></div>'
def link(act,l,line='',ink='$text',ar=True): return B(act,l,'width: 100%; min-height: 52px; padding: 12px 0; box-sizing: border-box; display: flex; align-items: center; gap: 8px; text-align: left; font-size: 17px; line-height: 22px; font-weight: 600; color: '+ink+(f'; background: {line}' if line else ''),f'<span style="flex: 1">{l}</span>'+(f'<span style="display: flex; color: $sec; margin-right: -4px">{RIGHT}</span>' if ar else ''))
LOOK='<div role="group" aria-label="Appearance" style="flex: none; width: 204px; height: 44px; box-sizing: border-box; padding: 3px; border-radius: 22px; background: $segbg; display: flex"><sc-for list="{{looks}}" as="o" hint-placeholder-count="3">'+B('o.pick','{{o.al}}','flex: 1; height: 38px; border-radius: 19px; background: {{o.bg}}; color: {{o.ink}}; font-size: 14px; line-height: 18px; font-weight: {{o.w}}','{{o.t}}',' aria-pressed="{{o.on}}"')+'</sc-for></div>'
USER=i2('<circle cx="12" cy="8" r="4"></circle><path d="M4.5 20.5c1-4 4-6 7.500-6s6.500 2 7.500 6"></path>',24)
MINUS=i2('<path d="M5 12h14"></path>',22); PLUS2=i2('<path d="M12 5v14M5 12h14"></path>',22)
ROUND='flex: none; width: 56px; height: 56px; border-radius: 28px; background: $raised; '+MID
def saves(a): return B(a,'Save','height: 56px; border-radius: 28px; '+DARK,'Save')
PRO=f'''{WRAP}<main style="position: absolute; left: 0; right: 0; top: 0; bottom: 84px; overflow-y: auto; box-sizing: border-box; padding: 56px 16px 24px; display: flex; flex-direction: column; gap: 16px">
<div style="flex: none; min-height: 44px; display: flex; align-items: center"><h1 style="{H1}">Profile</h1></div>
<section aria-label="You" style="flex: none; border-radius: 24px; background: $card; padding: 16px">{B('openName','{{nameAl}}','width: 100%; min-height: 52px; display: flex; align-items: center; gap: 12px; text-align: left',f'<span style="flex: none; width: 52px; height: 52px; border-radius: 26px; background: $raised; font-size: 20px; font-weight: 700; {MID}">{IF("hasName","{{initial}}")}{IF("noName",USER)}</span><span style="flex: 1; min-width: 0"><span style="display: block; font-size: 20px; line-height: 26px; font-weight: 700; color: {{{{nameInk}}}}; overflow-wrap: anywhere">{{{{nameText}}}}</span><span style="display: block; {SM}">{{{{since}}}}</span></span><span style="display: flex; color: $sec">{EDIT}</span>')}{IF('log',f'<div style="margin-top: 16px; display: flex; gap: 16px">{num4("nW","Workouts")}{num4("nS","Sets")}{num4("nT","This week")}</div>')}</section>
<section aria-label="Settings" style="{CARD4}">{pickrow('openGoal','Weekly goal','goalText','$sec','')}{pickrow('openBw','Body weight','bwText','{{bwInk}}','@LN')}<div style="min-height: 60px; box-sizing: border-box; padding: 8px 0; display: flex; align-items: center; gap: 8px; background: @LN"><span style="flex: 1; font-size: 17px; line-height: 22px; font-weight: 600">Appearance</span>{LOOK}</div></section>
{IF('log',f'<section aria-label="Your data" style="{CARD4}">{link("noop","Export workout history")}{link("openClear","Clear all history","@LN","$red",False)}</section>')}
<section aria-label="About the app" style="{CARD4}">{link('openCred','Credits and licences')}{link('noop','Privacy policy','@LN')}</section>
<p style="flex: none; margin: 0; text-align: center; {SM}">Version 1.2.0</p></main>
{NAV4}{TOAST4.replace('@TB','92px')}
{sheet('nameOpen','close','Your name',f'<h2 style="{H2}">Your name</h2><div style="margin: 16px 0 24px; border-radius: 12px; background: $raised; display: flex; align-items: center">{B("typeName","Name, {{draftName}}","flex: 1; min-height: 56px; padding: 12px 16px; font-size: 20px; line-height: 26px; font-weight: 700; text-align: left; color: {{draftInk}}","{{draftName}}")}{IF("draftHas",B("clearName","Clear the name",IB+"; color: $sec",X22))}</div>{saves("saveName")}')}
{sheet('goalOpen','close','Weekly goal',f'<h2 style="{H2}">Weekly goal</h2><p style="margin: 4px 0 16px; {SECT}">A week counts for your streak when you train on this many days.</p><div role="group" aria-label="Days in a week" style="display: flex; justify-content: space-between"><sc-for list="{{{{days}}}}" as="o" hint-placeholder-count="7">{B("o.pick","{{o.al}}","width: 44px; height: 44px; border-radius: 22px; background: {{o.bg}}; color: {{o.ink}}; font-size: 17px; font-weight: 700","{{o.t}}",chr(32)+"aria-pressed="+chr(34)+"{{o.on}}"+chr(34))}</sc-for></div><p role="status" style="margin: 16px 0 0; font-size: 15px; line-height: 20px; font-weight: 600">{{{{goalNow}}}}</p><p style="margin: 4px 0 24px; {SECT}">A new goal starts this week. Earlier weeks keep the goal they had.</p>{saves("saveGoal")}')}
{sheet('bwOpen','close','Body weight',f'<h2 style="{H2}">Body weight</h2><p style="margin: 4px 0 16px; {SECT}">{{{{bwWhy}}}}</p><div style="margin-bottom: 24px; display: flex; align-items: center; gap: 8px">{IF("bwHas",B("bwLess","Half a kilogram less",ROUND,MINUS))}{B("typeBw","Body weight, {{bwDraft}}","flex: 1; height: 56px; border-radius: 12px; background: $raised; font-size: 20px; line-height: 26px; font-weight: 700; color: {{bwDraftInk}}","{{bwDraft}}")}{IF("bwHas",B("bwMore","Half a kilogram more",ROUND,PLUS2))}</div>{saves("saveBw")}{IF("bwOld",B("dropBw","Remove body weight","margin-top: 8px; height: 44px; font-size: 15px; font-weight: 600; color: $sec","Remove body weight"))}')}
{sheet('clearOpen','close','Clear all history',f'<h2 style="{H2}">Clear all history?</h2><p style="margin: 4px 0 0; {SECT}">This deletes {{{{nW}}}} workouts and {{{{nS}}}} sets, and with them your records and your streak. You cannot undo this. Your routines and exercises stay.</p><div style="margin-top: 24px; display: flex; flex-direction: column; gap: 8px">{B("close","Keep my history","height: 56px; border-radius: 28px; "+DARK,"Keep my history")}{B("close","Export first",BTN2,"Export first")}{B("clearNow","Delete {{nW}} workouts",BTN2+"; color: $red","Delete {{nW}} workouts")}</div>')}
{sheet('credOpen','close','Credits and licences',f'<h2 style="{H2}">Credits and licences</h2><p style="margin: 4px 0 0; {SECT}">Body picture by Ryan Graves, CC BY 4.0, modified.</p><div style="margin-top: 12px">{link("noop","Original picture")}{link("noop","Licence CC BY 4.0","@LN")}{link("noop","Software licences","@LN")}</div><div style="margin-top: 16px; display: flex">{B("close","Done","flex: 1; height: 56px; border-radius: 28px; "+DARK,"Done")}</div>')}
</div>'''
JP='''class Component extends DCLogic {
  constructor(props) { super(props); this.state = { name: 'Alex', log: true, goal: 3, bw: @BW, look: 'a', open: '', dn: '', dg: 3, db: null, msg: '', ...@S0 }; }
  renderVals() {
    const s = this.state, put = (o) => this.setState({ msg: '', ...o }), close = () => put({ open: '' }), kg = (v) => v + ' kg', d = (n) => n + (n === 1 ? ' day' : ' days'), T = s.log ? @WKD : 0, step = (v) => put({ db: Math.min(999, Math.max(1, s.db + v)) });
    return {
      noop: () => {}, close, log: s.log, nW: '@NW', nS: '@NS', nT: '@WKN',
      hasName: !!s.name, noName: !s.name, initial: s.name.slice(0, 1).toUpperCase(), nameText: s.name || 'Add your name', nameInk: s.name ? '$text' : '$acc', nameAl: s.name ? s.name + ', change your name' : 'Add your name', since: s.log ? 'Training since @SINCE' : 'Your totals show here after your first workout',
      openName: () => put({ open: 'name', dn: s.name }), nameOpen: s.open === 'name', draftName: s.dn || 'Name', draftInk: s.dn ? '$text' : '$sec', draftHas: !!s.dn, typeName: () => put({ dn: s.dn || 'Sam' }), clearName: () => put({ dn: '' }), saveName: () => put({ name: s.dn, open: '' }),
      goalText: d(s.goal), openGoal: () => put({ open: 'goal', dg: s.goal }), goalOpen: s.open === 'goal', saveGoal: () => put({ goal: s.dg, open: '' }),
      days: [1, 2, 3, 4, 5, 6, 7].map((n) => ({ t: n, al: d(n) + ' a week', on: s.dg === n, bg: s.dg === n ? '$acc' : '$raised', ink: s.dg === n ? '$on' : '$text', pick: () => put({ dg: n }) })),
      goalNow: T >= s.dg ? 'This week: ' + d(T) + ', goal reached' : 'This week: ' + T + ' of ' + d(s.dg),
      bwText: s.bw ? kg(s.bw) : 'Add', bwInk: s.bw ? '$sec' : '$acc', openBw: () => put({ open: 'bw', db: s.bw }), bwOpen: s.open === 'bw', bwOld: !!s.bw, bwHas: !!s.db, bwDraft: s.db ? kg(s.db) : 'Type your weight', bwDraftInk: s.db ? '$text' : '$sec', typeBw: () => put({ db: s.db || 70 }), bwLess: () => step(-0.5), bwMore: () => step(0.5), saveBw: () => put({ bw: s.db, open: '' }), dropBw: () => put({ bw: null, open: '' }),
      bwWhy: 'Used for the volume of pull-ups, dips and the like. ' + (s.bw ? 'A new weight is for new workouts; past workouts keep theirs.' : s.log ? 'Your past workouts get this first weight too.' : 'You can skip it.'),
      looks: [['a', 'Auto', 'Auto, the same as your iPhone'], ['l', 'Light', 'Light'], ['d', 'Dark', 'Dark']].map((o) => ({ t: o[1], al: o[2], on: s.look === o[0], bg: s.look === o[0] ? '$segon' : 'transparent', ink: s.look === o[0] ? '$text' : '$sec', w: s.look === o[0] ? 700 : 600, pick: () => put({ look: o[0] }) })),
      openClear: () => put({ open: 'clear' }), clearOpen: s.open === 'clear', clearNow: () => put({ open: '', log: false, msg: 'All history cleared' }), openCred: () => put({ open: 'cred' }), credOpen: s.open === 'cred',
      hasMsg: !!s.msg, msg: s.msg, hasUndo: false, undo: () => {}
    };
  }
}'''
def scr4(x,js,k,t,st):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'
    for a_,v in(('@S0',st),('@DELS',json.dumps(DELS,ensure_ascii=False)),('@NW',f'{NW:,}'),('@NS',f'{NS:,}'),('@WKN',str(WKN)),('@WKD',str(WKD)),('@SINCE',SINCE),('@BW',str(BW))): js=js.replace(a_,v)
    return system(pg(x.replace('@LN',ln),js.replace('@LN',ln),k,t),k)
Y23=36930
B23=[('N25-Deleted-Dark','Recently deleted: try it',DEL,JD,'f1d','{}'),('N25-Deleted-Light','Recently deleted: light',DEL,JD,'f1l','{}'),('N25-Back-Dark','After “Bring back”',DEL,JD,'f1d','{ D: @DELS.slice(1), undo: @DELS, msg: "Hack Squat is back with its history" }'),
('N25-Confirm-Dark','Delete for good',DEL,JD,'f1d','{ kill: "Hack Squat" }'),('N25-Confirm-Own-Dark','Delete your own for good',DEL,JD,'f1d','{ kill: "%s" }'%OWN1),('N25-Empty-Dark','Nothing deleted',DEL,JD,'f1d','{ D: [] }'),
('N26-Profile-Dark','Profile: try it',PRO,JP,'f1d','{}'),('N26-Profile-Light','Profile: light',PRO,JP,'f1l','{}'),('N26-Goal-Dark','Weekly goal',PRO,JP,'f1d',"{ open: 'goal' }"),('N26-Weight-Dark','Body weight',PRO,JP,'f1d',"{ open: 'bw', db: 78 }"),('N26-First-Weight-Dark','Body weight: the first time',PRO,JP,'f1d',"{ open: 'bw', bw: null }"),
('N26-Name-Dark','Your name',PRO,JP,'f1d',"{ open: 'name', dn: 'Alex' }"),('N26-Clear-Dark','Clear all history',PRO,JP,'f1d',"{ open: 'clear' }"),('N26-Credits-Dark','Credits and licences',PRO,JP,'f1d',"{ open: 'cred' }"),
('N26-New-User-Dark','New user',PRO,JP,'f1d',"{ name: '', log: false, bw: null }"),('N26-New-User-Light','New user: light',PRO,JP,'f1l',"{ name: '', log: false, bw: null }")]
if __name__=='__main__':
    idx=json.load(open('project/canvas.json'))
    for i,(f,t,x,js,k,st) in enumerate(B23):
        z=scr4(x,js,k,t,st); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
        p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
        f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y23,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
    idx['notes']['tf1']={"x":0,"y":Y23-260,"text":'Recently deleted, and Profile',"kind":"title1","maxW":4600,"w":240}; idx['noteOrder'].append('tf1')
    v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
