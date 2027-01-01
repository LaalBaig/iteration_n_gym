import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('7_balanced_tile.py').read())
def i2(d,z=22,w=2): return f'<svg width="{z}" height="{z}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{d}</svg>'
DOWN=i2('<path d="M5 9l7 7 7-7"></path>',24); CK=i2('<path d="M5 12.5l4.5 4.5L19 7.5"></path>',20,2.5); CLOCK=i2('<circle cx="12" cy="13" r="7.5"></circle><path d="M12 9v4l2.500 2M9.500 2.500h5"></path>',24)
NOTE=i2('<path d="M5 6h14M5 11h14M5 16h8"></path>',16); MOVE=i2('<path d="M8 20V5M4.500 8.500L8 5l3.500 3.500M16 4v15M12.500 15.500L16 19l3.500-3.500"></path>',20); SWAP=i2('<path d="M4 8h14M14.500 4.500L18 8l-3.500 3.500M20 16H6M9.500 12.500L6 16l3.500 3.500"></path>',20)
DN=i2('<path d="M6 9l6 6 6-6"></path>',20)
T['f1d'].update(tint='#373159'); T['f1l'].update(tint='#DDD8FA')
def top(t,sub,fin=True):
    f=f'<button type="button" style="justify-self: end; height: 44px; padding: 0 16px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700">Finish</button>' if fin else '<span></span>'
    return f'''<header style="position: absolute; left: 0; right: 0; top: 0; height: 104px; box-sizing: border-box; padding: 52px 16px 0; display: grid; grid-template-columns: 84px minmax(0, 1fr) 84px; align-items: center">
<button type="button" aria-label="Minimize workout" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center">{DOWN}</button>
<button type="button" aria-label="Workout time {t}, change start time" style="height: 48px; display: flex; flex-direction: column; align-items: center; justify-content: center"><span style="font-size: 20px; line-height: 24px; font-weight: 700; font-variant-numeric: tabular-nums">{t}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{sub}</span></button>
{f}
</header>'''
def small(n,sub,done):
    mark=f'<span style="width: 28px; height: 28px; border-radius: 14px; background: $acc; color: $on; display: flex; align-items: center; justify-content: center">{CK}</span>' if done else ''
    return f'<button type="button" aria-label="{n}, {sub}, open" style="width: 100%; height: 60px; flex: none; border-radius: 16px; background: $card; padding: 0 14px 0 16px; display: flex; align-items: center; gap: 12px; text-align: left">{mark}<span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600; {TR}">{n}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{sub}</span></span><span style="color: $sec; display: flex">{DN}</span></button>\n'
def cardtop(n,note): return f'''<div style="display: flex; align-items: center; padding: 6px 6px 0 16px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{n}</h2><button type="button" onClick="{{{{openSheet}}}}" aria-label="{n} options" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{DOTS}</button></div>
<button type="button" style="height: 32px; padding: 0 16px; display: flex; align-items: center; gap: 6px; font-size: 14px; line-height: 18px; color: $sec">{NOTE}{note}</button>'''
ADD=f'<button type="button" style="height: 48px; display: flex; align-items: center; justify-content: center; gap: 6px; font-size: 15px; font-weight: 600; border-top: 1px solid $line">{PLUS}Add set</button>'
FOOT=f'''<button type="button" style="width: 100%; height: 52px; flex: none; margin-top: 4px; border-radius: 26px; {OUT.replace("15px","17px")}">{PLUS}Add exercise</button>
<button type="button" style="width: 100%; height: 48px; flex: none; color: $red; font-size: 15px; font-weight: 600">Discard workout</button>'''
WRAP='''<div style="position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; background: $page; color: $text; font-family: 'DM Sans', system-ui, sans-serif">'''
SC='<main style="position: absolute; left: 0; right: 0; top: 108px; bottom: 102px; overflow-y: auto; box-sizing: border-box; padding: 4px 16px 20px; display: flex; flex-direction: column; gap: 10px">'
DK='<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 102px; box-sizing: border-box; padding: 12px 16px 0; background: $page; border-top: 1px solid $line; display: flex; gap: 10px">'
RESTB=f'<button type="button" aria-label="Start rest timer" onClick="{{{{startRest}}}}" style="width: 56px; height: 56px; flex: none; border-radius: 28px; background: $raised; display: flex; align-items: center; justify-content: center">{CLOCK}</button>'
def big(l1,l2,ev): return f'<button type="button" {ev} style="flex: 1; height: 56px; border-radius: 28px; background: $dock; color: $dockon; display: flex; flex-direction: column; align-items: center; justify-content: center"><span style="font-size: 17px; line-height: 22px; font-weight: 800">{l1}</span><span style="font-size: 14px; line-height: 18px; font-weight: 500">{l2}</span></button>'
GRID='display: grid; grid-template-columns: 32px minmax(0, 1fr) 72px 64px 44px; column-gap: 8px; align-items: center'
hd=lambda g,cs: f'<div style="{g}; padding: 0 12px; height: 26px; font-size: 12px; font-weight: 600; color: $sec; text-align: center">'+''.join(f'<span>{c}</span>' for c in cs)+'<span></span></div>'
ROW=f'''<sc-for list="{{{{rows}}}}" as="r" hint-placeholder-count="4">
<div style="{GRID}; padding: 0 12px; height: 58px; text-align: center">
<span style="display: flex; flex-direction: column; align-items: center; font-size: 17px; line-height: 20px; font-weight: 700; color: {{{{r.numColor}}}}">{{{{r.n}}}}<sc-if value="{{{{r.record}}}}" hint-placeholder-val="{{{{ false }}}}"><span role="img" aria-label="Record" style="display: flex; color: $gold">{MEDAL}</span></sc-if></span>
<button type="button" aria-label="{{{{r.prevLabel}}}}" style="height: 44px; font-size: 14px; color: $sec; white-space: nowrap">{{{{r.prev}}}}</button>
<button type="button" aria-label="{{{{r.kgLabel}}}}" style="height: 46px; border-radius: 12px; box-sizing: border-box; border: 1.5px solid {{{{r.edge}}}}; background: {{{{r.cell}}}}; color: {{{{r.ink}}}}; font-size: 20px; font-weight: 700; font-variant-numeric: tabular-nums">{{{{r.kg}}}}</button>
<button type="button" aria-label="{{{{r.repsLabel}}}}" style="height: 46px; border-radius: 12px; box-sizing: border-box; border: 1.5px solid {{{{r.edge}}}}; background: {{{{r.cell}}}}; color: {{{{r.ink}}}}; font-size: 20px; font-weight: 700; font-variant-numeric: tabular-nums">{{{{r.reps}}}}</button>
<button type="button" onClick="{{{{r.toggle}}}}" aria-label="{{{{r.tickLabel}}}}" aria-pressed="{{{{r.done}}}}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center"><span style="width: 36px; height: 36px; box-sizing: border-box; border-radius: 18px; border: 2px solid {{{{r.ring}}}}; background: {{{{r.tickBg}}}}; color: {{{{r.tickInk}}}}; display: flex; align-items: center; justify-content: center">{CK}</span></button>
</div>
</sc-for>'''
def sh(n): return f'''<sc-if value="{{{{sheet}}}}" hint-placeholder-val="{{{{ @SHEET }}}}">
<div style="position: absolute; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end">
<button type="button" aria-label="Close" onClick="{{{{closeSheet}}}}" style="flex: 1; width: 100%"></button>
<section role="dialog" aria-modal="true" aria-label="{n} options" style="background: $sheet; border-radius: 20px 20px 0 0; padding: 24px 20px 34px; display: flex; flex-direction: column; gap: 4px">
<h2 style="margin: 0 0 8px; font-size: 20px; line-height: 26px; font-weight: 700">{n}</h2>
'''+''.join(f'<button type="button" onClick="{{{{closeSheet}}}}" style="width: 100%; height: 52px; display: flex; align-items: center; gap: 14px; font-size: 17px; font-weight: 600{c}">{i}{t}</button>\n' for i,t,c in((MOVE,'Reorder exercises',''),(SWAP,'Replace exercise',''),(TRASH,'Remove exercise','; color: $red')))+'''</section>
</div>
</sc-if>'''
MAIN=f'''{WRAP}
{top('24:18','{{totals}}')}
{SC}
{small('Shoulder Press','3 of 3 sets',True)}<section aria-label="Bench Press, current exercise" style="flex: none; border-radius: 16px; background: $card; overflow: hidden; display: flex; flex-direction: column">
{cardtop('Bench Press','Last note: pause at the chest')}
{hd(GRID,['Set','Previous','kg','Reps'])}
{ROW}
{ADD}
</section>
{small('Incline Press','0 of 3 sets',False)}{small('Dips','0 of 3 sets',False)}{small('Triceps Pushdown','0 of 3 sets',False)}{FOOT}
</main>
{DK}
<sc-if value="{{{{ready}}}}" hint-placeholder-val="{{{{ @READY }}}}">
<div style="flex: 1; display: flex; gap: 10px">{RESTB}{big('{{bigLabel}}','{{bigSub}}','onClick="{{complete}}"')}</div>
</sc-if>
<sc-if value="{{{{resting}}}}" hint-placeholder-val="{{{{ @REST }}}}">
<section aria-label="Rest timer" style="position: relative; flex: 1; height: 56px; border-radius: 28px; overflow: hidden; background: $raised; display: flex; align-items: center; padding: 0 6px 0 20px">
<span aria-hidden="true" style="position: absolute; left: 0; top: 0; bottom: 0; width: 60%; background: $heata"></span>
<span style="position: relative; flex: 1; display: flex; align-items: baseline; gap: 8px"><span style="font-size: 24px; line-height: 28px; font-weight: 800; font-variant-numeric: tabular-nums">1:12</span><span style="font-size: 15px; font-weight: 600">Rest</span></span>
<button type="button" aria-label="15 seconds less" style="position: relative; width: 48px; height: 44px; font-size: 15px; font-weight: 700">−15</button>
<button type="button" aria-label="15 seconds more" style="position: relative; width: 48px; height: 44px; font-size: 15px; font-weight: 700">+15</button>
<button type="button" onClick="{{{{endRest}}}}" style="position: relative; height: 44px; padding: 0 16px; border-radius: 22px; background: $dock; color: $dockon; font-size: 15px; font-weight: 700">Skip rest</button>
</section>
</sc-if>
</div>
{sh('Bench Press')}
</div>'''
JS='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { done: @DONE, rest: @REST, sheet: @SHEET };
  }
  renderVals() {
    const s = this.state;
    const sets = [['77.5 × 8', '80', '8'], ['77.5 × 8', '80', '8'], ['77.5 × 7', '80', '8'], ['75 × 8', '80', '8']];
    const cur = s.done.indexOf(false);
    const count = s.done.filter(Boolean).length;
    const tick = (i) => () => {
      const done = s.done.map((d, k) => (k === i ? !d : d));
      this.setState({ done, rest: !s.done[i] });
    };
    const rows = sets.map((x, i) => {
      const done = s.done[i];
      const now = i === cur;
      return {
        n: i + 1, prev: x[0], kg: x[1], reps: x[2], done, record: i === 0 && done,
        prevLabel: 'Use previous: ' + x[0], kgLabel: 'Weight ' + x[1] + ' kg, edit', repsLabel: x[2] + ' reps, edit',
        tickLabel: 'Set ' + (i + 1) + (done ? ' done' : ', mark as done'),
        numColor: done || now ? '$text' : '$sec', ink: done || now ? '$text' : '$sec',
        cell: now ? '$raised' : 'transparent', edge: now ? '$raised' : done ? 'transparent' : '$line',
        ring: done ? '$acc' : now ? '$text' : '$line', tickBg: done ? '$acc' : 'transparent',
        tickInk: done ? '$on' : now ? '$text' : 'transparent', toggle: tick(i)
      };
    });
    const volume = (1120 + count * 640).toLocaleString('en-US');
    return {
      rows, totals: (3 + count) + ' sets · ' + volume + ' kg',
      ready: !s.rest, resting: s.rest, sheet: s.sheet,
      bigLabel: cur < 0 ? 'Next exercise' : 'Complete set ' + (cur + 1),
      bigSub: cur < 0 ? 'Incline Press' : sets[cur][1] + ' kg × ' + sets[cur][2],
      complete: cur < 0 ? () => {} : tick(cur),
      startRest: () => this.setState({ rest: true }), endRest: () => this.setState({ rest: false }),
      openSheet: () => this.setState({ sheet: true }), closeSheet: () => this.setState({ sheet: false })
    };
  }
}'''
G3='display: grid; grid-template-columns: 32px minmax(0, 1fr) 144px 44px; column-gap: 8px; align-items: center'
def trow(n,prev,t,done): return f'''<div style="{G3}; padding: 0 12px; height: 58px; text-align: center"><span style="font-size: 17px; font-weight: 700; color: {"$text" if done else "$sec"}">{n}</span><span style="font-size: 14px; color: $sec">{prev}</span><button type="button" aria-label="{"Time" if done else "Target"} {t}, edit" style="height: 46px; border-radius: 12px; box-sizing: border-box; border: 1.5px solid {"transparent" if done else "$line"}; color: {"$text" if done else "$sec"}; font-size: 20px; font-weight: 700">{t}</button><button type="button" aria-label="{f"Set {n} done" if done else f"Start set {n}"}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center"><span style="width: 36px; height: 36px; box-sizing: border-box; border-radius: 18px; {"background: $acc; color: $on" if done else "border: 2px solid $line; color: $sec"}; display: flex; align-items: center; justify-content: center">{CK if done else PLAY.replace('width="20" height="20"','width="16" height="16"')}</span></button></div>'''
TIMED=f'''{WRAP}
{top('31:05','4 sets · 2,250 kg')}
{SC}
{small('Hanging Leg Raise','3 of 3 sets',True)}<section aria-label="Plank, current exercise" style="flex: none; border-radius: 16px; background: $card; overflow: hidden; display: flex; flex-direction: column">
{cardtop('Plank','Add note')}
{hd(G3,['Set','Previous','Time'])}
{trow(1,'0:50','1:00',True)}
<div style="margin: 4px 12px 8px; border-radius: 12px; background: $raised; padding: 14px 16px 16px; display: flex; flex-direction: column; gap: 10px"><div style="display: flex; align-items: center; justify-content: space-between; font-size: 14px; line-height: 18px"><span style="font-weight: 700">Set 2</span><span style="color: $sec">Previous 0:45</span></div><div style="display: flex; align-items: baseline; gap: 8px"><span style="font-size: 56px; line-height: 56px; font-weight: 800; letter-spacing: -1px; font-variant-numeric: tabular-nums">0:42</span><span style="font-size: 17px; font-weight: 600; color: $sec">of 1:00</span></div><div role="progressbar" aria-label="Time in this set" aria-valuemin="0" aria-valuemax="60" aria-valuenow="42" style="height: 8px; border-radius: 4px; background: $card; overflow: hidden"><div style="width: 70%; height: 8px; border-radius: 4px; background: $acc"></div></div></div>
{trow(3,'0:45','1:00',False)}
{ADD}
</section>
{small('Russian Twist','0 of 3 sets',False)}{small('Rowing Machine','0 of 1 set',False)}{FOOT}
</main>
{DK}{big('Stop set 2','Stops by itself at 1:00','')}</div>
{sh('Plank')}
</div>'''
EMPTY=f'''{WRAP}
{top('0:12','No sets yet',False)}
<main style="position: absolute; left: 0; right: 0; top: 108px; bottom: 102px; box-sizing: border-box; padding: 0 32px; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center">
<h2 style="margin: 0; font-size: 24px; line-height: 30px; font-weight: 700">What do you train first?</h2>
<p style="margin: 8px 0 20px; font-size: 15px; line-height: 21px; color: $sec">Add an exercise to log your first set.<br>The workout time is already running.</p>
<button type="button" style="height: 48px; padding: 0 16px; color: $red; font-size: 15px; font-weight: 600">Discard workout</button>
</main>
{DK}<button type="button" style="flex: 1; height: 56px; border-radius: 28px; background: $dock; color: $dockon; font-size: 17px; font-weight: 800; display: flex; align-items: center; justify-content: center; gap: 8px">{PLUS}Add exercise</button></div>
</div>'''
JS2='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { sheet: false };
  }
  renderVals() {
    return { sheet: this.state.sheet, openSheet: () => this.setState({ sheet: true }), closeSheet: () => this.setState({ sheet: false }) };
  }
}'''
def pg(body,js,k,title,done='[true, true, false, false]',rest=False,sheet_=False):
    j=lambda v:'true' if v else 'false'
    x=page(WRAP+'@@BODY</div>',k,title,0,0)
    b=(body+'\0'+js).replace('@DONE',done).replace('@REST',j(rest)).replace('@READY',j(not rest)).replace('@SHEET',j(sheet_))
    b=re.sub(r'\$([a-z]+)',lambda m:T[k][m[1]],b); body,js=b.split('\0')
    h=x[:x.index('<div style="position: relative; width: 390px')]; tl=x[x.index('</x-dc>'):]
    tl=tl[:tl.index('class Component')]+js+'\n'+tl[tl.index('</script>'):]
    return h+body+'\n'+tl
print('scroll area',844-102-108,'content',4+60+10+(50+32+26+4*58+49)+10+60+10+60+10+60)
idx=json.load(open('project/canvas.json')); fs=[]
for i,(f,t,a) in enumerate([('W1-Ready-Dark','Active workout: dark',(MAIN,JS,'f1d')),('W1-Ready-Light','Active workout: light',(MAIN,JS,'f1l')),('W2-Rest-Dark','Resting',(MAIN,JS,'f1d','[true, true, true, false]',True)),('W3-Timed-Dark','Timed set running',(TIMED,JS2,'f1d')),('W4-Options-Dark','Exercise options',(MAIN,JS,'f1d','[true, true, false, false]',False,True)),('W5-Empty-Dark','No exercises yet',(EMPTY,JS2,'f1d'))]):
    f+='.dc.html'; x=pg(a[0],a[1],a[2],t,*a[3:]); open('project/'+f,'w').write(x); fs.append(f)
    idx['boards'][f]=dict(x=i*470,y=9792,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st,P.st
    m=re.findall(r'\$(?!preview)[a-z]+|@[A-Z]+',x); assert not m,m
    holes=set(re.findall(r'\{\{\s*([a-zA-Z0-9.]+)\s*\}\}',x))-{'true','false'}; src=x.split('renderVals()')[1]
    print(f,len(x),'missing',[h for h in holes if not re.search(r'\b'+h.split('.')[-1]+r'\b',src)])
idx['notes']['tw']={"x":0,"y":9532,"text":"Active workout: what do I do now?","kind":"title1","maxW":2740,"w":240}; idx['noteOrder'].append('tw')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
for k in('f1d','f1l'): t=T[k]; print(k,'text/tint',C(t['text'],t['tint']),'text/raised',C(t['text'],t['raised']),'tint/raised',C(t['tint'],t['raised']),'line/card',C(t['line'],t['card']),'sec/raised',C(t['sec'],t['raised']))
