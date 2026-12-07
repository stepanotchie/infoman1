-- ============================================================================
-- INFOMAN1 Week 17 - release/access_control.sql (Sanitized Release Template)
-- Run as MySQL administrator (root) AFTER schema.sql, seed.sql, views.sql,
-- and week15_auth.sql have been installed into the target database.
--
-- BEFORE RUNNING:
--   Copy to access_control.local.sql (git-ignored), replace the database name
--   `webdev2_clinic` (or `webdev2_clinic_restore_check`) and all `<...>` passwords,
--   run via `mysql -u root -p < access_control.local.sql`, then delete the local copy.
-- ============================================================================

-- 1. Runtime application identity (least privilege DML only, no DDL, no views)
CREATE USER IF NOT EXISTS 'clinic_app'@'localhost' IDENTIFIED BY '<LOCAL_APP_PASSWORD>';
GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic.app_user           TO 'clinic_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic.pet                TO 'clinic_app'@'localhost';
GRANT SELECT, UPDATE                 ON webdev2_clinic.vaccine            TO 'clinic_app'@'localhost';
GRANT SELECT, INSERT                 ON webdev2_clinic.vaccination_record TO 'clinic_app'@'localhost';
GRANT SELECT                         ON webdev2_clinic.staff_account      TO 'clinic_app'@'localhost';

-- 2. Reporting identity (approved report view only)
CREATE USER IF NOT EXISTS 'clinic_report'@'localhost' IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';
GRANT SELECT ON webdev2_clinic.v_pet_vaccination_report TO 'clinic_report'@'localhost';

-- 3. Scoped backup identity (read-only export of source objects with --single-transaction --no-tablespaces)
CREATE USER IF NOT EXISTS 'clinic_backup'@'localhost' IDENTIFIED BY '<LOCAL_BACKUP_PASSWORD>';
GRANT SELECT, SHOW VIEW ON webdev2_clinic.* TO 'clinic_backup'@'localhost';

-- 4. Scoped restore identity (for importing a clean dump into a separate empty restore target ONLY)
-- CREATE DATABASE IF NOT EXISTS webdev2_clinic_restore_check CHARACTER SET utf8mb4;
-- CREATE USER IF NOT EXISTS 'clinic_restore'@'localhost' IDENTIFIED BY '<LOCAL_RESTORE_PASSWORD>';
-- GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, DROP, INDEX, REFERENCES, CREATE VIEW, SHOW VIEW
--     ON webdev2_clinic_restore_check.* TO 'clinic_restore'@'localhost';
-- Separate restricted runtime user on the restore target (for verifying app startup without DDL/admin privileges):
-- CREATE USER IF NOT EXISTS 'clinic_restore_app'@'localhost' IDENTIFIED BY '<LOCAL_RESTORE_APP_PASSWORD>';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic_restore_check.app_user           TO 'clinic_restore_app'@'localhost';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON webdev2_clinic_restore_check.pet                TO 'clinic_restore_app'@'localhost';
-- GRANT SELECT, UPDATE                 ON webdev2_clinic_restore_check.vaccine            TO 'clinic_restore_app'@'localhost';
-- GRANT SELECT, INSERT                 ON webdev2_clinic_restore_check.vaccination_record TO 'clinic_restore_app'@'localhost';
-- GRANT SELECT                         ON webdev2_clinic_restore_check.staff_account      TO 'clinic_restore_app'@'localhost';

-- 5. Temporary provisioning grant (ONLY while running WEBDEV2 --spring.profiles.active=provision)
-- GRANT INSERT, UPDATE ON webdev2_clinic.staff_account TO 'clinic_app'@'localhost';
-- REVOKE INSERT, UPDATE ON webdev2_clinic.staff_account FROM 'clinic_app'@'localhost';

SHOW GRANTS FOR 'clinic_app'@'localhost';
SHOW GRANTS FOR 'clinic_report'@'localhost';
