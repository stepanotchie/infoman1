# INFOMAN1 Week 18 (Final) – Database Setup, Backup & Restore Guide

**Course:** INFOMAN1  
**Matching Application Release:** WEBDEV2 branch `finals` (`target/clinic-0.0.1-SNAPSHOT.jar`, `ddl-auto=validate`; `finals` tree is identical to `week17` for all runtime code and `db/` SQL)  
**Database Engine:** MySQL `26.7.0` (`utf8mb4`, InnoDB; compatible with MySQL `8.0.16+`)

*This is the week-17 guide carried forward unchanged — it was executed literally during the F5 rehearsal and remains the final setup document.*

---

## 1. Clean Installation (From `release/`)

1. Create an empty database as MySQL administrator (`root`):
   ```sql
   CREATE DATABASE webdev2_clinic CHARACTER SET utf8mb4;
   ```
2. Run the reviewed SQL bundle in exact dependency order:
   ```powershell
   $mysql = "C:\Program Files\MySQL\MySQL Server 26.7\bin\mysql.exe"
   Get-Content release\schema.sql      | & $mysql -u root -p webdev2_clinic
   Get-Content release\seed.sql        | & $mysql -u root -p webdev2_clinic
   Get-Content release\views.sql       | & $mysql -u root -p webdev2_clinic
   Get-Content release\week15_auth.sql | & $mysql -u root -p webdev2_clinic
   ```
3. Configure least-privilege accounts:
   - Copy `release\access_control.sql` to `release\access_control.local.sql` (git-ignored).
   - Replace `<LOCAL_APP_PASSWORD>`, `<LOCAL_REPORT_PASSWORD>`, `<LOCAL_BACKUP_PASSWORD>` (and `<LOCAL_RESTORE_PASSWORD>` / `<LOCAL_RESTORE_APP_PASSWORD>` when rehearsing restore).
   - Run `Get-Content release\access_control.local.sql | & $mysql -u root -p`, then delete `release\access_control.local.sql`.
4. Provision the two fictional WEBDEV2 staff accounts (`clinic.manager`, `clinic.reader`) using WEBDEV2's `provision` profile (`PROVISION_MANAGER_PASSWORD`, `PROVISION_READER_PASSWORD`), then `REVOKE INSERT, UPDATE ON webdev2_clinic.staff_account FROM 'clinic_app'@'localhost';`.
5. Build and run WEBDEV2 (`.\mvnw.cmd clean verify`, then `java -jar target\clinic-0.0.1-SNAPSHOT.jar --spring.profiles.active=prod`).

---

## 2. Safe Backup & Restore Rehearsal (Into a Separate Empty Target)

Never overwrite or drop your working database during a backup/restore test. Use a disposable source (e.g. `webdev2_clinic_test`) and a **new empty target** (`webdev2_clinic_restore_check`):

1. **Create empty restore target & scoped accounts (as `root`, once):**
   ```sql
   CREATE DATABASE IF NOT EXISTS webdev2_clinic_restore_check CHARACTER SET utf8mb4;
   -- Grant clinic_backup SELECT, SHOW VIEW on source; grant clinic_restore schema+DML on target ONLY;
   -- grant clinic_restore_app least-privilege DML on target ONLY (see release/access_control.sql).
   ```
2. **Export source objects/data only (no `CREATE DATABASE` / `USE`, no `mysql.*` system tables):**
   ```powershell
   $mysqldump = "C:\Program Files\MySQL\MySQL Server 26.7\bin\mysqldump.exe"
   & $mysqldump -u clinic_backup -p --single-transaction --no-tablespaces --set-gtid-purged=OFF webdev2_clinic_test > backup.local.sql
   ```
   *(Check `backup.local.sql` before importing: strip any `DEFINER=...` clause on views or import views cleanly with `release\views.sql` so the dump is portable across servers.)*
3. **Import into the new empty restore target:**
   ```powershell
   Get-Content backup.local.sql | & $mysql -u clinic_restore -p webdev2_clinic_restore_check
   ```
4. **Verify restored counts, views, and constraints (`SHOW TABLES`, `COUNT(*)`, `v_pet_vaccination_report`, `v_vaccine_stock_usage`, FK/CHECK tests).**
5. **Re-apply / verify runtime grants on the restore target** (dumps of application tables do not recreate `mysql.user` grants), then start `target\clinic-0.0.1-SNAPSHOT.jar` pointing `DB_URL` to `webdev2_clinic_restore_check` and `DB_USERNAME=clinic_restore_app` to prove the application runs end-to-end against the restored database.

---

## 3. Troubleshooting

- **`ERROR 1227 (42000)` / `DEFINER` portability on view import:** Strip `DEFINER=\`...\`@\`...\`` before importing or re-run `release\views.sql` as the target database maintainer.
- **`ERROR 1045` after restore:** `mysqldump` exports database objects, not `CREATE USER`/`GRANT` statements. Provision `clinic_restore_app` on the target from `release\access_control.sql`.
- **View `SHOW GRANTS` missing:** Ensure `views.sql` ran before granting `SELECT` on `v_pet_vaccination_report` to `clinic_report`.
