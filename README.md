# SQL Internship Complete Solutions

All 10 assignments solved in clean, runnable **MySQL 8.0+** scripts with schema setup, sample data, edge-case handling, and explanations.

## Files Index

| # | Topic | File | Database Created |
|---|-------|------|------------------|
| 01 | SQL Basics (Beginner) | [01_sql_basics.sql](./01_sql_basics.sql) | `college_db` |
| 02 | Functions & Aggregation | [02_functions_and_aggregation.sql](./02_functions_and_aggregation.sql) | Uses `college_db` |
| 03 | Joins (Very Important) | [03_joins.sql](./03_joins.sql) | `company_db` |
| 04 | Subqueries | [04_subqueries.sql](./04_subqueries.sql) | Uses `company_db` |
| 05 | Constraints & Schema Design | [05_constraints_and_schema_design.sql](./05_constraints_and_schema_design.sql) | `schema_design_db` |
| 06 | Transactions & Safety (ACID) | [06_transactions_and_safety.sql](./06_transactions_and_safety.sql) | `bank_db` |
| 07 | Real-World Case Study (E-Commerce) | [07_ecommerce_case_study.sql](./07_ecommerce_case_study.sql) | `ecommerce_db` |
| 08 | Query Optimization (Advanced) | [08_query_optimization.sql](./08_query_optimization.sql) | Uses `ecommerce_db` |
| 09 | SQL Coding Test | [09_sql_coding_test.sql](./09_sql_coding_test.sql) | `sql_coding_test_db` |
| 10 | Final Evaluation: Mess Management System | [10_final_mess_management_system.sql](./10_final_mess_management_system.sql) | `mess_management_db` |

## Run Order

Run the files in numeric order (`01` → `10`) in **MySQL Workbench**, **DBeaver**, or via the MySQL CLI:

```sql
SOURCE 01_sql_basics.sql;
SOURCE 02_functions_and_aggregation.sql;
```

> **Dependencies:** `02` uses `college_db` from `01`, `04` uses `company_db` from `03`, and `08` uses `ecommerce_db` from `07`. All other scripts are completely standalone.

> **Note:** In `10_final_mess_management_system.sql`, all 9 tables, ER relationships, sample data, 15 business queries, 3 query optimizations with `EXPLAIN`, and a reporting view (`vw_student_mess_summary`) are included.
