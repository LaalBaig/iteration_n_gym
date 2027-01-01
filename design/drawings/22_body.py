import io,contextlib,os
with contextlib.redirect_stdout(io.StringIO()): exec(open('21_exercises.py').read())
# The body picture. body_graves.json has the figure by Ryan Graves (CC BY 4.0, see "credit" in the file) as one shape for each of our muscles.
# 1. The comparison row. Screens C and D used other sources and are only on the page; here they are only in the index.
# 2. The chosen figure, B, replaces our own in the agreed screens. Earlier rows (X1 to X6) keep the old one.
GR=json.load(open('body_graves.json')); K_=264/1143
def graves(fill,none): return ''.join(f'<g transform="translate({(163 if i else 0)+(163-593*K_)/2+3*K_:.2f} {3*K_:.2f}) scale({K_:.5f})">'+''.join(f'<path d="{d}" fill="{none if m=="none" else fill(m)}"></path>' for m,d in GR[s].items())+'</g>' for i,s in enumerate(('front','back')))
# A: our own figure, with a larger head, narrower shoulders and longer legs
def warp(d):
    ys=[(0,0),(30,34),(46,49),(139,133),(196,194),(257,262)]
    def fy(y):
        for (a,b),(c,e) in zip(ys,ys[1:]):
            if y<=c: return b+(y-a)*(e-b)/(c-a)
        return y+5
    return re.sub(r'(-?[\d.]+) (-?[\d.]+)',lambda m:f'{float(m[1])*(.9 if float(m[2])<125 else .94):.1f} {fy(float(m[2])):.1f}',d)
def figA(l,x,t): return f'<g transform="translate({x} 0)"><ellipse cx="0" cy="18.500" rx="12" ry="16" fill="$body"></ellipse><path d="M-6.500 30H6.500V42H-6.500Z" fill="$body"></path>{mir(shp([(m,warp(d)) for m,d in l]))}{t}</g>'
ABSA=f'<path d="M-11.700 {warp("0 95")[4:]}H11.700M-11.700 {warp("0 107.5")[4:]}H11.700M0 84V128" stroke="$card" stroke-width="1.200"></path>'
SVG=lambda w,x:f'<svg width="326" height="252" viewBox="0 0 {w} 264" role="img" aria-label="{{{{al}}}}" style="display: block; margin: 0 auto">{x}</svg>'
def body(s,u,v):
    if s=='now': x=re.sub(r'aria-label="[^"]*"','aria-label="Body, front and back"',BODY).replace('display: block','display: block; margin: 0 auto').replace('height="246"','height="252"')
    elif s=='A': x=SVG(326,figA(FR,85,ABSA)+figA(BK,241,''))
    else: x=SVG(326,graves(lambda m:'{{c.'+m+'}}','$body'))
    return x.replace('{{c.','{{'+v+'.').replace('{{al}}','Body, front and back')
DOT=lambda c,t:f'<span style="display: flex; align-items: center; gap: 4px"><span style="width: 12px; height: 12px; border-radius: 4px; background: {c}"></span>{t}</span>'
CAP='display: flex; align-items: center; justify-content: center; gap: 16px; font-size: 12px; line-height: 16px; color: $sec'
def bpage(s,name,sub):
    card=lambda t,u,v,cap:f'<section aria-label="{t}" style="flex: none; border-radius: 24px; background: $card; padding: 16px; display: flex; flex-direction: column; gap: 12px"><h2 style="{H2}">{t}</h2>{body(s,u,v)}<div style="{CAP}">{cap}</div></section>'
    return f'''{WRAP}<main style="position: absolute; inset: 0; box-sizing: border-box; padding: 56px 16px 24px; display: flex; flex-direction: column; gap: 16px"><div style="flex: none"><h1 style="{H1}">{name}</h1><p style="margin: 4px 0 0; {SECT}">{sub}</p></div>
{card('Last 4 weeks','w','w','Fewer sets'+''.join(f'<span style="width: 12px; height: 12px; margin: 0 -4px; border-radius: 4px; background: ${c}"></span>' for c in('none','heata','heatb','heatc'))+'More')}
{card('Bench Press','p','b',DOT('$heatc','Main muscle')+DOT('$heatb','Also trains'))}</main></div>'''
JB='''class Component extends DCLogic {
  renderVals() {
    const P = @PARTS, heat = ['$none', '$heata', '$heatb', '$heatc'], W = @WEEK, B = { Chest: 3, Triceps: 2, FrontDelt: 2 }, of = (L) => Object.fromEntries(P.map((p) => [p, heat[L[p] || 0]]));
    return { w: of(W), b: of(B) };
  }
}'''
WEEK=DATA['m']['body']
def bod(s,name,sub,k,t,week=None,h=900):
    J=lambda v:json.dumps(v,separators=(',',':'))
    return system(pg(bpage(s,name,sub),JB,k,t),k).replace('@PARTS',J(PARTS)).replace('@WEEK',J(week or WEEK)).replace('height: 844px',f'height: {h}px').replace('"height":844',f'"height":{h}')
OPTB=[('now','Now','The figure in the drawings until now.'),('A','A. Ours, adjusted','Larger head, narrower shoulders, longer legs.'),('B','B. Graves','By Ryan Graves, CC BY 4.0. Simplified.'),('C','C. Outline','From flutter_muscle_anatomy, BSD-3.'),('D','D. Separate shapes','From react-native-body-highlighter, MIT.')]
Y22=35670; HB=900
B22=[(f'N24-Body-{s.capitalize()}-{m}',n+(': light' if m=='Light' else ''),s,n,u,'f1l' if m=='Light' else 'f1d') for s,n,u in OPTB for m in(('Dark',) if s=='now' else('Dark','Light'))]
if __name__=='__main__':
    idx=json.load(open('project/canvas.json'))
    for i,(f,t,s,n,u,k) in enumerate(B22):
        if s in 'CD': idx['boards'][f+'.dc.html']=dict(x=i*470,y=Y22,w=390,h=HB,title=t,is_interactive=False,radius=40); idx['order'].append(f+'.dc.html'); continue
        z=bod(s,n,u,k,t); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
        used=set(re.findall(r'\{\{w\.(\w+)\}\}',z)); assert used==set(PARTS),(f,set(PARTS)^used)   # every muscle has a shape
        p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
        f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y22,w=390,h=HB,title=t,is_interactive=False,radius=40); idx['order'].append(f); print(f,len(z))
    idx['notes']['te1']={"x":0,"y":Y22-260,"text":'Body picture: which one?',"kind":"title1","maxW":4150,"w":240}; idx['noteOrder'].append('te1')
    v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))

NAMED={d:m for m,d in FR+BK if m}
def regraves(x):
    def one(o):
        o=o[0]; col={NAMED[d]:c for d,c in re.findall(r'<path d="([^"]+)" fill="([^"]+)"',o) if d in NAMED}; assert set(col)==set(PARTS)
        return re.match(r'<svg[^>]*>',o)[0].replace('0 0 318 260','0 0 326 264')+graves(col.get,re.search(r'<ellipse[^>]*fill="([^"]+)"',o)[1])+'</svg>'
    return re.subn(r'<svg[^>]*viewBox="0 0 318 260".*?</svg>',one,x,flags=re.S)
BODY=f'<svg width="318" height="246" viewBox="0 0 326 264" role="img" aria-label="Body, front and back. Stronger colour means more sets. The list below has the numbers." style="display: block">{graves(lambda m:"{{c."+m+"}}","$body")}</svg>'
if __name__=='__main__':
    for f in sorted(os.listdir('project')):
        if re.match(r'(N8-|E7-|N22-|N23-).*\.dc\.html$',f):
            x,n=regraves(open('project/'+f).read())
            if n: open('project/'+f,'w').write(x); print('new figure',f,len(x))
