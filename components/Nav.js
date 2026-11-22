'use client'

import { useEffect, useState } from 'react'
import Link from 'next/link'
import { usePathname, useRouter } from 'next/navigation'
import { supabase } from '@/lib/supabaseClient'
import Icon from '@/components/Icons'

const GROUPS = [
  {
    title: 'ข้อมูลหลัก',
    items: [
      { href: '/missions', label: 'ภารกิจ', icon: 'mission' },
      { href: '/flights', label: 'เที่ยวบิน', icon: 'flight' },
      { href: '/bookings', label: 'การจอง', icon: 'booking' },
      { href: '/licenses', label: 'ใบอนุญาต', icon: 'license' },
      { href: '/trainings', label: 'อบรม', icon: 'training' },
      { href: '/records', label: 'ใบงานซ่อม', icon: 'wrench' },
      { href: '/parts', label: 'อะไหล่', icon: 'box' },
    ],
  },
  {
    title: 'วิเคราะห์',
    items: [
      { href: '/mission-analysis', label: 'วิเคราะห์ภารกิจ', icon: 'chart' },
      { href: '/pilot-analysis', label: 'วิเคราะห์นักบิน', icon: 'pilot' },
      { href: '/', label: 'วิเคราะห์ซ่อมบำรุง', icon: 'tool' },
    ],
  },
  { title: 'ผู้ช่วย', items: [{ href: '/chat', label: 'Chat', icon: 'chat' }] },
]

export default function Nav() {
  const router = useRouter()
  const path = usePathname()
  const [email, setEmail] = useState('')

  useEffect(() => {
    supabase.auth.getUser().then(({ data }) => setEmail(data.user?.email ?? ''))
  }, [])

  const logout = async () => {
    await supabase.auth.signOut()
    router.replace('/login')
  }

  const active = (href) => (href === '/' ? path === '/' : path === href || path.startsWith(href + '/'))

  return (
    <aside className="sidebar">
      <Link href="/" className="brand">
        <div className="brand-logo"><Icon name="drone" /></div>
        <div><b>Drone Fleet</b><span>Mission Management</span></div>
      </Link>
      <nav className="side-scroll">
        {GROUPS.map((g) => (
          <div key={g.title}>
            <div className="side-group">{g.title}</div>
            {g.items.map((it) => (
              <Link key={it.href} href={it.href} className={'side-link' + (active(it.href) ? ' active' : '')}>
                <Icon name={it.icon} />
                {it.label}
              </Link>
            ))}
          </div>
        ))}
      </nav>
      <div className="side-user">
        <span className="small">{email}</span>
        <button className="btn" onClick={logout}>ออกจากระบบ</button>
      </div>
    </aside>
  )
}
