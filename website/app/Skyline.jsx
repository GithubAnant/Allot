// Coordinates in the illustration's 1672 × 941 viewBox. Each facade has
// its own vanishing angle, window pitch and lower edge behind the clouds.
const towers = [
  [17,591,47,0,62,5], [65,545,44,1,122,5], [111,517,47,-5,115,5],
  [158,486,42,-5,141,5], [200,442,35,-7,178,5], [242,397,30,-7,214,5],
  [358,778,26,3,47,4], [388,754,21,2,56,4], [518,687,17,-2,42,4],
  [632,622,19,0,40,4], [655,600,17,-1,50,4], [680,580,15,-2,70,4],
  [854,638,26,1,53,4], [884,639,42,-1,34,6], [947,567,46,-2,59,5],
  [1012,510,51,-5,88,6], [1084,429,65,-10,119,6], [1168,376,56,-12,66,7],
  [1168,442,32,-5,106,4], [1245,307,57,-14,113,6], [1319,256,56,-15,157,7],
  [1391,154,74,-23,251,6], [1594,414,25,-5,73,5]
];

function windows() {
  const paths = ["", "", ""];
  let seed = 542;
  const random = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  for (const [x,y,w,skew,h,cols] of towers) {
    const pitch = w / cols;
    for (let row = 0; (row+1)*pitch < h; row++) {
      const lit = random() * .62;
      for (let col = 0; col < cols; col++) {
        if (random() > lit) continue;
        const left = Math.round(x + col*pitch + 1);
        const top = Math.round(y + row*pitch + skew*col/cols + 2);
        const width = Math.max(2, Math.round(pitch)-2);
        const height = Math.max(2, Math.round(pitch*.54));
        const dy = Math.round(skew/cols);
        paths[Math.floor(random()*3)] += `M${left} ${top}l${width} ${dy}v${height}l-${width} ${-dy}Z`;
      }
    }
  }
  return paths;
}

const glow = windows();
export default function Skyline() {
  return <div className="world" aria-hidden="true">
    <img fetchPriority="high" className="scene" width="1672" height="941" src="/sky.webp" alt="" />
    <div className="night"/>
    <svg className="lights" viewBox="0 0 1672 941">
      <defs>
        <clipPath id="sun">
          <path d="M1317 255A170 170 0 1 1 1511 338L1511 170 1466 131 1390 154 1390 249 1375 241Z"/>
        </clipPath>
        <radialGradient id="redLight">
          <stop stopColor="white"/><stop offset=".2" stopColor="#ff7035"/>
          <stop offset="1" stopColor="#ff4700" stopOpacity="0"/>
        </radialGradient>
        <linearGradient id="screen" x2="0" y2="1">
          <stop stopColor="#ffd56d"/><stop offset="1" stopColor="#ff6813"/>
        </linearGradient>
      </defs>
      <g className="dusk">
        <circle clipPath="url(#sun)" cx="1464" cy="174" r="169" fill="#ff8000"/>
        <path fill="url(#screen)" d="M1236 581L1247 570 1252 571 1257 569 1273 550 1284 557 1300 538 1311 544 1337 513 1350 522 1361 509 1366 497 1373 497 1403 458 1390 577Z"/>
      </g>
      {glow.map((path,i) => <path key={i} d={path} className={'lit phase'+i} fill={['#ffab47','#ffe5a1','#ffd175'][i]}/>)}
      <g className="phase2">
        {towers.map(([x,y,w,dy]) => <circle key={`${x}-${y}`} cx={x+w} cy={y+dy} r={w/6} fill="url(#redLight)"/>)}
        {Array.from({length:94},(_,i) => <circle key={'star'+i} cx={(i*839.2)%1290} cy={((i+11)*61.17)%340} r={i%4===0?1.6:.8} fill="#fff7d7"/>)}
      </g>
      <path className="signal" d="M1236 581L1247 570 1252 571 1257 569 1273 550 1284 557 1300 538 1311 544 1337 513 1350 522 1361 509 1366 497 1373 497 1403 458" fill="none" stroke="#ffda93" strokeWidth="3" pathLength="1"/>
    </svg>
  </div>;
}
