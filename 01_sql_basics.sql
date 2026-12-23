-- ============================================================================
-- 01. SQL Basics (Beginner)
-- Table: students(student_id INT, name VARCHAR(50), department VARCHAR(30),
--                 year INT, marks INT)
-- Dialect: MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS college_db;
USE college_db;

-- Drop table if re-running the script
DROP TABLE IF EXISTS students;

-- Create Table
CREATE TABLE students (
    student_id INT PRIMARY KEY,
    name       VARCHAR(50) NOT NULL,
    department VARCHAR(30) NOT NULL,
    year       INT NOT NULL CHECK (year BETWEEN 1 AND 4),
    marks      INT NOT NULL CHECK (marks BETWEEN 0 AND 100)
);

-- Insert Sample Data
INSERT INTO students (student_id, name, department, year, marks) VALUES
    (1,  'Aarav Sharma',   'CSE', 3, 88),
    (2,  'Diya Patel',     'CSE', 2, 92),
    (3,  'Rohan Verma',    'ECE', 3, 74),
    (4,  'Ananya Nair',    'IT',  4, 81),
    (5,  'Kabir Mehta',    'ME',  2, 62),
    (6,  'Sneha Kulkarni', 'CSE', 4, 79),
    (7,  'Vikram Singh',   'ECE', 1, 68),
    (8,  'Priya Reddy',    'IT',  3, 95),
    (9,  'Arjun Iyer',     'ME',  4, 58),
    (10, 'Meera Joshi',    'CSE', 1, 75);

-- ============================================================================
-- TASKS
-- ============================================================================

-- Task 1: Display all student records
SELECT *
FROM students;

-- Task 2: Display only name and department
SELECT name, department
FROM students;

-- Task 3: Find students with marks greater than 75
SELECT student_id, name, department, year, marks
FROM students
WHERE marks > 75
ORDER BY marks DESC;

-- Task 4: Display students from CSE department
SELECT student_id, name, department, year, marks
FROM students
WHERE department = 'CSE';

-- Task 5: Sort students by marks (descending)
SELECT student_id, name, department, year, marks
FROM students
ORDER BY marks DESC;

-- Task 6: Display top 3 scorers
SELECT student_id, name, department, year, marks
FROM students
ORDER BY marks DESC
LIMIT 3;

-- Note (Tie-safe alternative using DENSE_RANK in MySQL 8.0+):
-- If multiple students share the 3rd highest mark, LIMIT 3 cuts off ties.
-- Use this to include ties in the top 3 ranks:
SELECT student_id, name, department, year, marks
FROM (
    SELECT student_id, name, department, year, marks,
           DENSE_RANK() OVER (ORDER BY marks DESC) AS rnk
    FROM students
) AS ranked
WHERE rnk <= 3
ORDER BY marks DESC, name ASC;
