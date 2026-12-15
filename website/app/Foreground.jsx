export default function Foreground() {
  return <svg className="ridge" aria-hidden="true" viewBox="0 0 1440 390">
    <defs>
      <linearGradient id="sand" x2="0" y2="1">
        <stop stopColor="#ffb557"/><stop offset="1" stopColor="#b44527"/>
      </linearGradient>
    </defs>
    <path fill="url(#sand)" stroke="#271822" strokeWidth="2" d="M0 350C380 269 540 450 889 237S1320 147 1440 89V391H0Z"/>
    <g fill="none" stroke="#542129" strokeWidth="1" opacity=".73">
      {Array.from({length:22},(_,i)=>{
        const d = i * (i+6) * .55;
        return <path key={i} d={`M0 ${350+d}C380 ${269+d} 540 ${450+d} 889 ${237+d}S1320 ${147+d} 1440 ${89+d}`}/>;
      })}
      {Array.from({length:38},(_,i)=>{
        const t = i / 37, k = 1-t;
        const x = 889*k**3+3*1238*k*k*t+3*1320*k*t*t+1440*t**3;
        const y = 237*k**3+3*24*k*k*t+3*147*k*t*t+89*t**3;
        return <path key={i} d={`M${x.toFixed(2)} ${y.toFixed(2)}l${(x-1120)*1.8} 350`}/>;
      })}
    </g>
    <g fill="#211820" stroke="#211820" strokeLinejoin="round" transform="translate(1310 113)">
      <path d="M-26 0 -7 -52H7L27 0Z"/><path d="M-41 0h82v6h-82z"/>
      <g transform="translate(0 -60) rotate(-34)">
        <path d="M-24 0 -5 32 30 0" stroke="#ffb566" strokeWidth="1" fill="none"/>
        <path d="M-59 0Q0 75 59 0Z" strokeWidth="3"/>
        <path d="M-55 0 0-37 55 0M0-37V0" strokeWidth="2" fill="none"/>
        <circle cy="-37" r="5" fill="#ff5918"/>
        <path d="M-20-50Q0-70 20-50M-30-60Q0-90 30-60" fill="none" stroke="#fff4cc" strokeWidth="2"/>
      </g>
    </g>
  </svg>;
}
