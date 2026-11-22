'use client'

import { useEffect, useState } from 'react'
import { supabase } from '@/lib/supabaseClient'
import DataTable from '@/components/DataTable'
import BarChart from '@/components/BarChart'

// แสดงผลจาก View หนึ่งตัวเป็นตาราง (และกราฟแท่งถ้าระบุ chart)
// view = ชื่อ View, order = [คอลัมน์, ascending], chart = { label: 'คอลัมน์ชื่อ', value: 'คอลัมน์ตัวเลข', top: 8 }
export default function ViewSection({ title, view, columns, order, limit = 20, chart }) {
  const [rows, setRows] = useState([])
  const [error, setError] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    let q = supabase.from(view).select('*').limit(limit)
    if (order) q = q.order(order[0], { ascending: order[1] })
    q.then(({ data, error }) => {
      if (error) setError(error.message)
      setRows(data ?? [])
      setLoading(false)
    })
  }, [view, order, limit])

  const items = chart
    ? rows.slice(0, chart.top ?? 8).map((r) => ({ label: String(r[chart.label] ?? '-'), value: Number(r[chart.value] ?? 0) }))
    : []

  return (
    <section className="card">
      <h2>{title}</h2>
      <p className="muted small">จาก View: {view}</p>
      {error && <p className="error">โหลดข้อมูลไม่สำเร็จ: {error}</p>}
      {loading ? (
        <p className="muted">กำลังโหลด...</p>
      ) : (
        <>
          {chart && items.length > 0 && (
            <div style={{ marginBottom: 18 }}>
              <BarChart items={items} format={(n) => new Intl.NumberFormat('th-TH').format(n)} />
            </div>
          )}
          <DataTable columns={columns} rows={rows} />
        </>
      )}
    </section>
  )
}
