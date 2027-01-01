import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): exec(open('12_add_remove_set.py').read())
# Active workout: a log, not a to-do list. Finished sets stay with their numbers, and every exercise has a note field.
G3='display: grid; grid-template-columns: 32px minmax(0, 1fr) 72px 64px 44px; column-gap: 8px; align-items: center; padding: 0 16px; text-align: center'
def notef(t,ink,btn,act,own,m='0 16px'): return f'''<button type="button" onClick="{{{{{act}}}}}" style="margin: {m}; min-height: 44px; box-sizing: border-box; padding: 8px 12px; border-radius: 12px; background: $none; display: flex; align-items: center; gap: 8px; text-align: left; font-size: 15px; line-height: 20px"><span style="display: flex; color: $sec">{NOTE}</span><sc-if value="{{{{{own[0]}}}}}" hint-placeholder-val="{{{{ false }}}}"><span style="flex: 1; min-width: 0; color: $text">{{{{{t}}}}}</span></sc-if><sc-if value="{{{{{own[1]}}}}}" hint-placeholder-val="{{{{ true }}}}"><span style="flex: 1; min-width: 0; color: $sec; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">{{{{{t}}}}}</span></sc-if><span style="flex: none; font-weight: 600; color: $acc">{{{{{btn}}}}}</span></button>'''
def opn3(v,name):
    o=opn2(v,name); foot=o[o.index('<div style="padding: 8px 16px 16px'):]; foot=sub(foot,'padding: 8px 16px 16px','padding: 4px 16px 16px')
    row=o[o.index('<sc-for'):o.index('</sc-for>')+9]; i=row.index('display: grid;'); row=row[:i]+G3+'; height: 52px">'+row[row.index('>',i)+1:]
    row=sub(row,'right: 12px; top: 8px','right: 16px; top: 4px')
    i=row.index('<span style="width: 36px'); j=row.index('</button>',i)
    row=row[:i]+CK+row[j:]; row=sub(row,'style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center">'+CK,'style="width: 44px; height: 44px; border-radius: 12px; background: {{r.bg}}; color: {{r.mark}}; display: flex; align-items: center; justify-content: center">'+CK)
    tog=lambda ic_,l:f'<button type="button" onClick="{{{{{v}.toggle}}}}" aria-label="{l} {name}" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{ic_}</button>'
    DN=i2('<path d="M6 9l6 6 6-6"></path>',20)
    return f'''<section aria-label="{name}" style="flex: none; border-radius: 24px; background: $card; display: flex; flex-direction: column">
<sc-if value="{{{{{v}.open}}}}" hint-placeholder-val="{{{{ true }}}}"><div style="display: flex; align-items: center; padding: 4px 4px 0 16px"><h2 style="margin: 0; flex: 1; font-size: 20px; line-height: 26px; font-weight: 700">{name}</h2><button type="button" aria-label="{name} options" style="width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; color: $sec">{DOTS}</button>{tog(UPI,'Close')}</div>
{notef(v+'.note',0,v+'.noteBtn',v+'.openNote',(v+'.own',v+'.notOwn'))}
<div aria-hidden="true" style="{G3}; margin-top: 4px; height: 24px; font-size: 12px; font-weight: 600; color: $sec"><span>Set</span><span>Previous</span><span>kg</span><span>Reps</span><span></span></div>
{row}
{foot.replace('</section>','')}</sc-if>
<sc-if value="{{{{{v}.closed}}}}" hint-placeholder-val="{{{{ false }}}}"><button type="button" onClick="{{{{{v}.toggle}}}}" aria-label="Open {name}" style="min-height: 68px; box-sizing: border-box; padding: 8px 16px; display: flex; align-items: center; gap: 8px; text-align: left"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; line-height: 22px; font-weight: 700">{name}</span><span style="font-size: 14px; line-height: 18px; color: $sec">{{{{{v}.sum}}}}</span></span><span style="display: flex; color: $sec">{DN}</span></button></sc-if></section>'''
TWO3=TWO2
for v,n in(('a','Bench Press'),('b','Barbell Row')): TWO3=sub(TWO3,opn2(v,n),opn3(v,n))
TWO3=TWO3.replace('0 of 3 sets','3 sets planned')
NSH=f'''<sc-if value="{{{{noteOpen}}}}" hint-placeholder-val="{{{{ false }}}}"><div style="position: absolute; z-index: 2; inset: 0; background: $scrim; display: flex; flex-direction: column; justify-content: flex-end"><button type="button" aria-label="Close" onClick="{{{{closeNote}}}}" style="flex: 1; width: 100%"></button><section role="dialog" aria-modal="true" aria-label="Note" style="background: $sheet; border-radius: 32px 32px 0 0; padding: 24px 16px 34px; display: flex; flex-direction: column">
<h2 style="{H2}">Note for {{{{noteName}}}}</h2><p style="margin: 4px 0 0; font-size: 15px; line-height: 20px; color: $sec">{{{{noteLast}}}}</p>
<div role="textbox" aria-label="Note" style="margin-top: 16px; min-height: 100px; box-sizing: border-box; padding: 12px; border-radius: 12px; background: $raised; font-size: 17px; line-height: 22px">{{{{noteDraft}}}}</div>
<div style="margin-top: 16px; display: flex; gap: 8px"><button type="button" onClick="{{{{clearNote}}}}" style="width: 100px; height: 56px; border-radius: 28px; background: $raised; font-size: 17px; font-weight: 700">Clear</button><button type="button" onClick="{{{{saveNote}}}}" style="flex: 1; height: 56px; border-radius: 28px; background: $dock; color: $dockon; font-size: 17px; font-weight: 800">Save note</button></div></section></div></sc-if>'''
i=TWO3.rindex('</div>'); TWO3=TWO3[:i]+NSH+'\n'+TWO3[i:]
J3=sub(J2,'sw: @W, un: @U };','sw: @W, un: @U, notes: @N, closed: @C, ns: @S };')
J3=sub(J3,".filter((r) => show || !r.done)","")
J3=sub(J3,"ring: d ? '$acc' : hot ? '$text' : '$line', bg: d ? '$acc' : 'transparent', mark: d ? '$on' : hot ? '$text' : 'transparent',","bg: d ? '$acc' : hot ? '$raised' : '$none', mark: d ? '$on' : hot ? '$text' : '$sec',")
i=J3.index("has: n > 0"); j=J3.index("add: () =>",i)
J3=J3[:i]+"""open: !s.closed[k], closed: !!s.closed[k], toggle: () => this.setState({ closed: { ...s.closed, [k]: !s.closed[k] } }),
        sum: !n ? s[k].length + ' sets planned' : (n < s[k].length ? n + ' of ' + s[k].length : n) + ' sets: ' + q[1] + ' kg × ' + Array(n).fill(q[2]).join(', '),
        own: !!s.notes[k], notOwn: !s.notes[k], note: s.notes[k] || (LASTN[k] ? 'Last time: ' + LASTN[k] : 'No note yet'), noteBtn: s.notes[k] ? 'Edit' : 'Add note', openNote: () => this.setState({ ns: k }),
        """+J3[j:]
J3=sub(J3,", show = !!s.show[k]","")
J3=sub(J3,"    const other =","    const LASTN = { a: 'Pause at the chest', b: '' }, DRAFT = { a: 'Elbows closer. The right shoulder felt better.', b: 'Use straps next time' };\n    const other =")
J3=sub(J3,"      hasUndo:","""      noteOpen: !!s.ns, noteName: s.ns ? INFO[s.ns][0] : '', noteLast: s.ns && LASTN[s.ns] ? 'Last time: ' + LASTN[s.ns] : 'No note from last time', noteDraft: s.ns ? s.notes[s.ns] || DRAFT[s.ns] : '',
      closeNote: () => this.setState({ ns: null }), clearNote: () => this.setState({ notes: { ...s.notes, [s.ns]: '' }, ns: null }), saveNote: () => this.setState({ notes: { ...s.notes, [s.ns]: s.notes[s.ns] || DRAFT[s.ns] }, ns: null }),
      hasUndo:""")
def act3(k,t,a='[1, 1, 0, 0]',now='a',n='{}',c='{}',s='null'):
    j=J3.replace('@A',a).replace('@W','null').replace('@U','null').replace('@N',n).replace('@C',c).replace('@S',s); j=sub(j,"now: 'a', rest",f"now: '{now}', rest")
    return system(pg(TWO3,j,k,t),k)
i=LOGS.index('<button type="button" style="height: 44px; margin-top: -8px'); j=LOGS.index('</button>',i)+9
LOGS=LOGS[:i]+notef('noteText',0,'noteBtn','noop',('never','always'),'4px 0 8px')+LOGS[j:]
JSE=sub(JSE,"noteText: x.notes.length ? 'Last note: ' + x.notes[0][1] : 'Add note',","noteText: x.notes.length ? 'Last time: ' + x.notes[0][1] : 'No note yet', noteBtn: 'Add note', never: false, always: true,")
Y13=21040
B13=[('N11-Log-Dark','Sets stay, note field: dark',lambda t:act3('f1d',t)),('N11-Log-Light','Sets stay, note field: light',lambda t:act3('f1l',t)),
('N11-Note-Sheet-Dark','Writing a note',lambda t:act3('f1d',t,s="'a'")),('N11-Done-Dark','All sets done, with a note',lambda t:act3('f1d',t,a='[1, 1, 1, 1]',now='b',n="{ a: 'Elbows closer. The right shoulder felt better.' }")),
('N11-Closed-Dark','Closed by you: results stay',lambda t:act3('f1d',t,a='[1, 1, 1, 1]',now='b',c='{ a: true }')),('N11-Log-Sets-Dark','Exercise page: same note field',lambda t:pge(XB,'f1d',t,log=True))]
idx=json.load(open('project/canvas.json'))
for i,(f,t,mk) in enumerate(B13):
    z=mk(t); check(f,z); m=re.findall(r'\$(?!preview)[a-zA-Z]+|@[A-Z]+',z); assert not m,(f,m)
    p=P(); P.st=[]; p.feed(z.split('<script type="text/x-dc"')[0].replace('</x-dc>','</x-dc></body></html>')); assert not P.st
    f+='.dc.html'; open('project/'+f,'w').write(z); idx['boards'][f]=dict(x=i*470,y=Y13,w=390,h=844,title=t,is_interactive=True,radius=40); idx['order'].append(f); print(f,len(z))
idx['notes']['tb3']={"x":0,"y":Y13-260,"text":'Active workout: finished sets stay, and notes',"kind":"title1","maxW":2740,"w":240}; idx['noteOrder'].append('tb3')
v=idx.pop('v'); open('project/canvas.json','w').write(json.dumps({'v':v,**srt(idx)},indent=2,ensure_ascii=False)+'\n'); print(len(idx['boards']))
for k in('f1d','f1l'): t=T[k]; print(k,'sec/none',C(t['sec'],t['none']),'acc/none',C(t['acc'],t['none']))
