// กราฟแท่งแนวนอน วาดด้วย HTML/CSS (ไม่ใช้ไลบรารีเพิ่ม)
// items: [{ label, value, value2? }]  ถ้ามี value2 จะซ้อนต่อจาก value (เช่น ค่าแรง + ค่าอะไหล่)
export default function BarChart({ items, format = (n) => n, legend }) {
  if (!items || items.length === 0) return null
  const max = Math.max(...items.map((i) => Number(i.value || 0) + Number(i.value2 || 0)), 1)
  return (
    <div>
      {legend && (
        <div className="legend">
          {legend.map((l, i) => (
            <span key={l}><i style={{ background: i === 0 ? 'var(--primary)' : 'var(--accent)' }} />{l}</span>
          ))}
        </div>
      )}
      <div className="bars">
        {items.map((it, i) => {
          const a = Number(it.value || 0)
          const b = Number(it.value2 || 0)
          return (
            <div className="bar-row" key={i}>
              <span className="bar-label" title={it.label}>{it.label}</span>
              <div className="bar-track">
                <div className="bar-fill" style={{ width: (a / max) * 100 + '%' }} />
                {b > 0 && <div className="bar-fill second" style={{ width: (b / max) * 100 + '%' }} />}
              </div>
              <span className="bar-val">{format(a + b)}</span>
            </div>
          )
        })}
      </div>
    </div>
  )
}
