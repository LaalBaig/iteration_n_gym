import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('9_stats.py').read())
# One set of values for every screen. check() stops the script when a drawing leaves it.
GAPS={0,4,8,12,16,20,24}; SAFE={34,52,56}          # iPhone status bar and home indicator
RADII={4,12,24,32}                                  # square, inner block, card, sheet; buttons are half their height
TOUCH={44,52,56,60,68}                              # buttons, fields and rows
MAP={2:4,3:4,6:4,10:8,14:16,18:16,32:24}
def spacing(x):
    def one(m):
        if 'padding: 3px' in m[0]: return m[0]      # inset of the period switch: 22 - 3 = 19
        return m[1]+re.sub(r'(?<![-\d.])(\d+)px',lambda n:f'{MAP.get(int(n[1]),int(n[1]))}px',m[2])
    return re.sub(r'((?<![-\w])(?:(?:margin|padding)(?:-\w+)?|gap|column-gap): )([^;"]+)',one,x)
def system(x,k):
    t=T[k]; L='1px solid '+t['line']; ln=f"linear-gradient({t['raised']}, {t['raised']})"
    def r(a,b,need=False):
        nonlocal x
        assert a in x or not need,a; x=x.replace(a,b)
    # lines: from the text to 16 before the edge, in the Raised colour; or no line at all
    r(f'padding-right: 12px; border-top: {L}',f'padding-right: 12px; background: {ln} 16px 0 / calc(100% - 32px) 1px no-repeat')
    r(f'border-bottom: {L}',f'background: {ln} 16px 100% / calc(100% - 32px) 1px no-repeat')
    r(f"edge: i ? '{t['line']}'",f"edge: i ? '{t['raised']}'")
    r(f'margin-top: 16px; padding-top: 16px; border-top: {L}','margin-top: 24px')
    r(f"background: {t['bar']}; border-top: {L}",f"background: {t['page']}"); r(f"background: {t['page']}; border-top: {L}",f"background: {t['page']}"); r(f'; border-top: {L}','')
    r(f"border: 1.5px solid {t['text']}; box-sizing: border-box",f"background: {t['card']}; box-sizing: border-box")
    r('box-sizing: border-box; border: 1.5px solid {{r.edge}}; ','')
    r('box-sizing: border-box; border: 1.5px solid transparent; ',''); r('box-sizing: border-box; border: 1.5px solid '+t['line'],'background: '+t['none'])
    x=re.sub(r"cell: now \? '(#\w+)' : 'transparent', edge: [^,]+,",lambda m:f"cell: now ? '{m[1]}' : done ? 'transparent' : '{t['none']}',",x)
    # corners
    r('border-radius: 16px','border-radius: 24px'); r('border-radius: 20px 20px 0 0','border-radius: 32px 32px 0 0'); r('height: 52px; border-radius: 12px','height: 52px; border-radius: 26px')
    r('width="12" height="12" rx="3"','width="12" height="12" rx="4"'); r('width: 12px; height: 12px; border-radius: 3px','width: 12px; height: 12px; border-radius: 4px')
    # heights
    r('height: 46px','height: 44px'); r('height: 58px','height: 60px'); r('min-height: 64px','min-height: 68px'); r('height: 64px; border-radius: 32px','height: 60px; border-radius: 30px'); r('height: 64px; display','height: 60px; display')
    r('height: 48px; display: flex; align-items: center; justify-content: center; gap','height: 52px; display: flex; align-items: center; justify-content: center; gap'); r('height: 48px','height: 44px'); r('height: 32px; padding: 0 16px','height: 44px; margin-top: -8px; padding: 0 16px'); r('flex: 1; height: 50px','flex: 1; height: 52px')
    # text sizes outside the list
    r('font-size: 24px; line-height: 28px','font-size: 20px; line-height: 24px'); r('font-size: 24px; line-height: 30px','font-size: 20px; line-height: 26px'); r('font-size: 13px','font-size: 14px')
    # one page margin: 16
    r('padding: 56px 20px 0','padding: 56px 16px 0'); r('padding: 56px 20px 24px','padding: 56px 16px 24px'); r('left: 20px; width: 350px','left: 16px; width: 358px'); r('left: 20px; right: 20px','left: 16px; right: 16px'); r('padding: 24px 20px 34px','padding: 24px 16px 34px')
    x=re.sub(r'(<svg width="318"[^>]*style="display: block)',r'\1; margin: 0 auto',x)
    x=spacing(x)
    r('margin-top: 16px; height: 44px; display: flex','margin-top: 24px; height: 44px; display: flex')   # a new section
    # content fades out above a fixed bar, in place of a line
    fade=f"<span aria-hidden=\"true\" style=\"position: absolute; left: 0; right: 0; top: -24px; height: 24px; pointer-events: none; background: linear-gradient({t['page']}00, {t['page']})\"></span>"
    if 'overflow-y: auto' in x and 'Start workout' not in x:
        x=re.sub(r'(<nav aria-label="Main"[^>]*>)',lambda m:m[1]+fade,x); x=re.sub(r'(<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 102px[^>]*>)',lambda m:m[1]+fade,x)
    return x
OPT={-1,-2,-4,-5,-6,-8,-11,-12}                     # optical shifts, all written by hand
def check(f,x):
    b=x.split('<script type="text/x-dc"')[0]; bad=[]
    for st in re.findall(r'style="([^"]*)"',b):
        for p_,v in re.findall(r'(?<![-\w])((?:margin|padding)(?:-\w+)?|gap|column-gap): ([^;]+)',st):
            for n in re.findall(r'-?[\d.]+(?=px)',v):
                if float(n) not in GAPS|SAFE|OPT and not(n=='3' and p_=='padding'): bad.append(f'{p_}: {v}')
        h=re.search(r'(?<![-\w])height: ([\d.]+)px',st)
        for v in re.findall(r'border-radius: ([\d.]+)px',st):
            v=float(v)
            if v not in RADII and not(h and v>=float(h[1])/2): bad.append(f'radius {v} {st[:60]}')
        for n in re.findall(r'font-size: (\d+)px',st):
            if int(n) not in(12,14,15,17,20,34,40,56): bad.append('text '+n)
        if re.search(r'border(-top|-bottom)?: [\d.]+px solid',st) and '{{' not in st and 'border-radius' not in st: bad.append('line '+st[:80])
    for st in re.findall(r'<button[^>]*style="([^"]*)"',b):
        h=re.search(r'(?<![-\w])(?:min-)?height: (\d+)px',st)
        if h and int(h[1]) not in TOUCH|{38,24,114}: bad.append('button height '+h[1])   # 38 switch in a 44 frame; 24 heatmap square; 114 chart column
    assert not bad,(f,sorted(set(bad)))
H10={'X2-Full-Dark':1648,'X2-Full-Light':1648,'X3-Balance-Dark':1424,'X4-Over-Time-Dark':1806}
ROWS=[(13200,'One system: Workout and Active workout',[('H1-Link-Dark','N1-Workout-Dark','Workout: dark'),('H1-Link-Light','N1-Workout-Light','Workout: light'),('H3-New-User','N2-Workout-New-User','Workout: new user'),
('W1-Ready-Dark','N3-Active-Dark','Active workout: dark'),('W1-Ready-Light','N3-Active-Light','Active workout: light'),('W2-Rest-Dark','N4-Active-Rest','Resting'),('W3-Timed-Dark','N5-Active-Timed','Timed set running'),('W4-Options-Dark','N6-Active-Options','Exercise options'),('W5-Empty-Dark','N7-Active-Empty','No exercises yet')]),
(14424,'One system: Stats',[(f,f.replace('X','N8-S',1),t) for f,t,_ in L9])]
idx=json.load(open('project/canvas.json'))
for y,note,bs in ROWS:
    for i,(src,f,t) in enumerate(bs):
        k='f1l' if 'Light' in src else 'f1d'; x=open(f'project/{src}.dc.html').read(); h=844
        x=system(x,k)
        if H10.get(src): h0=HS[src]; h=H10[src]; x=x.replace(f'height: {h0}px',f'height: {h}px').replace(f'"height":{h0}',f'"height":{h}')
        check(f,x); f+='.dc.html'; open('project/'+f,'w').write(x)
        p=P(); P.st=[]; p.feed(x.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
        idx['boards'][f]=dict(x=i*470,y=y,w=390,h=h,title=t,is_interactive=src not in('X5-Quiet-Week-Dark','X6-New-User-Dark','X6-New-User-Light'),radius=40); idx['order'].append(f); print(f,h)
    n='ty' if y<14000 else 'tz'; idx['notes'][n]={"x":0,"y":y-260,"text":note,"kind":"title1","maxW":4150,"w":240}; idx['noteOrder'].append(n)
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
print('line/card dark',C(T['f1d']['raised'],T['f1d']['card']),'light',C(T['f1l']['raised'],T['f1l']['card']),'| Apple',C('#38383B','#1C1C1E'),'| old',C(T['f1d']['line'],T['f1d']['card']),'| sec on field',C(T['f1d']['sec'],T['f1d']['none']),C(T['f1l']['sec'],T['f1l']['none']))
