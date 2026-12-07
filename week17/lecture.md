# INFOMAN1 Week 17 – Lecture Notes: Reproducible Database Release, Backup/Restore and Handoff

**Student:** Stephanie Mhay D. De Leon (2510576) · **Course:** INFOMAN1 · **Folder:** `infoman1/week17/` · **Paired app:** WEBDEV2 branch `week17`

This is the fifth and final development milestone. The feature set was already complete after F4; week 17 froze scope and turned the system into a *reproducible release*: a reviewed SQL bundle, scoped database identities, a rehearsed backup→restore cycle into a separate target, and handoff documentation a stranger could follow.

## 1. Release architecture and data flow

```
maintainer (root, one-time)                runtime (every boot)
─────────────────────────────               ─────────────────────────
CREATE DATABASE webdev2_clinic             java -jar clinic-0.0.1-SNAPSHOT.jar
  └─ schema.sql   (tables, PK/FK/CHECK)      --spring.profiles.active=prod
  └─ seed.sql     (fictional baseline)         │
  └─ views.sql    (2 report views)              ├─ Spring Boot serves static UI + /api/**
  └─ week15_auth.sql (staff_account)            ├─ Security: session cookie + CSRF + roles
  └─ access_control.sql (users & grants)        └─ clinic_app ──► MySQL webdev2_clinic
        │                                              (SELECT/INSERT/UPDATE/DELETE only)
        └─ clinic_app / clinic_report / clinic_backup /
           clinic_restore(_app) — each scoped to its job
```

The key architectural decision is **separation of schema installation from runtime**. Hibernate runs `ddl-auto=validate`: it checks entity↔table agreement at startup and never creates or alters anything. Therefore the runtime identity `clinic_app` needs no DDL — and cannot perform any. If schema and entities drift, startup fails loudly; the fix is always "update the reviewed SQL", never "let the app mutate production".

## 2. Backup consistency and restore strategy

A backup that has never been restored is an assumption, so I rehearsed the full cycle on disposable databases:

- **Source:** `webdev2_clinic_test` (synthetic data), exported with `mysqldump -u clinic_backup -p --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-masking-policies --skip-add-locks`. `--single-transaction` gives a consistent InnoDB snapshot without locking writers; it does **not** protect against concurrent DDL, so schema was frozen during the rehearsal. The dump excludes `CREATE DATABASE`/`USE` and `mysql.*` system tables — verified by inspecting the 21,908-byte file before import.
- **Target:** brand-new empty `webdev2_clinic_restore_check`; the working `webdev2_clinic` was never touched. Import ran as `clinic_restore`, an identity granted schema+DML rights **on that target only** — not a general admin.
- **Verification:** identical row counts (3/4/8/6/2), selected business rows, both report views, and deliberate constraint probes (`ERROR 1451` FK, `ERROR 3819` CHECK, `ERROR 1142` no-DDL) — all in `evidence/restore_verification.txt`.
- **Application proof:** the packaged JAR was pointed at the target as `clinic_restore_app` (least-privilege, no DDL); startup `validate` passed and real workflows wrote rows 17–18 into the restore schema only.

**Consistency limits I accept:** logical (not physical) backup, single schema, single host, no binlog/PITR. That is sufficient for this project's scope and is stated plainly in `checkpoint.md`.

## 3. Portability and security decisions

- **View `DEFINER` problem:** `mysqldump` emitted 2 `DEFINER=` clauses tied to source accounts — non-portable. Resolution: views are owned by the SQL bundle (`release/views.sql`), re-created by the target maintainer; I did not embed admin credentials or edit dumps to fake portability.
- **Grants are not data:** `mysql.user` grants do not travel inside a table dump. All identities (`clinic_app`, `clinic_report`, `clinic_backup`, `clinic_restore`, `clinic_restore_app`) are provisioned from the sanitized `access_control.sql` template with `<...>` password placeholders filled into a git-ignored `*.local.sql` copy that is deleted after use. No real password appears in any submitted file.
- **Least privilege end-to-end:** app runtime = table DML only; report identity = one view; backup = `SELECT, SHOW VIEW` on source; restore = DDL+DML on target only; provisioning grant on `staff_account` is temporary and revoked. After restore, `clinic_restore_app` still cannot `CREATE` (`ERROR 1142`) — proven in `evidence/acceptance_run.txt` §E.
- **Secrets:** none committed; `.env*` files are git-ignored, `.env.example` documents names only, `setup.md` uses interactive prompts.

## 4. One UAT finding, analysed

During acceptance testing I initially saw vaccination writes "succeed" (HTTP 200, `remainingStock` decremented) yet the development database showed no new row. Root cause was **not** the transaction code: a leftover `clinic-0.0.1-SNAPSHOT.jar` process from an earlier session still owned port 8080 and was connected to `webdev2_clinic_restore_check`. The writes had correctly committed — into the *restore target*.

Two lessons feed the release design:

1. **Verify which database a running app actually uses** — the startup log prints `Database JDBC URL`; `checkpoint.md`/`setup.md` now tell maintainers to check it. Row-count/`AUTO_INCREMENT` mismatches were the tell.
2. **The restore rehearsal paid off immediately** — because `webdev2_clinic_restore_check` existed and was app-wired, the "wrong database" writes were harmless, inspectable, and even became extra evidence that the restored schema supports the full workflow. A backup you have actually restored is worth more than a dump you assume works.

## 5. Final preparation (week 18 defense outline)

Draft recording sequence — requirements → ERD/normalization → CRUD → joined report/view → successful and failed transaction → least privilege → restore verification — with concrete test data is in `checkpoint.md` §4 and mirrors the WEBDEV2 outline. I will record only against the pinned `week17`/`main` revisions after this checkpoint is pushed.
