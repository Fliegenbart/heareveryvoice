const path = require('path'), APP = path.join(__dirname, '..', 'app');
const P=require(APP + '/js/pitch.js');
// synthetic vowels (a, i, u, o): glottal pulse with formants, vibrato and noise
const F={a:[[800,80],[1150,90],[2900,120]],i:[[270,60],[2140,90],[2950,100]],u:[[325,50],[700,60],[2700,170]],o:[[450,70],[800,80],[2830,100]]};
let worst=0,miss=0,n=0,oct=0;
for(const rate of [44100,48000]) for(const v in F) for(let m=40;m<=79;m++) for(const noise of [0,.02]) {
 const N=2048*(1),x=new Float32Array(4096); const f0=440*2**((m-69)/12); let ph=0;
 const amps=[]; for(let h=1;h*f0<5000;h++){const f=h*f0;let g=0;for(const [c,b] of F[v]) g+=1/Math.hypot(1,(f-c)/b); amps.push(g/h)}
 for(let i=0;i<x.length;i++){ph+=2*Math.PI*f0*2**(.25*Math.sin(2*Math.PI*5.5*i/rate)/12)/rate; let s=0;amps.forEach((a,k)=>s+=a*Math.sin((k+1)*ph)); x[i]=s*.1+noise*(Math.random()*2-1)}
 const r=P.detect(x,rate); n++; if(r.midi===null){miss++;continue} const d=r.midi-m; if(Math.abs(d)>6)oct++; if(Math.abs(d)<=6) worst=Math.max(worst,Math.abs(d));
}
console.log({n,miss,oct,worst:worst.toFixed(2)});
if(miss||oct||worst>.4){console.error('FAIL');process.exit(1)}
const t=Date.now();const x=new Float32Array(4096).map((_,i)=>Math.sin(i*.03)*.1);for(let i=0;i<50;i++)P.detect(x,48000);console.log('ms per reading',(Date.now()-t)/50);
const run=(target,seq)=>{const j=P.judge(target);let r;for(const m of seq){r=j(m);if(r.done)return r}return r};
console.log(run(60,Array(15).fill(48.2)),run(60,Array(30).fill(62)),run(60,[...Array(8).fill(57),...Array(14).fill(60.1)]),run(60,Array(8).fill(60)));
