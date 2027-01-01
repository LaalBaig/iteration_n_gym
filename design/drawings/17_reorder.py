import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('16_any_order.py').read())
# The exercise list also changes the order: a handle on each row. It takes the place of the separate reorder page.
GRIP=i2('<path d="M5 9h14M5 15h14"></path>',22)
i=LIST.index('<sc-for'); j=LIST.index('</sc-for>')+9
ROWS17='<sc-for list="{{list}}" as="e" hint-placeholder-count="3"><div style="position: relative; z-index: {{e.z}}; transform: translateY({{e.dy}}); margin: 0 -12px; padding: 0 12px; border-radius: 12px; background: {{e.lift}}"><div style="height: 60px; display: flex; align-items: center; background: {{e.line}}">'+B('e.go','Go to {{e.name}}','flex: 1; height: 60px; display: flex; align-items: center; gap: 8px; text-align: left','<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 600">{{e.name}}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{e.sub}}</span></span>'+IF('e.all',f'<span style="display: flex; color: $acc">{CK}</span>'))+B('e.move','Move {{e.name}}','width: 44px; height: 44px; margin-right: -12px; color: $sec; '+MID,GRIP)+'</div></div></sc-for>'
LIST17=LIST[:i]+ROWS17+LIST[j:]; ANY17=sub(ANY,LIST,LIST17)
J17=sub(JANY,"list: false, toast","list: false, drag: null, toast")
J17=sub(J17,"all, line: x ?","all, z: s.drag === j ? 1 : 0, dy: s.drag === j ? '-32px' : '0px', lift: s.drag === j ? '$raised' : 'transparent', move: () => put({ drag: null, order: ALL.length === x + 1 ? ALL.slice(0, x - 1).concat(j, ALL[x - 1]).join('') : ALL.slice(0, x).concat(ALL[x + 1], j, ALL.slice(x + 2)).join('') }), line: x && s.drag !== j ?")
def p17(k,t,st):
    ln='linear-gradient('+T[k]['raised']+', '+T[k]['raised']+') 0 0 / 100% 1px no-repeat'
    return system(pg(ANY17,J17.replace('@S0',st).replace('@LN',ln),k,t),k)
Y17=27260
B17=[('N15-List-Dark','Exercises: handles to change the order','f1d',OUT[:-2]+", list: true }"),('N15-Drag-Dark','While you drag Plank up','f1d',OUT[:-2]+", list: true, drag: 'c' }"),('N15-List-Light','Exercises: light','f1l',OUT[:-2]+", list: true }")]
idx=json.load(open('project/canvas.json'))
for i,(f,t,k,st) in enumerate(B17):
    z=p17(k,t,st); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y17,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb7']={"x":0,"y":Y17-260,"text":'Active workout: change the order',"kind":"title1","maxW":1330,"w":240}; idx['noteOrder'].append('tb7')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
