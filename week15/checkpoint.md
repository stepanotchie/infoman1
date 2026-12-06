# INFOMAN1 Week 15 (F3) – Checkpoint: Database Accounts and Least Privilege

**Student:** Stephanie Mhay D. De Leon (2510576) ·

**Course:** INFOMAN1

**Folder:** `infoman1/week15/` (https://github.com/stepanotchie/infoman1/tree/main/week15)

**Linked WEBDEV2 submission:** https://github.com/stepanotchie/webdev2/tree/week15

**In one sentence:** the Pet Clinic backend now connects to MySQL as `clinic_app`, which can only run the data operations the application needs, and a second account, `clinic_report`, can only read one approved view; I proved both what they can do and what MySQL refuses.

---

## 1. Environment

| Item | Value |
|---|---|
| MySQL | 26.7.0 (`SELECT VERSION();`), local server on my own machine, I am the administrator |
| Database | `webdev2_clinic` (utf8mb4) |
| Account hosts | all `@'localhost'`, no `@'%'` |
| Application | Spring Boot 4.1.2, Java 17, `spring.jpa.hibernate.ddl-auto=validate` |
| Application repository | https://github.com/stepanotchie/webdev2, branch `week15`, folder = repository root |

## 2. Runtime configuration (variable names only, never values)

| Variable | Used for | Where the value lives |
|---|---|---|
| `DB_URL` | JDBC URL of `webdev2_clinic` | local `.env` (git-ignored); default in `application.properties` is for localhost only |
| `DB_USERNAME` | `clinic_app` (not root) | local `.env`, placeholder in `.env.example` |
| `DB_PASSWORD` | password of `clinic_app` | local `.env` only. There is **no** default password in the code |
| `DDL_AUTO` | Hibernate DDL mode, default `validate` | not set normally |
| `PROVISION_MANAGER_PASSWORD`, `PROVISION_READER_PASSWORD` | WEBDEV2 staff logins (BCrypt-hashed by the app) | local `.env` only, for the one-time provisioning run |

`.env` is in `.gitignore`. Neither the SQL template nor the JavaScript contains a database password.

## 3. Schema and migration ownership

- **Maintainer:** me, as the local administrator in the `mysql` client. The application never uses this identity.
- **Scripts, in order:** `infoman1/week13/schema.sql` → `seed.sql` → `views.sql` (copies are in `webdev2/db/`), then WEBDEV2 `db/week15_auth.sql` (the `staff_account` table), then this week's `access_control.sql`.
- **Runtime:** `clinic_app` has no `CREATE`, `ALTER`, `DROP` or `INDEX`. The application starts with `ddl-auto=validate`, so Hibernate only checks the schema. The app started and ran as `clinic_app`.

## 4. Prior SQL dependencies

| Needed by | Needs |
|---|---|
| Grants on the 5 tables | `schema.sql`, `week15_auth.sql` (for `staff_account`) |
| Grant on `v_pet_vaccination_report` | `views.sql` (MySQL error 1146 if the view does not exist) |

## 5. Permission matrix (summary, full reasoning in [lecture.md](lecture.md))

| Object | `clinic_app` | `clinic_report` |
|---|---|---|
| `app_user`, `pet` | SELECT, INSERT, UPDATE, DELETE | – |
| `vaccine` | SELECT, UPDATE | – |
| `vaccination_record` | SELECT, INSERT | – |
| `staff_account` | SELECT | – |
| `v_pet_vaccination_report` | – | SELECT |
| `v_vaccine_stock_usage` | – | – |
| DDL, GRANT OPTION | – | – |

## 6. Evidence table (allowed and denied operations)

Every test runs in a fresh session of the named identity. The first command in each is `SELECT USER(), CURRENT_USER(), DATABASE();`. The "Actual result" column is copied from my own run; it stays empty until I have the screenshot.

| # | Identity | Input | Expected | Actual result | Evidence file |
|---|---|---|---|---|---|
| E1 | `clinic_app` | `SHOW GRANTS` (after the temporary provisioning grant was revoked) | `staff_account` SELECT only, no DROP/ALTER/GRANT | Confirmed: 5 table grants + USAGE (`app_user`, `pet` full DML; `vaccine` S,U; `vaccination_record` S,I; `staff_account` S). This screenshot was taken **before** I removed the two view grants from the script | `01_show_grants_app.png` (reuse WEBDEV2 `02_show_grants.png`, or retake after re-running the new script) |
| E2 | `clinic_report` | `SHOW GRANTS` | one `SELECT` on `v_pet_vaccination_report` | | `02_show_grants_report.png` |
| E3 | admin | `SHOW CREATE VIEW v_pet_vaccination_report` | `SQL SECURITY DEFINER` | | `03_show_create_view.png` |
| E4 | `clinic_app` (the running application) | create, edit and delete a pet in the browser | **201 / 200 / 204** | Confirmed in WEBDEV2 week 15: create 201, edit 200, delete 204 (matrix S6 also 201) | `04_runtime_crud_201.png`, `04_runtime_crud_200.png`, `04_runtime_crud_204.png` (copies of WEBDEV2 `X4_crud_still_works_*.png`) |
| E5 | `clinic_app` | `CREATE TABLE zz_denied_test (id INT);` | **ERROR 1142** CREATE command denied; `SHOW TABLES LIKE 'zz_denied_test'` is empty | | `05_runtime_ddl_denied.png` |
| E6 | `clinic_report` | `SELECT * FROM v_pet_vaccination_report LIMIT 5;` | rows returned | | `06_report_select_ok.png` |
| E7 | `clinic_report` | `INSERT INTO pet (...) VALUES (...)` | **ERROR 1142** INSERT command denied | | `07_report_write_denied.png` |
| E8 | admin, then `clinic_report` (new session) | `REVOKE SELECT ON ...v_pet_vaccination_report`, then the same SELECT as E6 | `SHOW GRANTS` loses the view; the SELECT fails with **ERROR 1142** | | `08_revoke_then_denied.png` |
| E9 | admin, then `clinic_report` (new session) | `GRANT SELECT ON ...v_pet_vaccination_report`, then the SELECT again | exactly one SELECT on that view; rows come back | | `09_restore_then_ok.png` |

Redaction: no screenshot shows a password (the prompt is empty or covered). The error messages are not secret and are shown in full.

## 7. Reproduce it

```bash
# as administrator, from the folder containing the sanitized template
cp access_control.sql access_control.local.sql        # *.local.sql is git-ignored
# edit ONLY the local copy: replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD>
mysql -u root -p < access_control.local.sql           # type the admin password at the prompt
rm access_control.local.sql
# put the app password in webdev2/.env as DB_PASSWORD, then:  ./mvnw spring-boot:run
# then run the commented tests 4.0 to 4.8 in access_control.sql, each in its own session:  mysql -u clinic_report -p
```

## 8. Issue found and fixed (details in lecture.md section 6)

`SHOW GRANTS` for `clinic_app` had no rows for the two views although `week15_app_user.sql` listed them. The application never queries those views, so I did not add them, and gave the approved view only to `clinic_report` in `access_control.sql`. The already-submitted WEBDEV2 script still lists them; I left it unchanged.

## 9. Limits

- The view definer is `root`. A dedicated, low-privilege definer would be better.
- Local-only accounts. A deployed database would need TLS and a network-restricted host pattern.
- No password rotation process.
- Only one report view is granted to the report user.