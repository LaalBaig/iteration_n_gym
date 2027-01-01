// local test shim only, never published
window.DCLogic=class{constructor(p){this.props=p||{}}setState(s){Object.assign(this.state,s);window.__draw()}};
addEventListener('DOMContentLoaded',()=>{const src=document.querySelector('x-dc'),h=src.querySelector('helmet');document.head.append(...h.childNodes);h.remove();
const tpl=src.cloneNode(true);const C=new Function(document.querySelector('[data-dc-script]').textContent+';return Component')();const o=new C({});
const get=(p,s)=>{p=p.trim();if(p==='true')return true;if(p==='false')return false;return p.split('.').reduce((a,k)=>{if(a==null||!(k in Object(a)))(window.__miss=window.__miss||new Set()).add(p);return a==null?a:a[k]},s)};
const R=/\{\{([^}]*)\}\}/g;const walk=(n,s,out)=>{for(const c of n.childNodes){if(c.nodeType===3){out.append(c.data.replace(R,(_,p)=>get(p,s)??''));continue}if(c.nodeType!==1)continue;
if(c.localName==='sc-if'){if(get(c.getAttribute('value').slice(2,-2),s))walk(c,s,out);continue}
if(c.localName==='sc-for'){for(const it of get(c.getAttribute('list').slice(2,-2),s))walk(c,{...s,[c.getAttribute('as')]:it},out);continue}
const e=document.createElementNS(c.namespaceURI,c.localName);for(const a of c.attributes){if(a.name==='onclick'){const f=get(a.value.slice(2,-2),s);e.addEventListener('click',f);continue}e.setAttribute(a.name,a.value.replace(R,(_,p)=>get(p,s)??''))}
walk(c,s,e);out.append(e)}};
window.__draw=()=>{const v=o.renderVals(),b=document.createElement('div');walk(tpl,v,b);const m=src.querySelector('main'),t=m?m.scrollTop:0;src.replaceChildren(b);if(m)src.querySelector('main').scrollTop=t};window.__draw()});
addEventListener('load',()=>setTimeout(()=>{const r=[];const m=document.querySelector('main'),w=m.firstElementChild;const A=w.getBoundingClientRect();
const bad=[...document.querySelectorAll('x-dc span,x-dc h2,x-dc button,x-dc p')].filter(e=>e.scrollWidth>e.clientWidth+1&&e.clientWidth>0&&getComputedStyle(e).display!=='inline').map(e=>e.textContent.slice(0,30)+':'+e.scrollWidth+'>'+e.clientWidth);
const out=[...document.querySelectorAll('x-dc section *')].filter(e=>{const q=e.closest('section').getBoundingClientRect(),b=e.getBoundingClientRect();return b.width&&(b.right>q.right+.5||b.left<q.left-.5)}).length;
const sizes=[...new Set([...document.querySelectorAll('x-dc *')].filter(e=>[...e.childNodes].some(n=>n.nodeType===3&&n.data.trim())).map(e=>getComputedStyle(e).fontSize))].sort();
document.body.setAttribute('data-r',JSON.stringify({h:Math.ceil(A.bottom+m.scrollTop+24),bad,out,sizes,font:document.fonts.check('16px "DM Sans"'),miss:[...(window.__miss||[])]}))},1500));
