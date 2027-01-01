import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('1_directions.py').read())
MEDAL='<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 2.500l2.900 6 6.600.900-4.800 4.600 1.200 6.500-5.900-3.200-5.900 3.200 1.200-6.500L2.500 9.400l6.600-.900z"></path></svg>'
def th(page,card,raised,line,text,sec,acc,on,dock,dockon,gold,red,**k):
    d=dict(page=page,card=card,raised=raised,line=line,text=text,sec=sec,acc=acc,on=on,dock=dock,dockon=dockon,gold=gold,red=red,bar=page if text=='#FFFFFF' else '#FFFFFF',sheet=card,scrim='rgba(0,0,0,0.65)' if text=='#FFFFFF' else 'rgba(17,17,17,0.45)',
      wkbg=card,wksec=sec,wktext=text,dayfill=acc,dayon=on,dayoff=raised,daynow=acc); d.update(k); return d
gd,gl='#E6C47C','#7A5B10'
rd,rl='#FF8A80','#B81F1F'
O={
'1d':th('#000000','#242429','#3A3A42','#4A4A54','#FFFFFF','#B9B9C3','#A99CFF','#0E0A2A','#FFFFFF','#0B0B0D',gd,rd),
'1l':th('#F2F2F6','#FFFFFF','#E7E7EE','#D9D9E1','#111114','#5A5A64','#4C3BC9','#FFFFFF','#111114','#FFFFFF',gl,rl),
'2d':th('#000000','#282523','#3F3B38','#504B47','#FFFFFF','#C0BAB4','#F29A66','#2A1204','#FFFFFF','#0D0B0A',gd,rd),
'2l':th('#F4F2F0','#FFFFFF','#EAE6E3','#DCD7D3','#171412','#5E5853','#AD4B17','#FFFFFF','#171412','#FFFFFF',gl,rl),
'3d':th('#000000','#252525','#3B3B3B','#4B4B4B','#FFFFFF','#BBBBBB','#C6F04A','#182200','#FFFFFF','#0B0B0B',gd,rd),
'3l':th('#F3F3F3','#FFFFFF','#E8E8E8','#D9D9D9','#111111','#595959','#557300','#FFFFFF','#111111','#FFFFFF',gl,rl),
}
O['1g']=dict(O['1d'],wkbg='radial-gradient(90% 140% at 0% 0%, #4A37B8 0%, rgba(74,55,184,0) 70%), radial-gradient(80% 150% at 100% 10%, #1F4A92 0%, rgba(31,74,146,0) 70%), radial-gradient(90% 130% at 60% 120%, #7A2F8F 0%, rgba(122,47,143,0) 70%), #2B2560',wksec='#E9E6FF',dayfill='#FFFFFF',dayon='#241C66',dayoff='rgba(255,255,255,0.2)',daynow='#FFFFFF')
wk2=''
for l,n,t in days:
    lab=f'{n}, '+('trained' if t==1 else 'today, not trained yet' if t==2 else 'not trained')
    box={1:'background: $dayfill; color: $dayon',2:'border: 2px solid $daynow',0:'background: $dayoff'}[t]
    wk2+=f'<li aria-label="{lab}" style="display: flex; flex-direction: column; align-items: center; gap: 6px"><span style="font-size: 12px; line-height: 16px; font-weight: {700 if t==2 else 500}; color: {"$wktext" if t==2 else "$wksec"}">{l}</span><span style="width: 36px; height: 36px; box-sizing: border-box; border-radius: 18px; display: flex; align-items: center; justify-content: center; {box}">{CHECK if t==1 else ""}</span></li>\n'
rows2=''
for i,(n,c,e) in enumerate(R):
    rows2+=f'''<li style="display: flex; align-items: center; height: 68px; padding-right: 12px{"; border-top: 1px solid $line" if i else ""}">
<button type="button" onClick="{{{{open{i}}}}}" aria-label="{n}, options" style="flex: 1; min-width: 0; height: 68px; padding: 0 8px 0 16px; display: flex; align-items: center; gap: 8px; text-align: left"><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 17px; line-height: 22px; font-weight: 600; {TR}">{n}</span><span style="font-size: 14px; line-height: 18px; color: $sec; {TR}">{c} · {e}</span></span><span style="width: 32px; display: flex; justify-content: center; color: $sec">{DOTS}</span></button>
<button type="button" onClick="{{{{start}}}}" disabled="{{{{running}}}}" aria-label="Start {n}" style="width: 44px; height: 44px; border-radius: 22px; background: $raised; color: $text; display: flex; align-items: center; justify-content: center; opacity: {{{{startOpacity}}}}">{PLAY}</button>
</li>
'''
tail=B[B.index('<sc-if value="{{idle}}"'):].replace('$tint','$dock').replace('color: $on','color: $dockon').replace('background: $acc; color: #FFFFFF','background: $acc; color: $on')
tail=tail.replace('left: 16px; width: 358px','left: 20px; width: 350px').replace('left: 16px; right: 16px','left: 20px; right: 20px')
p2='height: 44px; padding: 0 14px; border-radius: 22px; background: $card; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 6px'
M=f'''<div style="position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; background: $page; color: $text; font-family: 'DM Sans', system-ui, sans-serif">
<main style="padding: 56px 20px 0; display: flex; flex-direction: column">
<h1 style="margin: 0; font-size: 34px; line-height: 40px; font-weight: 700; letter-spacing: -0.5px">Workout</h1>
<section aria-label="This week" style="margin-top: 14px; border-radius: 16px; background: $wkbg; padding: 14px 16px; display: flex; flex-direction: column; gap: 10px">
<div style="display: flex; justify-content: space-between; font-size: 14px; line-height: 18px"><span style="color: $wksec; font-weight: 500">This week</span><span style="color: $wktext; font-weight: 700">2 days trained</span></div>
<ul style="margin: 0; padding: 0; list-style: none; display: flex; justify-content: space-between">
{wk2}</ul>
</section>
<div style="margin-top: 16px; height: 44px; display: flex; align-items: center; gap: 8px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">My Routines</h2>
<button type="button" style="{p2}">{SEARCH}Explore</button>
<button type="button" aria-label="Create routine" style="width: 44px; height: 44px; border-radius: 22px; background: $card; display: flex; align-items: center; justify-content: center">{PLUS}</button></div>
<ul style="margin: 8px 0 0; padding: 0; list-style: none; background: $card; border-radius: 16px; overflow: hidden">
{rows2}</ul>
<div style="margin-top: 14px; height: 64px; border-radius: 16px; background: $card; display: flex; align-items: center">
<button type="button" style="flex: 1; min-width: 0; height: 64px; padding: 0 8px 0 16px; display: flex; flex-direction: column; justify-content: center; gap: 2px; text-align: left"><span style="font-size: 15px; line-height: 20px; font-weight: 700">Last workout: Tue, Dec 29</span><span style="display: flex; align-items: center; gap: 8px; font-size: 14px; line-height: 18px; color: $sec">18 sets<span style="display: flex; align-items: center; gap: 4px; color: $gold; font-weight: 700">{MEDAL}1 record</span></span></button>
<button type="button" style="height: 44px; padding: 0 10px 0 14px; border-left: 1px solid $line; font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 2px">See all{CHEV}</button></div>
</main>
{tail}'''
L=[('1d','C1-Purple-Dark','1 Purple: dark'),('1l','C1-Purple-Light','1 Purple: light'),('2d','C2-Copper-Dark','2 Copper: dark'),('2l','C2-Copper-Light','2 Copper: light'),('3d','C3-Lime-Dark','3 Lime: dark'),('3l','C3-Lime-Light','3 Lime: light'),('1g','C1-Purple-Glow','Extra: 1 Purple with a colour glow')]
idx=json.load(open('project/canvas.json'))
for i,(k,f,t) in enumerate(L):
    T[k]=O[k]; f+='.dc.html'; x=page(M,k,t,0,0); open('project/'+f,'w').write(x)
    idx['boards'][f]=dict(x=i*470,y=2448,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f)
    p=P(); P.st=[]; p.feed(x); assert not P.st
    assert not re.search(r'\$(?!preview)[a-z]',x) and '@IDLE' not in x
    holes=set(re.findall(r'\{\{\s*([a-zA-Z0-9]+)\s*\}\}',x))-{'true','false'}
    assert all(re.search(r'\b'+h+':',x.split('renderVals()')[1]) for h in holes)
    q=O[k]; vals={a+'/'+b:C(q[a],q[b]) for a,b in [('card','page'),('raised','card'),('sec','card'),('sec','raised'),('sec','bar'),('acc','card'),('on','acc'),('dockon','dock'),('gold','card'),('red','card'),('red','raised')]}
    print(k,vals,'LOW' if any(v<4.5 for n,v in vals.items() if n not in('card/page','raised/card')) else 'ok')
for c in ('#4A37B8','#1F4A92','#7A2F8F','#2B2560'): print('glow',c,C('#E9E6FF',c))
idx['notes']['tc']={"x":0,"y":2188,"text":"Mix: A's list, B's Start button, in three colour options","kind":"title1","maxW":3210}
json.dump(idx,open('project/canvas.json','w'),indent=1)
