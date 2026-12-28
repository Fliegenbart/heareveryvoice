const path = require('path'), APP = path.join(__dirname, '..', 'app');
const M=require(APP + '/js/music.js');M.init(JSON.parse(require('fs').readFileSync(APP + '/data/scores.json')));
const at=M.at,bad={},stat={};const err=(k,m)=>{bad[k+': '+m]=(bad[k+': '+m]||0)+1};let max=0,N=0;const texts=new Set();
const NAT=[0,2,4,5,7,9,11],mod=(a,b)=>((a%b)+b)%b;
for(const p of M.pieces) for(const v of p.voices){ let e=0; for(const n of v){ if(n.s<e) err('data',p.id+' overlap'); e=n.s+n.d; const al=n.m-(60+12*Math.floor(n.p/7)+NAT[mod(n.p,7)]); if(Math.abs(al)>2) err('data',p.id+' spelling'); if(n.d<=0) err('data','dur'); if(n.m<33||n.m>88) err('data',p.id+' range '+n.m)} }
for(const me of [null,0,1,2,3]) for(const terms of [false,true]) for(const ex of ['count','moving','motion','follow','extract','subject','note','part']) for(let L=1;L<=10;L++){
 M.setVoice(me);M.setTerms(terms); const ans={},src=new Set();let secs=[],tg={};
 for(let i=0;i<40;i++){ N++;
  const t0=Date.now();let q;try{q=M.make(ex,L)}catch(e){err(ex+L,e.message.slice(0,70));continue} max=Math.max(max,Date.now()-t0);
  ans[q.answer]=(ans[q.answer]||0)+1;src.add(q.piece.id);if(q.target!==null)tg[q.target]=(tg[q.target]||0)+1; texts.add(q.prompt);
  if(/undefined|NaN|null/.test(q.prompt+q.explain+(q.source||'')+q.where)) err(ex,'text '+q.explain);
  const V=q.voices.map(v=>v.notes),len=M.lengthOf(V);secs.push(len/48*60/q.bpm);
  if(V.some(v=>!v.length)) err(ex,'empty voice');
  const mean=V.map(v=>v.reduce((s,n)=>s+n.m*n.d,0)/v.reduce((s,n)=>s+n.d,0)); if(mean.some((x,j)=>j&&mean[j-1]<=x)) err(ex,'voice order');
  const a=t=>V.map(v=>at(v,t));
  if(q.options.length&&(q.answer<0||q.answer>=q.options.length)) err(ex,'index');
  if(ex==='count'){let c=0,K=0;for(let t=6;t<len-80;t+=12){K++;const s=new Set(a(t).filter(Boolean).map(n=>n.m));if(s.size===V.length)c++}if(K&&c/K<.8)err(ex,'not all audible');if(+q.options[q.answer].label[0]!==V.length)err(ex,'wrong')}
  if(ex==='moving'){const x=a(10),y=a(100),mv=x.map((n,j)=>n.m!==y[j].m?j:-1).filter(j=>j>=0);if(mv.length!==1||mv[0]!==q.answer)err(ex,'wrong');const m=y.map(n=>n.m);if(m.some((v,j)=>j&&m[j-1]-v<3))err(ex,'cluster');if(!q.explain.includes(M.noteName(x[mv[0]])+' to '+M.noteName(y[mv[0]])))err(ex,'names')}
  if(ex==='motion'){const x=a(10),y=a(100),n=x.length-1,u=Math.sign(y[0].m-x[0].m),l=Math.sign(y[n].m-x[n].m);const gi=z=>z[0].p-z[n].p;const lab=(u===0)!==(l===0)?['Oblique']:u!==l?['Contrary']:q.options.length===4?[gi(x)===gi(y)?'Parallel':'Similar']:['Same direction'];if(q.options[q.answer].label!==lab[0]||(!u&&!l))err(ex,'wrong '+lab)}
  if(ex==='follow'||ex==='extract'){const key=v=>v.map(n=>[n.s,n.d,n.m]).join();const S=q.options.map(o=>key(o.contour||o.melody));if(S[q.answer]!==key(V[q.target]))err(ex,'answer');if(new Set(S).size!==S.length)err(ex,'dup');if(S.length!==(ex==='extract'?3:L<6?3:4))err(ex,'count '+S.length);if(ex==='extract')for(const o of q.options)for(const n of o.melody)if(Math.abs(M.alteration(n))>1&&!q.piece.voices.some(v=>v.some(x=>(x.p-n.p)%7===0&&M.alteration(x)===M.alteration(n))))err(ex,'odd spelling') /* double accidentals only where the piece itself has them, such as B double flat in Sinfonia 9 */}
  if(ex==='subject'){const th=q.theme,iv=th.slice(1).map((n,j)=>[n.s-th[j].s,n.m-th[j].m]);const has=v=>{for(let j=0;j+th.length<=v.length;j++){let ok=true;for(let k=0;k<iv.length;k++)if(v[j+k+1].s-v[j+k].s!==iv[k][0]||Math.abs(v[j+k+1].m-v[j+k].m-iv[k][1])>2){ok=false;break}if(ok)return true}return false};const h=V.map(has);if(!h[q.answer])err(ex,'missing '+q.piece.id);if(h.filter(Boolean).length>1)err(ex,'multiple '+q.piece.id)}
  if(ex==='note'){const c=a(5).map(n=>n.m);if(c[q.target]!==q.goal.m)err(ex,'goal');if(new Set(c.map(m=>m%12)).size!==c.length)err(ex,'ambiguous')}
  if(ex==='part'){if(me!==null&&q.voices[q.target].name!==M.NAMES[4][me])err(ex,'not my voice');if(V.some(v=>v[0].s!==0))err(ex,'late start')}
 }
 secs.sort((x,y)=>x-y);if(me===null&&!terms&&/^(1|5|10)$/.test(L))stat[ex+L]=`ans ${JSON.stringify(ans)} target ${JSON.stringify(tg)} pieces ${src.size} ${secs[0].toFixed(1)}–${secs.at(-1).toFixed(1)}s`;
}
for(const k in stat)console.log(k,stat[k]);console.log([...texts].join(' | '));console.log(N,'tasks, errors:',bad,'slowest',max,'ms');
if(Object.keys(bad).length)process.exit(1);
