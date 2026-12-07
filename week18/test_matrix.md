# INFOMAN1 Week 18 – Final Test Matrix & Executed Evidence

**Student:** Stephanie Mhay D. De Leon (2510576) · **Release:** WEBDEV2 `finals` + `week18/release/` SQL bundle · **Run:** 7 December 2026, MySQL 26.7.0

## 1. Executed test layers (final totals)

| Layer | Where | Result |
|---|---|---|
| Service unit tests | WEBDEV2 `src/test` (10) | pass — part of 21/21 suite (`webdev2/docs/week18/evidence/mvnw_test_finals.txt`) |
| API/security tests (H2, real filter chain) | WEBDEV2 (8) | pass |
| Real-MySQL integration (commit, post-write rollback, constraints) | WEBDEV2 `VaccinationMySqlIntegrationTest` on `webdev2_clinic_test` (3) | pass |
| Live security matrix | `webdev2/scripts/security-matrix.ps1`, week16 run | 10/10 pass (week16 evidence) |
| Browser UAT | 6 scenarios vs packaged JAR | 6/6 pass (`webdev2/docs/week17/uat.md`, transcript in `week18/evidence/`-equivalent on webdev2) |
| SQL verification script | `week16/verification.sql` on `webdev2_clinic_test` | pass (`week16/evidence/verification_run.txt`) |
| Report/EXPLAIN checks | `week16/evidence/readonly_queries_and_explain.txt` | pass |

## 2. Week-18-specific executed evidence (this folder)

| Evidence file | What it proves | Result |
|---|---|---|
| `evidence/savepoint_demo.txt` | `SAVEPOINT`/`ROLLBACK TO SAVEPOINT` partial rollback vs full `ROLLBACK`, on `webdev2_clinic_test` as `clinic_test` (DML-only) | write B undone, A+C committed; second txn fully rolled back; DB restored to seed afterwards |
| `evidence/restore_verification.txt` | `mysqldump --single-transaction` of `webdev2_clinic_test` → empty `webdev2_clinic_restore_check`: identical counts (3/4/8/6/2), view rows, `ERROR 1451`/`3819`/`1142` probes, `clinic_restore_app` grants | pass |
| `evidence/acceptance_run.txt` | 6 acceptance scenarios: create/read, update, delete-policy (`ERROR 1451`), report views on restored DB, atomic workflow + rollback, post-restore privilege denial | 6/6 pass |
| `release/` + `release/README.md` | reviewed schema/seed/views/auth SQL byte-identical to WEBDEV2 `db/` on `finals` + sanitized `access_control.sql` privilege template + execution order | installs cleanly (executed in week17 rehearsal) |

## 3. Account & privilege matrix (verified live)

| Account | Scope | Allowed | Denied (proven) |
|---|---|---|---|
| `clinic_app@localhost` | `webdev2_clinic` | DML on app tables, `SELECT staff_account` | DDL, views, other schemas |
| `clinic_report@localhost` | report view | `SELECT v_pet_vaccination_report` | base tables writes, other views |
| `clinic_test@localhost` | `webdev2_clinic_test` | DML (test runner) | DDL (`.*` grant is DML-only by design) |
| `clinic_backup@localhost` | `webdev2_clinic_test` | `SELECT, SHOW VIEW` | writes, DDL |
| `clinic_restore@localhost` | `webdev2_clinic_restore_check` | schema+DML on target only | source DB, `mysql.*` |
| `clinic_restore_app@localhost` | restore target | least-privilege DML | `CREATE` → `ERROR 1142`, bad CHECK → `ERROR 3819` |

Revoke/restore behaviour evidence (admin grant removed → operation denied → grant restored → operation succeeds): `week15/evidence/08a_revoke_admin.png`, `08b_revoke_then_denied.png`, `09a_restore_admin.png`, `09b_restore_then_ok.png`.

## 4. Requirements → evidence map

| Final-scope item | Evidence |
|---|---|
| ≥3 related tables, keys/constraints, normalization | `release/schema.sql`; `lecture.md` §1 |
| Fictional seed data | `release/seed.sql` (3 owners, 4 vaccines, 8 pets, 6 records) |
| CRUD two principal resources + invalid/duplicate/delete-policy | `acceptance_run.txt` §A–C; webdev2 UAT2 |
| Join-based view/report, updates with base data | `restore_verification.txt` §4–5; `acceptance_run.txt` §C |
| Atomic multi-record workflow, success + failure/rollback | `acceptance_run.txt` §D; webdev2 UAT5; MY2 integration test |
| SQL savepoint evidence | `evidence/savepoint_demo.txt` |
| Restricted runtime + read-only report accounts | §3 matrix; week15 PNGs |
| Negative tests | API 400/401/403/404/409 in transcript; `ERROR 1451/3819/1142` probes |
| Reproducible setup + restore evidence | `setup.md`; `restore_report.md` (week17) + `restore_verification.txt` |

## 5. Defects fixed during the project (carried into final)

- Week 16: duplicate-resource `500` → semantic `409` (exception-handler layer + regression test); validation/collation alignment fixes (`week16/defects.md`).
- Week 17: CSRF-token rotation documented for API clients; stale-process/wrong-DB diagnosis (`webdev2/docs/week17/lecture.md` §4).
- No open defects on `finals`.
