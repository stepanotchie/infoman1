# INFOMAN1 Week 17 – Backup & Restore Report

**Student:** Stephanie Mhay D. De Leon (2510576) · **Date:** 7 December 2026 · **MySQL:** 26.7.0 (`SELECT VERSION()` in evidence)

## 1. Source and target (recorded explicitly so the demo cannot be mistaken)

| Role | Database | Account used | Purpose |
|---|---|---|---|
| Source (disposable dev copy) | `webdev2_clinic_test` | `clinic_backup@localhost` (SELECT + SHOW VIEW only) | Consistent snapshot via `--single-transaction` |
| Restore target (new, empty) | `webdev2_clinic_restore_check` | `clinic_restore@localhost` (schema+DML on target only) | Import destination — **never** the working `webdev2_clinic` |
| Runtime on target | `webdev2_clinic_restore_check` | `clinic_restore_app@localhost` (least-privilege DML, no DDL) | Proves the app runs against restored data |

Working databases `webdev2_clinic` / `webdev2_clinic_test` were **not** overwritten or dropped. The target was created empty specifically for this rehearsal.

## 2. Commands executed (secrets omitted — passwords supplied via `-p` prompt / env, never in files)

```powershell
$mysqldump = "C:\Program Files\MySQL\MySQL Server 26.7\bin\mysqldump.exe"
$mysql     = "C:\Program Files\MySQL\MySQL Server 26.7\bin\mysql.exe"

# 1. Export ONLY project objects/data (no CREATE DATABASE / USE, no mysql.* system tables)
& $mysqldump -u clinic_backup -p --single-transaction --no-tablespaces `
    --set-gtid-purged=OFF --skip-masking-policies --skip-add-locks `
    webdev2_clinic_test > backup.local.sql        # 21,908 bytes, exit 0, clean stderr

# 2. Inspect before import: dump contained 2 DEFINER clauses (views) -> portability handled
#    by stripping DEFINER / re-applying release\views.sql (see §5).

# 3. Import into the EMPTY target as the scoped restore identity
Get-Content backup.local.sql | & $mysql -u clinic_restore -p webdev2_clinic_restore_check   # exit 0, 0 errors

# 4. Verify (counts, rows, views, constraints, privileges) — transcript below
```

`backup.local.sql` is a disposable local artifact (git-ignored pattern `*.local.sql`); it can be regenerated any time from the submitted `release/` bundle + `webdev2_clinic_test`, so a sanitized copy is not committed. The dump is ~22 KB and contains only the 7 project tables/views — no `mysql.*` system tables, no `CREATE DATABASE`, no `USE`.

## 3. Verification results (full transcript: `evidence/restore_verification.txt`)

**Pre-restore vs post-restore counts — identical:**

| Table | Rows restored |
|---|---|
| `app_user` | 3 |
| `vaccine` | 4 |
| `pet` | 8 |
| `vaccination_record` | 6 |
| `staff_account` | 2 |
| `v_pet_vaccination_report` (VIEW) | present |
| `v_vaccine_stock_usage` (VIEW) | present |

**Selected business rows:** pet report rows verified (e.g. `Buddy` → Rabies d1, DHPP d1+d2; unvaccinated pets `Coco`, `Milo`, `Nala`, `Bella` preserved via `LEFT JOIN` with `NULL` vaccine columns). Stock-usage view: Rabies 25/2 doses/2 pets, DHPP 18/3/2, FVRCP 12/1/1, Bordetella 0/0/0.

**Constraint checks as `clinic_restore_app` (deliberate violations all rejected):**
- `DELETE` parent pet with vaccination history → `ERROR 1451` FK `ON DELETE RESTRICT` fires; row survives.
- `UPDATE vaccine SET stock_doses = -5` → `ERROR 3819` `CHECK chk_vaccine_stock` fires.
- `CREATE TABLE zz_should_fail` → `ERROR 1142` (no DDL privilege).

**Privilege separation confirmed:** `SHOW GRANTS` for `clinic_restore_app` = `SELECT, INSERT, UPDATE, DELETE` on `webdev2_clinic_restore_check.*` only — no `CREATE/ALTER/DROP`, no access to `webdev2_clinic` or `mysql.*`. Grants are **not** recreated by the dump; they were provisioned from `release/access_control.sql` (section 4, commented restore block).

## 4. Application connection to the restore target

A second instance of the packaged release (`target/clinic-0.0.1-SNAPSHOT.jar --spring.profiles.active=prod`) was started with `DB_URL=jdbc:mysql://localhost:3306/webdev2_clinic_restore_check…` and `DB_USERNAME=clinic_restore_app`. Startup log (`webdev2/docs/week17/evidence/packaged_jar_restart.txt`) shows `Database JDBC URL […/webdev2_clinic_restore_check…]`, `Database version: 26.7`, Hibernate `validate` passed, Tomcat on :8080.

Post-restore application workflow was then exercised through the UI/API: a pet was created, read, patched and vaccination transactions ran — producing `vaccination_record` ids 17–18 and stock decrements **inside the restore target only** (visible in `evidence/acceptance_run.txt` §C: view now shows `Coco→Rabies`, `Milo→DHPP`, pet `12 Rel-Pip-Updated`). This simultaneously proves (a) restored data is fully usable by the real application and (b) the runtime identity stayed least-privilege after restore.

## 5. Portability decisions and limits

- **View `DEFINER`:** the dump contained 2 `DEFINER=` clauses pointing at source-side accounts. Resolved the documented way: views are re-created portably from `release/views.sql` by the target maintainer rather than embedding admin credentials; the app never reads views directly (it uses base tables), and `clinic_report`/report consumers get `SELECT` on the view only.
- **`--single-transaction` consistency:** gives a consistent InnoDB snapshot without locking writes, but does not freeze concurrent DDL — schema was frozen during the rehearsal (last SQL change: week 16).
- **Account grants are not in the dump:** ordinary `mysqldump` of project tables exports no `CREATE USER`/`GRANT`; all identities were provisioned from the sanitized `access_control.sql` template. Backup (`clinic_backup`) and restore (`clinic_restore`) identities are scoped to their respective databases — the app user has no backup/restore rights.
- **Limit:** this is a logical backup of one schema on one host. No binary/log shipping, no point-in-time recovery, no off-host copy — adequate for the course scope; noted in `checkpoint.md` limitations.
