-- ============================================================================
-- 05. Constraints & Schema Design
-- Tasks:
--   1. Create users table (Primary key, Unique email, Not null password)
--   2. Add foreign key between orders and users
--   3. Create index on email column
--   4. Create view to display user order summary
-- Dialect: MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS schema_design_db;
USE schema_design_db;

-- Drop dependent objects first for clean re-runs
DROP VIEW IF EXISTS vw_user_order_summary;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS users;

-- ============================================================================
-- Task 1: Create users table with Primary Key, Unique email, Not Null password
-- Note: In production, ALWAYS store hashed passwords (e.g., bcrypt/Argon2),
--       never plaintext passwords.
-- ============================================================================
CREATE TABLE users (
    user_id    INT AUTO_INCREMENT PRIMARY KEY,
    full_name  VARCHAR(100) NOT NULL,
    email      VARCHAR(150) NOT NULL UNIQUE,
    password   VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- Task 2: Add foreign key between orders and users
-- First create orders table, then add FK via ALTER TABLE to demonstrate the
-- explicit constraint-addition pattern.
-- ============================================================================
CREATE TABLE orders (
    order_id    INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    order_date  DATE NOT NULL,
    total_amt   DECIMAL(10, 2) NOT NULL CHECK (total_amt >= 0),
    status      ENUM('PLACED', 'SHIPPED', 'DELIVERED', 'CANCELLED') DEFAULT 'PLACED'
);

ALTER TABLE orders
ADD CONSTRAINT fk_orders_users
    FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE;

-- ============================================================================
-- Task 3: Create index on email column
-- Note: In MySQL, defining UNIQUE on email already creates a unique B-Tree
--       index behind the scenes. The explicit CREATE INDEX statement below
--       directly fulfills the task syntax; in production, avoid duplicate
--       indexes on the same column.
-- ============================================================================
CREATE INDEX idx_users_email ON users(email);

-- (Tip: Verify indexes with: SHOW INDEX FROM users;)

-- ============================================================================
-- Task 4: Create view to display user order summary
-- LEFT JOIN ensures users with zero orders still appear in the summary.
-- ============================================================================
CREATE VIEW vw_user_order_summary AS
SELECT u.user_id,
       u.full_name,
       u.email,
       COUNT(o.order_id)              AS total_orders,
       COALESCE(SUM(o.total_amt), 0)  AS total_spent,
       MAX(o.order_date)              AS last_order_date
FROM users u
LEFT JOIN orders o
    ON u.user_id = o.user_id
GROUP BY u.user_id, u.full_name, u.email;

-- ============================================================================
-- Sample Data & Verification
-- ============================================================================
INSERT INTO users (full_name, email, password) VALUES
    ('Aarav Sharma', 'aarav@example.com', '$2y$10$hashedpasswordexample1'),
    ('Diya Patel',   'diya@example.com',  '$2y$10$hashedpasswordexample2'),
    ('Rohan Verma',  'rohan@example.com', '$2y$10$hashedpasswordexample3');

INSERT INTO orders (user_id, order_date, total_amt, status) VALUES
    (1, '2026-10-01', 2500.00, 'DELIVERED'),
    (1, '2026-11-12', 4200.50, 'SHIPPED'),
    (2, '2026-11-20', 1800.00, 'PLACED');

-- Query the view
SELECT * FROM vw_user_order_summary ORDER BY total_spent DESC;
