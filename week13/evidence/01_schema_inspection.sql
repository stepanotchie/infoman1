-- evidence/01_schema_inspection.sql  (read-only)
-- Shows the server version, the tables and views, the exact CREATE statements,
-- and every constraint MySQL stored.
SELECT VERSION() AS mysql_version, DATABASE() AS database_in_use;
SHOW FULL TABLES;
SHOW CREATE TABLE app_user\G
SHOW CREATE TABLE vaccine\G
SHOW CREATE TABLE pet\G
SHOW CREATE TABLE vaccination_record\G
SELECT table_name, constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE table_schema = DATABASE()
ORDER BY table_name, constraint_type, constraint_name;
SHOW CREATE VIEW v_pet_vaccination_report\G
SHOW CREATE VIEW v_vaccine_stock_usage\G
