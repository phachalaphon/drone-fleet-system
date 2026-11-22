// ไอคอนเส้นอย่างง่าย (วาดเอง) ใช้ในเมนูด้านข้าง
const P = {
  mission: 'M12 21s-7-6.2-7-11a7 7 0 0 1 14 0c0 4.8-7 11-7 11zM12 12a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  flight: 'M3 12l18-8-6 16-3-7-9-1z',
  booking: 'M5 4h14a1 1 0 0 1 1 1v15a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM8 2v4M16 2v4M4 10h16',
  license: 'M4 5h16v14H4zM8 10h8M8 14h5',
  training: 'M2 9l10-5 10 5-10 5-10-5zM6 11.5V16c0 1.5 3 3 6 3s6-1.5 6-3v-4.5',
  wrench: 'M14.7 6.3a4 4 0 0 0-5.4 5.1L3 17.7 6.3 21l6.3-6.3a4 4 0 0 0 5.1-5.4l-2.6 2.6-2.4-.6-.6-2.4 2.6-2.6z',
  box: 'M21 8l-9-5-9 5v8l9 5 9-5V8zM3 8l9 5 9-5M12 13v8',
  chart: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  pilot: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0',
  tool: 'M4 20h16M7 20V10M12 20V4M17 20v-8',
  chat: 'M21 12a8 8 0 0 1-11.5 7.2L4 20l1-4.5A8 8 0 1 1 21 12z',
  drone: 'M12 10v4M5 7a2.5 2.5 0 1 0 0-.01M19 7a2.5 2.5 0 1 0 0-.01M5 17a2.5 2.5 0 1 0 0-.01M19 17a2.5 2.5 0 1 0 0-.01M7 8.5l3.5 2.5M17 8.5L13.5 11M7 15.5l3.5-2.5M17 15.5L13.5 13',
}
export default function Icon({ name }) {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d={P[name]} />
    </svg>
  )
}
