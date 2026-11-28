
-- Every statement below is EXPECTED to fail. The database must refuse bad data.
-- Run it with --force so the script keeps going after each error.
-- Run it on a test database only.

SELECT 'T1 duplicate username (UNIQUE) - expect ERROR 1062' AS test;
INSERT INTO app_user (username, email) VALUES ('maria.santos', 'other@example.com');

SELECT 'T2 duplicate microchip (UNIQUE) - expect ERROR 1062' AS test;
INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (1, 'Clone', 'Dog', 'MC-1001');

SELECT 'T3 pet with an owner that does not exist (FOREIGN KEY) - expect ERROR 1452' AS test;
INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (999, 'Ghost', 'Cat', 'MC-9999');

SELECT 'T4 vaccination for a pet that does not exist (FOREIGN KEY) - expect ERROR 1452' AS test;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number) VALUES (999, 1, '2026-11-20', 1);

SELECT 'T5 same pet + vaccine + dose twice (UNIQUE) - expect ERROR 1062' AS test;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number) VALUES (1, 1, '2026-11-20', 1);

SELECT 'T6 dose number 0 (CHECK) - expect ERROR 3819' AS test;
INSERT INTO vaccination_record (pet_id, vaccine_id, date_given, dose_number) VALUES (3, 1, '2026-11-20', 0);

SELECT 'T7 negative vaccine stock (CHECK) - expect ERROR 3819' AS test;
UPDATE vaccine SET stock_doses = -1 WHERE id = 1;

SELECT 'T8 pet without a name (NOT NULL) - expect ERROR 1048' AS test;
INSERT INTO pet (owner_id, name, species, micro_chip_number) VALUES (1, NULL, 'Dog', 'MC-8888');

SELECT 'T9 delete an owner who still has pets (FOREIGN KEY RESTRICT) - expect ERROR 1451' AS test;
DELETE FROM app_user WHERE id = 1;

SELECT 'CONTROL: counts must still be 3 owners, 4 vaccines, 8 pets, 6 vaccination records' AS test;
SELECT (SELECT COUNT(*) FROM app_user) AS owners, (SELECT COUNT(*) FROM vaccine) AS vaccines,
       (SELECT COUNT(*) FROM pet) AS pets, (SELECT COUNT(*) FROM vaccination_record) AS vaccination_records;
