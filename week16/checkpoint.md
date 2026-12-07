# INFOMAN1 Week 16 (F4) – Checkpoint: Verified Database Integration

**Student:** Stephanie Mhay D. De Leon (2510576)  
**Course:** INFOMAN1  
**Folder:** `infoman1/week16/` (https://github.com/stepanotchie/infoman1/tree/main/week16)  
**Linked WEBDEV2 branch:** https://github.com/stepanotchie/webdev2/tree/week16

**In one sentence:** My Pet Clinic database integration is backed by a reproducible 14-case test matrix, verified `v_pet_vaccination_report` / `v_vaccine_stock_usage` output and `EXPLAIN` plan from MySQL `26.7.0`, cross-layer validation/collation fixes, and an isolated `webdev2_clinic_test` verification script.

---

## 1. Environment & Accounts

| Item | Value |
|---|---|
| MySQL Server | `26.7.0` (`MySQL267`, verified via `SELECT VERSION();`) |
| Development DB | `webdev2_clinic` (schema + seed + views + `staff_account`) |
| Disposable Test DB | `webdev2_clinic_test` (created via `webdev2/db/week16_test_db.sql`, isolated from `webdev2_clinic`) |
| Accounts | `clinic_app@localhost` (runtime DML only), `clinic_report@localhost` (report view only), `clinic_test@localhost` & `clinic_report_test@localhost` (disposable test DB only) |
| Application | Spring Boot `4.1.2`, Java 17 target, `spring.jpa.hibernate.ddl-auto=validate` |

---

## 2. Feature-Complete Requirement Checklist

- [x] **Schema & constraints (`db/schema.sql`, `db/week15_auth.sql`):** PKs, `UNIQUE` (`uk_app_user_username`, `uk_vaccine_name`, `uk_pet_microchip`, `uk_pet_vaccine_dose`, `uk_staff_account_username`), FKs (`ON DELETE RESTRICT`), and `CHECK` constraints intact with zero destructive workarounds.
- [x] **Views & outer joins (`db/views.sql`):** Verified 10 rows for `v_pet_vaccination_report` (preserving 4 unvaccinated pets) and 4 rows for `v_vaccine_stock_usage` (`COUNT(r.id)` vs `COUNT(DISTINCT r.pet_id)` vs `COUNT(*)`) in MySQL `26.7.0` (`evidence/readonly_queries_and_explain.txt`).
- [x] **Query plan (`EXPLAIN`):** Captured real MySQL `26.7.0` nested-loop `EXPLAIN` output (`evidence/readonly_queries_and_explain.txt`) and documented index usage + `idx_pet_species` tradeoff in `lecture.md`.
- [x] **Application + security + MySQL regression:** `21/21` full Maven tests (`full_suite_run2.txt`: 10 unit + 8 MockMvc + 3 real MySQL on `webdev2_clinic_test`) and `10/10` live `security-matrix.ps1` cases passed against `webdev2_clinic_test`.
- [x] **SQL verification script (`verification.sql`):** Executed against `webdev2_clinic_test` (`evidence/verification_run.txt`), proving report totals, `WHERE` vs `ON` outer-join preservation (8 pets vs 5), `ROLLBACK` atomicity (`17 → 18`), `EXPLAIN`, and deliberate constraint errors (`ERROR 1062`, `1452`, `1451`, `3819`).

---

## 3. Reproduce Everything Safely

```powershell
# 1. As MySQL root, create disposable test DB webdev2_clinic_test (from webdev2 repo):
#    Edit a local copy of db\week16_test_db.sql with local test passwords, then run:
$mysql = "C:\Program Files\MySQL\MySQL Server 26.7\bin\mysql.exe"
Get-Content db\week16_test_db.local.sql | & $mysql -u root -p
Get-Content db\schema.sql              | & $mysql -u root -p webdev2_clinic_test
Get-Content db\seed.sql                | & $mysql -u root -p webdev2_clinic_test
Get-Content db\views.sql               | & $mysql -u root -p webdev2_clinic_test
Get-Content db\week15_auth.sql         | & $mysql -u root -p webdev2_clinic_test

# 2. Run INFOMAN1 verification SQL against webdev2_clinic_test:
Get-Content ..\infoman1\week16\verification.sql | & $mysql -u clinic_test -p webdev2_clinic_test --table

# 3. Run WEBDEV2 full automated suite (with .env.test configured):
.\mvnw.cmd test
```

---

## 4. Remaining Limitations

1. MySQL-specific constraint and rollback proofs ran against the dedicated disposable `webdev2_clinic_test` database (`clinic_test` account) so `webdev2_clinic` stayed isolated.
2. `EXPLAIN` was analyzed on the 8-row seed dataset; secondary index benefit (`idx_pet_species`) would only materialize at larger row counts.
3. No password rotation or dedicated low-privilege view definer is implemented yet.
