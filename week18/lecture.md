# INFOMAN1 Week 18 – Final Lecture Notes: Relational Design, Views, ACID and Privilege Defense

**Student:** Stephanie Mhay D. De Leon (2510576) · **Folder:** `infoman1/week18/` · **App:** WEBDEV2 `finals` branch

## 1. Problem, requirements and relational design

Pet Clinic tracks pet owners, their pets, available vaccines and vaccination history. Requirements traced to schema (`release/schema.sql`):

| Requirement | Schema realization |
|---|---|
| ≥3 related domain tables | `app_user` (owners) → `pet` → `vaccination_record` → `vaccine`; plus `staff_account` for auth |
| Justified keys | surrogate `BIGINT AUTO_INCREMENT` PKs; `UNIQUE` on `app_user.username`, `vaccine.name`, `pet.micro_chip_number`, `(pet_id, vaccine_id, dose_number)`, `staff_account.username` — each prevents a named anomaly (duplicate owner login, duplicate chip, duplicate dose) |
| Referential integrity | FKs `pet.owner_id→app_user`, `vaccination_record.pet_id→pet`, `.vaccine_id→vaccine`, all `ON DELETE RESTRICT` — a parent with history cannot be silently removed (delete-policy = deliberate `409`, verified `ERROR 1451`) |
| Constraints | `CHECK` on `stock_doses >= 0`, positive lengths, `staff_account` BCrypt hash format — enforced by MySQL 8.0.16+ (`ERROR 3819` proven) |
| Normalization | `vaccination_record` holds only `pet_id, vaccine_id, dose_number, date_given` — no pet/vaccine names duplicated (those live once in parent tables); `dose_number` is derived (`max+1` under lock), not a stored counter that could drift |
| One functional dependency I defend | `vaccination_record.dose_number` depends on `(pet_id, vaccine_id)` history, not on time — storing it per-record preserves "3rd DHPP dose" semantics that a bare date cannot reconstruct; the unique triple makes it a key-backed fact |

## 2. Views and report interpretation

- `v_pet_vaccination_report` — `pet ⨝ app_user` (owner) `LEFT JOIN vaccination_record ⨝ vaccine`. The `LEFT JOIN` is the point: unvaccinated pets (`Coco`, `Milo`, `Nala`, `Bella`) appear with `NULL` vaccine columns instead of disappearing — an inner join would lie about clinic coverage. Observed: 10 rows on the restore target after app usage, dose numbers correct per pet.
- `v_vaccine_stock_usage` — per-vaccine `stock_doses`, `COUNT(r.id)` doses given vs `COUNT(DISTINCT r.pet_id)` pets vaccinated — the distinct count exposes repeat vaccinations of the same pet, which a naive count would hide.
- Views reflect base data immediately (verified: post-restore vaccination rows 17–18 appear in the report without any view change).

## 3. ACID, transactions, concurrency and savepoints

The atomic workflow `POST /api/vaccinations` performs two writes — `vaccination_record` INSERT + `vaccine.stock_doses` UPDATE — inside one Spring `@Transactional` boundary. Success proof: DHPP stock 18→17 and record id 7 committed together (`evidence/acceptance_run.txt` §D). Failure proof: Bordetella stock=0 → `409`, and direct SQL shows **zero** partial change — the business check runs before any write, and any mid-transaction exception would roll back both.

**Concurrency:** `vaccineRepository.findByIdForUpdate` issues `SELECT … FOR UPDATE`; two simultaneous last-dose vaccinations serialize on the InnoDB row lock — the loser re-reads stock 0 and gets `409`. Dose numbering is computed under the same lock, so no duplicate `dose_number`.

**Savepoint vs full rollback** (`evidence/savepoint_demo.txt`, run on disposable `webdev2_clinic_test` as `clinic_test`): inside one transaction — write A (stock −1), `SAVEPOINT sp_after_a`, write B (pet rename), `ROLLBACK TO SAVEPOINT sp_after_a` undid **only** B (name restored, A kept), write C, `COMMIT` persisted A+C; a second transaction ending in plain `ROLLBACK` undid everything. Partial rollback is surgical; full rollback is total — the application uses the transaction boundary (equivalent to full rollback on failure), while savepoints exist for finer-grained recovery inside longer units of work.

## 4. Privilege, integration and recovery rationale

Four scoped identities, each justified:

| Identity | Grants | Why |
|---|---|---|
| `clinic_app` | DML on 5 tables, `SELECT staff_account` | runtime needs no DDL — `ddl-auto=validate` means drift fails at boot, never silently mutates |
| `clinic_report` | `SELECT` on `v_pet_vaccination_report` only | reporting reads the approved view, nothing else |
| `clinic_backup` | `SELECT, SHOW VIEW` on source | consistent `--single-transaction` dumps without write/admin rights |
| `clinic_restore` / `clinic_restore_app` | schema+DML on `webdev2_clinic_restore_check` only / least-privilege DML on target | restore is a maintainer op on a disposable target; the app-on-target proof uses the same restricted shape as production |

Denied-operation proofs: `CREATE TABLE` → `ERROR 1142`, negative stock → `ERROR 3819`, view write → denied (week15 evidence `05`–`07` PNGs), revoke→denied / restore→ok sequence (`08a`–`09b` PNGs in `week15/evidence/`). **Recovery:** `mysqldump --single-transaction --no-tablespaces` of `webdev2_clinic_test` → empty `webdev2_clinic_restore_check` → identical counts, views, constraints (`evidence/restore_verification.txt`); grants are **not** in dumps — provisioned from `release/access_control.sql`; view `DEFINER` portability solved by reinstalling `views.sql`, never by embedding admin credentials.

## 5. Individual contribution and diagnosis

I designed the schema, wrote all SQL, the JPA/service layer, the `FOR UPDATE`+`@Transactional` workflow, the security chain, the vanilla UI, the three-layer test suite, the release SQL bundle and every document/evidence file. **One actual diagnosis:** during week-17 UAT, vaccination writes returned success yet the dev DB showed no rows — root cause was a stale packaged-jar process still bound to :8080 connected to `webdev2_clinic_restore_check`, proven by `AUTO_INCREMENT`/row-count mismatch; fixed operationally and converted into a documented startup-log JDBC-URL check. Earlier, week-16 defect D-series: duplicate-resource `500`→semantic `409` fixed at the exception-handler layer with regression test.

## 6. Known limitations

Logical single-schema backup only (no PITR/off-host/scheduling); `SQL SECURITY DEFINER` views require `views.sql` reinstall for portability; delete policies are hard `RESTRICT` (no cascade/soft-delete); app sessions in-memory (restart ends sessions, data persists); local rehearsal only — no public hosting; schema evolves by reviewed-SQL reinstall, no migration framework.
