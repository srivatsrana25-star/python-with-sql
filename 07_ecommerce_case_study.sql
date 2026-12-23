-- ============================================================================
-- 07. Real-World Case Study: E-Commerce Database
-- Tables:
--   customers(customer_id, name, city)
--   orders(order_id, customer_id, order_date, amount)
--   products(product_id, product_name, price)
--   order_items(order_id, product_id, quantity)
-- Dialect: MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS ecommerce_db;
USE ecommerce_db;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

-- Create Tables
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    city        VARCHAR(50)  NOT NULL
);

CREATE TABLE orders (
    order_id    INT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date  DATE NOT NULL,
    amount      DECIMAL(12, 2) NOT NULL CHECK (amount >= 0),
    CONSTRAINT fk_ecom_orders_customer
        FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE products (
    product_id   INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    price        DECIMAL(10, 2) NOT NULL CHECK (price >= 0)
);

CREATE TABLE order_items (
    order_id   INT NOT NULL,
    product_id INT NOT NULL,
    quantity   INT NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT fk_oi_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_oi_product
        FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Insert Sample Data
INSERT INTO customers (customer_id, name, city) VALUES
    (1, 'Aarav Sharma',  'Mumbai'),
    (2, 'Priya Verma',   'Delhi'),
    (3, 'Rohan Nair',    'Bengaluru'),
    (4, 'Sneha Patel',   'Pune'),
    (5, 'Vikram Reddy',  'Hyderabad'),
    (6, 'Ananya Iyer',   'Chennai'),
    (7, 'Karan Malhotra','Mumbai'),    -- Never placed an order
    (8, 'Meera Gupta',   'Delhi');     -- Never placed an order

INSERT INTO products (product_id, product_name, price) VALUES
    (101, 'Laptop Pro 15',       55000.00),
    (102, 'Wireless Headphones',  3500.00),
    (103, 'Mechanical Keyboard',  4500.00),
    (104, 'USB-C Hub',            1500.00),
    (105, 'Smartphone X',        28000.00),
    (106, '27-inch Monitor',     18000.00);

INSERT INTO orders (order_id, customer_id, order_date, amount) VALUES
    (1001, 1, '2026-09-10', 58500.00),
    (1002, 1, '2026-10-15',  4500.00),
    (1003, 2, '2026-09-22', 28000.00),
    (1004, 2, '2026-11-05', 36000.00),
    (1005, 3, '2026-10-03', 55000.00),
    (1006, 4, '2026-10-18',  7000.00),
    (1007, 5, '2026-11-12', 19500.00),
    (1008, 6, '2026-11-25',  6500.00),
    (1009, 3, '2026-12-02', 21500.00);

INSERT INTO order_items (order_id, product_id, quantity) VALUES
    (1001, 101, 1),
    (1001, 102, 1),
    (1002, 103, 1),
    (1003, 105, 1),
    (1004, 106, 2),
    (1005, 101, 1),
    (1006, 102, 2),
    (1007, 106, 1),
    (1007, 104, 1),
    (1008, 102, 1),
    (1008, 104, 2),
    (1009, 106, 1),
    (1009, 102, 1);

-- ============================================================================
-- TASKS
-- ============================================================================

-- Task 1: Total orders per customer
SELECT c.customer_id,
       c.name,
       c.city,
       COUNT(o.order_id) AS total_orders
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name, c.city
ORDER BY total_orders DESC, c.name ASC;

-- Task 2: Customers who never placed an order
SELECT c.customer_id,
       c.name,
       c.city
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- Alternative using NOT EXISTS:
-- SELECT c.customer_id, c.name, c.city
-- FROM customers c
-- WHERE NOT EXISTS (
--     SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id
-- );

-- Task 3: Highest selling product
-- (A) By total quantity sold (tie-safe)
SELECT p.product_id,
       p.product_name,
       SUM(oi.quantity) AS total_units_sold
FROM products p
INNER JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name
HAVING SUM(oi.quantity) = (
    SELECT MAX(qty_sum)
    FROM (
        SELECT SUM(quantity) AS qty_sum
        FROM order_items
        GROUP BY product_id
    ) AS product_totals
);

-- (B) By total revenue generated (tie-safe)
SELECT p.product_id,
       p.product_name,
       SUM(oi.quantity)            AS total_units_sold,
       SUM(oi.quantity * p.price)  AS total_revenue
FROM products p
INNER JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name
HAVING SUM(oi.quantity * p.price) = (
    SELECT MAX(rev_sum)
    FROM (
        SELECT SUM(oi2.quantity * p2.price) AS rev_sum
        FROM order_items oi2
        INNER JOIN products p2 ON oi2.product_id = p2.product_id
        GROUP BY oi2.product_id
    ) AS revenue_totals
);

-- Task 4: Monthly sales report
SELECT DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
       COUNT(order_id)                  AS total_orders,
       SUM(amount)                      AS total_revenue,
       ROUND(AVG(amount), 2)            AS avg_order_value
FROM orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY sales_month;

-- Task 5: Customers with total purchase > ₹50,000
SELECT c.customer_id,
       c.name,
       c.city,
       COUNT(o.order_id) AS total_orders,
       SUM(o.amount)     AS total_purchase
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name, c.city
HAVING SUM(o.amount) > 50000
ORDER BY total_purchase DESC;

-- Task 6: Top 3 cities by revenue
SELECT c.city,
       COUNT(DISTINCT c.customer_id) AS active_customers,
       COUNT(o.order_id)             AS total_orders,
       SUM(o.amount)                 AS total_revenue
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.city
ORDER BY total_revenue DESC
LIMIT 3;
