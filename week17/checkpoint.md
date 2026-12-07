# INFOMAN1 Week 17 – Checkpoint: Reproducible Database Release and Handoff

**Student:** Stephanie Mhay D. De Leon (2510576) · **Course:** INFOMAN1 · **Date:** 7 December 2026
**Folder:** `infoman1/week17/` → https://github.com/stepanotchie/infoman1/tree/main/week17
**Application release (dual-course):** https://github.com/stepanotchie/webdev2/tree/week17 — `target/clinic-0.0.1-SNAPSHOT.jar`, Spring Boot `prod` profile, `ddl-auto=validate`

**In one sentence:** the database side of the F5 release is a reviewed, execution-ordered SQL bundle (`release/`) identical to WEBDEV2's `db/`, installed into scoped least-privilege identities, with a rehearsed `mysqldump --single-transaction` backup restored into a separate empty target and verified at row, view, constraint and application level.

---

## 1. Release mapping (app ↔ database must agree)

| Layer | Location | Revision |
|---|---|---|
| Application source | `webdev2` branch `week17` | commit at push time (`git log`) |
| Packaged artifact | `target/clinic-0.0.1-SNAPSHOT.jar` | built by `.\mvnw.cmd clean verify` |
| Schema DDL | `release/schema.sql` ≡ `webdev2/db/schema.sql` | reviewed, no destructive statements |
| Seed data | `release/seed.sql` ≡ `webdev2/db/seed.sql` | fictional only (3 owners, 4 vaccines, 8 pets, 6 records) |
| Report views | `release/views.sql` ≡ `webdev2/db/views.sql` | `v_pet_vaccination_report`, `v_vaccine_stock_usage` |
| Auth table | `release/week15_auth.sql` ≡ `webdev2/db/week15_auth.sql` | `staff_account`, BCrypt `CHECK`, no credentials inside |
| Privileges | `release/access_control.sql` (sanitized template) | placeholders only; `*.local.sql` workflow documented |
| Execution order | `release/README.md` | schema → seed → views → auth → access_control → provision |

No migrations are required: this is a fresh-install release model; schema evolution = edit reviewed SQL + reinstall (documented limitation, shared with WEBDEV2 `lecture.md` §5).

## 2. Requirement matrix

| Requirement | Status | Evidence |
|---|---|---|
| Fresh schema + app setup from submitted material only | ✅ | `setup.md`; app booted against `webdev2_clinic` installed from this bundle |
| Backup restored into different empty DB, source untouched | ✅ | `restore_report.md`; `webdev2_clinic_test` → `webdev2_clinic_restore_check` |
| Restored rows, report, constraints, app workflow verified | ✅ | `evidence/restore_verification.txt`, `evidence/acceptance_run.txt` |
| Runtime least-privilege after restore; no secrets in artifacts | ✅ | `ERROR 1142`/`3819` probes; `SHOW GRANTS`; all SQL templates sanitized |
| ≥5 UAT scenarios with outcomes, tester, date, limitations | ✅ | `uat.md` — 6 scenarios, all Pass, 7 Dec 2026 |
| Handoff docs for maintainer + user | ✅ | `setup.md` (maintainer), WEBDEV2 `user_guide.md` + `API.md` (user/integrator) |

## 3. Evidence paths

- `week17/setup.md` — clean install, config, run, smoke test, backup, safe restore, troubleshooting
- `week17/release/` — `schema.sql`, `seed.sql`, `views.sql`, `week15_auth.sql`, `access_control.sql`, `README.md` (execution order)
- `week17/restore_report.md` — source/target IDs, commands (secrets omitted), counts/rows/views/constraints, app-on-target proof
- `week17/uat.md` + `week17/evidence/acceptance_run.txt` — 6 acceptance scenarios with actual outputs
- `week17/evidence/restore_verification.txt` — full restore rehearsal transcript
- `week17/lecture.md` — architecture/data-flow, backup consistency, portability/security, UAT finding analysis
- WEBDEV2 side: `docs/week17/{setup,user_guide,uat,lecture,checkpoint}.md`, `docs/week17/evidence/` (build log, packaged start/restart logs, API transcript, 4 screenshots), updated `API.md`

## 4. Draft week 18 walkthrough outline (final defense)

Record against pinned revisions (`webdev2@week17`, `infoman1@main` `week17/`). Test data identified per segment:

| Time | Segment | Demo / test data |
|---|---|---|
| 0:00–1:30 | Requirements & scope | F1–F5 feature list; frozen scope statement |
| 1:30–3:00 | ERD & normalization | `schema.sql`: `app_user`, `staff_account`, `pet`, `vaccine`, `vaccination_record`; PK/FK `RESTRICT`/`UNIQUE`/`CHECK` |
| 3:00–4:30 | Views & report query | `views.sql`; `v_pet_vaccination_report` (Buddy 3 rows, unvaccinated pets preserved), `v_vaccine_stock_usage`; mention `EXPLAIN` evidence from week16 |
| 4:30–6:30 | Auth, roles, CRUD | sign-in; reader vs manager; create pet `MC-FINAL-01`; edit; delete-policy `409` on pet 1 |
| 6:30–8:30 | Transaction success + failure | vaccinate pet 5 with in-stock vaccine (record + stock −1 atomic); then Bordetella stock=0 → `409`, DB unchanged |
| 8:30–10:30 | Least privilege | `SHOW GRANTS` for `clinic_app`, `clinic_report`, `clinic_backup`, `clinic_restore_app`; deliberate `CREATE`/negative-`UPDATE` denials |
| 10:30–12:30 | Backup & restore verification | show `restore_report.md` + `restore_verification.txt`; app running on `webdev2_clinic_restore_check` |
| 12:30–14:00 | Limitations & close | in-memory sessions, manual backups/no PITR, fresh-install schema model, local-only rehearsal |

## 5. Known limitations (carried into the defense)

- Logical single-schema backup only; no scheduling/PITR/off-host copy.
- View `DEFINER` portability solved by reinstalling `views.sql`, not by dump editing.
- Delete policies are hard `RESTRICT` (no cascade/soft-delete) — by design.
- Session store in-memory; restart ends sessions (data persists — verified in WEBDEV2 UAT6).
- Local packaged rehearsal only; no public deployment was required or performed.
