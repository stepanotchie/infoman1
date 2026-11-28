-- evidence/04_view_update_limits.sql
-- Shows what happens when I try to write THROUGH my views, and the correct way
-- (write to the base table, then read the view).
-- U1-U3 are EXPECTED to fail. Run it with --force on the test database only.

SELECT 'U1 UPDATE through the aggregate view (GROUP BY) - expect ERROR 1288' AS test;
UPDATE v_vaccine_stock_usage SET stock_doses = 99 WHERE vaccine_id = 1;

SELECT 'U2 UPDATE through the join view (JOIN + LEFT JOIN) - expect ERROR 1288' AS test;
UPDATE v_pet_vaccination_report SET pet_name = 'X' WHERE pet_id = 1;

SELECT 'U3 INSERT through the join view - expect ERROR 1471' AS test;
INSERT INTO v_pet_vaccination_report (pet_name) VALUES ('Z');

SELECT 'U4 the correct way: change the BASE table, then read the view (rolled back at the end)' AS test;
START TRANSACTION;
UPDATE vaccine SET stock_doses = 24 WHERE id = 1;
SELECT vaccine_name, stock_doses, doses_given FROM v_vaccine_stock_usage WHERE vaccine_id = 1;
ROLLBACK;

SELECT 'CONTROL: Rabies stock must be back to 25' AS test;
SELECT id, name, stock_doses FROM vaccine WHERE id = 1;
