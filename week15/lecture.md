# INFOMAN1 Week 15 (F3) – Lecture: Database Accounts and Least Privilege

**Student:** Stephanie Mhay D. De Leon (2510576) · 

**Course:** INFOMAN1

**Folder:** `infoman1/week15/` · 

**Shared application:** WEBDEV2 Pet Clinic, https://github.com/stepanotchie/webdev2/tree/week15

Until week 14 my Spring Boot application could connect to MySQL as an account with much more power than it needs. This week the application runs as a restricted account, a second account can only read one approved report, and I can show both what these accounts **can** do and what MySQL **refuses**. My executed results are in [checkpoint.md](checkpoint.md) and `evidence/`. The SQL is in [access_control.sql](access_control.sql).

---

## 1. Four identities, four jobs

| Identity | Who or what it is | Used for | Lives where |
|---|---|---|---|
| **End users** (`clinic.manager`, `clinic.reader`) | People who sign in to the clinic page | Decide *which person may do which action* (application roles READER / MANAGER) | Rows in the `staff_account` table, **not** MySQL accounts |
| **`clinic_app`@`localhost`** | The **runtime** database identity of the Spring Boot backend | Runs the SQL the application really needs (CRUD on my tables) | MySQL account, password only in my local `.env` as `DB_PASSWORD` |
| **`clinic_report`@`localhost`** | The **reporting** identity | Reads one approved report view and nothing else | MySQL account, password only in my head/password manager |
| **Schema maintainer / administrator** (local `root`) | Me, in an admin tool | Creates tables, views and accounts, runs the migration scripts and the provisioning | Never used by the application, never in `.env`, never in the frontend |

The key distinction: many people log in to the **application**, but the backend always talks to MySQL through **one** database identity. MySQL never sees "clinic.manager". It sees `clinic_app`. So two separate layers decide what is possible:

- **Application layer (WEBDEV2):** Spring Security roles decide whether a *person* may delete a pet (READER gets 403, MANAGER gets 204).
- **Database layer (this week):** MySQL privileges decide what SQL the *backend connection* can run at all. Even if I had a bug that let a READER reach a delete method, or an SQL-injection bug, `clinic_app` still could not drop a table, because it holds no such privilege.

A disabled Delete button is neither of these. It is only a convenience in the page.

---

## 2. Permission matrix (written before the grants)

`C` = CREATE (DDL), `S` = SELECT, `I` = INSERT, `U` = UPDATE, `D` = DELETE, `–` = nothing.

| Object | Schema maintainer (root) | `clinic_app` (runtime) | `clinic_report` | Why |
|---|:---:|:---:|:---:|---|
| `app_user` (pet owners) | all | **S I U D** | – | The owner page creates, edits and deletes owners |
| `pet` | all | **S I U D** | – | Full pet CRUD in the application |
| `vaccine` | all | **S U** | – | The app reads vaccines and decreases `stock_doses`. It never creates or deletes a vaccine, so no INSERT/DELETE |
| `vaccination_record` | all | **S I** | – | A given dose is history. It is added and read, never edited or deleted |
| `staff_account` | all | **S** | – | Login only reads the account and its BCrypt hash. The app can never create or change an account, so it cannot promote itself to MANAGER through SQL |
| `v_pet_vaccination_report` (view) | all | – | **S** | The one approved report |
| `v_vaccine_stock_usage` (view) | all | – | – | Not approved for the report user, and the application does not query it |
| Schema (CREATE / ALTER / DROP / INDEX) | **yes** | **no** | **no** | The application starts against a schema that a maintainer already installed |
| `GRANT OPTION`, other databases | yes | no | no | An application must not hand out privileges |

Deletion was the question I asked table by table. `DELETE` is only granted on `app_user` and `pet`, because those are the only two tables where the application really deletes rows (and a pet with vaccination records is refused with a 409 by my own business rule anyway).

---

## 3. Why least privilege, and why a host scope

**Least privilege** means: if the application account is stolen (a leaked `.env`, a vulnerable library, an SQL-injection bug), the attacker gets only what the application could already do. With `root` they could read every database on the server and drop all of them. With `clinic_app` they can change clinic rows (bad, but contained), but they cannot alter the schema, read other databases, create users or touch the accounts table. The same idea applies to the report user: a spreadsheet that connects as `clinic_report` can only read one report, so leaking its password exposes one report.

**Host scope:** in MySQL an account is `'user'@'host'`, and `'clinic_app'@'localhost'` and `'clinic_app'@'%'` are two **different** accounts, with possibly different passwords and grants. I create only `@'localhost'` because the application and the database run on my own machine. A `@'%'` account would accept connections from any machine that can reach port 3306, which is a convenience I do not need. In the evidence, `SELECT USER(), CURRENT_USER()` shows which one actually matched: `USER()` is who connected (client and host as I typed it), `CURRENT_USER()` is the account whose privileges apply.

**Migration separation:** the SQL scripts in `db/` (`schema.sql`, `seed.sql`, `views.sql`, `week15_auth.sql`) create everything, run by me as administrator. The application runs with `spring.jpa.hibernate.ddl-auto=validate`: Hibernate only **checks** that my entities match the tables and never runs `CREATE` or `ALTER`. That is why `clinic_app` needs no DDL privilege to start. I never used `ddl-auto=update`, which would have tempted me to give the runtime account `ALTER`.

---

## 4. GRANT, REVOKE and the effective permission

`GRANT` adds a privilege to an account and `REVOKE` removes **that** privilege. What a user can really do is the **union of everything granted** to them (global, database, table, column level, and roles). So after a `REVOKE`, I do not just trust the statement: I (1) run `SHOW GRANTS` to see the list, and (2) reconnect as the user and run the formerly allowed query. If it still works, some other, broader grant or role is still supplying the permission, and I have to find it.

My test (steps 4.5–4.8 in `access_control.sql`): as `clinic_report` read the view, then as admin `REVOKE SELECT ON …v_pet_vaccination_report`, then in a new `clinic_report` session the same query fails with error 1142, then as admin I restore **only** `SELECT` on that one view and verify again. The restore re-grants exactly the intended privilege, not `ALL`, and not on the whole database.

Account changes with `CREATE USER` / `GRANT` / `REVOKE` take effect without `FLUSH PRIVILEGES`. That command is only needed if someone edits the `mysql.*` system tables by hand, which I never do.

---

## 5. View security: why `clinic_report` can read a view but not the tables

A view has an `SQL SECURITY` setting. My `views.sql` does not state it, so MySQL uses the default, **`DEFINER`**, and the definer is the account that ran `CREATE VIEW` (my administrator). With definer security the view runs with the **definer's** privileges. That is why `clinic_report` needs `SELECT` on the **view only**: it never needs `SELECT` on `pet`, `app_user`, `vaccine` or `vaccination_record`. The view's `SELECT` list is also the data filter: the report exposes pet name, species, owner **username**, vaccine name, dose number and date, but not owner e-mail or anything from `staff_account`.

With `SQL SECURITY INVOKER` the caller would need the underlying table privileges as well, which defeats the purpose of a restricted report account. I use definer security on purpose, and I did not give `clinic_report` any base-table privilege. A view only restricts data if the user cannot reach the base tables another way. I confirm it by showing that a `SELECT` or `INSERT` on `pet` is denied for `clinic_report`.

`SHOW CREATE VIEW` shows the actual security setting and the definer (`evidence/03_show_create_view.png`). A caution I noted: a definer of `root` is powerful. In a real deployment I would create the view with a dedicated low-privilege definer.

---

## 6. Diagnosis of one real issue: the view grants that were not there

**Symptom.** After I ran `db/week15_app_user.sql` and revoked the temporary provisioning grant, `SHOW GRANTS FOR 'clinic_app'@'localhost'` listed only six rows (`USAGE`, and the five table grants). The script also contains two `GRANT SELECT` lines for the views `v_pet_vaccination_report` and `v_vaccine_stock_usage`, but there were no view rows in the output (`evidence/02_show_grants.png` in WEBDEV2 week 15).

**Investigation.** (1) I read the output rather than assuming the script had worked: a `GRANT` on an object that does not exist fails with error 1146, so a missing row means the statement did not take effect. (2) I searched the application source for the two view names. The Java code never queries them. They are only read by my SQL scripts (for example `db/compare_queries.sql`), not by the backend.

**Root cause.** The output alone does not tell me why those statements had no effect on my server, so I asked the more important question: does `clinic_app` need them? It does not. The runtime account never reads the views, so the grants were an over-grant in my script. Even if they had worked, they would have broken least privilege. (Separately, I must run `views.sql` before any grant on a view, otherwise MySQL answers error 1146.)

**Fix.** I removed both view grants from `clinic_app` and gave the approved view only to the new `clinic_report` account (`access_control.sql`). The older script in my WEBDEV2 repository (already submitted) still lists those two view grants. They are not in effect on my server and `clinic_app` does not need them, so I left that repository unchanged and `access_control.sql` is the correct, current version. The application still starts (`ddl-auto=validate`) and CRUD still works as `clinic_app`.

**Lesson.** Reading `SHOW GRANTS` is the only reliable way to know the effective permissions, and a missing grant is not always a bug. Sometimes the correct answer is to remove the line from the script.

---

## 7. Secrets and runtime configuration

- The application reads `DB_URL`, `DB_USERNAME` and `DB_PASSWORD` from the environment or a local `.env` (git-ignored). `application.properties` has no password. `.env.example` has placeholders only.
- `access_control.sql` contains the tokens `<LOCAL_APP_PASSWORD>` and `<LOCAL_REPORT_PASSWORD>`. I replace them only in a local copy (`access_control.local.sql`, git-ignored), run it with the admin password typed at the prompt (never `-p<password>` on the command line, which would show in shell history and screenshots), and delete the local copy.
- No root or admin password, and no database password at all, is in the JavaScript. The browser only talks to my API.
- In screenshots I show grants and error messages, never a password. Where a prompt is visible I show it empty.

---

## 8. What I learned and what I would still improve

- Application roles and database privileges answer different questions, and I need both. `clinic_app` cannot be told apart by MySQL for different staff members.
- Testing from root proves nothing. Every denial in my evidence comes from a **fresh session of the restricted account**, with `USER()` and `CURRENT_USER()` shown first.
- Still open: the view definer is `root` (should be a dedicated account), the accounts are local-only (a deployed server would need TLS between app and database and a host-restricted account on that network), and the passwords have no rotation schedule.