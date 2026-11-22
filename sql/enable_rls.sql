-- =====================================================================
-- เปิด RLS ให้ทุกตาราง: ผู้ที่ล็อกอินแล้ว (authenticated) ใช้งานได้ ส่วนคนที่ไม่ล็อกอิน (anon) เข้าไม่ได้
-- รันใน Supabase SQL Editor (New query) แล้วกด Run ทั้งไฟล์ 1 ครั้ง
-- ย้อนกลับได้: ดูไฟล์ท้ายสุดของข้อความ (ส่วน ROLLBACK)
-- =====================================================================

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'users','drones','locations','missions','flight_logs','flight_incidents',
    'pilot_licenses','pilot_trainings','bookings',
    'maintenance_types','maintenance_schedules','maintenance_records',
    'suppliers','spare_parts','part_transactions'
  ]
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP POLICY IF EXISTS auth_all ON public.%I', t);
    EXECUTE format(
      'CREATE POLICY auth_all ON public.%I FOR ALL TO authenticated USING (true) WITH CHECK (true)', t);
  END LOOP;
END $$;

-- View ให้ใช้สิทธิ์ของผู้เรียก (ไม่งั้น View จะข้าม RLS และคนไม่ล็อกอินอ่านได้)
DO $$
DECLARE v text;
BEGIN
  FOR v IN SELECT viewname FROM pg_views WHERE schemaname = 'public'
  LOOP
    EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', v);
  END LOOP;
END $$;

-- ตรวจผล: ทุกตารางต้องขึ้น rls_enabled = true
SELECT tablename, rowsecurity AS rls_enabled
FROM pg_tables WHERE schemaname = 'public' ORDER BY tablename;

-- ---------------- ROLLBACK (ใช้เฉพาะเมื่อต้องการปิด RLS กลับ) ----------------
-- DO $$ DECLARE t text; BEGIN
--   FOR t IN SELECT tablename FROM pg_tables WHERE schemaname='public' LOOP
--     EXECUTE format('ALTER TABLE public.%I DISABLE ROW LEVEL SECURITY', t);
--   END LOOP; END $$;
