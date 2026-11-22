-- analysis_queries.sql : SQL วิเคราะห์ 4 กลุ่ม (ภารกิจ / นักบิน / ซ่อมบำรุง)
-- รันบน Supabase SQL Editor ได้ทีละคำสั่ง (ไม่มีคำสั่งลบข้อมูล)

-- ######## analysis_queries_phet_mission.sql ########
-- =====================================================================
-- ส่วนภารกิจและบันทึกเที่ยวบิน (Mission & Flight Log)
-- ประกอบด้วย View 2 ตัว + SQL 8 คำสั่ง ครบ 4 กลุ่ม
-- วิธีรัน: New query > ลากคลุมทีละคำสั่ง (ถึง ;) > Run
-- =====================================================================

-- ---------- VIEW 1 : สรุปภารกิจ + จำนวนเที่ยวบิน ----------
CREATE OR REPLACE VIEW v_mission_flight_summary AS
SELECT
  m.mission_id,
  m.title,
  m.mission_type,
  m.status,
  l.name     AS location_name,
  l.province,
  COUNT(f.flight_log_id)                  AS flights,
  COALESCE(SUM(f.flight_duration_min), 0) AS total_minutes,
  COALESCE(SUM(f.distance_km), 0)         AS total_km
FROM missions m
JOIN locations l          ON l.location_id = m.location_id
LEFT JOIN flight_logs f   ON f.mission_id = m.mission_id
GROUP BY m.mission_id, m.title, m.mission_type, m.status, l.name, l.province;

-- ---------- VIEW 2 : รายละเอียดอุบัติการณ์ ----------
CREATE OR REPLACE VIEW v_incident_detail AS
SELECT
  i.incident_id,
  i.severity,
  i.occurred_at,
  i.description,
  m.title      AS mission_title,
  d.model      AS drone_model,
  u.full_name  AS pilot_name
FROM flight_incidents i
JOIN flight_logs f ON f.flight_log_id = i.flight_log_id
JOIN missions m    ON m.mission_id = f.mission_id
JOIN drones d      ON d.drone_id = f.drone_id
JOIN users u       ON u.user_id = f.pilot_id;

-- =================== กลุ่ม 1 : JOIN ===================
-- 1.1 เที่ยวบินล่าสุด 20 รายการ (INNER JOIN 5 ตาราง)
SELECT f.flight_log_id, m.title AS mission, l.name AS location, d.model AS drone,
       u.full_name AS pilot, f.takeoff_time, f.flight_duration_min, f.distance_km
FROM flight_logs f
INNER JOIN missions m  ON m.mission_id = f.mission_id
INNER JOIN locations l ON l.location_id = m.location_id
INNER JOIN drones d    ON d.drone_id = f.drone_id
INNER JOIN users u     ON u.user_id = f.pilot_id
ORDER BY f.takeoff_time DESC
LIMIT 20;

-- 1.2 ภารกิจที่ยังไม่เคยมีเที่ยวบินเลย (LEFT JOIN + IS NULL)
SELECT m.mission_id, m.title, m.status, l.name AS location
FROM missions m
JOIN locations l        ON l.location_id = m.location_id
LEFT JOIN flight_logs f ON f.mission_id = m.mission_id
WHERE f.flight_log_id IS NULL
ORDER BY m.mission_id;

-- =================== กลุ่ม 2 : AGGREGATE ===================
-- 2.1 สรุปรายนักบิน (COUNT, COUNT DISTINCT, SUM, AVG, MIN, MAX + CASE WHEN)
SELECT u.full_name AS pilot,
       COUNT(*)                                   AS flights,
       COUNT(DISTINCT f.drone_id)                 AS drones_used,
       SUM(f.flight_duration_min)                 AS total_minutes,
       ROUND(AVG(f.distance_km), 2)               AS avg_km,
       MIN(f.takeoff_time)                        AS first_flight,
       MAX(f.takeoff_time)                        AS last_flight,
       SUM(CASE WHEN f.battery_used_pct >= 80 THEN 1 ELSE 0 END) AS heavy_battery_flights
FROM flight_logs f
JOIN users u ON u.user_id = f.pilot_id
GROUP BY u.user_id, u.full_name
ORDER BY total_minutes DESC NULLS LAST;

-- 2.2 สรุปรายโดรน
SELECT d.model, d.serial_number,
       COUNT(*)                          AS flights,
       SUM(f.flight_duration_min)        AS total_minutes,
       SUM(f.distance_km)                AS total_km,
       ROUND(AVG(f.battery_used_pct), 1) AS avg_battery_pct
FROM flight_logs f
JOIN drones d ON d.drone_id = f.drone_id
GROUP BY d.drone_id, d.model, d.serial_number
ORDER BY flights DESC;

-- =================== กลุ่ม 3 : GROUPING ===================
-- 3.1 จำนวนภารกิจ แยกจังหวัดและประเภท พร้อมยอดรวม (ROLLUP)
SELECT COALESCE(l.province, 'ทุกจังหวัด')   AS province,
       COALESCE(m.mission_type, 'รวม')       AS mission_type,
       COUNT(*)                              AS missions
FROM missions m
JOIN locations l ON l.location_id = m.location_id
GROUP BY ROLLUP (l.province, m.mission_type)
ORDER BY GROUPING(l.province), l.province, GROUPING(m.mission_type), m.mission_type;

-- 3.2 นักบิน + รุ่นโดรน ที่บินตั้งแต่ 2 เที่ยวขึ้นไป (GROUP BY 2 คอลัมน์ + HAVING)
SELECT u.full_name AS pilot, d.model AS drone_model,
       COUNT(*) AS flights, SUM(f.distance_km) AS total_km
FROM flight_logs f
JOIN users u  ON u.user_id = f.pilot_id
JOIN drones d ON d.drone_id = f.drone_id
GROUP BY u.full_name, d.model
HAVING COUNT(*) >= 2
ORDER BY flights DESC;

-- =================== กลุ่ม 4 : สถิติ ===================
-- 4.1 สถิติเวลาบินแยกประเภทภารกิจ
SELECT m.mission_type,
       COUNT(*) AS flights,
       ROUND(AVG(f.flight_duration_min), 2)      AS avg_min,
       ROUND(STDDEV(f.flight_duration_min), 2)   AS stddev_min,
       ROUND(VARIANCE(f.flight_duration_min), 2) AS variance_min,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.flight_duration_min))::numeric, 2) AS median_min
FROM flight_logs f
JOIN missions m ON m.mission_id = f.mission_id
GROUP BY m.mission_type
ORDER BY avg_min DESC;

-- 4.2 จำนวนเที่ยวบินรายเดือน + ยอดสะสม + เทียบเดือนก่อน + สหสัมพันธ์ระยะทางกับแบตเตอรี่
WITH monthly AS (
  SELECT DATE_TRUNC('month', takeoff_time)::date AS month_start,
         COUNT(*) AS flights, SUM(distance_km) AS km
  FROM flight_logs
  GROUP BY 1
)
SELECT month_start, flights, km,
       SUM(flights) OVER (ORDER BY month_start)                 AS running_flights,
       flights - LAG(flights) OVER (ORDER BY month_start)       AS change_vs_prev,
       (SELECT ROUND(CORR(distance_km, battery_used_pct)::numeric, 3) FROM flight_logs) AS corr_km_battery
FROM monthly
ORDER BY month_start;

-- ######## analysis_queries_kan_pilot.sql ########
-- =====================================================================
-- ส่วนนักบินและการจอง (Pilot & Booking)
-- ประกอบด้วย View 2 ตัว + SQL 8 คำสั่ง ครบ 4 กลุ่ม
-- วิธีรัน: New query > ลากคลุมทีละคำสั่ง (ถึง ;) > Run
-- =====================================================================

-- ---------- VIEW 1 : ใบอนุญาตที่หมดอายุแล้วหรือใกล้หมดใน 90 วัน ----------
CREATE OR REPLACE VIEW v_license_expiring AS
SELECT
  p.license_id,
  u.full_name,
  p.license_number,
  p.license_class,
  p.expiry_date,
  (p.expiry_date - CURRENT_DATE) AS days_left,
  p.status
FROM pilot_licenses p
JOIN users u ON u.user_id = p.user_id
WHERE p.expiry_date <= CURRENT_DATE + 90;

-- ---------- VIEW 2 : รายละเอียดการจอง ----------
CREATE OR REPLACE VIEW v_booking_detail AS
SELECT
  b.booking_id,
  d.model,
  d.serial_number,
  u.full_name AS booked_by,
  b.start_time,
  b.end_time,
  ROUND((EXTRACT(EPOCH FROM (b.end_time - b.start_time)) / 3600)::numeric, 2) AS hours,
  b.purpose,
  b.status
FROM bookings b
JOIN drones d ON d.drone_id = b.drone_id
JOIN users u  ON u.user_id = b.user_id;

-- =================== กลุ่ม 1 : JOIN ===================
-- 1.1 การจองพร้อมใบอนุญาตของผู้จอง (INNER JOIN 4 ตาราง)
SELECT b.booking_id, d.model, u.full_name, p.license_number, p.license_class,
       b.start_time, b.status
FROM bookings b
INNER JOIN drones d          ON d.drone_id = b.drone_id
INNER JOIN users u           ON u.user_id = b.user_id
INNER JOIN pilot_licenses p  ON p.user_id = u.user_id
ORDER BY b.start_time DESC
LIMIT 20;

-- 1.2 นักบินที่ยังไม่เคยเข้าอบรม (LEFT JOIN + IS NULL)
SELECT u.user_id, u.full_name
FROM users u
LEFT JOIN pilot_trainings t ON t.user_id = u.user_id
WHERE u.role = 'pilot' AND t.training_id IS NULL
ORDER BY u.user_id;

-- =================== กลุ่ม 2 : AGGREGATE ===================
-- 2.1 สรุปการจองรายผู้ใช้ (COUNT, COUNT DISTINCT, SUM, AVG, MIN, MAX + CASE WHEN)
SELECT u.full_name,
       COUNT(*)                                             AS bookings,
       COUNT(DISTINCT b.drone_id)                           AS drones_booked,
       SUM(CASE WHEN b.status = 'approved'  THEN 1 ELSE 0 END) AS approved,
       SUM(CASE WHEN b.status = 'rejected'  THEN 1 ELSE 0 END) AS rejected,
       SUM(CASE WHEN b.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
       MIN(b.start_time)                                    AS first_booking,
       MAX(b.start_time)                                    AS last_booking,
       ROUND(AVG(EXTRACT(EPOCH FROM (b.end_time - b.start_time)) / 3600)::numeric, 2) AS avg_hours
FROM bookings b
JOIN users u ON u.user_id = b.user_id
GROUP BY u.user_id, u.full_name
ORDER BY bookings DESC;

-- 2.2 สรุปการจองรายโดรน
SELECT d.model, d.serial_number,
       COUNT(*) AS bookings,
       ROUND(SUM(EXTRACT(EPOCH FROM (b.end_time - b.start_time)) / 3600)::numeric, 2) AS total_hours
FROM bookings b
JOIN drones d ON d.drone_id = b.drone_id
GROUP BY d.drone_id, d.model, d.serial_number
ORDER BY total_hours DESC;

-- =================== กลุ่ม 3 : GROUPING ===================
-- 3.1 จำนวนใบอนุญาตแยกชั้นและสถานะ พร้อมยอดรวม (ROLLUP)
SELECT COALESCE(license_class, 'ทุกชั้น') AS license_class,
       COALESCE(status::text, 'รวม')        AS status,
       COUNT(*)                             AS licenses
FROM pilot_licenses
GROUP BY ROLLUP (license_class, status)
ORDER BY GROUPING(license_class), license_class, GROUPING(status), status;

-- 3.2 โดรนที่ถูกจองและใช้งานเสร็จสิ้นตั้งแต่ 2 ครั้งขึ้นไป (GROUP BY 2 คอลัมน์ + HAVING)
SELECT d.model, b.status, COUNT(*) AS bookings
FROM bookings b
JOIN drones d ON d.drone_id = b.drone_id
GROUP BY d.model, b.status
HAVING b.status = 'completed' AND COUNT(*) >= 2
ORDER BY bookings DESC;

-- =================== กลุ่ม 4 : สถิติ ===================
-- 4.1 สถิติคะแนนอบรมแยกหลักสูตร
SELECT course_name,
       COUNT(*) AS trainees,
       ROUND(AVG(score), 2)      AS avg_score,
       ROUND(STDDEV(score), 2)   AS stddev_score,
       ROUND(VARIANCE(score), 2) AS variance_score,
       MIN(score) AS min_score, MAX(score) AS max_score,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY score))::numeric, 2) AS median_score
FROM pilot_trainings
WHERE score IS NOT NULL
GROUP BY course_name
ORDER BY avg_score DESC;

-- 4.2 การจองรายเดือน + ยอดสะสม + เทียบเดือนก่อน + MODE ชั่วโมงอบรม + CORR ชั่วโมงกับคะแนน
WITH monthly AS (
  SELECT DATE_TRUNC('month', start_time)::date AS month_start, COUNT(*) AS bookings
  FROM bookings
  GROUP BY 1
)
SELECT month_start, bookings,
       SUM(bookings) OVER (ORDER BY month_start)            AS running_bookings,
       bookings - LAG(bookings) OVER (ORDER BY month_start) AS change_vs_prev,
       (SELECT MODE() WITHIN GROUP (ORDER BY training_hours) FROM pilot_trainings) AS mode_training_hours,
       (SELECT ROUND(CORR(training_hours, score)::numeric, 3) FROM pilot_trainings) AS corr_hours_score
FROM monthly
ORDER BY month_start;

-- ######## analysis_queries_maintenance.sql ########
-- =====================================================================
-- analysis_queries (ส่วนซ่อมบำรุงและคลังอะไหล่ - ภูพิงค์)
-- AIE313 Mini Project | PostgreSQL บน Supabase
--
-- 11 คำสั่ง แบ่งตาม 4 กลุ่มที่โจทย์กำหนด
--   กลุ่ม 1 Select Join Tables ........ 1.1  1.2
--   กลุ่ม 2 Aggregate Functions ........ 2.1  2.2  2.3
--   กลุ่ม 3 Grouping Functions ......... 3.1  3.2  3.3
--   กลุ่ม 4 Statistical / Mathematical . 4.1  4.2  4.3
--
-- เกณฑ์ที่ครอบคลุมแล้ว
--   INNER JOIN 3 ตารางขึ้นไป ........... 1.1 (4 ตาราง)
--   Aggregate + JOIN ................... 2.1, 2.2, 2.3
--   Aggregate + CASE WHEN .............. 2.2
--   COUNT(*), COUNT(DISTINCT), SUM, AVG, MIN, MAX ครบ ... 2.2
--   GROUP BY มากกว่า 1 คอลัมน์ ......... 3.1, 3.2
--   HAVING ............................. 3.2
--   ROLLUP / Window Function ........... 3.1 (ROLLUP), 3.3 (RANK), 4.3 (SUM/LAG OVER)
--   สถิติ ≥ 2 ชนิด ..................... 4.1 (STDDEV, PERCENTILE_CONT), 4.2 (VARIANCE, MODE, CORR)
--
-- วิธีรันใน Supabase SQL Editor: ลากคลุมทีละคำสั่ง (ถึงเครื่องหมาย ;) แล้วกด Run
-- =====================================================================


-- =====================================================================
-- กลุ่ม 1 : SELECT JOIN TABLES
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1.1 คำถามทางธุรกิจ: งานซ่อมล่าสุด 20 งาน ทำกับโดรนรุ่นไหน เป็นงานประเภทอะไร
--      ใครเป็นช่าง และค่าแรงเท่าไร
-- เทคนิค: INNER JOIN 4 ตาราง (records, drones, types, users)
-- ---------------------------------------------------------------------
SELECT
  r.record_id,
  d.model,
  d.serial_number,
  t.type_name,
  t.category,
  u.full_name AS mechanic_name,
  r.start_date,
  r.end_date,
  r.status,
  r.labor_cost
FROM maintenance_records r
INNER JOIN drones d            ON d.drone_id = r.drone_id
INNER JOIN maintenance_types t ON t.maint_type_id = r.maint_type_id
INNER JOIN users u             ON u.user_id = r.mechanic_id
ORDER BY r.start_date DESC, r.record_id DESC
LIMIT 20;


-- ---------------------------------------------------------------------
-- 1.2 คำถามทางธุรกิจ: โดรนเครื่องไหนมีค่าบำรุงรักษารวม (ค่าแรง + ค่าอะไหล่) สูงสุด 10 อันดับ
-- เทคนิค: JOIN, LEFT JOIN กับ Subquery (รวมค่าอะไหล่ต่อใบงานก่อน กันค่าแรงถูกนับซ้ำ),
--         SUM, GROUP BY, COALESCE
-- ---------------------------------------------------------------------
SELECT
  d.drone_id,
  d.model,
  COUNT(r.record_id)                                   AS jobs,
  SUM(r.labor_cost)                                    AS labor_total,
  COALESCE(SUM(pc.parts_cost), 0)                      AS parts_total,
  SUM(r.labor_cost) + COALESCE(SUM(pc.parts_cost), 0)  AS total_cost
FROM drones d
JOIN maintenance_records r ON r.drone_id = d.drone_id
LEFT JOIN (
  SELECT record_id, SUM(quantity * unit_cost) AS parts_cost
  FROM part_transactions
  WHERE txn_type = 'issue'
  GROUP BY record_id
) pc ON pc.record_id = r.record_id
WHERE r.status = 'completed'
GROUP BY d.drone_id, d.model
ORDER BY total_cost DESC
LIMIT 10;


-- =====================================================================
-- กลุ่ม 2 : AGGREGATE FUNCTIONS
-- =====================================================================

-- ---------------------------------------------------------------------
-- 2.1 คำถามทางธุรกิจ: ช่างแต่ละคนรับงานกี่งาน ใช้เวลาซ่อมเฉลี่ยกี่วัน และได้ค่าแรงรวมเท่าไร
-- เทคนิค: Aggregate ร่วมกับ JOIN (users), COUNT, AVG, SUM, GROUP BY
-- ---------------------------------------------------------------------
SELECT
  u.user_id,
  u.full_name                                  AS mechanic_name,
  COUNT(*)                                     AS jobs,
  ROUND(AVG(r.end_date - r.start_date), 2)     AS avg_repair_days,
  SUM(r.labor_cost)                            AS labor_total
FROM maintenance_records r
JOIN users u ON u.user_id = r.mechanic_id
WHERE r.status = 'completed'
GROUP BY u.user_id, u.full_name
ORDER BY jobs DESC, labor_total DESC;


-- ---------------------------------------------------------------------
-- 2.2 คำถามทางธุรกิจ: งานแต่ละประเภท (preventive / corrective / inspection) มีกี่งาน
--      เกี่ยวกับโดรนกี่เครื่อง แยกตามสถานะได้เท่าไร ช่วงเวลาไหน และค่าแรงเฉลี่ยเท่าไร
-- เทคนิค: Aggregate ร่วมกับ CASE WHEN และ JOIN
--         ใช้ครบ COUNT(*), COUNT(DISTINCT), SUM, AVG, MIN, MAX ในคำสั่งเดียว
-- ---------------------------------------------------------------------
SELECT
  t.category,
  COUNT(*)                                                        AS total_jobs,
  COUNT(DISTINCT r.drone_id)                                      AS drones_involved,
  SUM(CASE WHEN r.status = 'completed'   THEN 1 ELSE 0 END)       AS completed_jobs,
  SUM(CASE WHEN r.status = 'in_progress' THEN 1 ELSE 0 END)       AS in_progress_jobs,
  SUM(CASE WHEN r.status = 'scheduled'   THEN 1 ELSE 0 END)       AS scheduled_jobs,
  MIN(r.start_date)                                               AS first_job_date,
  MAX(r.start_date)                                               AS latest_job_date,
  ROUND(AVG(r.labor_cost), 2)                                     AS avg_labor_cost
FROM maintenance_records r
JOIN maintenance_types t ON t.maint_type_id = r.maint_type_id
GROUP BY t.category
ORDER BY total_jobs DESC;


-- ---------------------------------------------------------------------
-- 2.3 คำถามทางธุรกิจ: คลังอะไหล่แต่ละหมวดมีกี่รายการ สต๊อกกี่ชิ้น มูลค่าเท่าไร และถูกเบิกใช้ไปกี่ชิ้น
-- เทคนิค: LEFT JOIN กับ Subquery, COUNT, SUM, GROUP BY, COALESCE
-- ---------------------------------------------------------------------
SELECT
  p.category,
  COUNT(*)                                AS items,
  SUM(p.stock_qty)                        AS stock_units,
  SUM(p.stock_qty * p.unit_price)         AS stock_value,
  COALESCE(SUM(i.issued_qty), 0)          AS issued_units
FROM spare_parts p
LEFT JOIN (
  SELECT part_id, SUM(quantity) AS issued_qty
  FROM part_transactions
  WHERE txn_type = 'issue'
  GROUP BY part_id
) i ON i.part_id = p.part_id
GROUP BY p.category
ORDER BY stock_value DESC;


-- =====================================================================
-- กลุ่ม 3 : GROUPING FUNCTIONS
-- =====================================================================

-- ---------------------------------------------------------------------
-- 3.1 คำถามทางธุรกิจ: จำนวนงานซ่อมและค่าแรงแยกตามประเภทงานและสถานะ
--      พร้อมยอดรวมย่อยรายประเภทและยอดรวมทั้งหมด
-- เทคนิค: GROUP BY มากกว่า 1 คอลัมน์ + ROLLUP
-- ---------------------------------------------------------------------
SELECT
  COALESCE(t.category, 'ทุกประเภท')  AS category,
  COALESCE(r.status::text, 'รวม')    AS status,
  COUNT(*)                           AS jobs,
  SUM(r.labor_cost)                  AS labor_total
FROM maintenance_records r
JOIN maintenance_types t ON t.maint_type_id = r.maint_type_id
GROUP BY ROLLUP (t.category, r.status)
ORDER BY GROUPING(t.category), t.category, GROUPING(r.status), r.status;


-- ---------------------------------------------------------------------
-- 3.2 คำถามทางธุรกิจ: โดรนเครื่องไหนเข้าซ่อมเสร็จแล้วตั้งแต่ 2 ครั้งขึ้นไป
--      (เครื่องที่ควรพิจารณาปรับปรุงหรือเปลี่ยน)
-- เทคนิค: GROUP BY 2 คอลัมน์ + HAVING กรองหลังจัดกลุ่ม
-- ---------------------------------------------------------------------
SELECT
  d.drone_id,
  d.model,
  COUNT(*)            AS repair_times,
  SUM(r.labor_cost)   AS labor_total,
  MAX(r.end_date)     AS last_repair_end
FROM maintenance_records r
JOIN drones d ON d.drone_id = r.drone_id
WHERE r.status = 'completed'
GROUP BY d.drone_id, d.model
HAVING COUNT(*) >= 2
ORDER BY repair_times DESC, labor_total DESC;


-- ---------------------------------------------------------------------
-- 3.3 คำถามทางธุรกิจ: ซื้ออะไหล่จากซัพพลายเออร์เจ้าไหนมากที่สุด และเจ้าไหนยังไม่เคยซื้อเลย
-- เทคนิค: LEFT JOIN 2 ชั้น, COUNT DISTINCT, SUM, GROUP BY, Window Function RANK()
-- ---------------------------------------------------------------------
SELECT
  s.supplier_id,
  s.supplier_name,
  COUNT(DISTINCT p.part_id)                          AS part_items,
  COALESCE(SUM(t.quantity * t.unit_cost), 0)         AS purchase_value,
  RANK() OVER (ORDER BY COALESCE(SUM(t.quantity * t.unit_cost), 0) DESC) AS spend_rank
FROM suppliers s
LEFT JOIN spare_parts p        ON p.supplier_id = s.supplier_id
LEFT JOIN part_transactions t  ON t.part_id = p.part_id
                              AND t.txn_type = 'receive'
GROUP BY s.supplier_id, s.supplier_name
ORDER BY spend_rank, s.supplier_id;


-- =====================================================================
-- กลุ่ม 4 : STATISTICAL AND MATHEMATICAL FUNCTIONS
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4.1 คำถามทางธุรกิจ: งานแต่ละประเภทใช้เวลาซ่อมเฉลี่ยกี่วัน แกว่งแค่ไหน และมัธยฐานเท่าไร
-- เทคนิค: AVG, STDDEV, MIN, MAX, PERCENTILE_CONT (มัธยฐาน)
-- ---------------------------------------------------------------------
SELECT
  t.category,
  COUNT(*)                                                        AS jobs,
  ROUND(AVG(r.end_date - r.start_date), 2)                        AS avg_days,
  ROUND(STDDEV(r.end_date - r.start_date), 2)                     AS stddev_days,
  MIN(r.end_date - r.start_date)                                  AS min_days,
  MAX(r.end_date - r.start_date)                                  AS max_days,
  ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP
         (ORDER BY (r.end_date - r.start_date)))::numeric, 2)     AS median_days
FROM maintenance_records r
JOIN maintenance_types t ON t.maint_type_id = r.maint_type_id
WHERE r.status = 'completed'
GROUP BY t.category
ORDER BY avg_days DESC;


-- ---------------------------------------------------------------------
-- 4.2 คำถามทางธุรกิจ: ระยะเวลาซ่อมโดยรวมกระจายตัวแค่ไหน ใช้เวลากี่วันบ่อยที่สุด
--      และค่าแรงจริงสัมพันธ์กับค่าซ่อมประเมินของประเภทงานมากน้อยแค่ไหน
-- เทคนิค: VARIANCE, MODE() WITHIN GROUP, CORR (สัมประสิทธิ์สหสัมพันธ์), ROUND
-- ---------------------------------------------------------------------
SELECT
  COUNT(*)                                                         AS jobs,
  ROUND(VARIANCE(r.end_date - r.start_date)::numeric, 2)           AS variance_days,
  MODE() WITHIN GROUP (ORDER BY (r.end_date - r.start_date))       AS mode_days,
  ROUND(CORR(t.est_cost, r.labor_cost)::numeric, 3)                AS corr_est_cost_vs_labor
FROM maintenance_records r
JOIN maintenance_types t ON t.maint_type_id = r.maint_type_id
WHERE r.status = 'completed';


-- ---------------------------------------------------------------------
-- 4.3 คำถามทางธุรกิจ: แต่ละเดือนมีงานซ่อมกี่งาน ค่าแรงเท่าไร สะสมถึงตอนนี้เท่าไร
--      และเปลี่ยนแปลงจากเดือนก่อนกี่บาท (กี่เปอร์เซ็นต์)
-- เทคนิค: CTE, DATE_TRUNC, Window Function (SUM OVER = ยอดสะสม, LAG = เทียบเดือนก่อน), ROUND
-- ---------------------------------------------------------------------
WITH monthly AS (
  SELECT
    DATE_TRUNC('month', r.start_date)::date AS month_start,
    COUNT(*)                                AS jobs,
    SUM(r.labor_cost)                       AS labor_cost
  FROM maintenance_records r
  WHERE r.status = 'completed'
  GROUP BY DATE_TRUNC('month', r.start_date)::date
)
SELECT
  month_start,
  jobs,
  labor_cost,
  SUM(labor_cost) OVER (ORDER BY month_start)                          AS running_labor,
  labor_cost - LAG(labor_cost) OVER (ORDER BY month_start)             AS change_vs_prev,
  ROUND(100.0 * (labor_cost - LAG(labor_cost) OVER (ORDER BY month_start))
        / NULLIF(LAG(labor_cost) OVER (ORDER BY month_start), 0), 1)   AS change_pct
FROM monthly
ORDER BY month_start;
