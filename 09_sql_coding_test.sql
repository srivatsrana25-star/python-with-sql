-- ============================================================================
-- 09. SQL Coding Test (Classic Interview Problems)
-- Tasks:
--   1. Write query to find Nth highest salary
--   2. Remove duplicate records
--   3. Find records common in two tables
--   4. Find employees hired in last 6 months
--   5. Find continuous duplicate values
-- Dialect: MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS sql_coding_test_db;
USE sql_coding_test_db;

DROP TABLE IF EXISTS logs;
DROP TABLE IF EXISTS staff;
DROP TABLE IF EXISTS employees_b;
DROP TABLE IF EXISTS employees_a;
DROP TABLE IF EXISTS contacts_dup;
DROP TABLE IF EXISTS emp_salaries;

-- ============================================================================
-- 1. Find Nth Highest Salary (Example: N = 3)
-- ============================================================================
CREATE TABLE emp_salaries (
    emp_id   INT PRIMARY KEY,
    emp_name VARCHAR(50) NOT NULL,
    salary   INT NOT NULL
);

INSERT INTO emp_salaries VALUES
    (1, 'Amit',   90000),
    (2, 'Neha',   90000),  -- Tie for 1st highest
    (3, 'Rahul',  75000),  -- 2nd highest
    (4, 'Pooja',  60000),  -- 3rd highest
    (5, 'Karan',  60000),  -- Tie for 3rd highest
    (6, 'Sonia',  45000);

SET @N = 3;

-- Approach A: DENSE_RANK() (Recommended - handles ties cleanly & portable)
WITH ranked_salaries AS (
    SELECT emp_id,
           emp_name,
           salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS salary_rank
    FROM emp_salaries
)
SELECT emp_id, emp_name, salary
FROM ranked_salaries
WHERE salary_rank = 3;   -- Replace 3 with any N

-- Approach B: DISTINCT + LIMIT/OFFSET (MySQL / PostgreSQL)
-- Note: For Nth highest, OFFSET is (N - 1).
SELECT DISTINCT salary AS third_highest_salary
FROM emp_salaries
ORDER BY salary DESC
LIMIT 1 OFFSET 2;        -- Replace 2 with (N - 1)

-- Approach C: Correlated Subquery (Works in almost every SQL dialect)
SELECT DISTINCT e1.salary AS nth_highest_salary
FROM emp_salaries e1
WHERE (@N - 1) = (
    SELECT COUNT(DISTINCT e2.salary)
    FROM emp_salaries e2
    WHERE e2.salary > e1.salary
);

-- ============================================================================
-- 2. Remove Duplicate Records (Keep the row with the smallest id)
-- ============================================================================
CREATE TABLE contacts_dup (
    id    INT PRIMARY KEY,
    name  VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL
);

INSERT INTO contacts_dup VALUES
    (1, 'Aarav', 'aarav@example.com'),
    (2, 'Diya',  'diya@example.com'),
    (3, 'Aarav', 'aarav@example.com'),  -- Duplicate
    (4, 'Rohan', 'rohan@example.com'),
    (5, 'Diya',  'diya@example.com'),   -- Duplicate
    (6, 'Aarav', 'aarav@example.com');  -- Duplicate

-- Approach A: Self-join DELETE (MySQL idiom - keeps lowest id per email)
DELETE c1
FROM contacts_dup c1
INNER JOIN contacts_dup c2
    ON c1.email = c2.email
   AND c1.id > c2.id;

-- Verify duplicates removed
SELECT * FROM contacts_dup ORDER BY id;

-- Approach B (Reference): Window-function DELETE (MySQL 8.0+ / SQL Server / PostgreSQL)
/*
DELETE FROM contacts_dup
WHERE id IN (
    SELECT id FROM (
        SELECT id,
               ROW_NUMBER() OVER (PARTITION BY email ORDER BY id ASC) AS rn
        FROM contacts_dup
    ) AS dupes
    WHERE rn > 1
);
*/

-- Best Practice: Add a UNIQUE constraint afterward to prevent future duplicates
ALTER TABLE contacts_dup
ADD CONSTRAINT uq_contacts_email UNIQUE (email);

-- ============================================================================
-- 3. Find Records Common in Two Tables
-- ============================================================================
CREATE TABLE employees_a (
    emp_id   INT PRIMARY KEY,
    emp_name VARCHAR(50) NOT NULL
);

CREATE TABLE employees_b (
    emp_id   INT PRIMARY KEY,
    emp_name VARCHAR(50) NOT NULL
);

INSERT INTO employees_a VALUES
    (1, 'Amit'), (2, 'Neha'), (3, 'Rahul'), (4, 'Pooja');

INSERT INTO employees_b VALUES
    (3, 'Rahul'), (4, 'Pooja'), (5, 'Karan'), (6, 'Sonia');

-- Approach A: INNER JOIN (Works in all MySQL versions)
SELECT a.emp_id, a.emp_name
FROM employees_a a
INNER JOIN employees_b b
    ON a.emp_id = b.emp_id
   AND a.emp_name = b.emp_name;

-- Approach B: INTERSECT (Standard SQL; supported in MySQL 8.0.31+, PostgreSQL, SQL Server)
SELECT emp_id, emp_name FROM employees_a
INTERSECT
SELECT emp_id, emp_name FROM employees_b;

-- ============================================================================
-- 4. Find Employees Hired in Last 6 Months
-- ============================================================================
CREATE TABLE staff (
    emp_id    INT PRIMARY KEY,
    emp_name  VARCHAR(50) NOT NULL,
    hire_date DATE NOT NULL
);

-- Relative dates ensure this sample always yields results whenever executed
INSERT INTO staff VALUES
    (1, 'Aarav', DATE_SUB(CURDATE(), INTERVAL 15 DAY)),
    (2, 'Diya',  DATE_SUB(CURDATE(), INTERVAL 3 MONTH)),
    (3, 'Rohan', DATE_SUB(CURDATE(), INTERVAL 5 MONTH)),
    (4, 'Sneha', DATE_SUB(CURDATE(), INTERVAL 8 MONTH)),
    (5, 'Kabir', DATE_SUB(CURDATE(), INTERVAL 2 YEAR));

SELECT emp_id, emp_name, hire_date
FROM staff
WHERE hire_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
  AND hire_date <= CURDATE()
ORDER BY hire_date DESC;

-- ============================================================================
-- 5. Find Continuous (Consecutive) Duplicate Values
-- Classic Interview Question (e.g., numbers appearing 3+ times consecutively)
-- ============================================================================
CREATE TABLE logs (
    id  INT PRIMARY KEY,
    num INT NOT NULL
);

INSERT INTO logs VALUES
    (1, 1),
    (2, 1),
    (3, 1),  -- 1 appears 3 times continuously (ids 1, 2, 3)
    (4, 2),
    (5, 1),
    (6, 2),
    (7, 2),  -- 2 appears 2 times continuously (ids 6, 7)
    (8, 3),
    (9, 3),
    (10, 3),
    (11, 3); -- 3 appears 4 times continuously (ids 8, 9, 10, 11)

-- Case A: Values appearing at least 3 times consecutively (Window Functions)
WITH windowed AS (
    SELECT id,
           num,
           LAG(num, 1)  OVER (ORDER BY id) AS prev_1,
           LAG(num, 2)  OVER (ORDER BY id) AS prev_2
    FROM logs
)
SELECT DISTINCT num AS consecutive_num_3_plus
FROM windowed
WHERE num = prev_1
  AND num = prev_2;

-- Case B: Values appearing at least 3 times consecutively (Self-join, strict consecutive IDs)
SELECT DISTINCT l1.num AS consecutive_num_3_plus
FROM logs l1
INNER JOIN logs l2 ON l2.id = l1.id + 1 AND l2.num = l1.num
INNER JOIN logs l3 ON l3.id = l1.id + 2 AND l3.num = l1.num;

-- Case C: Any continuous duplicate (2 or more identical consecutive values)
WITH adjacent AS (
    SELECT id,
           num,
           LAG(num) OVER (ORDER BY id) AS prev_num
    FROM logs
)
SELECT id, num
FROM adjacent
WHERE num = prev_num
ORDER BY id;
