// ภาพโดรนวาดด้วย SVG (ออกแบบเอง) ใช้ในแบนเนอร์และหน้า Login
export default function DroneArt({ color = '#ffffff' }) {
  return (
    <svg viewBox="0 0 240 150" fill="none" aria-hidden="true">
      <g stroke={color} strokeWidth="5" strokeLinecap="round">
        <path d="M70 62L104 82M170 62L136 82M70 112L104 92M170 112L136 92" opacity=".9" />
        <path d="M44 56h52M144 56h52M44 118h52M144 118h52" opacity=".75" />
      </g>
      <g fill={color}>
        <circle cx="70" cy="62" r="7" /><circle cx="170" cy="62" r="7" />
        <circle cx="70" cy="112" r="7" /><circle cx="170" cy="112" r="7" />
        <rect x="98" y="74" width="44" height="30" rx="12" />
      </g>
      <circle cx="120" cy="96" r="7" fill="#0f766e" /><circle cx="120" cy="96" r="3" fill={color} />
      <path d="M96 128h48" stroke={color} strokeWidth="4" strokeLinecap="round" opacity=".5" />
    </svg>
  )
}
