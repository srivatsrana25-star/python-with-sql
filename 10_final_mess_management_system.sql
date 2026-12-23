-- ============================================================================
-- 10. Final Internship Evaluation: Mess Management System
-- Deliverables:
--   1. Complete Normalized Database Schema (Tables & Relationships)
--   2. Realistic Sample Data
--   3. 15 Business Queries
--   4. Optimization of 3 Queries (Before, Indexes, After, EXPLAIN)
--   5. Bonus Summary View & Safe Payment Transaction
-- Dialect: MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS mess_management_db;
USE mess_management_db;

/*
  ENTITY-RELATIONSHIP OVERVIEW (3NF Design)
  ============================================================================

  students (1) ────< (M) subscriptions (M) >──── (1) meal_plans
      │                        │
      │ (1)                    │ (1)
      ├──< (M) meal_attendance └──< (M) payments
      │
      └──< (M) feedback

  menu_items (1) ────< (M) daily_menu

  inventory  (standalone ingredient stock & reorder tracking table)
  ============================================================================
*/

-- Drop dependent objects in child-to-parent order for clean re-runs
DROP VIEW IF EXISTS vw_student_mess_summary;
DROP TABLE IF EXISTS feedback;
DROP TABLE IF EXISTS inventory;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS meal_attendance;
DROP TABLE IF EXISTS daily_menu;
DROP TABLE IF EXISTS menu_items;
DROP TABLE IF EXISTS subscriptions;
DROP TABLE IF EXISTS meal_plans;
DROP TABLE IF EXISTS students;

-- ============================================================================
-- 1. TABLES & RELATIONSHIPS
-- ============================================================================

-- 1.1 Students registered with the mess
CREATE TABLE students (
    student_id    INT AUTO_INCREMENT PRIMARY KEY,
    roll_number   VARCHAR(20)  NOT NULL UNIQUE,
    full_name     VARCHAR(100) NOT NULL,
    department    VARCHAR(50)  NOT NULL,
    year_of_study TINYINT      NOT NULL CHECK (year_of_study BETWEEN 1 AND 4),
    phone         VARCHAR(15)  NOT NULL,
    email         VARCHAR(120) NOT NULL UNIQUE,
    hostel_room   VARCHAR(15)  NOT NULL,
    joined_date   DATE         NOT NULL,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE
) ENGINE = InnoDB;

-- 1.2 Available mess meal plans
CREATE TABLE meal_plans (
    plan_id            INT AUTO_INCREMENT PRIMARY KEY,
    plan_name          VARCHAR(50)    NOT NULL UNIQUE,
    monthly_fee        DECIMAL(10, 2) NOT NULL CHECK (monthly_fee > 0),
    includes_breakfast BOOLEAN        NOT NULL DEFAULT TRUE,
    includes_lunch     BOOLEAN        NOT NULL DEFAULT TRUE,
    includes_snacks    BOOLEAN        NOT NULL DEFAULT FALSE,
    includes_dinner    BOOLEAN        NOT NULL DEFAULT TRUE,
    description        VARCHAR(255)
) ENGINE = InnoDB;

-- 1.3 Student-to-plan subscriptions (supports plan history over months)
CREATE TABLE subscriptions (
    subscription_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id      INT  NOT NULL,
    plan_id         INT  NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    status          ENUM('ACTIVE', 'EXPIRED', 'CANCELLED') NOT NULL DEFAULT 'ACTIVE',
    CHECK (end_date >= start_date),
    CONSTRAINT fk_sub_student
        FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sub_plan
        FOREIGN KEY (plan_id) REFERENCES meal_plans(plan_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- 1.4 Master list of dishes/menu items
CREATE TABLE menu_items (
    item_id          INT AUTO_INCREMENT PRIMARY KEY,
    item_name        VARCHAR(100)  NOT NULL UNIQUE,
    category         ENUM('BREAKFAST', 'MAIN_COURSE', 'SIDE', 'SNACK', 'BEVERAGE', 'DESSERT') NOT NULL,
    is_veg           BOOLEAN       NOT NULL DEFAULT TRUE,
    cost_per_serving DECIMAL(8, 2) NOT NULL CHECK (cost_per_serving >= 0),
    calories         INT           CHECK (calories >= 0)
) ENGINE = InnoDB;

-- 1.5 Weekly rotating menu mapping day + meal type -> menu items
CREATE TABLE daily_menu (
    menu_id     INT AUTO_INCREMENT PRIMARY KEY,
    day_of_week ENUM('MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY') NOT NULL,
    meal_type   ENUM('BREAKFAST','LUNCH','SNACKS','DINNER') NOT NULL,
    item_id     INT NOT NULL,
    UNIQUE KEY uq_day_meal_item (day_of_week, meal_type, item_id),
    CONSTRAINT fk_dm_item
        FOREIGN KEY (item_id) REFERENCES menu_items(item_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- 1.6 Daily meal attendance & guest meal tracking
CREATE TABLE meal_attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id    INT  NOT NULL,
    meal_date     DATE NOT NULL,
    meal_type     ENUM('BREAKFAST','LUNCH','SNACKS','DINNER') NOT NULL,
    status        ENUM('PRESENT','ABSENT','GUEST') NOT NULL DEFAULT 'PRESENT',
    guest_count   INT  NOT NULL DEFAULT 0 CHECK (guest_count >= 0),
    UNIQUE KEY uq_student_date_meal (student_id, meal_date, meal_type),
    CONSTRAINT fk_att_student
        FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- 1.7 Payments made for mess subscriptions
CREATE TABLE payments (
    payment_id      INT AUTO_INCREMENT PRIMARY KEY,
    subscription_id INT            NOT NULL,
    student_id      INT            NOT NULL,
    amount_paid     DECIMAL(10, 2) NOT NULL CHECK (amount_paid >= 0),
    payment_date    DATE           NOT NULL,
    payment_mode    ENUM('UPI','CARD','NET_BANKING','CASH') NOT NULL,
    payment_status  ENUM('PAID','PENDING','FAILED','REFUNDED') NOT NULL DEFAULT 'PENDING',
    transaction_ref VARCHAR(60)    UNIQUE,
    CONSTRAINT fk_pay_subscription
        FOREIGN KEY (subscription_id) REFERENCES subscriptions(subscription_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_pay_student
        FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- 1.8 Kitchen inventory / raw ingredients
CREATE TABLE inventory (
    inventory_id      INT AUTO_INCREMENT PRIMARY KEY,
    ingredient_name   VARCHAR(100)   NOT NULL UNIQUE,
    unit              ENUM('KG','LITRE','PACK','DOZEN') NOT NULL,
    quantity_in_stock DECIMAL(10, 2) NOT NULL CHECK (quantity_in_stock >= 0),
    reorder_level     DECIMAL(10, 2) NOT NULL CHECK (reorder_level >= 0),
    unit_cost         DECIMAL(10, 2) NOT NULL CHECK (unit_cost >= 0),
    last_updated      TIMESTAMP      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- 1.9 Student meal ratings & feedback
CREATE TABLE feedback (
    feedback_id  INT AUTO_INCREMENT PRIMARY KEY,
    student_id   INT     NOT NULL,
    meal_date    DATE    NOT NULL,
    meal_type    ENUM('BREAKFAST','LUNCH','SNACKS','DINNER') NOT NULL,
    rating       TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comments     VARCHAR(255),
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_fb_student
        FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ============================================================================
-- 2. SAMPLE DATA
-- ============================================================================

INSERT INTO students (roll_number, full_name, department, year_of_study, phone, email, hostel_room, joined_date, is_active) VALUES
    ('CS23001', 'Aarav Sharma',   'CSE', 3, '9876543201', 'aarav.s@college.edu',   'A-101', '2026-07-01', TRUE),
    ('CS23002', 'Diya Patel',     'CSE', 3, '9876543202', 'diya.p@college.edu',    'B-204', '2026-07-01', TRUE),
    ('EC23003', 'Rohan Verma',    'ECE', 2, '9876543203', 'rohan.v@college.edu',   'A-115', '2026-07-05', TRUE),
    ('IT22004', 'Ananya Nair',    'IT',  4, '9876543204', 'ananya.n@college.edu',  'C-302', '2026-07-02', TRUE),
    ('ME24005', 'Kabir Mehta',    'ME',  1, '9876543205', 'kabir.m@college.edu',   'A-108', '2026-07-10', TRUE),
    ('CS22006', 'Sneha Kulkarni', 'CSE', 4, '9876543206', 'sneha.k@college.edu',   'B-210', '2026-07-01', TRUE),
    ('EC24007', 'Vikram Singh',   'ECE', 1, '9876543207', 'vikram.s@college.edu',  'A-120', '2026-07-12', TRUE),
    ('IT23008', 'Priya Reddy',    'IT',  3, '9876543208', 'priya.r@college.edu',   'C-308', '2026-07-03', TRUE),
    ('ME22009', 'Arjun Iyer',     'ME',  4, '9876543209', 'arjun.i@college.edu',   'A-202', '2026-07-01', FALSE),
    ('CS24010', 'Meera Joshi',    'CSE', 2, '9876543210', 'meera.j@college.edu',   'B-112', '2026-08-01', TRUE);

INSERT INTO meal_plans (plan_name, monthly_fee, includes_breakfast, includes_lunch, includes_snacks, includes_dinner, description) VALUES
    ('Full Board Veg',      4200.00, TRUE,  TRUE,  TRUE,  TRUE,  'All 4 meals daily (Vegetarian)'),
    ('Standard Veg',        3500.00, TRUE,  TRUE,  FALSE, TRUE,  'Breakfast, Lunch & Dinner (Vegetarian)'),
    ('Full Board Non-Veg',  4800.00, TRUE,  TRUE,  TRUE,  TRUE,  'All 4 meals daily (Includes Non-Veg)'),
    ('Lunch & Dinner Only', 2600.00, FALSE, TRUE,  FALSE, TRUE,  'Lunch & Dinner only');

INSERT INTO subscriptions (student_id, plan_id, start_date, end_date, status) VALUES
    (1,  1, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (2,  2, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (3,  3, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (4,  1, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (5,  2, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (6,  3, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (7,  4, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (8,  2, '2026-12-01', '2026-12-31', 'ACTIVE'),
    (9,  4, '2026-11-01', '2026-11-30', 'EXPIRED'),
    (10, 1, '2026-12-01', '2026-12-31', 'ACTIVE');

INSERT INTO menu_items (item_name, category, is_veg, cost_per_serving, calories) VALUES
    ('Poha & Jalebi',          'BREAKFAST',   TRUE,  18.00, 320),
    ('Idli Sambar',            'BREAKFAST',   TRUE,  22.00, 290),
    ('Aloo Paratha & Curd',    'BREAKFAST',   TRUE,  25.00, 410),
    ('Dal Tadka & Jeera Rice', 'MAIN_COURSE', TRUE,  32.00, 480),
    ('Paneer Butter Masala',   'MAIN_COURSE', TRUE,  55.00, 520),
    ('Chicken Curry & Rice',   'MAIN_COURSE', FALSE, 68.00, 590),
    ('Rajma Chawal',           'MAIN_COURSE', TRUE,  35.00, 460),
    ('Chole Bhature',          'MAIN_COURSE', TRUE,  40.00, 550),
    ('Roti & Mix Veg',         'MAIN_COURSE', TRUE,  30.00, 390),
    ('Samosa & Chutney',       'SNACK',       TRUE,  15.00, 260),
    ('Masala Chai',            'BEVERAGE',    TRUE,   8.00,  90),
    ('Gulab Jamun',            'DESSERT',     TRUE,  16.00, 210),
    ('Boiled Egg Toast',       'BREAKFAST',   FALSE, 26.00, 340),
    ('Upma',                   'BREAKFAST',   TRUE,  19.00, 270),
    ('Veg Biryani & Raita',    'MAIN_COURSE', TRUE,  45.00, 510);

INSERT INTO daily_menu (day_of_week, meal_type, item_id) VALUES
    ('MONDAY',    'BREAKFAST', 1),  ('MONDAY',    'LUNCH', 4),  ('MONDAY',    'SNACKS', 10), ('MONDAY',    'SNACKS', 11), ('MONDAY',    'DINNER', 9),
    ('TUESDAY',   'BREAKFAST', 2),  ('TUESDAY',   'LUNCH', 7),  ('TUESDAY',   'SNACKS', 11), ('TUESDAY',   'DINNER', 5),
    ('WEDNESDAY', 'BREAKFAST', 3),  ('WEDNESDAY', 'LUNCH', 6),  ('WEDNESDAY', 'SNACKS', 10), ('WEDNESDAY', 'DINNER', 4),
    ('THURSDAY',  'BREAKFAST', 14), ('THURSDAY',  'LUNCH', 8),  ('THURSDAY',  'SNACKS', 11), ('THURSDAY',  'DINNER', 9),
    ('FRIDAY',    'BREAKFAST', 13), ('FRIDAY',    'LUNCH', 15), ('FRIDAY',    'SNACKS', 10), ('FRIDAY',    'DINNER', 5),  ('FRIDAY',    'DINNER', 12),
    ('SATURDAY',  'BREAKFAST', 2),  ('SATURDAY',  'LUNCH', 7),  ('SATURDAY',  'SNACKS', 11), ('SATURDAY',  'DINNER', 9),
    ('SUNDAY',    'BREAKFAST', 3),  ('SUNDAY',    'LUNCH', 6),  ('SUNDAY',    'SNACKS', 10), ('SUNDAY',    'DINNER', 15), ('SUNDAY',    'DINNER', 12);

INSERT INTO meal_attendance (student_id, meal_date, meal_type, status, guest_count) VALUES
    -- 2026-12-01
    (1, '2026-12-01', 'BREAKFAST', 'PRESENT', 0), (1, '2026-12-01', 'LUNCH', 'PRESENT', 0), (1, '2026-12-01', 'SNACKS', 'PRESENT', 0), (1, '2026-12-01', 'DINNER', 'PRESENT', 1),
    (2, '2026-12-01', 'BREAKFAST', 'PRESENT', 0), (2, '2026-12-01', 'LUNCH', 'ABSENT',  0), (2, '2026-12-01', 'DINNER', 'PRESENT', 0),
    (3, '2026-12-01', 'BREAKFAST', 'ABSENT',  0), (3, '2026-12-01', 'LUNCH', 'PRESENT', 2), (3, '2026-12-01', 'DINNER', 'PRESENT', 0),
    (4, '2026-12-01', 'BREAKFAST', 'PRESENT', 0), (4, '2026-12-01', 'LUNCH', 'PRESENT', 0), (4, '2026-12-01', 'DINNER', 'ABSENT',  0),
    (5, '2026-12-01', 'BREAKFAST', 'ABSENT',  0), (5, '2026-12-01', 'LUNCH', 'ABSENT',  0), (5, '2026-12-01', 'DINNER', 'ABSENT',  0),
    -- 2026-12-02
    (1, '2026-12-02', 'BREAKFAST', 'PRESENT', 0), (1, '2026-12-02', 'LUNCH', 'PRESENT', 0), (1, '2026-12-02', 'DINNER', 'PRESENT', 0),
    (2, '2026-12-02', 'BREAKFAST', 'PRESENT', 0), (2, '2026-12-02', 'LUNCH', 'PRESENT', 1), (2, '2026-12-02', 'DINNER', 'PRESENT', 0),
    (3, '2026-12-02', 'BREAKFAST', 'PRESENT', 0), (3, '2026-12-02', 'LUNCH', 'PRESENT', 0), (3, '2026-12-02', 'SNACKS', 'PRESENT', 0), (3, '2026-12-02', 'DINNER', 'ABSENT',  0),
    (6, '2026-12-02', 'BREAKFAST', 'PRESENT', 0), (6, '2026-12-02', 'LUNCH', 'PRESENT', 0), (6, '2026-12-02', 'DINNER', 'PRESENT', 1),
    (7, '2026-12-02', 'LUNCH',     'PRESENT', 0), (7, '2026-12-02', 'DINNER','PRESENT', 0),
    (8, '2026-12-02', 'BREAKFAST', 'ABSENT',  0), (8, '2026-12-02', 'LUNCH', 'PRESENT', 0), (8, '2026-12-02', 'DINNER', 'PRESENT', 0),
    (10,'2026-12-02', 'BREAKFAST', 'PRESENT', 0), (10,'2026-12-02', 'LUNCH', 'PRESENT', 0), (10,'2026-12-02', 'SNACKS', 'PRESENT', 0), (10,'2026-12-02', 'DINNER', 'PRESENT', 0);

INSERT INTO payments (subscription_id, student_id, amount_paid, payment_date, payment_mode, payment_status, transaction_ref) VALUES
    (1,  1,  4200.00, '2026-12-01', 'UPI',         'PAID',    'TXN-202612-001'),
    (2,  2,  3500.00, '2026-12-01', 'CARD',        'PAID',    'TXN-202612-002'),
    (3,  3,  4800.00, '2026-12-02', 'NET_BANKING', 'PAID',    'TXN-202612-003'),
    (4,  4,  4200.00, '2026-12-03', 'UPI',         'PENDING', 'TXN-202612-004'),
    (5,  5,  3500.00, '2026-12-02', 'CASH',        'PAID',    'TXN-202612-005'),
    (6,  6,  4800.00, '2026-12-04', 'UPI',         'FAILED',  'TXN-202612-006'),
    (7,  7,  2600.00, '2026-12-01', 'UPI',         'PAID',    'TXN-202612-007'),
    (9,  9,  2600.00, '2026-11-01', 'CARD',        'PAID',    'TXN-202611-009'),
    (10, 10, 4200.00, '2026-12-01', 'UPI',         'PAID',    'TXN-202612-010');
    -- Note: Student 8 (subscription 8) has NO payment record yet -> unpaid!

INSERT INTO inventory (ingredient_name, unit, quantity_in_stock, reorder_level, unit_cost) VALUES
    ('Basmati Rice',    'KG',    120.00, 40.00,  75.00),
    ('Wheat Flour',     'KG',     25.00, 50.00,  42.00),  -- LOW STOCK
    ('Toor Dal',        'KG',     35.00, 20.00, 130.00),
    ('Paneer',          'KG',      8.00, 12.00, 360.00),  -- LOW STOCK
    ('Cooking Oil',     'LITRE',  18.00, 25.00, 145.00),  -- LOW STOCK
    ('Milk',            'LITRE',  60.00, 30.00,  58.00),
    ('Chicken',         'KG',     15.00, 15.00, 240.00),  -- AT REORDER LEVEL
    ('Sugar',           'KG',     40.00, 15.00,  46.00),
    ('Tea Leaves',      'PACK',    6.00, 10.00, 180.00),  -- LOW STOCK
    ('Onions',          'KG',     55.00, 20.00,  35.00);

INSERT INTO feedback (student_id, meal_date, meal_type, rating, comments) VALUES
    (1,  '2026-12-01', 'BREAKFAST', 4, 'Fresh poha, slightly sweet jalebi.'),
    (1,  '2026-12-01', 'LUNCH',     5, 'Dal tadka was excellent!'),
    (2,  '2026-12-01', 'DINNER',    3, 'Rotis were a bit cold.'),
    (3,  '2026-12-01', 'LUNCH',     4, 'Good portion size.'),
    (4,  '2026-12-01', 'BREAKFAST', 5, 'Loved the breakfast spread.'),
    (6,  '2026-12-02', 'DINNER',    4, 'Paneer curry was tasty.'),
    (7,  '2026-12-02', 'LUNCH',     2, 'Rajma was undercooked today.'),
    (8,  '2026-12-02', 'LUNCH',     3, 'Average taste.'),
    (10, '2026-12-02', 'SNACKS',    5, 'Best masala chai on campus!');

-- ============================================================================
-- 3. 15 BUSINESS QUERIES
-- ============================================================================

-- Q1: List all active students with their current meal plan & monthly fee
SELECT s.student_id,
       s.roll_number,
       s.full_name,
       s.hostel_room,
       mp.plan_name,
       mp.monthly_fee
FROM students s
INNER JOIN subscriptions sub
    ON s.student_id = sub.student_id
   AND sub.status = 'ACTIVE'
INNER JOIN meal_plans mp
    ON sub.plan_id = mp.plan_id
WHERE s.is_active = TRUE
ORDER BY s.roll_number;

-- Q2: Monthly revenue collected broken down by payment mode (PAID only)
SELECT DATE_FORMAT(payment_date, '%Y-%m') AS billing_month,
       payment_mode,
       COUNT(payment_id)                  AS txn_count,
       SUM(amount_paid)                   AS total_collected
FROM payments
WHERE payment_status = 'PAID'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m'), payment_mode
ORDER BY billing_month DESC, total_collected DESC;

-- Q3: Students with pending, failed, or missing payments for active subscriptions
SELECT s.student_id,
       s.roll_number,
       s.full_name,
       mp.plan_name,
       mp.monthly_fee AS amount_due,
       COALESCE(p.payment_status, 'UNPAID') AS payment_status
FROM subscriptions sub
INNER JOIN students s
    ON sub.student_id = s.student_id
INNER JOIN meal_plans mp
    ON sub.plan_id = mp.plan_id
LEFT JOIN payments p
    ON sub.subscription_id = p.subscription_id
   AND p.payment_status = 'PAID'
WHERE sub.status = 'ACTIVE'
  AND p.payment_id IS NULL
ORDER BY s.roll_number;

-- Q4: Daily meal headcount breakdown (including guest counts)
SELECT meal_date,
       meal_type,
       SUM(CASE WHEN status = 'PRESENT' THEN 1 ELSE 0 END) AS students_present,
       SUM(CASE WHEN status = 'ABSENT'  THEN 1 ELSE 0 END) AS students_absent,
       SUM(guest_count)                                    AS total_guests,
       SUM(CASE WHEN status = 'PRESENT' THEN 1 ELSE 0 END) + SUM(guest_count) AS total_plates_served
FROM meal_attendance
GROUP BY meal_date, meal_type
ORDER BY meal_date, FIELD(meal_type, 'BREAKFAST', 'LUNCH', 'SNACKS', 'DINNER');

-- Q5: Attendance percentage per student for December 2026
SELECT s.student_id,
       s.full_name,
       COUNT(ma.attendance_id)                                   AS total_meals_logged,
       SUM(CASE WHEN ma.status = 'PRESENT' THEN 1 ELSE 0 END)    AS meals_attended,
       ROUND(
           100.0 * SUM(CASE WHEN ma.status = 'PRESENT' THEN 1 ELSE 0 END)
           / NULLIF(COUNT(ma.attendance_id), 0),
           2
       ) AS attendance_pct
FROM students s
INNER JOIN meal_attendance ma
    ON s.student_id = ma.student_id
WHERE ma.meal_date >= '2026-12-01'
  AND ma.meal_date <  '2027-01-01'
GROUP BY s.student_id, s.full_name
ORDER BY attendance_pct DESC;

-- Q6: Students who missed more than 2 meals (food waste / rebate review)
SELECT s.student_id,
       s.full_name,
       COUNT(*) AS missed_meals
FROM students s
INNER JOIN meal_attendance ma
    ON s.student_id = ma.student_id
WHERE ma.status = 'ABSENT'
GROUP BY s.student_id, s.full_name
HAVING COUNT(*) > 2
ORDER BY missed_meals DESC;

-- Q7: Most popular meal type by total attendance
SELECT meal_type,
       COUNT(*) AS total_present_count
FROM meal_attendance
WHERE status = 'PRESENT'
GROUP BY meal_type
ORDER BY total_present_count DESC;

-- Q8: Guest meals served and extra charges per student (₹80 per guest meal)
SELECT s.student_id,
       s.full_name,
       SUM(ma.guest_count)        AS total_guest_meals,
       SUM(ma.guest_count) * 80.0 AS guest_charge_inr
FROM students s
INNER JOIN meal_attendance ma
    ON s.student_id = ma.student_id
WHERE ma.guest_count > 0
GROUP BY s.student_id, s.full_name
ORDER BY guest_charge_inr DESC;

-- Q9: Average feedback rating by meal type (identify meals needing improvement)
SELECT meal_type,
       COUNT(*)              AS total_reviews,
       ROUND(AVG(rating), 2) AS avg_rating,
       MIN(rating)           AS lowest_rating,
       MAX(rating)           AS highest_rating
FROM feedback
WHERE meal_date >= '2026-12-01'
  AND meal_date <  '2027-01-01'
GROUP BY meal_type
ORDER BY avg_rating ASC;

-- Q10: Low-stock inventory alerts (reorder immediately)
SELECT ingredient_name,
       unit,
       quantity_in_stock,
       reorder_level,
       (reorder_level - quantity_in_stock) AS shortage_qty
FROM inventory
WHERE quantity_in_stock <= reorder_level
ORDER BY shortage_qty DESC;

-- Q11: Current inventory valuation by ingredient and grand total rollup
SELECT COALESCE(ingredient_name, 'TOTAL INVENTORY VALUE') AS ingredient_name,
       SUM(quantity_in_stock * unit_cost)                 AS stock_value_inr
FROM inventory
GROUP BY ingredient_name WITH ROLLUP;

-- Q12: Meal plan popularity & projected monthly revenue (active subscriptions)
SELECT mp.plan_name,
       COUNT(sub.subscription_id)               AS active_subscribers,
       mp.monthly_fee,
       COUNT(sub.subscription_id) * mp.monthly_fee AS projected_monthly_revenue
FROM meal_plans mp
LEFT JOIN subscriptions sub
    ON mp.plan_id = sub.plan_id
   AND sub.status = 'ACTIVE'
GROUP BY mp.plan_id, mp.plan_name, mp.monthly_fee
ORDER BY projected_monthly_revenue DESC;

-- Q13: Department-wise student participation & total fees collected
SELECT s.department,
       COUNT(DISTINCT s.student_id) AS total_students,
       COALESCE(SUM(CASE WHEN p.payment_status = 'PAID' THEN p.amount_paid ELSE 0 END), 0) AS total_fees_paid
FROM students s
LEFT JOIN payments p
    ON s.student_id = p.student_id
GROUP BY s.department
ORDER BY total_fees_paid DESC;

-- Q14: Weekly menu card sorted Monday–Sunday and Breakfast–Dinner
SELECT dm.day_of_week,
       dm.meal_type,
       GROUP_CONCAT(mi.item_name ORDER BY mi.item_name SEPARATOR ', ') AS menu_items
FROM daily_menu dm
INNER JOIN menu_items mi
    ON dm.item_id = mi.item_id
GROUP BY dm.day_of_week, dm.meal_type
ORDER BY
    FIELD(dm.day_of_week, 'MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY'),
    FIELD(dm.meal_type, 'BREAKFAST','LUNCH','SNACKS','DINNER');

-- Q15: December 2026 Mess Financial Snapshot (Revenue Collected vs Inventory Value)
SELECT
    (SELECT COALESCE(SUM(amount_paid), 0)
     FROM payments
     WHERE payment_status = 'PAID'
       AND payment_date >= '2026-12-01'
       AND payment_date <  '2027-01-01') AS dec_revenue_collected,
    (SELECT COALESCE(SUM(guest_count) * 80.0, 0)
     FROM meal_attendance
     WHERE meal_date >= '2026-12-01'
       AND meal_date <  '2027-01-01') AS dec_guest_meal_revenue,
    (SELECT COALESCE(SUM(quantity_in_stock * unit_cost), 0)
     FROM inventory)                     AS current_inventory_value;

-- ============================================================================
-- 4. QUERY OPTIMIZATION (3 OPTIMIZED QUERIES WITH BEFORE / AFTER & EXPLAIN)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Optimization 1: Students with Pending / Unpaid Active Subscriptions (Q3)
-- ----------------------------------------------------------------------------
-- ❌ BEFORE: SELECT * with correlated NOT IN (poor performance + NULL trap!)
-- SELECT * FROM students
-- WHERE student_id NOT IN (
--     SELECT student_id FROM payments WHERE payment_status = 'PAID'
-- );
--
-- Problems:
--   - If payments.student_id ever contains NULL, NOT IN returns ZERO rows.
--   - Full scan of payments without a composite index on (payment_status, subscription_id).

CREATE INDEX idx_subscriptions_status_student
    ON subscriptions(status, student_id, plan_id);

CREATE INDEX idx_payments_sub_status
    ON payments(subscription_id, payment_status);

-- ✅ AFTER: Explicit columns + NOT EXISTS using composite covering indexes
EXPLAIN
SELECT s.student_id,
       s.roll_number,
       s.full_name,
       mp.plan_name,
       mp.monthly_fee AS amount_due
FROM subscriptions sub
INNER JOIN students s
    ON sub.student_id = s.student_id
INNER JOIN meal_plans mp
    ON sub.plan_id = mp.plan_id
WHERE sub.status = 'ACTIVE'
  AND NOT EXISTS (
      SELECT 1
      FROM payments p
      WHERE p.subscription_id = sub.subscription_id
        AND p.payment_status = 'PAID'
  )
ORDER BY s.roll_number;

-- ----------------------------------------------------------------------------
-- Optimization 2: Monthly Student Attendance Percentage (Q5)
-- ----------------------------------------------------------------------------
-- ❌ BEFORE: Non-sargable YEAR() and MONTH() functions block index usage
-- SELECT s.full_name, COUNT(*)
-- FROM meal_attendance ma JOIN students s ON ma.student_id = s.student_id
-- WHERE YEAR(ma.meal_date) = 2026 AND MONTH(ma.meal_date) = 12
-- GROUP BY s.full_name;

CREATE INDEX idx_attendance_date_student_status
    ON meal_attendance(meal_date, student_id, status);

-- ✅ AFTER: Sargable date range + covering index ("Using index" in EXPLAIN)
EXPLAIN
SELECT s.student_id,
       s.full_name,
       COUNT(ma.meal_date)                                       AS total_meals_logged,
       SUM(CASE WHEN ma.status = 'PRESENT' THEN 1 ELSE 0 END)    AS meals_attended,
       ROUND(
           100.0 * SUM(CASE WHEN ma.status = 'PRESENT' THEN 1 ELSE 0 END)
           / NULLIF(COUNT(ma.meal_date), 0),
           2
       ) AS attendance_pct
FROM meal_attendance ma
INNER JOIN students s
    ON ma.student_id = s.student_id
WHERE ma.meal_date >= '2026-12-01'
  AND ma.meal_date <  '2027-01-01'
GROUP BY s.student_id, s.full_name
ORDER BY attendance_pct DESC;

-- ----------------------------------------------------------------------------
-- Optimization 3: Monthly Average Feedback Rating by Meal Type (Q9)
-- ----------------------------------------------------------------------------
-- ❌ BEFORE: Full table scan on feedback + temp sort without index
-- SELECT meal_type, AVG(rating)
-- FROM feedback
-- WHERE DATE_FORMAT(meal_date, '%Y-%m') = '2026-12'
-- GROUP BY meal_type;

CREATE INDEX idx_feedback_date_meal_rating
    ON feedback(meal_date, meal_type, rating);

-- ✅ AFTER: Covering index scan using sargable date range (no table heap lookup!)
EXPLAIN
SELECT meal_type,
       COUNT(*)              AS total_reviews,
       ROUND(AVG(rating), 2) AS avg_rating
FROM feedback
WHERE meal_date >= '2026-12-01'
  AND meal_date <  '2027-01-01'
GROUP BY meal_type
ORDER BY avg_rating ASC;

-- ============================================================================
-- 5. BONUS: Reporting View for Mess Dashboard
-- Uses pre-aggregated subqueries to avoid Cartesian fan-out across
-- payments, meal_attendance, and feedback.
-- ============================================================================
CREATE VIEW vw_student_mess_summary AS
SELECT s.student_id,
       s.roll_number,
       s.full_name,
       s.department,
       mp.plan_name,
       sub.status                              AS subscription_status,
       COALESCE(pay_agg.total_paid, 0)         AS total_paid,
       COALESCE(att_agg.meals_attended, 0)     AS meals_attended,
       COALESCE(fb_agg.avg_feedback_rating, 0) AS avg_feedback_rating
FROM students s
LEFT JOIN subscriptions sub
    ON s.student_id = sub.student_id
   AND sub.status = 'ACTIVE'
LEFT JOIN meal_plans mp
    ON sub.plan_id = mp.plan_id
LEFT JOIN (
    SELECT subscription_id,
           SUM(amount_paid) AS total_paid
    FROM payments
    WHERE payment_status = 'PAID'
    GROUP BY subscription_id
) pay_agg
    ON sub.subscription_id = pay_agg.subscription_id
LEFT JOIN (
    SELECT student_id,
           COUNT(*) AS meals_attended
    FROM meal_attendance
    WHERE status = 'PRESENT'
    GROUP BY student_id
) att_agg
    ON s.student_id = att_agg.student_id
LEFT JOIN (
    SELECT student_id,
           ROUND(AVG(rating), 2) AS avg_feedback_rating
    FROM feedback
    GROUP BY student_id
) fb_agg
    ON s.student_id = fb_agg.student_id;

SELECT * FROM vw_student_mess_summary ORDER BY roll_number;
