-- ============================================================================
-- 06. Transactions & Safety (ACID)
-- Tasks:
--   1. Start a transaction
--   2. Insert record into accounts
--   3. Rollback changes
--   4. Commit valid transactions
--   5. Demonstrate transfer of money using transaction
-- Dialect: MySQL 8.0+ (InnoDB engine supports full ACID transactions)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS bank_db;
USE bank_db;

DROP PROCEDURE IF EXISTS sp_transfer_money;
DROP TABLE IF EXISTS accounts;

-- Create accounts table (InnoDB required for transactions & row-level locking)
CREATE TABLE accounts (
    account_id  INT PRIMARY KEY,
    holder_name VARCHAR(100) NOT NULL,
    balance     DECIMAL(12, 2) NOT NULL CHECK (balance >= 0),
    updated_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- Seed initial accounts
INSERT INTO accounts (account_id, holder_name, balance) VALUES
    (1001, 'Alice',   25000.00),
    (1002, 'Bob',     10000.00),
    (1003, 'Charlie',  5000.00);

-- ============================================================================
-- Tasks 1, 2 & 3: Start transaction, insert record, then ROLLBACK
-- ============================================================================

-- Task 1: Start a transaction
START TRANSACTION;

-- Task 2: Insert record into accounts
INSERT INTO accounts (account_id, holder_name, balance)
VALUES (1004, 'Temp User', 1500.00);

-- Verify record is visible inside the current transaction
SELECT * FROM accounts WHERE account_id = 1004;

-- Task 3: Rollback changes (undo the insert)
ROLLBACK;

-- Confirm account 1004 was NOT persisted
SELECT * FROM accounts;

-- ============================================================================
-- Task 4: Commit valid transactions
-- ============================================================================
START TRANSACTION;

INSERT INTO accounts (account_id, holder_name, balance)
VALUES (1005, 'David', 12000.00);

-- Make the change permanent
COMMIT;

-- Confirm account 1005 IS persisted
SELECT * FROM accounts;

-- ============================================================================
-- Task 5: Demonstrate transfer of money using a transaction
-- Example A: Direct successful transfer (₹3,000 from Alice -> Bob)
-- ============================================================================
START TRANSACTION;

-- Lock both rows to prevent race conditions (concurrent double-spending)
SELECT account_id, balance
FROM accounts
WHERE account_id IN (1001, 1002)
ORDER BY account_id
FOR UPDATE;

-- Debit sender (Alice)
UPDATE accounts
SET balance = balance - 3000.00
WHERE account_id = 1001
  AND balance >= 3000.00;

-- Credit receiver (Bob)
UPDATE accounts
SET balance = balance + 3000.00
WHERE account_id = 1002;

-- Both steps succeeded -> commit atomically
COMMIT;

SELECT account_id, holder_name, balance FROM accounts ORDER BY account_id;

-- ============================================================================
-- Example B: Safe reusable stored procedure with automatic ROLLBACK on error
--            (Handles insufficient funds, invalid accounts, or SQL errors)
-- ============================================================================
DELIMITER $$

CREATE PROCEDURE sp_transfer_money (
    IN p_from_account INT,
    IN p_to_account   INT,
    IN p_amount       DECIMAL(12, 2)
)
BEGIN
    DECLARE v_from_balance DECIMAL(12, 2);
    DECLARE v_to_exists    INT DEFAULT 0;
    DECLARE v_first_id     INT;
    DECLARE v_second_id    INT;
    DECLARE v_lock_dummy   INT DEFAULT 0;

    -- Roll back everything automatically if any SQL error occurs (e.g., CHECK violation)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transfer amount must be greater than zero.';
    END IF;

    IF p_from_account = p_to_account THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Source and destination accounts must differ.';
    END IF;

    SET v_first_id  = LEAST(p_from_account, p_to_account);
    SET v_second_id = GREATEST(p_from_account, p_to_account);

    START TRANSACTION;

    -- Lock both accounts in deterministic ascending ID order to prevent deadlocks
    SELECT COUNT(*) INTO v_lock_dummy
    FROM accounts
    WHERE account_id = v_first_id
    FOR UPDATE;

    SELECT COUNT(*) INTO v_lock_dummy
    FROM accounts
    WHERE account_id = v_second_id
    FOR UPDATE;

    SELECT COUNT(*) INTO v_to_exists
    FROM accounts
    WHERE account_id = p_to_account;

    SELECT balance INTO v_from_balance
    FROM accounts
    WHERE account_id = p_from_account;

    IF v_from_balance IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Sender account not found.';
    END IF;

    IF v_to_exists = 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Receiver account not found.';
    END IF;

    IF v_from_balance < p_amount THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient balance. Transaction rolled back.';
    END IF;

    UPDATE accounts
    SET balance = balance - p_amount
    WHERE account_id = p_from_account;

    UPDATE accounts
    SET balance = balance + p_amount
    WHERE account_id = p_to_account;

    COMMIT;
END$$

DELIMITER ;

-- Test valid transfer (succeeds: Charlie -> David ₹2,000)
CALL sp_transfer_money(1003, 1005, 2000.00);
SELECT account_id, holder_name, balance FROM accounts ORDER BY account_id;

-- Test invalid transfer (fails & rolls back automatically: Charlie only has ₹3,000)
-- Uncomment to observe rollback error:
-- CALL sp_transfer_money(1003, 1005, 99999.00);

-- ============================================================================
-- Bonus: SAVEPOINT example (partial rollback inside a transaction)
-- ============================================================================
START TRANSACTION;
    UPDATE accounts SET balance = balance + 500.00 WHERE account_id = 1001;
    SAVEPOINT sp_after_bonus;

    UPDATE accounts SET balance = balance + 1000.00 WHERE account_id = 1002;
    -- Undo only the second update, keep the first update
    ROLLBACK TO SAVEPOINT sp_after_bonus;
COMMIT;

SELECT account_id, holder_name, balance FROM accounts ORDER BY account_id;

/*
  ACID Summary:
  - Atomicity:   All statements in a transfer succeed together or roll back together.
  - Consistency: CHECK (balance >= 0) & business rules preserve valid state.
  - Isolation:   FOR UPDATE locks rows so concurrent transfers cannot double-spend.
  - Durability:  Once COMMIT succeeds, changes survive crashes/restarts.
*/
