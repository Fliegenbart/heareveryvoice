const path = require('path'), APP = path.join(__dirname, '..', 'app');
const P=require(APP + '/js/pitch.js'),M=require(APP + '/js/music.js');M.init(JSON.parse(require('fs').readFileSync(APP + '/data/scores.json')));
const sing=(v,f)=>{const o=[];for(let t=0;t<M.lengthOf([v]);t+=4){const n=M.at(v,t);o.push({t,midi:n?f(n,t):null})}return o};
let r={perfect:0,octave:0,flat:0,drift:0,silent:0,random:0},N=0;
for(let i=0;i<400;i++){const q=M.make('part',1+i%10),V=q.voices.map(v=>v.notes),me=q.target;N++;
 const c=(f)=>P.score(sing(V[me],f),V,me);
 let s=c(n=>n.m+.2*Math.sin(i)); if(s.hits===s.total)r.perfect++;
 s=c(n=>n.m-12); if(s.hits===s.total)r.octave++;
 s=c(n=>n.m-.35); if(s.hits===s.total&&s.bias<-.3)r.flat++;
 const other=(me+1)%V.length; s=P.score(sing(V[other],n=>n.m),V,me); if(s.hits/s.total<.7&&(s.drift===other||s.drift===null))r.drift++;
 s=c(()=>null); if(s.hits===0&&s.silent===s.total)r.silent++;
 s=c(()=>50+Math.random()*24); if(s.hits/s.total<.7)r.random++;
} console.log(N,r);
if(r.perfect<N||r.octave<N||r.flat<N||r.silent<N||r.drift<N*.88||r.random<N*.95){console.error('FAIL');process.exit(1)}
