-- ============================================================================
-- INFOMAN1 Week 16 - verification.sql (F4: Verified Database Integration)
-- Target database: ONLY the dedicated disposable database `webdev2_clinic_test`
-- Prerequisites (run in order against webdev2_clinic_test):
--   1. webdev2/db/week16_test_db.sql (creates webdev2_clinic_test + clinic_test + clinic_report_test)
--   2. webdev2/db/schema.sql
--   3. webdev2/db/seed.sql
--   4. webdev2/db/views.sql
--   5. webdev2/db/week15_auth.sql
-- No additive schema migration was required in week 16: the week 13-15 schema
-- already includes all domain tables, constraints, views, and staff_account.
-- ============================================================================

USE webdev2_clinic_test;

-- Safety & identity check: confirm we are NOT on live/dev `webdev2_clinic`.
SELECT DATABASE() AS active_db, USER() AS connected_as, CURRENT_USER() AS effective_account, VERSION() AS mysql_version;

-- ============================================================================
-- SECTION 1: Report & Aggregate Verification (Zero-row & Multi-row Fixtures)
-- ============================================================================

-- 1A. Full join view output (8 seeded pets: Buddy has 3 rows; Luna, Max, Rocky have 1 row;
--     Coco, Milo, Nala, Bella have 0 vaccinations so LEFT JOIN preserves them with NULL vaccine columns).
-- Expected total rows = 3 + 1 + 1 + 1 + 4 = 10 rows.
SELECT pet_id, pet_name, species, owner_username, vaccine_name, dose_number, date_given
FROM v_pet_vaccination_report
ORDER BY pet_id, dose_number;

-- 1B. Aggregate view verification: expected stock_doses, doses_given, pets_vaccinated:
--     1 Rabies     | stock 25 | doses_given 2 (Buddy, Max)        | pets_vaccinated 2
--     2 DHPP       | stock 18 | doses_given 3 (Buddy x2, Rocky)   | pets_vaccinated 2  <-- multi-row!
--     3 FVRCP      | stock 12 | doses_given 1 (Luna)              | pets_vaccinated 1
--     4 Bordetella | stock  0 | doses_given 0 (no records)        | pets_vaccinated 0  <-- zero-row!
SELECT vaccine_id, vaccine_name, stock_doses, doses_given, pets_vaccinated
FROM v_vaccine_stock_usage
ORDER BY vaccine_id;

-- 1C. Why COUNT(*) vs COUNT(r.id) vs COUNT(DISTINCT r.pet_id) matters:
--     On Bordetella (0 vaccination_record rows), COUNT(*) is 1 (the vaccine row itself!),
--     whereas COUNT(r.id) is 0. On DHPP, COUNT(r.id) is 3 doses while COUNT(DISTINCT r.pet_id) is 2 pets.
SELECT v.id,
       v.name,
       COUNT(*)                  AS wrong_count_star,
       COUNT(r.id)               AS correct_doses_given,
       COUNT(DISTINCT r.pet_id)  AS correct_distinct_pets
FROM vaccine v
LEFT JOIN vaccination_record r ON r.vaccine_id = v.id
GROUP BY v.id, v.name
ORDER BY v.id;

-- 1D. Outer-join filter pitfall: WHERE vs ON.
--     Broken query (filter in WHERE turns LEFT JOIN into INNER JOIN; drops pets with 0 doses in 2026-02+):
SELECT p.id, p.name, COUNT(r.id) AS doses_from_feb
FROM pet p
LEFT JOIN vaccination_record r ON r.pet_id = p.id
WHERE r.date_given >= '2026-02-01'
GROUP BY p.id, p.name
ORDER BY p.id;
--     Expected: only Buddy (1), Luna (1), Max (1), Rocky (1) -> 4 rows (4 pets lost!).

--     Correct query (child filter inside ON keeps all 8 pets, giving 0 for unmatched pets):
SELECT p.id, p.name, COUNT(r.id) AS doses_from_feb
FROM pet p
LEFT JOIN vaccination_record r
       ON r.pet_id = p.id
      AND r.date_given >= '2026-02-01'
GROUP BY p.id, p.name
ORDER BY p.id;
--     Expected: all 8 pets appear; Coco, Milo, Nala, Bella have doses_from_feb = 0.

-- ============================================================================
-- SECTION 2: MySQL Constraint Verification (Deliberate Error Cases)
-- Run statements below intentionally to verify MySQL 26.7.0 rejects bad writes.
-- Expected error codes are documented beside each statement.
-- ============================================================================

-- 2A. UNIQUE constraint (uk_pet_microchip): duplicate microchip (even lowercase) -> ERROR 1062 (23000)
-- INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (1, 'Copycat', 'Dog', 'mc-1001');

-- 2B. FOREIGN KEY invalid parent (fk_pet_owner): non-existent owner 9999 -> ERROR 1452 (23000)
-- INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (9999, 'Orphan', 'Dog', 'MC-9999');

-- 2C. FOREIGN KEY delete policy (fk_vr_pet ON DELETE RESTRICT): Buddy (id=1) has 3 records -> ERROR 1451 (23000)
-- DELETE FROM pet WHERE id = 1;

-- 2D. CHECK constraint (chk_vaccine_stock): negative stock -> ERROR 3819 (HY000)
-- UPDATE vaccine SET stock_doses = -1 WHERE id = 4;

-- 2E. CHECK constraint (chk_pet_name): whitespace-padded single char -> ERROR 3819 (HY000)
-- INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (1, ' A ', 'Dog', 'MC-BAD-NAME');

-- 2F. CHECK constraint (chk_pet_contact): empty string instead of NULL -> ERROR 3819 (HY000)
-- INSERT INTO pet (owner_id, name, species, micro_chip_number, contact_email) VALUES (1, 'Rex', 'Dog', 'MC-BAD-EMAIL', '');

-- 2G. CHECK constraint (chk_staff_account_hash): plaintext password blocked at DB layer -> ERROR 3819 (HY000)
-- INSERT INTO staff_account (username, password_hash, role_name) VALUES ('bad.staff', 'plaintext123', 'READER');

-- ============================================================================
-- SECTION 3: SQL-Level Transaction Commit & Rollback Check (Isolated on Test DB)
-- ============================================================================

-- Pre-state check
SELECT id, name, stock_doses FROM vaccine WHERE id = 2;
SELECT COUNT(*) AS record_count, MAX(id) AS max_record_id FROM vaccination_record;

-- Simulated failed multi-write transaction: write 1 succeeds, write 2 succeeds, then ROLLBACK undoes both.
START TRANSACTION;
UPDATE vaccine SET stock_doses = stock_doses - 1 WHERE id = 2;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number) VALUES (3, 2, '2026-12-06', 1);
-- Mid-transaction visibility inside THIS session (before rollback):
SELECT id, name, stock_doses FROM vaccine WHERE id = 2;
ROLLBACK;

-- Post-rollback check: DHPP stock must be back to 18 and record_count back to 6.
SELECT id, name, stock_doses FROM vaccine WHERE id = 2;
SELECT COUNT(*) AS record_count, MAX(id) AS max_record_id FROM vaccination_record;

-- ============================================================================
-- SECTION 4: EXPLAIN Query Plan Diagnostic
-- ============================================================================

-- Inspect execution plan of the join + filter query behind pet vaccination lookup / species filter:
EXPLAIN
SELECT p.id, p.name, p.species, u.username, v.name AS vaccine_name, r.dose_number, r.date_given
FROM pet p
JOIN app_user u ON u.id = p.owner_id
LEFT JOIN vaccination_record r ON r.pet_id = p.id
LEFT JOIN vaccine v ON v.id = r.vaccine_id
WHERE p.species = 'Dog'
ORDER BY p.id;
