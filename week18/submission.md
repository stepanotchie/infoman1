# INFOMAN1 Week 18 – Final Submission

**Student:** Stephanie Mhay D. De Leon (2510576) — sole contributor
**Folder:** `infoman1/week18/` → https://github.com/stepanotchie/infoman1/tree/main/week18
**Final application (dual-course):** https://github.com/stepanotchie/webdev2/tree/finals — vanilla JS → Spring Boot REST → MySQL, `target/clinic-0.0.1-SNAPSHOT.jar`
**Unlisted walkthrough video:** https://youtu.be/zftFuuU2Jcg — combined WEBDEV2+INFOMAN1 recording "Pet Clinic - Full-Stack Release and Walkthrough" with timestamp index below (verify signed-out playback).

## Timestamp index

| Time | Chapter | INFOMAN1 focus |
|---|---|---|
| 0:00–2:00 | Identity & what I built | student, Pet Clinic problem, repo/folder, app branch `finals`, matching SQL bundle |
| 2:00–5:00 | How a request travels | request path incl. DB layer through security → controller → service → repository → MySQL |
| 5:00–8:00 | Data design | five tables, PK/FK cardinalities, constraints, normalization decision, delete policy, report view LEFT JOIN |
| 8:00–13:00 | Running application demo | pets CRUD, owner relationship selection, filter/sort/pagination, delete-policy 409 vs allowed delete |
| 13:00–16:00 | Negative & security | anonymous 401, CSRF token rotation (stale 403 vs fresh 200), reader 403s, logout → 401 |
| 16:00–19:30 | Transactions & savepoints | vaccinate success (record + stock −1 atomic), out-of-stock 409 zero-change verified in MySQL, SQL `SAVEPOINT`/`ROLLBACK TO`/`ROLLBACK` demo, `FOR UPDATE` concurrency |
| 19:30–22:00 | Access control | `clinic_app` DML-only grants, `clinic_report` view-only, `clinic_backup`/`clinic_restore*` scopes, denied DDL 1142 / CHECK 3819, week-15 revoke/restore evidence |
| 22:00–24:30 | Testing & release | 21/21 automated tests, fixed defect story, packaged startup, env var names |
| 24:30–26:30 | Verification & recovery | restore rehearsal: dump → separate target → counts/views/constraints → app on `clinic_restore_app`, grants re-provisioning note |
| 26:30–28:00 | Individual defense & limitations | own design/transaction/access-control choices, one bug diagnosis, honest limits |

## Document index

- `week18/setup.md` — final install/run/smoke-test/backup/restore steps (carried from executed week-17 guide)
- `week18/release/` — `schema.sql`, `seed.sql`, `views.sql`, `week15_auth.sql` byte-identical to WEBDEV2 `db/` on `finals`; `access_control.sql` is the expanded sanitized privilege template (same `clinic_app` grants as `db/week15_app_user.sql` plus report/backup/restore identities); `README.md` execution order on `finals`
- `week18/lecture.md` — design/normalization rationale, report interpretation, ACID/privilege explanation, individual contribution & diagnosis
- `week18/test_matrix.md` + `week18/evidence/` — executed tests, savepoint demo, restore rehearsal, acceptance run
- Backup/restore procedure & report: `week17/restore_report.md` + `week17/setup.md` §2 (deterministic `mysqldump` generation steps; backup file itself is regenerable, not committed)
- `week18/readiness.md` — separate ongoing-assessment-6 audit
- Prior milestone evidence preserved: `week15/` (account grants + revoke/restore PNGs), `week16/` (test matrix, EXPLAIN, verification SQL)

## Contributor declaration & known limitations

Sole work of Stephanie Mhay D. De Leon (2510576). Limitations: logical single-schema backup (no PITR/scheduling), view `DEFINER` handled by reinstalling `views.sql`, hard `RESTRICT` delete policies by design, in-memory app sessions, local rehearsal only. Full list in `lecture.md` §6 and WEBDEV2 `docs/week18/submission.md`.
