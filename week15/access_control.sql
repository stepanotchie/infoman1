-- ============================================================================
-- INFOMAN1 Week 15 - access_control.sql        (shared with WEBDEV2 week 15)
-- Database accounts and least privilege for the Pet Clinic database `webdev2_clinic`.

-- ============================================================================
-- PART 1 - Create the two accounts (run as the administrator)
-- ============================================================================

-- Runtime identity: what the Spring Boot backend connects with.
CREATE USER IF NOT EXISTS 'clinic_app'@'localhost' IDENTIFIED BY '<LOCAL_APP_PASSWORD>';

-- Reporting identity: reads one approved report, nothing else.
CREATE USER IF NOT EXISTS 'clinic_report'@'localhost' IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';


-- ============================================================================
-- PART 2 - Grants (object-level, only what each identity really needs)
-- ============================================================================

-- ---- clinic_app (runtime): DML only, never DDL, never GRANT OPTION ----
GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic.app_user          TO 'clinic_app'@'localhost'; -- owners: full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic.pet               TO 'clinic_app'@'localhost'; -- pets: full CRUD
GRANT SELECT, UPDATE                 ON webdev2_clinic.vaccine           TO 'clinic_app'@'localhost'; -- read + stock change; vaccines are not created/deleted by the app
GRANT SELECT, INSERT                 ON webdev2_clinic.vaccination_record TO 'clinic_app'@'localhost'; -- history is append-only
GRANT SELECT                         ON webdev2_clinic.staff_account     TO 'clinic_app'@'localhost'; -- login reads accounts, never changes them
-- No grant on the two report views: the application never queries them (checked in the source code).

-- ---- clinic_report (reporting): one view, SELECT only ----
GRANT SELECT ON webdev2_clinic.v_pet_vaccination_report TO 'clinic_report'@'localhost';
-- v_vaccine_stock_usage is deliberately NOT granted: the report user needs the approved report only.

-- Evidence: effective grants (save as evidence/01_show_grants_app.png and 02_show_grants_report.png)
SHOW GRANTS FOR 'clinic_app'@'localhost';
SHOW GRANTS FOR 'clinic_report'@'localhost';

-- View security context (explained in lecture.md). Evidence: evidence/03_show_create_view.png
SHOW CREATE VIEW webdev2_clinic.v_pet_vaccination_report;


-- ============================================================================
-- PART 3 - Temporary grant, only while WEBDEV2 provisions the two staff logins
--          (run by hand, as the administrator; see WEBDEV2 docs/week15/checkpoint.md)
-- ============================================================================
-- GRANT INSERT, UPDATE ON webdev2_clinic.staff_account TO 'clinic_app'@'localhost';
--     ... ./mvnw spring-boot:run "-Dspring-boot.run.profiles=provision" ...
-- REVOKE INSERT, UPDATE ON webdev2_clinic.staff_account FROM 'clinic_app'@'localhost';
-- SHOW GRANTS FOR 'clinic_app'@'localhost';        -- staff_account must be SELECT only again


-- ============================================================================
-- PART 4 - Verification and denial tests.
--          Each block runs in its OWN fresh session as the named identity (NOT as root).
--          Start the session with:   mysql -u <name> -p        (password typed at the prompt)
--          Use the same three statements first, so the evidence shows WHO is connected.
-- ============================================================================

-- ---- 4.0  First statements in EVERY session ----
-- SELECT USER(), CURRENT_USER(), DATABASE();     -- USER() = who connected, CURRENT_USER() = the account whose privileges apply
-- SHOW GRANTS;

-- ---- 4.1  Session as clinic_app: allowed. The real proof is the running application (create/edit/delete a pet). ----
-- USE webdev2_clinic;
-- SELECT COUNT(*) FROM pet;                       -- allowed

-- ---- 4.2  Session as clinic_app: DENIED schema change (expected: ERROR 1142 CREATE command denied ...) ----
-- USE webdev2_clinic;
-- CREATE TABLE zz_denied_test (id INT);
-- SHOW TABLES LIKE 'zz_denied_test';              -- must return an empty set (nothing was created)
-- (I do NOT test DROP DATABASE or DROP TABLE on real data. A mistaken grant could make them succeed.)

-- ---- 4.3  Session as clinic_report: allowed read of the approved view ----
-- USE webdev2_clinic;
-- SELECT * FROM v_pet_vaccination_report LIMIT 5;

-- ---- 4.4  Session as clinic_report: DENIED write to a base table (expected: ERROR 1142 INSERT command denied ...) ----
-- INSERT INTO pet (name, species, micro_chip_number, owner_id) VALUES ('ZZ-denied', 'Test', 'ZZ-0000', 1);
-- SELECT * FROM pet;                              -- also denied: no SELECT on the base table either

-- ---- 4.5  Session as the ADMINISTRATOR: revoke the report user's SELECT ----
-- REVOKE SELECT ON webdev2_clinic.v_pet_vaccination_report FROM 'clinic_report'@'localhost';
-- SHOW GRANTS FOR 'clinic_report'@'localhost';    -- the view is gone from the list

-- ---- 4.6  NEW session as clinic_report: the formerly allowed read is now DENIED (expected: ERROR 1142 SELECT command denied ...) ----
-- (Reconnect first: privilege changes on a table/view are checked per statement, but a fresh session removes all doubt.)
-- USE webdev2_clinic;
-- SELECT * FROM v_pet_vaccination_report LIMIT 5;
-- If this still works, another broader grant or role supplies the permission: check SHOW GRANTS FOR ... USING roles.

-- ---- 4.7  Session as the ADMINISTRATOR: restore ONLY the intended SELECT ----
-- GRANT SELECT ON webdev2_clinic.v_pet_vaccination_report TO 'clinic_report'@'localhost';
-- SHOW GRANTS FOR 'clinic_report'@'localhost';    -- exactly one SELECT on exactly this view

-- ---- 4.8  NEW session as clinic_report: the report works again ----
-- USE webdev2_clinic;
-- SELECT * FROM v_pet_vaccination_report LIMIT 5;
