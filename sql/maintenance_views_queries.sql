-- =====================================================================
-- ส่วนที่ 3: Maintenance & Inventory System  (ภูพิงค์)
-- Views 2 ตัว + SQL วิเคราะห์ 6 คำสั่ง
--
-- วิธีรันใน Supabase SQL Editor:
--   * ส่วน VIEW (ข้อ A1, A2) รันได้ทีละบล็อก หรือทั้งหมดก็ได้
--   * ส่วน QUERY (Q1-Q6) ให้ "ลากคลุมเฉพาะบล็อกที่ต้องการ" แล้วกด Run
--     (ถ้ากด Run ทั้งไฟล์ จะเห็นผลเฉพาะคำสั่งสุดท้ายเท่านั้น)
-- =====================================================================


-- =====================================================================
-- PART A : VIEWS
-- =====================================================================

-- ---------------------------------------------------------------------
-- A1. v_overdue_maintenance : งานตรวจ/ซ่อมที่เลยกำหนดแล้วแต่ยังไม่ทำ
-- ตอบคำถาม: โดรนเครื่องไหนค้างตรวจกี่วัน ควรจัดการก่อน
-- เทคนิค: JOIN 3 ตาราง + WHERE + คำนวณส่วนต่างวันที่
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_overdue_maintenance AS
SELECT
  s.schedule_id,
  d.drone_id,
  d.model,
  d.serial_number,
  t.type_name,
  t.category,
  s.due_date,
  (CURRENT_DATE - s.due_date) AS days_overdue
FROM maintenance_schedules s
JOIN drones d            ON d.drone_id = s.drone_id
JOIN maintenance_types t ON t.maint_type_id = s.maint_type_id
WHERE s.is_done = false
  AND s.due_date < CURRENT_DATE;

-- ทดสอบ view
SELECT * FROM v_overdue_maintenance ORDER BY days_overdue DESC;


-- ---------------------------------------------------------------------
-- A2. v_low_stock_parts : อะไหล่ที่สต๊อกต่ำกว่าหรือเท่ากับจุดสั่งซื้อซ้ำ
-- ตอบคำถาม: ต้องสั่งอะไหล่อะไรเพิ่ม จากใคร ขาดอยู่กี่ชิ้น
-- เทคนิค: JOIN + WHERE เทียบสองคอลัมน์ + คำนวณจำนวนที่ขาด
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_low_stock_parts AS
SELECT
  p.part_id,
  p.part_code,
  p.part_name,
  p.category,
  p.stock_qty,
  p.reorder_level,
  (p.reorder_level - p.stock_qty) AS shortage,
  p.unit_price,
  s.supplier_name,
  s.phone AS supplier_phone
FROM spare_parts p
JOIN suppliers s ON s.supplier_id = p.supplier_id
WHERE p.stock_qty <= p.reorder_level;

-- ทดสอบ view
SELECT * FROM v_low_stock_parts ORDER BY shortage DESC, part_id;


-- =====================================================================
-- PART B : SQL วิเคราะห์ 6 คำสั่ง
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q1. ค่าบำรุงรักษารวมต่อโดรน (ค่าแรง + ค่าอะไหล่) 10 อันดับแรก
-- ตอบคำถาม: โดรนเครื่องไหนใช้เงินซ่อมสูงสุด
-- เทคนิค: JOIN หลายตาราง, Subquery, LEFT JOIN, SUM, GROUP BY, COALESCE
-- (ใช้ subquery รวมค่าอะไหล่ต่อใบงานก่อน เพื่อไม่ให้ค่าแรงถูกนับซ้ำ)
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


-- ---------------------------------------------------------------------
-- Q2. ภาระงานของช่างแต่ละคน
-- ตอบคำถาม: ช่างแต่ละคนซ่อมกี่งาน ใช้เวลาเฉลี่ยกี่วัน ค่าแรงรวมเท่าไร
-- เทคนิค: JOIN กับ users, COUNT, AVG, SUM, GROUP BY, ROUND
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
-- Q3. สถิติระยะเวลาซ่อมแยกตามประเภทงาน (preventive/corrective/inspection)
-- ตอบคำถาม: งานประเภทไหนใช้เวลานานและแกว่งมากที่สุด
-- เทคนิค: JOIN, ฟังก์ชันทางสถิติ AVG / STDDEV / MIN / MAX / PERCENTILE_CONT (มัธยฐาน)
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
-- Q4. จัดอันดับซัพพลายเออร์ตามมูลค่าการสั่งซื้อ (รวมซัพพลายเออร์ที่ยังไม่เคยซื้อ)
-- ตอบคำถาม: ซื้ออะไหล่จากเจ้าไหนมากที่สุด เจ้าไหนไม่เคยซื้อเลย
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


-- ---------------------------------------------------------------------
-- Q5. สรุปคลังอะไหล่ตามหมวด (จำนวนรายการ สต๊อกคงเหลือ มูลค่า และที่เบิกใช้ไป)
-- ตอบคำถาม: หมวดไหนมีมูลค่าสต๊อกสูงสุด หมวดไหนถูกเบิกใช้มากที่สุด
-- เทคนิค: LEFT JOIN subquery, SUM, COUNT, GROUP BY, COALESCE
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


-- ---------------------------------------------------------------------
-- Q6. แนวโน้มงานซ่อมรายเดือน พร้อมค่าแรงสะสม
-- ตอบคำถาม: แต่ละเดือนมีงานซ่อมกี่งาน ค่าแรงเท่าไร และสะสมถึงตอนนี้เท่าไร
-- เทคนิค: DATE_TRUNC, GROUP BY, SUM, Window Function (running total)
-- ---------------------------------------------------------------------
SELECT
  DATE_TRUNC('month', r.start_date)::date                    AS month_start,
  COUNT(*)                                                   AS jobs,
  SUM(r.labor_cost)                                          AS labor_cost,
  SUM(SUM(r.labor_cost)) OVER (ORDER BY DATE_TRUNC('month', r.start_date)) AS running_labor
FROM maintenance_records r
WHERE r.status = 'completed'
GROUP BY DATE_TRUNC('month', r.start_date)
ORDER BY month_start;
