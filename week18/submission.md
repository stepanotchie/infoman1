# INFOMAN1 Week 18 – Final Submission

**Student:** Stephanie Mhay D. De Leon (2510576) — sole contributor
**Folder:** `infoman1/week18/` → https://github.com/stepanotchie/infoman1/tree/main/week18
**Final application (dual-course):** https://github.com/stepanotchie/webdev2/tree/finals — vanilla JS → Spring Boot REST → MySQL, `target/clinic-0.0.1-SNAPSHOT.jar`
**Unlisted walkthrough video:** `PASTE_YOUTUBE_UNLISTED_URL_HERE` — combined WEBDEV2+INFOMAN1 recording with timestamp index below (replace before submitting; verify signed-out playback).

## Timestamp index

| Time | Chapter | INFOMAN1 focus |
|---|---|---|
| 0:00–1:30 | Identity & release | student, problem, repo/folder, app branch `finals`, matching SQL bundle |
| 1:30–4:00 | Architecture trace | request path incl. DB layer (shared chapter) |
| 4:00–6:30 | Data design | ERD, PK/FK cardinalities, constraints, one FD + normalization decision, delete policy |
| 6:30–10:00 | Running application CRUD | pets + owners create/read/update/delete, invalid/duplicate rejection, delete-policy 409, MySQL row inspection |
| 10:00–13:00 | Negative & security | anonymous 401, reader 403, missing-CSRF 403 vs valid token, logout |
| 13:00–16:00 | Transactions & savepoints | vaccinate success (record + stock −1 atomic), out-of-stock 409 zero-change, SQL `SAVEPOINT`/`ROLLBACK TO`/`ROLLBACK` demo, `FOR UPDATE` concurrency |
| 16:00–19:00 | Access control | `clinic_app` DML-only grants, `clinic_report` view-only, denied DDL/CHECK, week-15 revoke/restore evidence |
| 19:00–21:30 | Testing & release | 21/21 automated tests, fixed defect, packaged startup, env var names |
| 21:30–23:30 | Verification & recovery | restore rehearsal: dump → separate target → counts/views/constraints → app on `clinic_restore_app` |
| 23:30–25:00 | Individual defense & limitations | own design/transaction/access-control choices, one bug diagnosis, honest limits |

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
