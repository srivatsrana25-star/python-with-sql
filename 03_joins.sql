-- ============================================================================
-- 03. Joins (Very Important)
-- Database: company_db
-- Tables:   employees(emp_id, emp_name, dept_id, salary)
--           departments(dept_id, dept_name)
-- Dialect:  MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS company_db;
USE company_db;

-- Drop in child-to-parent order because of foreign key
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS departments;

-- Create Tables
CREATE TABLE departments (
    dept_id   INT PRIMARY KEY,
    dept_name VARCHAR(50) NOT NULL
);

CREATE TABLE employees (
    emp_id   INT PRIMARY KEY,
    emp_name VARCHAR(50) NOT NULL,
    dept_id  INT NULL,
    salary   INT NOT NULL,
    CONSTRAINT fk_emp_dept
        FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- Insert Sample Data
INSERT INTO departments (dept_id, dept_name) VALUES
    (1, 'Engineering'),
    (2, 'HR'),
    (3, 'Sales'),
    (4, 'Finance');

INSERT INTO employees (emp_id, emp_name, dept_id, salary) VALUES
    (101, 'Amit',   1, 75000),
    (102, 'Neha',   1, 90000),
    (103, 'Rahul',  1, 68000),
    (104, 'Pooja',  2, 48000),
    (105, 'Karan',  2, 55000),
    (106, 'Sonia',  3, 62000),
    (107, 'Dev',    3, 45000),
    (108, 'Riya',   3, 82000),
    (109, 'Nikhil', NULL, 52000),  -- Employee without a department
    (110, 'Tina',   NULL, 40000);  -- Employee without a department

-- ============================================================================
-- TASKS
-- ============================================================================

-- Task 1: Display employee name with department name
-- LEFT JOIN keeps employees who do not have a department (shown as NULL).
-- Use INNER JOIN instead if you only want employees assigned to a department.
SELECT e.emp_id,
       e.emp_name,
       COALESCE(d.dept_name, 'Unassigned') AS department_name
FROM employees e
LEFT JOIN departments d
    ON e.dept_id = d.dept_id
ORDER BY e.emp_id;

-- Task 2: Display employees earning more than 50,000
SELECT e.emp_id,
       e.emp_name,
       COALESCE(d.dept_name, 'Unassigned') AS department_name,
       e.salary
FROM employees e
LEFT JOIN departments d
    ON e.dept_id = d.dept_id
WHERE e.salary > 50000
ORDER BY e.salary DESC;

-- Task 3: Display department-wise total salary
-- LEFT JOIN ensures departments with 0 employees (like Finance) still appear.
SELECT d.dept_id,
       d.dept_name,
       COALESCE(SUM(e.salary), 0) AS total_salary
FROM departments d
LEFT JOIN employees e
    ON d.dept_id = e.dept_id
GROUP BY d.dept_id, d.dept_name
ORDER BY total_salary DESC;

-- Task 4: Display departments with more than 2 employees
SELECT d.dept_id,
       d.dept_name,
       COUNT(e.emp_id) AS employee_count
FROM departments d
INNER JOIN employees e
    ON d.dept_id = e.dept_id
GROUP BY d.dept_id, d.dept_name
HAVING COUNT(e.emp_id) > 2
ORDER BY employee_count DESC;

-- Task 5: Display employees without a department
-- LEFT JOIN + d.dept_id IS NULL finds both NULL dept_id and any orphan FK values.
SELECT e.emp_id,
       e.emp_name,
       e.salary
FROM employees e
LEFT JOIN departments d
    ON e.dept_id = d.dept_id
WHERE d.dept_id IS NULL;
