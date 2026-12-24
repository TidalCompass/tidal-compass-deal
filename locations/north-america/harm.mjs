// Canadian harmonic constants -> [speed deg/h, amp m, phase deg at epoch, amp rate /yr] about an epoch, nodal changes folded in
import {allStations} from '@neaps/tide-database';import {astro,constituents,createTidePredictor} from '@neaps/tide-predictor';import fs from 'fs';
// Run beside node_modules holding @neaps/tide-database 0.10 and @neaps/tide-predictor 0.11: node harm.mjs
const B=JSON.parse(fs.readFileSync('/mnt/project-files/us-canada-beaches/beaches.json')).filter(b=>b.tide_ok&&b.src!=='NOAA');
const T0=Date.UTC(2027,9,1),Y=8766*3600e3,out={};
const at=(name,A,G,t)=>{const p=createTidePredictor([{name,amplitude:A,phase:G}]);const c=constituents[name],w=c.speed;return p};
for(const b of B){const s=allStations.find(a=>a.id===b.sid),hc=s.harmonic_constituents.filter(h=>h.amplitude>.0015&&constituents[h.name]);
 const skip=s.harmonic_constituents.filter(h=>h.amplitude>.0015&&!constituents[h.name]).map(h=>h.name);
 const rows=hc.map(h=>{const c=constituents[h.name];const v=t=>{const a=astro(new Date(t)),n=c.correction(a);return{A:h.amplitude*n.f,p:c.value(a)+n.u-h.phase}};
  const m=v(T0),a=v(T0-Y),z=v(T0+Y),w=(q,e)=>{let d=(q-e)%360;return d>180?d-360:d<-180?d+360:d};
  const da=w(a.p,m.p-c.speed*8766),dz=w(z.p,m.p+c.speed*8766);
  return[+(c.speed+(dz-da)/2/8766).toFixed(7),+m.A.toFixed(4),+(((m.p%360)+360)%360).toFixed(2),+((z.A-a.A)/2).toFixed(4)]});
 const d=s.datums,off=+(d.MSL-d.LLWLT).toFixed(3);out[b.key]={harm:rows,cd0:off,id:s.id};
 const mine=t=>off+rows.reduce((q,[w,A,p,r])=>q+(A+r*(t-T0)/Y)*Math.cos((p+w*(t-T0)/3600e3)*Math.PI/180),0);
 for(const yr of [[2026,11,20],[2027,6,1],[2028,6,1],[2029,6,1]]){const st=new Date(Date.UTC(...yr)),en=new Date(+st+15*864e5);const P=createTidePredictor(s.harmonic_constituents);
  const tl=P.getTimelinePrediction({start:st,end:en});let e=0,m=0;for(const x of tl){const q=Math.abs(mine(+x.time)-off-x.level);m=Math.max(m,q);e+=q}
  let tm=0;for(const x of P.getExtremesPrediction({start:st,end:en})){let best=null,bh=x.high?-9:9;for(let k=-60;k<=60;k++){const h=mine(+x.time+k*6e4);if(x.high?h>bh:h<bh){bh=h;best=k}}tm=Math.max(tm,Math.abs(best))}
  console.log(b.key,yr[0],'mean',(e/tl.length).toFixed(3),'max',m.toFixed(3),'turn max min',tm,rows.length,skip.join())}}
fs.writeFileSync('harm.json',JSON.stringify(out));
