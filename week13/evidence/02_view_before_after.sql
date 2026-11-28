-- evidence/02_view_before_after.sql
-- Proves a view is a saved SELECT, not a copy of the data.
-- Everything runs inside a transaction and ends with ROLLBACK,
-- so the database is exactly the same afterwards.
START TRANSACTION;

SELECT 'BEFORE: view rows for pet 1' AS step;
SELECT pet_name, vaccine_name, dose_number FROM v_pet_vaccination_report WHERE pet_id = 1 ORDER BY date_given, dose_number;
SELECT 'BEFORE: stock report for Rabies' AS step;
SELECT vaccine_name, stock_doses, doses_given FROM v_vaccine_stock_usage WHERE vaccine_name = 'Rabies';

-- change real rows in the base tables (the view is NOT touched or recreated)
UPDATE pet SET name = 'Buddy Jr.' WHERE id = 1;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number) VALUES (8, 1, '2026-11-20', 1);

SELECT 'AFTER: view rows for pet 1' AS step;
SELECT pet_name, vaccine_name, dose_number FROM v_pet_vaccination_report WHERE pet_id = 1 ORDER BY date_given, dose_number;
SELECT 'AFTER: Bella (pet 8) now has a vaccination row' AS step;
SELECT pet_name, vaccine_name, dose_number FROM v_pet_vaccination_report WHERE pet_id = 8;
SELECT 'AFTER: stock report for Rabies (doses_given went up)' AS step;
SELECT vaccine_name, stock_doses, doses_given FROM v_vaccine_stock_usage WHERE vaccine_name = 'Rabies';

ROLLBACK;

SELECT 'AFTER ROLLBACK: the data is back to normal' AS step;
SELECT id, name FROM pet WHERE id = 1;
SELECT COUNT(*) AS vaccination_records FROM vaccination_record;
