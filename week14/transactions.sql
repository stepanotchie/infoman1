-- Prerequisites: run week13/schema.sql, week13/seed.sql and week13/views.sql on a NEW disposable test database (I use webdev2_clinic_test). Never use real data.
-- Run it once per fresh seed (scenario 1 commits a change on purpose).
-- Execute with: mysql -u root -p --force -v -t webdev2_clinic_test < week14/transactions.sql
-- (--force is needed because scenario 2 triggers an error on purpose)
--
-- Business rule (invariant): vaccine stock never goes below 0, and every dose taken from stock has exactly one vaccination record.
-- Seed facts: vaccine 1 Rabies 25 | 2 DHPP 18 | 3 FVRCP 12 | 4 Bordetella 0. There are 6 vaccination records. Milo (pet 5) and Coco (pet 3) have none.

-- Before state
SELECT id, name, stock_doses FROM vaccine ORDER BY id;
SELECT id, pet_id, vaccine_id, dose_number, date_given FROM vaccination_record ORDER BY id;

-- 1. Success path: give Milo (pet_id = 5) one FVRCP dose (vaccine id = 3)
-- Expected: changed_rows = 1, then FVRCP 12 -> 11 and a new record id 7
START TRANSACTION;
SELECT id, stock_doses FROM vaccine WHERE id = 3 FOR UPDATE;
UPDATE vaccine SET stock_doses = stock_doses - 1 WHERE id = 3 AND stock_doses > 0;
SELECT ROW_COUNT() AS changed_rows;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number)
VALUES (5, 3, '2026-11-24', 1);
COMMIT;

-- After commit
SELECT id, name, stock_doses FROM vaccine WHERE id = 3;
SELECT id, pet_id, vaccine_id, dose_number, date_given FROM vaccination_record ORDER BY id;

-- 2. Failure path after the first write: lower the DHPP stock (vaccine id = 2), then the record insert breaks the UNIQUE rule and I roll back
-- (it repeats Buddy's DHPP dose 1)
-- Expected: changed_rows = 1, ERROR 1062, stock still 17 inside the transaction, then 18 after ROLLBACK
START TRANSACTION;
SELECT id, stock_doses FROM vaccine WHERE id = 2 FOR UPDATE;
UPDATE vaccine SET stock_doses = stock_doses - 1 WHERE id = 2 AND stock_doses > 0;
SELECT ROW_COUNT() AS changed_rows;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number)
VALUES (1, 2, '2026-11-25', 1);
-- the error did not end the transaction, the stock change is still pending
SELECT id, name, stock_doses FROM vaccine WHERE id = 2;
ROLLBACK;

-- After full rollback (DHPP is back to 18, no row was added)
SELECT id, name, stock_doses FROM vaccine WHERE id = 2;
SELECT id, pet_id, vaccine_id, dose_number, date_given FROM vaccination_record ORDER BY id;

-- 3. Savepoint partial rollback vs full rollback (Rabies, vaccine id = 1)
-- Expected: 25 -> 24, a Coco record appears, ROLLBACK TO SAVEPOINT removes only the record (stock stays 24), ROLLBACK brings stock back to 25
START TRANSACTION;
SELECT id, stock_doses FROM vaccine WHERE id = 1 FOR UPDATE;
UPDATE vaccine SET stock_doses = stock_doses - 1 WHERE id = 1 AND stock_doses > 0;
SELECT ROW_COUNT() AS changed_rows;
SAVEPOINT after_stock_update;

-- Second mutation after the savepoint
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number)
VALUES (3, 1, '2026-11-26', 1);
SELECT id, name, stock_doses FROM vaccine WHERE id = 1;
SELECT id, pet_id, vaccine_id, dose_number FROM vaccination_record WHERE pet_id = 3;

-- Undo only the record after the savepoint; the stock decrement before the savepoint stays active
ROLLBACK TO SAVEPOINT after_stock_update;
SELECT id, name, stock_doses FROM vaccine WHERE id = 1;
SELECT id, pet_id, vaccine_id, dose_number FROM vaccination_record WHERE pet_id = 3;

-- Full rollback restores Rabies back to 25
ROLLBACK;
SELECT id, name, stock_doses FROM vaccine WHERE id = 1;

-- Final state: only scenario 1 is permanent (FVRCP 11, 7 records)
-- Check: stock_doses + doses_given stays at the seed total for every vaccine (27 / 21 / 13 / 0)
SELECT id, name, stock_doses FROM vaccine ORDER BY id;
SELECT vaccine_name, stock_doses, doses_given, stock_doses + doses_given AS stock_plus_given
FROM v_vaccine_stock_usage ORDER BY vaccine_id;
