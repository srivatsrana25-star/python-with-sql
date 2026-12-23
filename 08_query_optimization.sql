-- ============================================================================
-- 08. Query Optimization (Advanced)
-- Prerequisite: Run 07_ecommerce_case_study.sql first (uses ecommerce_db).
-- Tasks:
--   1. Add index to improve search on orders.customer_id
--   2. Use EXPLAIN to analyze query
--   3. Optimize a slow join query
--   4. Explain when index should not be used
-- Dialect: MySQL 8.0+
-- ============================================================================

USE ecommerce_db;

-- ============================================================================
-- Task 2 (Baseline): Run EXPLAIN BEFORE adding custom indexes
-- ============================================================================
EXPLAIN
SELECT order_id, order_date, amount
FROM orders
WHERE customer_id = 1;

-- Note: Because customer_id has a FOREIGN KEY constraint, MySQL InnoDB may
-- automatically create a supporting index (fk_ecom_orders_customer) if no
-- index starts with customer_id. The explicit index below gives a clear,
-- maintainable name for query optimization and portability across engines.

-- ============================================================================
-- Task 1: Add index to improve search on orders.customer_id
-- ============================================================================
CREATE INDEX idx_orders_customer_id
    ON orders(customer_id);

-- Verify index exists
SHOW INDEX FROM orders;

-- ============================================================================
-- Task 2 (After Index): Use EXPLAIN & EXPLAIN ANALYZE to inspect plan
-- ============================================================================
EXPLAIN
SELECT order_id, order_date, amount
FROM orders
WHERE customer_id = 1;

-- MySQL 8.0.18+ shows actual execution time, loops, and row counts:
EXPLAIN ANALYZE
SELECT order_id, order_date, amount
FROM orders
WHERE customer_id = 1;

/*
  Key EXPLAIN columns to inspect:
  - type:  ALL (full table scan - slow) vs ref / range / eq_ref / const (indexed - fast)
  - key:   Which index MySQL actually chose (NULL means no index used)
  - rows:  Estimated rows scanned (lower is better)
  - Extra: "Using index" (covering index - great!),
           "Using filesort" / "Using temporary" (watch for optimization)
*/

-- ============================================================================
-- Task 3: Optimize a slow join query (Before vs After)
-- ============================================================================

-- ❌ SLOW / UNOPTIMIZED QUERY:
-- Problems:
--   1. SELECT * fetches unnecessary columns and prevents covering index scans.
--   2. YEAR(o.order_date) = 2026 wraps the column in a function (NON-SARGABLE),
--      forcing MySQL to skip any index on order_date and scan every row.
--   3. Correlated subquery inside SELECT executes repeatedly per outer row.
SELECT *,
       (SELECT COUNT(*)
        FROM order_items oi
        WHERE oi.order_id = o.order_id) AS item_count
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE YEAR(o.order_date) = 2026
  AND o.amount > 10000
ORDER BY o.amount DESC;

-- Add a covering / composite index tailored to the filter & join pattern
-- (Range/equality rule: equality/join columns or range columns ordered thoughtfully)
CREATE INDEX idx_orders_date_customer_amount
    ON orders(order_date, customer_id, amount);

-- ✅ OPTIMIZED QUERY:
-- Improvements:
--   1. Explicitly selects only required columns.
--   2. Sargable date range lets MySQL use idx_orders_date_customer_amount.
--   3. Pre-aggregates order_items ONCE in a CTE instead of correlated subqueries.
--   4. Joins reduced result set cleanly on indexed primary/foreign keys.
WITH item_counts AS (
    SELECT order_id,
           COUNT(*)      AS distinct_products,
           SUM(quantity) AS total_units
    FROM order_items
    GROUP BY order_id
)
SELECT c.customer_id,
       c.name,
       c.city,
       o.order_id,
       o.order_date,
       o.amount,
       COALESCE(ic.distinct_products, 0) AS distinct_products,
       COALESCE(ic.total_units, 0)       AS total_units
FROM orders o
INNER JOIN customers c
    ON c.customer_id = o.customer_id
LEFT JOIN item_counts ic
    ON ic.order_id = o.order_id
WHERE o.order_date >= '2026-01-01'
  AND o.order_date <  '2027-01-01'
  AND o.amount > 10000
ORDER BY o.amount DESC;

-- Verify the optimized execution plan:
EXPLAIN
WITH item_counts AS (
    SELECT order_id,
           COUNT(*)      AS distinct_products,
           SUM(quantity) AS total_units
    FROM order_items
    GROUP BY order_id
)
SELECT c.customer_id,
       c.name,
       c.city,
       o.order_id,
       o.order_date,
       o.amount,
       COALESCE(ic.distinct_products, 0) AS distinct_products,
       COALESCE(ic.total_units, 0)       AS total_units
FROM orders o
INNER JOIN customers c
    ON c.customer_id = o.customer_id
LEFT JOIN item_counts ic
    ON ic.order_id = o.order_id
WHERE o.order_date >= '2026-01-01'
  AND o.order_date <  '2027-01-01'
  AND o.amount > 10000
ORDER BY o.amount DESC;

-- ============================================================================
-- Task 4: When Should an Index NOT Be Used?
-- ============================================================================
/*
  Avoid creating indexes in the following situations:

  1. Very small tables (e.g., lookup tables with < ~1,000 rows)
     - A sequential full table scan fits in memory and is faster than
       traversing a B-Tree index plus doing random table lookups.

  2. Low-cardinality columns (few distinct values)
     - Examples: gender ('M'/'F'), boolean flags (is_active = 0/1), status
       with 2–3 evenly distributed values.
     - Reading > ~20–30% of rows makes the optimizer ignore the index anyway.

  3. Write-heavy tables (high INSERT / UPDATE / DELETE volume)
     - Every write must also update EVERY index on the table, slowing down
       OLTP writes and causing extra disk I/O and B-Tree page splits.

  4. Rarely queried or unindexed filter columns
     - Indexes consume disk storage and InnoDB buffer pool memory. Don't index
       columns "just in case" they aren't used in WHERE, JOIN, GROUP BY, or ORDER BY.

  5. Large text / BLOB columns
     - Full indexing of long VARCHAR/TEXT/BLOB fields bloats index size and
       hurts cache efficiency (use prefix indexes or FULLTEXT indexes instead).

  6. Queries that defeat indexes anyway
     - Leading wildcards: LIKE '%phone'
     - Functions on columns: WHERE LOWER(email) = '...', WHERE YEAR(order_date) = 2026
     - Implicit type mismatches: comparing VARCHAR column to an INT literal.

  7. Redundant / overlapping indexes
     - If you already have a composite index on (a, b), a separate index on (a)
       alone is usually redundant due to the leftmost-prefix rule.
     - UNIQUE constraints already create an index automatically.
*/
