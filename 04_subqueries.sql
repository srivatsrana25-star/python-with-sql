-- ============================================================================
-- 04. Subqueries
-- Prerequisite: Run 03_joins.sql first to create and populate company_db.
-- Dialect: MySQL 8.0+
-- ============================================================================

USE company_db;

-- ============================================================================
-- TASKS
-- ============================================================================

-- Task 1: Find employees earning more than average salary
SELECT emp_id,
       emp_name,
       dept_id,
       salary
FROM employees
WHERE salary > (
    SELECT AVG(salary)
    FROM employees
)
ORDER BY salary DESC;

-- Task 2: Find department with highest total salary
-- Derived-table approach handles ties safely (unlike LIMIT 1).
SELECT d.dept_id,
       d.dept_name,
       SUM(e.salary) AS total_salary
FROM departments d
INNER JOIN employees e
    ON d.dept_id = e.dept_id
GROUP BY d.dept_id, d.dept_name
HAVING SUM(e.salary) = (
    SELECT MAX(dept_total)
    FROM (
        SELECT SUM(salary) AS dept_total
        FROM employees
        WHERE dept_id IS NOT NULL
        GROUP BY dept_id
    ) AS totals
);

-- Task 3: Display employee with second highest salary
-- Approach A: Classic nested subquery (handles ties accurately)
SELECT emp_id,
       emp_name,
       dept_id,
       salary
FROM employees
WHERE salary = (
    SELECT MAX(salary)
    FROM employees
    WHERE salary < (
        SELECT MAX(salary)
        FROM employees
    )
);

-- Approach B: Window function alternative (MySQL 8.0+, PostgreSQL, SQL Server)
SELECT emp_id,
       emp_name,
       dept_id,
       salary
FROM (
    SELECT emp_id, emp_name, dept_id, salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS salary_rank
    FROM employees
) AS ranked
WHERE salary_rank = 2;

-- Task 4: Display employees working in same department as "Amit"
-- Using IN handles the edge case where more than one employee is named 'Amit'.
SELECT emp_id,
       emp_name,
       dept_id,
       salary
FROM employees
WHERE dept_id IN (
    SELECT dept_id
    FROM employees
    WHERE emp_name = 'Amit'
      AND dept_id IS NOT NULL
)
  AND emp_name <> 'Amit';
