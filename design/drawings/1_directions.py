import json,re
S='fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"'
def ic(d,s=24): return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" {S}>{d}</svg>'
PLAY='<svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M7 4.8v14.4a1 1 0 0 0 1.5.86l12-7.2a1 1 0 0 0 0-1.72l-12-7.2A1 1 0 0 0 7 4.8z"></path></svg>'
DOTS='<svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><circle cx="5" cy="12" r="2"></circle><circle cx="12" cy="12" r="2"></circle><circle cx="19" cy="12" r="2"></circle></svg>'
PLUS=ic('<path d="M12 5v14M5 12h14"></path>',20)
SEARCH=ic('<circle cx="11" cy="11" r="6.5"></circle><path d="M16 16l4 4"></path>',18)
CHEV=ic('<path d="M9 5l7 7-7 7"></path>',20)
UP=ic('<path d="M5 15l7-7 7 7"></path>',22)
CHECK=ic('<path d="M5 12.5l4.5 4.5L19 7.5"></path>',18)
TRASH=ic('<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"></path>',20)
EDIT=ic('<path d="M4 20h4L19 9l-4-4L4 16v4z"></path>',20)
TABS=[('Workout','<path d="M6 7v10M3 9.5v5M18 7v10M21 9.5v5M6 12h12"></path>'),('Exercises','<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"></path>'),('Stats','<path d="M5 20v-7M12 20V5M19 20V10"></path>'),('Profile','<circle cx="12" cy="8" r="4"></circle><path d="M4.5 20.5c1-4 4-6 7.500-6s6.500 2 7.500 6"></path>')]
T={
'Ad':dict(page='#000000',card='#242429',raised='#3A3A42',line='#4A4A54',text='#FFFFFF',sec='#B9B9C3',acc='#A99CFF',on='#0E0A2A',tint='#373159',off='#8E8E99',red='#FF8A80',scrim='rgba(0,0,0,0.65)',sheet='#242429',bar='#141417',green='#4ADE80'),
'Al':dict(page='#F2F2F6',card='#FFFFFF',raised='#E9E9EF',line='#D9D9E1',text='#111114',sec='#5A5A64',acc='#4C3BC9',on='#FFFFFF',tint='#E8E5FB',off='#74747E',red='#C22525',scrim='rgba(17,17,20,0.45)',sheet='#FFFFFF',bar='#FFFFFF',green='#15803D'),
'Bd':dict(page='#000000',card='#242429',raised='#3A3A42',line='#4A4A54',text='#FFFFFF',sec='#B9B9C3',acc='#5A48DB',on='#0B0B0D',tint='#FFFFFF',off='#8E8E99',red='#FF8A80',scrim='rgba(0,0,0,0.65)',sheet='#242429',bar='#000000',green='#4ADE80'),
'Bl':dict(page='#FFFFFF',card='#F0F0F4',raised='#DFDFE6',line='#D3D3DC',text='#111114',sec='#55555F',acc='#4C3BC9',on='#FFFFFF',tint='#111114',off='#74747E',red='#B81F1F',scrim='rgba(17,17,20,0.45)',sheet='#FFFFFF',bar='#FFFFFF',green='#15803D'),
}
TR='overflow: hidden; text-overflow: ellipsis; white-space: nowrap'
def tabs(sel):
    o=''
    for i,(n,d) in enumerate(TABS):
        c='$'+sel if i==0 else '$sec'; w=700 if i==0 else 500; cur=' aria-current="page"' if i==0 else ''
        o+=f'<button type="button"{cur} style="flex: 1; height: 50px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px; color: {c}; font-size: 12px; line-height: 16px; font-weight: {w}">{ic(d)}{n}</button>\n'
    return f'<nav aria-label="Main" style="position: absolute; left: 0; right: 0; bottom: 0; height: 84px; box-sizing: border-box; padding: 2px 8px 0; display: flex; align-items: flex-start; background: $bar; border-top: 1px solid $line">\n{o}</nav>'
def sheet(primaryBg,primaryFg):
    return f'''<sc-if value="{{{{sheetOpen}}}}" hint-placeholder-val="{{{{ @SHEET }}}}">
<div style="position: absolute; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end">
<button type="button" aria-label="Close" onClick="{{{{close}}}}" style="flex: 1; width: 100%"></button>
<section role="dialog" aria-modal="true" aria-label="{{{{sheetTitle}}}}" style="background: $sheet; border-radius: 20px 20px 0 0; padding: 24px 20px 34px; display: flex; flex-direction: column; gap: 8px">
<h2 style="margin: 0; font-size: 20px; line-height: 26px; font-weight: 700">{{{{sheetTitle}}}}</h2>
<p style="margin: 0 0 12px; font-size: 14px; line-height: 20px; color: $sec">{{{{sheetText}}}}</p>
<sc-if value="{{{{isRoutine}}}}" hint-placeholder-val="{{{{ @SHEET }}}}">
<button type="button" onClick="{{{{start}}}}" disabled="{{{{running}}}}" style="width: 100%; height: 52px; border-radius: 12px; background: {primaryBg}; color: {primaryFg}; font-size: 17px; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 8px; opacity: {{{{startOpacity}}}}">{PLAY}Start workout</button>
<button type="button" style="width: 100%; height: 52px; border-radius: 12px; background: $raised; font-size: 17px; font-weight: 600; display: flex; align-items: center; justify-content: center; gap: 8px">{EDIT}Edit routine</button>
<button type="button" onClick="{{{{close}}}}" style="width: 100%; height: 52px; border-radius: 12px; color: $red; font-size: 17px; font-weight: 600; display: flex; align-items: center; justify-content: center; gap: 8px">{TRASH}Delete routine</button>
</sc-if>
<sc-if value="{{{{isDiscard}}}}" hint-placeholder-val="{{{{ false }}}}">
<button type="button" onClick="{{{{discard}}}}" style="width: 100%; height: 52px; border-radius: 12px; background: $raised; color: $red; font-size: 17px; font-weight: 700">Discard workout</button>
<button type="button" onClick="{{{{close}}}}" style="width: 100%; height: 52px; border-radius: 12px; background: {primaryBg}; color: {primaryFg}; font-size: 17px; font-weight: 700">Keep training</button>
</sc-if>
</section>
</div>
</sc-if>'''
R=[('Push Day','5 exercises','Bench Press, Shoulder Press, Incline Press, Dips, Triceps Pushdown'),('Pull Day','6 exercises','Pull Up, Barbell Row, Lat Pulldown, Face Pull, Curl, Hammer Curl'),('Leg Day','5 exercises','Squat, Romanian Deadlift, Leg Press, Leg Curl, Calf Raise'),('Core and Cardio','4 exercises','Plank, Hanging Leg Raise, Russian Twist, Rowing Machine')]
days=[('M','Monday',1),('T','Tuesday',1),('W','Wednesday',0),('T','Thursday',2),('F','Friday',0),('S','Saturday',0),('S','Sunday',0)]
# ---------- A
wk=''
for l,n,t in days:
    lab=f'{n}, '+('trained' if t==1 else 'today, not trained yet' if t==2 else 'not trained')
    box={1:'background: $acc; color: $on',2:'border: 2px solid $acc; color: $acc',0:'background: $raised'}[t]
    wk+=f'<li aria-label="{lab}" style="display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="font-size: 12px; line-height: 16px; font-weight: {700 if t==2 else 500}; color: {"$text" if t==2 else "$sec"}">{l}</span><span style="width: 36px; height: 36px; box-sizing: border-box; border-radius: 18px; display: flex; align-items: center; justify-content: center; {box}">{CHECK if t==1 else ""}</span></li>\n'
rows=''
for i,(n,c,e) in enumerate(R[:3]):
    rows+=f'''<li style="display: flex; align-items: center; height: 68px; padding-right: 12px{"; border-top: 1px solid $line" if i else ""}">
<button type="button" onClick="{{{{open{i}}}}}" aria-label="{n}, options" style="flex: 1; min-width: 0; height: 68px; padding: 0 8px 0 16px; display: flex; align-items: center; gap: 8px; text-align: left"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 17px; line-height: 22px; font-weight: 600; {TR}">{n}</span><span style="font-size: 14px; line-height: 18px; color: $sec; {TR}">{c} · {e}</span></span><span style="width: 32px; display: flex; justify-content: center; color: $sec">{DOTS}</span></button>
<button type="button" onClick="{{{{start}}}}" disabled="{{{{running}}}}" aria-label="Start {n}" style="width: 44px; height: 44px; border-radius: 22px; background: $tint; color: $acc; display: flex; align-items: center; justify-content: center; opacity: {{{{startOpacity}}}}">{PLAY}</button>
</li>
'''
A=f'''<div style="position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; background: $page; color: $text; font-family: 'DM Sans', system-ui, sans-serif">
<main style="padding: 60px 20px 0; display: flex; flex-direction: column">
<h1 style="margin: 0; font-size: 34px; line-height: 40px; font-weight: 700; letter-spacing: -0.5px">Workout</h1>
<div style="margin-top: 16px; display: flex; justify-content: space-between; font-size: 14px; line-height: 18px"><span style="color: $sec; font-weight: 500">This week</span><span style="font-weight: 600">2 days trained</span></div>
<ul style="margin: 10px 0 0; padding: 0; list-style: none; display: flex; justify-content: space-between">
{wk}</ul>
<sc-if value="{{{{idle}}}}" hint-placeholder-val="{{{{ @IDLE }}}}">
<button type="button" onClick="{{{{start}}}}" style="width: 100%; margin-top: 20px; height: 56px; border-radius: 16px; background: $acc; color: $on; font-size: 17px; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 8px">{PLAY}Start workout</button>
</sc-if>
<sc-if value="{{{{running}}}}" hint-placeholder-val="{{{{ @RUN }}}}">
<section aria-label="Workout in progress" style="margin-top: 20px; height: 72px; border-radius: 16px; background: $card; border: 2px solid $acc; box-sizing: border-box; padding: 0 12px 0 14px; display: flex; align-items: center; gap: 4px">
<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="display: flex; align-items: center; gap: 8px; font-size: 17px; line-height: 22px; font-weight: 700; font-variant-numeric: tabular-nums"><span style="width: 8px; height: 8px; border-radius: 4px; background: $green"></span>24:18</span><span style="font-size: 14px; line-height: 18px; color: $sec; {TR}">Bench Press, set 3 of 4</span></div>
<button type="button" onClick="{{{{askDiscard}}}}" aria-label="Discard workout" style="width: 44px; height: 44px; border-radius: 22px; color: $red; display: flex; align-items: center; justify-content: center">{TRASH}</button>
<button type="button" style="height: 44px; padding: 0 16px; border-radius: 22px; background: $acc; color: $on; font-size: 15px; font-weight: 700">Continue</button>
</section>
</sc-if>
<div style="margin-top: 20px; height: 44px; display: flex; align-items: center; gap: 4px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">My Routines</h2>
<button type="button" style="height: 44px; padding: 0 12px; color: $acc; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 6px">{SEARCH}Explore</button>
<button type="button" style="height: 44px; padding: 0 0 0 8px; color: $acc; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 4px">{PLUS}Create</button></div>
<ul style="margin: 6px 0 0; padding: 0; list-style: none; background: $card; border-radius: 16px; overflow: hidden">
{rows}</ul>
<div style="margin-top: 16px; height: 44px; display: flex; align-items: center"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">Last workout</h2><button type="button" style="height: 44px; padding: 0 0 0 12px; color: $acc; font-size: 15px; font-weight: 600">See all</button></div>
<button type="button" style="width: 100%; margin-top: 6px; height: 68px; border-radius: 16px; background: $card; padding: 0 12px 0 16px; display: flex; align-items: center; gap: 8px; text-align: left"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 17px; line-height: 22px; font-weight: 600">Tuesday, Dec 29</span><span style="font-size: 14px; line-height: 18px; color: $sec; {TR}">18 sets · Pull Up +5 more</span></span><span style="color: $sec; display: flex">{CHEV}</span></button>
</main>
{tabs('acc')}
{sheet('$acc','$on')}
</div>'''
# ---------- B
bars=''
for l,n,t in days:
    lab=f'{n}, '+('trained' if t==1 else 'today, not trained yet' if t==2 else 'not trained')
    st={1:'background: #FFFFFF',2:'box-sizing: border-box; border: 2px solid #FFFFFF',0:'background: rgba(255,255,255,0.28)'}[t]
    bars+=f'<li aria-label="{lab}" style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="width: 100%; height: 8px; border-radius: 4px; {st}"></span><span style="font-size: 12px; line-height: 16px; font-weight: {700 if t else 500}">{l}</span></li>\n'
tiles=''
for i,(n,c,e) in enumerate(R):
    tiles+=f'''<li style="position: relative; height: 138px; border-radius: 16px; background: $card">
<button type="button" onClick="{{{{open{i}}}}}" aria-label="{n}, options" style="position: absolute; inset: 0; width: 100%; box-sizing: border-box; padding: 14px; display: flex; flex-direction: column; align-items: stretch; gap: 4px; text-align: left; border-radius: 16px"><span style="display: flex; align-items: flex-start; gap: 6px"><span style="flex: 1; min-width: 0; font-size: 17px; line-height: 22px; font-weight: 700; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden">{n}</span><span style="color: $sec; display: flex">{DOTS}</span></span><span style="font-size: 13px; line-height: 18px; color: $sec; display: -webkit-box; -webkit-line-clamp: {1 if len(n)>12 else 2}; -webkit-box-orient: vertical; overflow: hidden">{e}</span><span style="margin-top: auto; height: 36px; display: flex; align-items: center; font-size: 13px; font-weight: 600">{c}</span></button>
<button type="button" onClick="{{{{start}}}}" disabled="{{{{running}}}}" aria-label="Start {n}" style="position: absolute; right: 10px; bottom: 10px; width: 44px; height: 44px; border-radius: 22px; background: $raised; color: $text; display: flex; align-items: center; justify-content: center; opacity: {{{{startOpacity}}}}">{PLAY}</button>
</li>
'''
pill='height: 44px; padding: 0 14px; border-radius: 22px; background: $card; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 6px'
B=f'''<div style="position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; background: $page; color: $text; font-family: 'DM Sans', system-ui, sans-serif">
<main style="padding: 52px 16px 0; display: flex; flex-direction: column">
<h1 style="margin: 0; font-size: 28px; line-height: 34px; font-weight: 800; letter-spacing: -0.5px">Workout</h1>
<section aria-label="This week" style="margin-top: 12px; border-radius: 20px; background: $acc; color: #FFFFFF; padding: 14px 16px 16px; display: flex; flex-direction: column; gap: 14px">
<div style="display: flex; align-items: center; gap: 12px"><span style="font-size: 56px; line-height: 56px; font-weight: 800; letter-spacing: -2px">2</span><span style="font-size: 17px; line-height: 22px; font-weight: 700">days trained<br>this week</span></div>
<ul style="margin: 0; padding: 0; list-style: none; display: flex; gap: 6px">
{bars}</ul>
</section>
<div style="margin-top: 16px; height: 44px; display: flex; align-items: center; gap: 8px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 800">My Routines</h2>
<button type="button" style="{pill}">{SEARCH}Explore</button>
<button type="button" aria-label="Create routine" style="width: 44px; height: 44px; border-radius: 22px; background: $card; display: flex; align-items: center; justify-content: center">{PLUS}</button></div>
<ul style="margin: 8px 0 0; padding: 0; list-style: none; display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px">
{tiles}</ul>
<div style="margin-top: 12px; height: 64px; border-radius: 16px; background: $card; display: flex; align-items: center">
<button type="button" style="flex: 1; min-width: 0; height: 64px; padding: 0 8px 0 14px; display: flex; flex-direction: column; justify-content: center; gap: 2px; text-align: left"><span style="font-size: 15px; line-height: 20px; font-weight: 700">Last workout: Tue, Dec 29</span><span style="font-size: 13px; line-height: 18px; color: $sec; width: 100%; {TR}">18 sets · Pull Up +5 more</span></button>
<button type="button" style="height: 44px; padding: 0 10px 0 14px; border-left: 1px solid $line; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 2px">See all{CHEV}</button></div>
</main>
<sc-if value="{{{{idle}}}}" hint-placeholder-val="{{{{ @IDLE }}}}">
<button type="button" onClick="{{{{start}}}}" style="position: absolute; left: 16px; width: 358px; bottom: 96px; height: 56px; border-radius: 28px; background: $tint; color: $on; font-size: 17px; font-weight: 800; display: flex; align-items: center; justify-content: center; gap: 8px">{PLAY}Start workout</button>
</sc-if>
<sc-if value="{{{{running}}}}" hint-placeholder-val="{{{{ @RUN }}}}">
<section aria-label="Workout in progress" style="position: absolute; left: 16px; right: 16px; bottom: 96px; height: 64px; border-radius: 32px; background: $tint; color: $on; display: flex; align-items: center; padding: 0 10px">
<button type="button" aria-label="Open workout, 24:18, Bench Press, set 3 of 4" style="flex: 1; min-width: 0; height: 64px; display: flex; align-items: center; gap: 12px; text-align: left"><span style="width: 44px; height: 44px; border-radius: 22px; background: $acc; color: #FFFFFF; display: flex; align-items: center; justify-content: center">{UP}</span><span style="flex: 1; min-width: 0; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 800; font-variant-numeric: tabular-nums">24:18</span><span style="font-size: 13px; line-height: 18px; font-weight: 500; {TR}">Bench Press, set 3 of 4</span></span></button>
<button type="button" onClick="{{{{askDiscard}}}}" aria-label="Discard workout" style="width: 44px; height: 44px; border-radius: 22px; display: flex; align-items: center; justify-content: center">{TRASH}</button>
</section>
</sc-if>
{tabs('text')}
{sheet('$tint','$on')}
</div>'''
def page(body,theme,title,run,sh):
    t=T[theme]; b=re.sub(r'\$([a-z]+)',lambda m:t[m[1]],body)
    j=lambda v:'true' if v else 'false'
    b=b.replace('@IDLE',j(not run)).replace('@RUN',j(run)).replace('@SHEET',j(sh))
    names=json.dumps([[n,f'{c}: {e}'] for n,c,e in R])
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700;800&amp;display=swap">
<style>
body{{margin:0}}
button{{font-family:inherit;color:inherit;background:none;border:0;margin:0;padding:0;cursor:pointer}}
button:disabled{{cursor:default}}
button:focus-visible{{outline:3px solid #7C6BFF;outline-offset:2px}}
</style>
</helmet>
{b}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
class Component extends DCLogic {{
  constructor(props) {{
    super(props);
    this.state = {{ running: {j(run)}, sheet: {'0' if sh else 'null'} }};
  }}
  renderVals() {{
    const routines = {names};
    const s = this.state;
    const discard = s.sheet === 'discard';
    const routine = typeof s.sheet === 'number' ? routines[s.sheet] : null;
    const open = (i) => () => this.setState({{ sheet: i }});
    return {{
      running: s.running,
      idle: !s.running,
      startOpacity: s.running ? 0.4 : 1,
      sheetOpen: s.sheet !== null,
      isRoutine: !!routine,
      isDiscard: discard,
      sheetTitle: discard ? 'Discard this workout?' : routine ? routine[0] : '',
      sheetText: discard ? 'The sets you logged in this workout will not be saved.' : routine ? routine[1] : '',
      open0: open(0), open1: open(1), open2: open(2), open3: open(3),
      askDiscard: open('discard'),
      close: () => this.setState({{ sheet: null }}),
      start: () => this.setState({{ running: true, sheet: null }}),
      discard: () => this.setState({{ running: false, sheet: null }})
    }};
  }}
}}
</script>
</body>
</html>
'''
boards={}
for r,(L,body,nm) in enumerate([('A',A,'A'),('B',B,'B')]):
    for i,(th,sfx,ti,run,sh) in enumerate([('d','Dark','dark',0,0),('l','Light','light',0,0),('d','Running','workout running',1,0),('d','Options','routine options',0,1)]):
        f='Main.dc.html' if (r,i)==(0,0) else f'{L}-{sfx}.dc.html'
        open('project/'+f,'w').write(page(body,L+th,f'{nm}: {ti}',run,sh))
        boards[f]=dict(x=i*470,y=r*1224,w=390,h=844,title=f'{nm}: {ti}',is_interactive=True,radius=40)
json.dump({"v":3,"createdOnFiles":{"v":1,"at":"2026-12-31T20:00:00Z"},"title":"Workout tab: two directions","launch":{"view":"canvas"},"pages":[],"boards":boards,"order":list(boards),
"notes":{"ta":{"x":0,"y":-260,"text":"A. Calm: clear lists, purple means action","kind":"title1","maxW":1800},"tb":{"x":0,"y":964,"text":"B. Bold: tiles, and Start always at your thumb","kind":"title1","maxW":1800}},"designSystems":[]},open('project/canvas.json','w'),indent=1)
# checks
def L_(h):
    v=[int(h[i:i+2],16)/255 for i in(1,3,5)]; v=[x/12.92 if x<=.03928 else((x+.055)/1.055)**2.4 for x in v]; return .2126*v[0]+.7152*v[1]+.0722*v[2]
def C(a,b): a,b=sorted((L_(a),L_(b)),reverse=True); return round((a+.05)/(b+.05),2)
for k,t in T.items():
    print(k,'card/page',C(t['card'],t['page']),'raised/card',C(t['raised'],t['card']),'sec/card',C(t['sec'],t['card']),'sec/page',C(t['sec'],t['page']),'sec/bar',C(t['sec'],t['bar']),'red/sheet',C(t['red'],t['sheet']),'red/raised',C(t['red'],t['raised']), *(('acc/card',C(t['acc'],t['card']),'acc/page',C(t['acc'],t['page']),'acc/tint',C(t['acc'],t['tint']),'on/acc',C(t['on'],t['acc'])) if k[0]=='A' else ('white/acc',C('#FFFFFF',t['acc']),'on/tint',C(t['on'],t['tint']))))
from html.parser import HTMLParser
class P(HTMLParser):
    st=[]
    def handle_starttag(s,t,a):
        if t not in('meta','link','br'): s.st.append(t)
    def handle_endtag(s,t):
        assert s.st.pop()==t,t
for f in boards:
    x=open('project/'+f).read(); p=P(); P.st=[]; p.feed(x); assert not P.st,(f,P.st); assert '$sec' not in x and '@' not in x.replace('wght@','')
    holes=set(re.findall(r'\{\{\s*([a-zA-Z0-9]+)\s*\}\}',x))-{'true','false'}; miss=[h for h in holes if not re.search(r'\b'+h+r':',x.split('renderVals()')[1])]; print(f,len(x),'missing',miss)
