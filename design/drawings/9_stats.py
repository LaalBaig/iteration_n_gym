import io,contextlib,datetime as D
with contextlib.redirect_stdout(io.StringIO()): exec(open('8_active_workout.py').read())
# ---------- example log, counted with the app's rules (stats_utils.dart, pr_utils.dart)
TODAY=D.date(2027,1,1); BW=78
CAT={'Bench Press':('Chest',['Chest','Triceps','Front Delt']),'Overhead Press':('Shoulders',['Front Delt','Triceps']),'Incline Bench Press':('Chest',['Upper Chest','Triceps','Front Delt']),
'Dips':('Arms',['Triceps','Chest','Front Delt']),'Tricep Pushdown':('Arms',['Triceps']),'Pull-Ups':('Back',['Lats','Biceps','Forearms']),'Barbell Row':('Back',['Lats','Rhomboids','Biceps']),
'Lat Pulldown':('Back',['Lats','Biceps']),'Face Pull':('Shoulders',['Rear Delt','Rotator Cuff']),'Bicep Curls':('Arms',['Biceps']),'Hammer Curls':('Arms',['Brachialis','Forearms']),
'Squat':('Legs',['Quads','Glutes','Adductors']),'Romanian Deadlift':('Legs',['Hamstrings','Glutes','Lower Back']),'Leg Press':('Legs',['Quads','Glutes']),'Leg Curl':('Legs',['Hamstrings']),'Calf Raise':('Legs',['Calves']),
'Plank':('Core',['Core']),'Hanging Leg Raise':('Core',['Core','Obliques']),'Rowing Machine':('Cardio',['Cardio','Lats','Quads'])}
# name: (kind, start, end, step, reps): weight on the first and on the last day of the log
LIFT={'Bench Press':(55,80,2.5,8),'Overhead Press':(30,47.5,2.5,8),'Incline Bench Press':(40,62.5,2.5,9),'Tricep Pushdown':(20,32.5,2.5,12),'Barbell Row':(45,70,2.5,9),'Lat Pulldown':(45,65,5,10),
'Face Pull':(12.5,22.5,2.5,14),'Bicep Curls':(10,16,2,10),'Hammer Curls':(10,18,2,10),'Squat':(60,105,2.5,7),'Romanian Deadlift':(55,95,2.5,8),'Leg Press':(100,170,10,10),'Leg Curl':(30,47.5,2.5,11),'Calf Raise':(40,75,5,13)}
DAYS={'push':['Bench Press','Overhead Press','Incline Bench Press','Dips','Tricep Pushdown'],'pull':['Barbell Row','Pull-Ups','Lat Pulldown','Face Pull','Bicep Curls','Hammer Curls'],
'legs':['Squat','Romanian Deadlift','Leg Press','Leg Curl','Calf Raise'],'core':['Plank','Hanging Leg Raise','Rowing Machine']}
start=D.date(2025,5,5); days_=[]
d0=start; pat=['2010200','0201020','3020100','0102010','2000200','1020010']
while d0<first:
    for j,c in enumerate(pat[((d0-start).days//7)%6]):
        if c!='0' and not (D.date(2026,7,6)<=d0<D.date(2026,7,20)): days_.append((d0+D.timedelta(j),int(c)))
    d0+=D.timedelta(7)
for i,w in enumerate(wk):
    for j,c in enumerate(w):
        d=first+D.timedelta(7*i+j)
        if c!='0' and d<=TODAY: days_.append((d,int(c)))
seq=[]; rot=['push','pull','legs']; r=0
for d,l in days_:
    if l==1 and len(seq)%4==3: seq.append((d,l,'core')); continue
    seq.append((d,l,rot[r%3])); r+=1
# the last three: core on Sat Dec 26, push on Mon, pull on Tue (as on the Workout tab)
seq=[(d,l,{D.date(2026,12,26):'core',D.date(2026,12,28):'push',D.date(2026,12,29):'pull'}.get(d,k)) for d,l,k in seq]
span=(TODAY-start).days; LOG=[]
for wi,(d,l,k) in enumerate(seq):
    t=(d-start).days/span
    for ei,n in enumerate(DAYS[k]):
        if l==1 and k!='core' and ei>2: continue
        for s_ in range(4 if l==3 and ei<2 else 3 if k!='core' or n!='Rowing Machine' else 1):
            x=dict(d=d,w=wi,n=n,kg=0,reps=0,sec=0)
            if n in LIFT:
                a,b,st,rp=LIFT[n]; x['kg']=a+st*int((b-a)*t/st+.001); x['reps']=rp-(s_+wi)%3 if s_ else rp
                if n in('Bench Press','Barbell Row') and d>=D.date(2026,12,28): x['kg']=b
            elif n=='Plank': x['sec']=40+5*int(t*6)-5*s_
            elif n=='Rowing Machine': x['sec']=600
            else: x['reps']={'Dips':8,'Pull-Ups':6,'Hanging Leg Raise':9}[n]+int(t*4)-s_
            LOG.append(x)
body={'Dips','Pull-Ups','Hanging Leg Raise'}
def vol(x): return 0 if x['sec'] else ((BW if x['n'] in body else 0)+x['kg'])*x['reps']
best={}
for x in LOG:
    w_,a_=(x['kg'],x['reps']) if x['n'] in LIFT else (0,x['sec'] or x['reps']); b=best.setdefault(x['n'],[])
    x['pr']=not any(p>=w_ and q>=a_ for p,q in b)
    if x['pr']: b.append((w_,a_))
REG={'Chest':['Chest','Upper Chest','Lower Chest'],'Shoulders':['Shoulders','Front Delt','Side Delt','Rear Delt','Rotator Cuff'],'Arms':['Arms','Biceps','Triceps','Brachialis','Forearms'],'Core':['Core','Obliques'],'Legs':['Legs','Quads','Hamstrings','Glutes','Calves','Adductors'],'Back':['Back','Lats','Traps','Rhomboids','Lower Back']}
ORDER=['Chest','Upper Chest','Lower Chest','Back','Lats','Traps','Rhomboids','Lower Back','Shoulders','Front Delt','Side Delt','Rear Delt','Rotator Cuff','Arms','Biceps','Triceps','Brachialis','Forearms','Core','Obliques','Legs','Quads','Hamstrings','Glutes','Calves','Adductors','Cardio']
mus=lambda x:{m:(1 if i==0 else .5) for i,m in enumerate(CAT[x['n']][1])}
num=lambda v:f'{v/1000:,.0f}k' if v>=100000 else f'{v:,.0f}'
g1=lambda v:f'{v:g}'; sets_=lambda v:f'{v:g} set'+('' if v==1 else 's')
md=lambda d:f'{d:%b} {d.day}'
def dur(s): h,m=s//3600,s%3600//60; return f'{h}h {m}m' if h else f'{m}m' if m else f'{s}s'
def period(a,b,labels,names,ix,prev,word):
    L=[x for x in LOG if a<=x['d']<=b]; n=len(labels); v=[0]*n
    for x in L: v[ix(x['d'])]+=vol(x)
    tot=sum(v); o=dict(range=f'{md(a)} – {md(b)}',vol=num(tot),timed=dur(sum(x['sec'] for x in L)) if any(x['sec'] for x in L) else '')
    if a.year!=b.year and (b-a).days>60: o['range']=f'{a:%b %Y} – {b:%b %Y}'
    o['stats']=[['Workouts',str(len({x['w'] for x in L}))],['Sets',num(len(L))],['Reps',num(sum(x['reps'] for x in L))]]+([['Timed',o.pop('timed')]] if o['timed'] else [])
    if prev:
        pv=sum(vol(x) for x in LOG if prev[0]<=x['d']<=prev[1]); df=tot-pv
        o['cmp']=f'{num(abs(df))} kg {"more" if df>=0 else "less"} than the {word} before'; o['up']=df>=0
        if abs(df)<.02*pv: o['cmp']=f'About the same as the {word} before'; o['up']=False
    else: o['cmp']=f'Since {a:%B %Y}'; o['up']=False
    pk=max(v) or 1; o['bars']=[[labels[i],names[i],num(v[i])+' kg',round(88*v[i]/pk) if v[i] else 0] for i in range(n)]; o['peak']=v.index(max(v))
    m={}; cell={}
    for x in L:
        for k_,q in mus(x).items(): m[k_]=m.get(k_,0)+q; cell.setdefault(k_,[0]*n)[ix(x['d'])]+=q
    al=sum(m.values()); mx=max(m.values()); rk=sorted(m.items(),key=lambda e:-e[1])
    o['mus']=[[k_,sets_(q),f'{100*q/al:.0f}%',round(100*q/mx)] for k_,q in rk]
    lv=lambda q,M_:0 if not q else 1 if q<=M_/3 else 2 if q<=2*M_/3 else 3
    o['body']={k_.replace(' ',''):lv(q,mx) for k_,q in m.items()}
    cm=max(max(c) for c in cell.values()); o['grid']=[[k_,[[lv(q,cm),sets_(q)] for q in cell[k_]]] for k_ in ORDER if k_ in cell]
    rg={k_:0 for k_ in REG}
    for x in L:
        for k_,ms in REG.items(): rg[k_]+=max([mus(x).get(z,0) for z in ms])
    o['radar']=[[k_,q] for k_,q in rg.items()]
    ev,es={},{}
    for x in L:
        if not x['sec']: ev[x['n']]=ev.get(x['n'],0)+vol(x); es[x['n']]=es.get(x['n'],0)+1
    tp=sorted(ev.items(),key=lambda e:-e[1])[:5]; o['top']=[[n_,num(q)+' kg',sets_(es[n_]),round(100*q/tp[0][1])] for n_,q in tp]
    hv={}
    for x in L:
        if x['kg']>0 and (x['n'] not in hv or (x['kg'],x['reps'],x['pr'])>(hv[x['n']]['kg'],hv[x['n']]['reps'],hv[x['n']]['pr'])): hv[x['n']]=x
    o['heavy']=[[x['n'],g1(x['kg'])+' kg',f"{CAT[x['n']][0]} · {x['reps']} reps",bool(x['pr'] and prev)] for x in sorted(hv.values(),key=lambda x:-x['kg'])[:5]]
    return o
T_=D.timedelta; w0=TODAY-T_(6); m0=TODAY-T_(27)
mon=[(2026,i) for i in range(2,13)]+[(2027,1)]; mi=lambda d:mon.index((d.year,d.month))
DATA={'w':period(w0,TODAY,[f'{w0+T_(i):%a}' for i in range(7)],[f'{w0+T_(i):%a}, {md(w0+T_(i))}' for i in range(7)],lambda d:(d-w0).days,(w0-T_(7),w0-T_(1)),'7 days'),
'm':period(m0,TODAY,[md(m0+T_(7*i)) for i in range(4)],[f'{md(m0+T_(7*i))} – {md(m0+T_(7*i+6))}' for i in range(4)],lambda d:(d-m0).days//7,(m0-T_(28),m0-T_(1)),'4 weeks'),
'y':period(D.date(2026,2,1),TODAY,[D.date(a,b,1).strftime('%b')[0] for a,b in mon],[f'{D.date(a,b,1):%B %Y}' for a,b in mon],mi,(D.date(2025,2,1),D.date(2026,1,1)),'12 months'),
'a':period(start,TODAY,['2025','2026','2027'],['2025','2026','2027'],lambda d:d.year-2025,None,'')}
# ---------- parts
E0={'f1d':'#303037','f1l':'#EDEDF3'}; SEG={'f1d':('#303037','#4A4A54'),'f1l':('#E7E7EE','#FFFFFF')}
for k in E0: T[k].update(none=E0[k],segbg=SEG[k][0],segon=SEG[k][1],body={'f1d':'#3A3A42','f1l':'#E1E1EA'}[k])
def seg3(name,opts,label): return f'<div role="group" aria-label="{label}" style="height: 44px; box-sizing: border-box; padding: 3px; border-radius: 22px; background: $segbg; display: flex">'+''.join(f'<button type="button" onClick="{{{{{name}.{k}.pick}}}}" aria-pressed="{{{{{name}.{k}.on}}}}" style="flex: 1; height: 38px; border-radius: 19px; background: {{{{{name}.{k}.bg}}}}; color: {{{{{name}.{k}.ink}}}}; font-size: 14px; line-height: 18px; font-weight: {{{{{name}.{k}.w}}}}; white-space: nowrap">{t}</button>' for k,t in opts)+'</div>\n'
def mir(a): return f'<g>{a}</g><g transform="scale(-1 1)">{a}</g>'
def shp(l): return ''.join(f'<path d="{d}" fill="'+('$body' if m is None else '{{c.'+m+'}}')+'"></path>' for m,d in l)
ARM='M35 98Q41 101 45.500 99.500Q50 112 49 134L43 135Q37 117 35 98Z'; HAND='M43 137L49.500 136Q53 146 50 154Q45 155 43 148Z'
FR=[('Traps','M5 33L5 42L23 46Q13 42 9 33Z'),('FrontDelt','M21 48Q34 47 36.500 58Q36 64 32 67Q29 56 21 48Z'),('SideDelt','M29 46.500Q41 48 42.500 64L37.500 67Q38.500 53 29 46.500Z'),('UpperChest','M.7 46L18 48.500Q25 52 28.500 57.500L.7 55.500Z'),
('Chest','M.7 57L29.300 59Q31 66 27.500 70.500Q20 75 .7 72Z'),('LowerChest','M.7 73.500Q17 77 26 72.500Q21 80 12 81Q5 81 .7 79.500Z'),('Biceps','M33 69.500Q39 67 41 71Q44 84 41.500 97Q37 98 34.500 94Q32 82 33 69.500Z'),('Brachialis','M42.700 69.500Q48 84 45.300 98L43.200 97.500Q45.500 84 42.700 69.500Z'),
('Forearms',ARM),(None,HAND),('Core','M.7 82Q7 83 12.500 82.500L13.500 120Q9 131 .7 136Z'),('Obliques','M14.300 82.500Q23 80 28 74L27 98Q27 110 29.500 121L15.300 127Z'),('Adductors','M1.500 139L13 131Q16 150 11.500 172Q5 160 1.500 139Z'),
('Quads','M15 130L30.500 123Q38 145 35 170Q33 186 28.500 194L16 194Q12 185 13.300 172Q17.500 150 15 130Z'),(None,'M16.500 196L28 196L27 206L17.500 206Z'),('Calves','M17 208L28 208Q33 222 28 246L21 246Q15 224 17 208Z'),(None,'M20.500 248L28 248L32 257L19 257Z')]
BK=[('Traps','M.7 31L6 32Q8 41 24 46L14 56L.7 58Z'),('RearDelt','M26 46.500Q40 47 42.500 63L36.500 67Q29 57.500 16 56Z'),('RotatorCuff','M15.500 57.500Q28 59 34 67.500L30 74L17 73Z'),('Rhomboids','M.7 59.500L14 57.500L15.500 74L.7 86Z'),
('Lats','M16.500 75L31 75.500Q31 92 25 110L14 117.500Q3 104 1 88Z'),('LowerBack','M.7 91Q4 108 13 119.500L24.500 112L26.500 122Q12 124 .7 131Z'),('Glutes','M.7 133Q12 125 28 123.500Q36 138 33 150Q20 159 .7 153Z'),('Triceps','M34 70Q41 66 43 72Q47 86 44.500 97Q39 99 36 94Q32.500 82 34 70Z'),
('Forearms',ARM),(None,HAND),('Hamstrings','M2.500 156Q20 161 33 152.500Q36 172 29 195L15 195Q6 178 2.500 156Z'),('Calves','M15 197.500L29 197.500Q35 214 28 236L20 240Q12 216 15 197.500Z'),(None,'M20 242L28 238.500L29 257L18 257Z')]
HEAD='<ellipse cx="0" cy="17" rx="10.500" ry="13" fill="$body"></ellipse>'
fig=lambda l,x,t:f'<g transform="translate({x} 0)">{HEAD}{mir(shp(l))}{t}</g>'
ABS='<path d="M-13 95H13M-13 107.500H13M0 82V134" stroke="$card" stroke-width="1.200"></path>'
BODY=f'<svg width="318" height="246" viewBox="0 0 318 260" role="img" aria-label="Body, front and back. Stronger colour means more sets. The list below has the numbers." style="display: block">{fig(FR,85,ABS)}{fig(BK,233,"")}</svg>'
LEG='<div aria-hidden="true" style="display: flex; align-items: center; justify-content: center; gap: 4px; font-size: 12px; line-height: 16px; color: $sec"><span style="margin-right: 4px">Fewer sets</span>'+''.join(f'<span style="width: 12px; height: 12px; border-radius: 3px; background: ${c}"></span>' for c in('none','heata','heatb','heatc'))+'<span style="margin-left: 4px">More</span></div>'
# radar: six body regions
import math
RC=(159,118); RR=84; pt=lambda i,r:(RC[0]+r*math.sin(i*math.pi/3),RC[1]-r*math.cos(i*math.pi/3)); RN=list(REG)
ring_=lambda r:' '.join('%.1f,%.1f'%pt(i,r) for i in range(6))
POS=[(159,10,'middle'),(240,62,'start'),(240,168,'start'),(159,218,'middle'),(78,168,'end'),(78,62,'end')]
RADAR='<svg width="318" height="250" viewBox="0 -8 318 250" role="img" aria-label="Sets for each of six body regions" style="display: block; font-family: \'DM Sans\', system-ui, sans-serif">'+''.join(f'<polygon points="{ring_(RR*f)}" fill="none" stroke="$line" stroke-width="1"></polygon>' for f in(1/3,2/3,1))+''.join('<line x1="159" y1="118" x2="%.1f" y2="%.1f" stroke="$line" stroke-width="1"></line>'%pt(i,RR) for i in range(6))+'<polygon points="{{radar}}" fill="$acc" fill-opacity="0.28" stroke="$acc" stroke-width="2" stroke-linejoin="round"></polygon>'+''.join(f'<text x="{x}" y="{y}" text-anchor="{a}" font-size="15" font-weight="600" fill="$text">{RN[i]}</text><text x="{x}" y="{y+17}" text-anchor="{a}" font-size="14" fill="$sec">{{{{rs.{RN[i]}}}}}</text>' for i,(x,y,a) in enumerate(POS))+'</svg>'
HELP=i2('<circle cx="12" cy="12" r="9"></circle><path d="M9.700 9.500a2.400 2.400 0 1 1 3.400 2.200c-.8.4-1.100.8-1.100 1.700M12 16.700v.01"></path>',22)
CH16=CHEV.replace('width="20" height="20"','width="16" height="16"'); CARD='border-radius: 16px; background: $card; padding: 16px; display: flex; flex-direction: column'
H2='margin: 0; font-size: 20px; line-height: 26px; font-weight: 700'
HERO=f'''<section aria-label="Volume" style="{CARD}">
<div style="display: flex; align-items: flex-start; justify-content: space-between; height: 24px"><span style="font-size: 15px; line-height: 20px; color: $sec">Volume · {{{{p.range}}}}</span><button type="button" onClick="{{{{openSheet}}}}" aria-label="What do these numbers mean?" style="width: 44px; height: 44px; margin: -12px -11px 0 0; display: flex; align-items: center; justify-content: center; color: $sec">{HELP}</button></div>
<div style="display: flex; align-items: baseline; gap: 6px"><span style="font-size: 56px; line-height: 60px; font-weight: 700; letter-spacing: -1.5px; margin-left: -2px">{{{{p.vol}}}}</span><span style="font-size: 20px; line-height: 26px; font-weight: 600">kg</span></div>
<span style="font-size: 15px; line-height: 20px; font-weight: 600; color: {{{{cmpInk}}}}">{{{{p.cmp}}}}</span>
<span aria-live="polite" style="margin-top: 20px; font-size: 14px; line-height: 18px; color: $sec">{{{{barText}}}}</span>
<div style="margin: 8px 0 0; height: 114px; display: flex">
<sc-for list="{{{{bars}}}}" as="b" hint-placeholder-count="7">
<button type="button" onClick="{{{{b.pick}}}}" aria-label="{{{{b.label}}}}" aria-pressed="{{{{b.on}}}}" style="flex: 1; min-width: 0; height: 114px; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 8px"><span style="width: 62%; max-width: 28px; height: {{{{b.h}}}}; border-radius: {{{{b.r}}}}; background: {{{{b.fill}}}}"></span><span style="font-size: 12px; line-height: 16px; font-weight: {{{{b.w}}}}; color: {{{{b.ink}}}}; white-space: nowrap">{{{{b.t}}}}</span></button>
</sc-for>
</div>
<div style="margin-top: 16px; padding-top: 16px; border-top: 1px solid $line; display: flex; gap: 8px">
<sc-for list="{{{{stats}}}}" as="s" hint-placeholder-count="4">
<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 12px; line-height: 16px; color: $sec">{{{{s.t}}}}</span><span style="font-size: 20px; line-height: 26px; font-weight: 700; white-space: nowrap">{{{{s.v}}}}</span></div>
</sc-for>
</div>
</section>'''
def sci(n,val,x): return f'<sc-if value="{{{{{n}}}}}" hint-placeholder-val="{{{{ {val} }}}}">\n{x}\n</sc-if>\n'
MROW='''<sc-for list="{{mus}}" as="m" hint-placeholder-count="5">
<div style="height: 32px; display: grid; grid-template-columns: 92px minmax(0, 1fr) 72px 36px; column-gap: 8px; align-items: center"><span style="font-size: 15px; line-height: 20px; font-weight: 600; white-space: nowrap">{{m.n}}</span><span aria-hidden="true" style="height: 6px; border-radius: 3px; background: $none"><span style="display: block; height: 6px; border-radius: 3px; width: {{m.bar}}; background: $acc"></span></span><span style="font-size: 14px; line-height: 18px; color: $sec; text-align: right; white-space: nowrap">{{m.s}}</span><span style="font-size: 14px; line-height: 18px; font-weight: 700; text-align: right">{{m.p}}</span></div>
</sc-for>'''
GRIDV='''<div style="margin-top: 16px; display: flex; flex-direction: column; gap: 4px">
<span aria-live="polite" style="font-size: 14px; line-height: 18px; color: $sec; margin-bottom: 4px">{{cellText}}</span>
<div aria-hidden="true" style="display: flex; gap: 4px; height: 18px"><span style="width: 90px; flex: none"></span><sc-for list="{{cols}}" as="h" hint-placeholder-count="7"><span style="flex: 1; min-width: 0; text-align: center; font-size: 12px; line-height: 16px; color: $sec; white-space: nowrap">{{h.t}}</span></sc-for></div>
<sc-for list="{{grid}}" as="g" hint-placeholder-count="8">
<div style="display: flex; gap: 4px; height: 24px; align-items: center"><span style="width: 90px; flex: none; font-size: 14px; line-height: 18px; font-weight: 600; white-space: nowrap">{{g.n}}</span><sc-for list="{{g.cells}}" as="c" hint-placeholder-count="7"><button type="button" onClick="{{c.pick}}" aria-label="{{c.label}}" style="flex: 1; min-width: 0; height: 24px; border-radius: 4px; background: {{c.fill}}; box-shadow: {{c.ring}}"></button></sc-for></div>
</sc-for>
</div>'''
MUS=f'''<section aria-label="Muscles" style="{CARD}">
<h2 style="{H2}; margin-bottom: 12px">Muscles</h2>
{seg3('mv',[('body','Body'),('bal','Balance'),('time','Over time')],'Muscle view')}'''+sci('isBody','@BODYV',f'<div style="margin-top: 16px">{BODY}</div>\n<div style="margin-top: 8px">{LEG}</div>\n<div style="margin-top: 16px; display: flex; flex-direction: column">\n{MROW}\n</div>\n<sc-if value="{{{{hasMore}}}}" hint-placeholder-val="{{{{ true }}}}"><button type="button" onClick="{{{{more}}}}" style="height: 44px; margin-bottom: -12px; align-self: flex-start; font-size: 15px; font-weight: 600; color: $acc">{{{{moreText}}}}</button></sc-if>')+sci('isBal','@BALV',f'<div style="margin-top: 20px">{RADAR}</div>')+sci('isTime','@TIMEV',GRIDV+f'\n<div style="margin-top: 16px">{LEG}</div>')+'</section>'
EROW=f'''<sc-for list="{{{{ex}}}}" as="e" hint-placeholder-count="5">
<button type="button" aria-label="{{{{e.label}}}}" style="width: 100%; min-height: 64px; box-sizing: border-box; padding: 10px 0; border-top: 1px solid {{{{e.edge}}}}; display: flex; align-items: center; gap: 8px; text-align: left"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 4px"><span style="display: flex; align-items: flex-start; gap: 12px; font-size: 17px; line-height: 22px"><span style="flex: 1; min-width: 0; font-weight: 600">{{{{e.n}}}}</span><span style="font-weight: 700; white-space: nowrap">{{{{e.v}}}}</span></span><span style="display: flex; align-items: center; gap: 12px; font-size: 14px; line-height: 18px; color: $sec"><span style="min-width: 48px">{{{{e.s}}}}</span><sc-if value="{{{{e.hasBar}}}}" hint-placeholder-val="{{{{ true }}}}"><span aria-hidden="true" style="flex: 1; height: 6px; border-radius: 3px; background: $none"><span style="display: block; height: 6px; border-radius: 3px; width: {{{{e.bar}}}}; background: $acc"></span></span></sc-if><sc-if value="{{{{e.rec}}}}" hint-placeholder-val="{{{{ false }}}}"><span style="margin-left: auto; display: flex; align-items: center; gap: 4px; font-weight: 700; color: $gold">{MEDAL}Record</span></sc-if></span></span><span style="display: flex; color: $sec; margin-right: -4px">{CH16}</span></button>
</sc-for>'''
EX=f'''<section aria-label="Exercises" style="{CARD}; padding-bottom: 6px">
<h2 style="{H2}; margin-bottom: 12px">Exercises</h2>
{seg3('xv',[('vol','Most volume'),('heavy','Heaviest')],'Exercise order')}<div style="margin-top: 6px; display: flex; flex-direction: column">
{EROW}
</div>
</section>'''
TERMS=[('Volume','Weight × reps, added for all sets. Bodyweight exercises use the bodyweight in your Profile.'),('Sets','All logged sets, timed sets too.'),('Reps','Reps in weighted and bodyweight sets.'),('Timed','Time in timed sets, such as planks and cardio.'),('Muscles','A set counts 1 for the main muscle and 0.5 for each other muscle.'),('Balance','A set counts once for each body region.'),('Record','A set that no earlier set matched or beat.')]
SHEET=f'''<sc-if value="{{{{sheet}}}}" hint-placeholder-val="{{{{ false }}}}">
<div style="position: absolute; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end">
<button type="button" aria-label="Close" onClick="{{{{closeSheet}}}}" style="flex: 1; width: 100%"></button>
<section role="dialog" aria-modal="true" aria-label="What these numbers mean" style="background: $sheet; border-radius: 20px 20px 0 0; padding: 24px 20px 34px; display: flex; flex-direction: column; gap: 12px">
<h2 style="{H2}">What these numbers mean</h2>
'''+''.join(f'<p style="margin: 0; font-size: 15px; line-height: 20px; color: $sec"><strong style="display: block; font-weight: 600; color: $text">{a}</strong>{b}</p>\n' for a,b in TERMS)+f'''<button type="button" onClick="{{{{closeSheet}}}}" style="margin-top: 8px; width: 100%; height: 52px; border-radius: 26px; background: $raised; font-size: 17px; font-weight: 700">Done</button>
</section>
</div>
</sc-if>'''
NAV='<nav aria-label="Main" style="position: absolute; left: 0; right: 0; bottom: 0; height: 84px; box-sizing: border-box; padding: 2px 8px 0; display: flex; align-items: flex-start; background: $bar; border-top: 1px solid $line">\n'+''.join(f'<button type="button"{" aria-current=%spage%s"%(chr(34),chr(34)) if i==2 else ""} style="flex: 1; height: 50px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px; color: {"$dock" if i==2 else "$sec"}; font-size: 12px; line-height: 16px; font-weight: {700 if i==2 else 500}">{i2(d,24)}{n}</button>\n' for i,(n,d) in enumerate(TABS))+'</nav>'
TITLE='<h1 style="margin: 0; font-size: 34px; line-height: 40px; font-weight: 700; letter-spacing: -0.5px">Stats</h1>'
PER=seg3('pv',[('w','7 days'),('m','4 weeks'),('y','12 months'),('a','All time')],'Period')
COLS=f'{TITLE}\n{PER}{HERO}\n{MUS}\n{EX}'
def scr(h,inner,extra): return WRAP.replace('height: 844px',f'height: {h}px')+f'\n<main style="position: absolute; left: 0; right: 0; top: 0; bottom: {84 if extra else 0}px; overflow-y: auto; box-sizing: border-box; padding: 56px 20px 24px; display: flex; flex-direction: column; gap: 16px">\n<div style="display: flex; flex-direction: column; gap: 16px">\n{inner}\n</div>\n</main>\n{extra}\n</div>'
JSX='''class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { p: '@P', m: '@M', x: '@X', bar: null, cell: null, all: false, sheet: false };
  }
  renderVals() {
    const DATA = @DATA;
    const s = this.state;
    const p = DATA[s.p];
    const opt = (key, val, extra) => ({
      on: s[key] === val, bg: s[key] === val ? '$segon' : 'transparent', ink: s[key] === val ? '$text' : '$sec',
      w: s[key] === val ? 700 : 500, pick: () => this.setState({ [key]: val, ...extra })
    });
    const reset = { bar: null, cell: null, all: false };
    const heat = ['$none', '$heata', '$heatb', '$heatc'];
    const c = {};
    ['Traps', 'FrontDelt', 'SideDelt', 'RearDelt', 'RotatorCuff', 'UpperChest', 'Chest', 'LowerChest', 'Biceps', 'Triceps', 'Brachialis', 'Forearms', 'Core', 'Obliques', 'Adductors', 'Quads', 'Hamstrings', 'Glutes', 'Calves', 'Lats', 'Rhomboids', 'LowerBack'].forEach((k) => { c[k] = heat[p.body[k] || 0]; });
    const sel = s.bar === null ? p.peak : s.bar;
    const top = Math.max(...p.radar.map((r) => r[1])) || 1;
    const rs = {};
    p.radar.forEach((r) => { rs[r[0]] = r[1] + (r[1] === 1 ? ' set' : ' sets'); });
    const radar = p.radar.map((r, i) => {
      const a = i * Math.PI / 3, q = 84 * r[1] / top;
      return (159 + q * Math.sin(a)).toFixed(1) + ',' + (118 - q * Math.cos(a)).toFixed(1);
    }).join(' ');
    const mus = s.all ? p.mus : p.mus.slice(0, 5);
    const list = s.x === 'vol' ? p.top : p.heavy;
    return {
      p, c, rs, radar,
      pv: { w: opt('p', 'w', reset), m: opt('p', 'm', reset), y: opt('p', 'y', reset), a: opt('p', 'a', reset) },
      mv: { body: opt('m', 'body'), bal: opt('m', 'bal'), time: opt('m', 'time') },
      xv: { vol: opt('x', 'vol'), heavy: opt('x', 'heavy') },
      cmpInk: p.up ? '$acc' : '$sec',
      barText: p.bars[sel][1] + ': ' + p.bars[sel][2],
      bars: p.bars.map((b, i) => ({
        t: b[0], label: b[1] + ': ' + b[2], on: i === sel, h: (b[3] || 3) + 'px', r: b[3] ? '4px 4px 0 0' : '2px',
        fill: !b[3] ? '$line' : i === sel ? '$acc' : '$heatb', ink: i === sel ? '$text' : '$sec', w: i === sel ? 700 : 500,
        pick: () => this.setState({ bar: i })
      })),
      stats: p.stats.map((x) => ({ t: x[0], v: x[1] })),
      isBody: s.m === 'body', isBal: s.m === 'bal', isTime: s.m === 'time',
      mus: mus.map((m) => ({ n: m[0], s: m[1], p: m[2], bar: m[3] + '%' })),
      hasMore: p.mus.length > 5, moreText: s.all ? 'Show fewer' : 'Show all ' + p.mus.length + ' muscles',
      more: () => this.setState({ all: !s.all }),
      cols: p.bars.map((b) => ({ t: b[0] })),
      cellText: s.cell ? s.cell.text : 'Tap a square to see its sets',
      grid: p.grid.map((g) => ({
        n: g[0], cells: g[1].map((q, i) => {
          const key = g[0] + i, text = g[0] + ', ' + p.bars[i][1] + ': ' + q[1];
          return { label: text, fill: heat[q[0]], ring: s.cell && s.cell.key === key ? '0 0 0 2px $text' : 'none', pick: () => this.setState({ cell: { key, text } }) };
        })
      })),
      ex: list.map((e, i) => ({
        n: e[0], v: e[1], s: e[2], hasBar: s.x === 'vol', bar: e[3] + '%', rec: s.x === 'heavy' && e[3] === true,
        edge: i ? '$line' : 'transparent', label: e[0] + ', ' + e[1] + ', ' + e[2] + ', open exercise'
      })),
      sheet: s.sheet, openSheet: () => this.setState({ sheet: true }), closeSheet: () => this.setState({ sheet: false })
    };
  }
}'''
JSN='''class Component extends DCLogic {
  renderVals() {
    return { c: @NONE };
  }
}'''
GAP=f'{TITLE}\n{PER}<section aria-label="No workouts" style="{CARD}; gap: 4px"><h2 style="{H2}">No workouts in the last 7 days</h2><p style="margin: 0; font-size: 15px; line-height: 21px; color: $sec">Your last one was on Tue, Dec 15.</p><button type="button" style="margin-top: 12px; align-self: flex-start; height: 44px; padding: 0 20px; border-radius: 22px; background: $raised; font-size: 15px; font-weight: 700">Show 4 weeks</button></section>'
NEWB=BODY.replace('The list below has the numbers.','Nothing trained yet.').replace('Stronger colour means more sets. ','')
DOCK='<div style="position: absolute; left: 20px; right: 20px; bottom: 96px"><button type="button" style="width: 100%; height: 56px; border-radius: 28px; background: $dock; color: $dockon; font-size: 17px; font-weight: 800; display: flex; align-items: center; justify-content: center; gap: 8px">'+PLAY+'Start workout</button></div>'
NEW=f'{TITLE}\n<section aria-label="No stats yet" style="{CARD}; align-items: center; text-align: center; padding: 24px 16px">{NEWB}<h2 style="{H2}; margin-top: 20px">No stats yet</h2><p style="margin: 8px 0 0; font-size: 15px; line-height: 21px; color: $sec">Finish a workout to see how much you lift, which muscles you train, and your heaviest sets.</p></section>'
def pg9(inner,js,k,title,h=844,p='w',m='body',x='vol'):
    full=h!=844; j=lambda v:'true' if v else 'false'
    b=scr(h,inner,'' if full else (SHEET if js is JSX else '')+(DOCK if inner is NEW else ''))
    if not full: i=b.index('</main>')+7; b=b[:i]+'\n'+NAV+b[i:]
    b+='\0'+js
    for a,v in(('@DATA',json.dumps(DATA,ensure_ascii=False,separators=(',',':'))),('@P',p),('@BODYV',j(m=='body')),('@BALV',j(m=='bal')),('@TIMEV',j(m=='time')),('@M',m),('@X',x)): b=b.replace(a,v)
    b=b.replace('@NONE','{ '+', '.join(f"{z}: '$none'" for z in dict.fromkeys(m_ for m_,_ in FR+BK if m_))+' }')
    b=re.sub(r'\$([a-z]+)',lambda z:T[k][z[1]],b); bd,js_=b.split('\0')
    z=page(WRAP+'@@BODY</div>',k,title,0,0); hd_=z[:z.index('<div style="position: relative; width: 390px')]; tl=z[z.index('</x-dc>'):].replace('"height":844',f'"height":{h}')
    return hd_+bd+'\n'+tl[:tl.index('class Component')]+js_+'\n'+tl[tl.index('</script>'):]
HS={'X2-Full-Dark': 1644, 'X2-Full-Light': 1644, 'X3-Balance-Dark': 1420, 'X4-Over-Time-Dark': 1802}
Y=11016
L9=[('X1-Stats-Dark','Stats: dark (scrolls)',(COLS,JSX,'f1d')),('X1-Stats-Light','Stats: light (scrolls)',(COLS,JSX,'f1l')),
('X2-Full-Dark','Full page: 7 days, Body',(COLS,JSX,'f1d','w','body','vol')),('X2-Full-Light','Full page: light',(COLS,JSX,'f1l','w','body','vol')),
('X3-Balance-Dark','Full page: 4 weeks, Balance',(COLS,JSX,'f1d','m','bal','heavy')),('X4-Over-Time-Dark','Full page: 12 months, Over time',(COLS,JSX,'f1d','y','time','heavy')),
('X5-Quiet-Week-Dark','No workouts in the period',(GAP,JSX,'f1d')),('X6-New-User-Dark','New user: dark',(NEW,JSN,'f1d')),('X6-New-User-Light','New user: light',(NEW,JSN,'f1l'))]
idx=json.load(open('project/canvas.json'))
for i,(f,t,a) in enumerate(L9):
    full=len(a)>3; h=HS.get(f,1900) if full else 844
    x=pg9(*a[:3],t,h,*a[3:]); f+='.dc.html'; open('project/'+f,'w').write(x)
    idx['boards'][f]=dict(x=i*470,y=Y,w=390,h=h,title=t,is_interactive=i<6,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st,P.st
    m=re.findall(r'\$(?!preview)[a-z]+|@[A-Z]+',x); assert not m,m
    print(f,len(x),h)
idx['notes']['tx']={"x":0,"y":Y-260,"text":"Stats: how much, which muscles, which exercises","kind":"title1","maxW":4150,"w":240}; idx['noteOrder'].append('tx')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
for k in DATA: o=DATA[k]; print(k,o['range'],o['vol'],o['cmp'],o['stats'],o['radar'],o['top'][:2],o['heavy'][:3],len(o['mus']),len(o['grid']))
