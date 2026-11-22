'use client'

import { useEffect, useState } from 'react'
import { supabase } from '@/lib/supabaseClient'
import DataTable from '@/components/DataTable'
import BarChart from '@/components/BarChart'
import DroneArt from '@/components/DroneArt'
import { baht, num, dateTh } from '@/lib/format'

export default function Dashboard() {
  const [overdue, setOverdue] = useState([])
  const [lowStock, setLowStock] = useState([])
  const [cost, setCost] = useState([])
  const [error, setError] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    async function load() {
      const [a, b, c] = await Promise.all([
        supabase.from('v_overdue_maintenance').select('*').order('days_overdue', { ascending: false }),
        supabase.from('v_low_stock_parts').select('*').order('shortage', { ascending: false }),
        supabase.from('v_drone_maintenance_cost').select('*').order('total_cost', { ascending: false }).limit(10),
      ])
      const err = a.error || b.error || c.error
      if (err) setError(err.message)
      setOverdue(a.data ?? [])
      setLowStock(b.data ?? [])
      setCost(c.data ?? [])
      setLoading(false)
    }
    load()
  }, [])

  const totalCost = cost.reduce((t, r) => t + Number(r.total_cost || 0), 0)

  if (loading) return <p className="muted">กำลังโหลดข้อมูล...</p>

  return (
    <>
      <div className="hero">
        <div>
          <h1>วิเคราะห์ซ่อมบำรุงและคลังอะไหล่</h1>
          <p>ภาพรวมงานซ่อมที่เลยกำหนด อะไหล่ที่ต้องสั่งเพิ่ม และค่าบำรุงรักษาของฝูงโดรน (ข้อมูลจาก View ใน Supabase)</p>
        </div>
        <DroneArt />
      </div>
      {error && <p className="error">โหลดข้อมูลไม่สำเร็จ: {error}</p>}

      <div className="stats">
        <div className="stat bad"><span>งานเลยกำหนด</span><b>{overdue.length}</b></div>
        <div className="stat warn"><span>อะไหล่ต้องสั่งเพิ่ม</span><b>{lowStock.length}</b></div>
        <div className="stat"><span>ค่าบำรุงรักษา (10 อันดับแรก)</span><b>{baht(totalCost)}</b></div>
      </div>

      <section className="card">
        <h2>ค่าบำรุงรักษารวมต่อโดรน (10 อันดับ)</h2>
        <BarChart
          legend={['ค่าแรง', 'ค่าอะไหล่']}
          format={baht}
          items={cost.map((r) => ({ label: r.model, value: r.labor_total, value2: r.parts_total }))}
        />
      </section>

      <section className="card">
        <h2>งานตรวจ/ซ่อมที่เลยกำหนด</h2>
        <DataTable
          rows={overdue}
          columns={[
            { key: 'model', label: 'รุ่นโดรน' },
            { key: 'serial_number', label: 'Serial' },
            { key: 'type_name', label: 'ประเภทงาน' },
            { key: 'due_date', label: 'กำหนด', render: dateTh },
            { key: 'days_overdue', label: 'เลย (วัน)', align: 'right', render: num },
          ]}
        />
      </section>

      <section className="card">
        <h2>อะไหล่ที่สต๊อกต่ำ</h2>
        <DataTable
          rows={lowStock}
          columns={[
            { key: 'part_code', label: 'รหัส' },
            { key: 'part_name', label: 'ชื่ออะไหล่' },
            { key: 'stock_qty', label: 'คงเหลือ', align: 'right', render: num },
            { key: 'reorder_level', label: 'จุดสั่งซื้อ', align: 'right', render: num },
            { key: 'shortage', label: 'ขาด', align: 'right', render: num },
            { key: 'supplier_name', label: 'ซัพพลายเออร์' },
          ]}
        />
      </section>

      <section className="card">
        <h2>ค่าบำรุงรักษารวมต่อโดรน (10 อันดับ)</h2>
        <DataTable
          rows={cost}
          columns={[
            { key: 'model', label: 'รุ่นโดรน' },
            { key: 'jobs', label: 'จำนวนงาน', align: 'right', render: num },
            { key: 'labor_total', label: 'ค่าแรง', align: 'right', render: baht },
            { key: 'parts_total', label: 'ค่าอะไหล่', align: 'right', render: baht },
            { key: 'total_cost', label: 'รวม', align: 'right', render: baht },
          ]}
        />
      </section>
    </>
  )
}
