-- ============================================================================
-- 02. Functions & Aggregation
-- Prerequisite: Run 01_sql_basics.sql first to create and populate students.
-- Dialect: MySQL 8.0+
-- ============================================================================

USE college_db;

-- ============================================================================
-- TASKS
-- ============================================================================

-- Task 1: Count total number of students
SELECT COUNT(*) AS total_students
FROM students;

-- Task 2: Find average marks of students
SELECT ROUND(AVG(marks), 2) AS average_marks
FROM students;

-- Task 3: Find highest and lowest marks
SELECT MAX(marks) AS highest_marks,
       MIN(marks) AS lowest_marks
FROM students;

-- Task 4: Find department-wise average marks
SELECT department,
       COUNT(*)              AS student_count,
       ROUND(AVG(marks), 2)  AS average_marks
FROM students
GROUP BY department
ORDER BY average_marks DESC;

-- Task 5: Display departments where average marks > 70
-- Note: WHERE filters individual rows BEFORE grouping;
--       HAVING filters groups AFTER aggregation.
SELECT department,
       ROUND(AVG(marks), 2) AS average_marks
FROM students
GROUP BY department
HAVING AVG(marks) > 70
ORDER BY average_marks DESC;
