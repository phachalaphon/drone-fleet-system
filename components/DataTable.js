const TONE = {
  completed: 'good', approved: 'good', active: 'good', available: 'good', low: 'good', receive: 'good',
  in_progress: 'info', ongoing: 'info', planned: 'info', scheduled: 'info', in_mission: 'info', issue: 'info',
  pending: 'warn', medium: 'warn', maintenance: 'warn', adjust: 'warn',
  cancelled: 'bad', rejected: 'bad', expired: 'bad', suspended: 'bad', high: 'bad', retired: 'gray',
}
const BADGE_KEYS = ['status', 'severity', 'txn_type']
const NEG_KEYS = ['days_overdue', 'shortage']

function Cell({ c, row }) {
  const v = row[c.key]
  if (c.render) return c.render(v, row)
  if (v === null || v === undefined || v === '') return '-'
  if (BADGE_KEYS.includes(c.key) && typeof v === 'string') {
    return <span className={'badge ' + (TONE[v] ?? 'gray')}>{v}</span>
  }
  return v
}

export default function DataTable({ columns, rows, empty = 'ไม่มีข้อมูล' }) {
  if (!rows || rows.length === 0) {
    return <p className="muted">{empty}</p>
  }
  return (
    <div className="table-wrap">
      <table>
        <thead>
          <tr>
            {columns.map((c) => (
              <th key={c.key} className={c.align === 'right' ? 'right' : ''}>
                {c.label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, i) => (
            <tr key={row.id ?? i}>
              {columns.map((c) => (
                <td
                  key={c.key}
                  className={[c.align === 'right' ? 'right' : '', NEG_KEYS.includes(c.key) && Number(row[c.key]) > 0 ? 'neg' : ''].join(' ').trim()}
                >
                  <Cell c={c} row={row} />
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
