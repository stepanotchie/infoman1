# INFOMAN1 Week 13 (F1) - Checkpoint

**Student:** Stephanie Mhay D. De Leon (2510576)
**Project:** Pet Clinic, a MySQL-backed system for owners, pets, vaccines and vaccination records. I use the same database in my WEBDEV2 project.

**This folder:** https://github.com/stepanotchie/infoman1/tree/main/week13

**My application (not copied here):** https://github.com/stepanotchie/webdev2/tree/week13
- Branch: `week13` (I created it from `week11`)
- Location: the root of that branch. My Java code is in `src/main/java/com/clinic/` and my web page is in `src/main/resources/static/`.

Everything the INFOMAN1 grader needs is in this folder: the SQL files, my evidence, and the steps to repeat them. I only link to WEBDEV2 for the application source.

## 1. MySQL version

I ran **MySQL Server 26.7.0**. MySQL changed to calendar versions (year.month.patch) in July 2026, so 26.7 means 2026, July. It is newer than MySQL 9.7 LTS and much newer than the 8.0.16 I need for enforced `CHECK` constraints. My tables use InnoDB. The exact `SELECT VERSION()` result is in the first table of `evidence/01_schema_inspection.txt`. I used MySQL Server as the database, and MySQL Workbench or the `mysql` command only as a client.

## 2. Files in this folder and execution order

| File | Purpose |
|---|---|
| `schema.sql` | Creates the 4 tables with keys, `UNIQUE`, `CHECK` and foreign keys. It owns the schema. |
| `seed.sql` | Adds fictional data: 3 owners, 4 vaccines, 8 pets, 6 vaccination records |
| `views.sql` | Creates 2 views: `v_pet_vaccination_report` (join) and `v_vaccine_stock_usage` (aggregate) |
| `compare_queries.sql` | Read-only queries I use to compare SQL with what the app shows |
| `evidence/` | My test scripts and their results (see `evidence/README.md`) |

I open a terminal in this `week13` folder and run them in this order:

```
mysql -u root -p
CREATE DATABASE webdev2_clinic CHARACTER SET utf8mb4;
USE webdev2_clinic;
source schema.sql
source seed.sql
source views.sql
```

1. `schema.sql` goes first. It creates the parents first (`app_user` and `vaccine`), then `pet`, then `vaccination_record`.
2. `seed.sql` goes second, in the same parent-first order.
3. `views.sql` goes last, because the views need the tables. It uses `CREATE OR REPLACE`, so I can run it again safely.

My files contain no database name and no `DROP` command. To try again, I create a new empty database instead of deleting one. My test runs used a second database, `webdev2_clinic_test`, built from these same three files.

**Who owns the schema:** these SQL files do. My application runs with `ddl-auto=validate`, so it only checks the tables and never creates or changes them.

## 3. How my application connects

My application is a Spring Boot (Java) program with a plain HTML/CSS/JavaScript page. The browser calls my backend, and only the backend talks to MySQL through the JDBC driver. I used the page and the API to show that the app reads the real rows from this database.

To run it, I put my own values in a local `.env` file that Git ignores. The variable names are:

`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `CORS_ALLOWED_ORIGINS`, and `DDL_AUTO` (optional, default `validate`).

My WEBDEV2 repository has `.env.example` with placeholders only. Then I start the app from the root of that branch with `./mvnw spring-boot:run` and open http://localhost:8080/. For my evidence runs I set `DB_URL` to point to `webdev2_clinic_test`, so the page and my SQL output come from the same database.

## 4. My requirements, source files, and evidence

| # | Requirement | Where it lives (SQL / app file) | Test / Evidence file | Expected vs. actual result |
|---|---|---|---|---|
| R1 | Every pet has a real owner | `schema.sql` (`fk_pet_owner`, `owner_id NOT NULL`), `Pet.java`, `PetService.java` | `evidence/03_rejected_inputs.txt` (T3, T9) | **Expected:** reject missing owner (`1452`) and parent delete (`1451`). **Actual:** `ERROR 1452` (T3) and `ERROR 1451` (T9); 0 bad rows added. |
| R2 | Microchip numbers are unique | `schema.sql` (`uk_pet_microchip`), `Pet.java`, `PetService.java` | `evidence/03_rejected_inputs.txt` (T2) | **Expected:** reject duplicate `'MC-1001'` (`1062`). **Actual:** `ERROR 1062`. |
| R3 | No repeated pet + vaccine + dose | `schema.sql` (`uk_pet_vaccine_dose`), `VaccinationRecord.java` | `evidence/03_rejected_inputs.txt` (T5) | **Expected:** reject duplicate `(1, 1, 1)` (`1062`). **Actual:** `ERROR 1062`. |
| R4 | Dose 1 or more, stock 0 or more | `schema.sql` (`chk_vr_dose_number`, `chk_vaccine_stock`) | `evidence/03_rejected_inputs.txt` (T6, T7) | **Expected:** reject `dose_number = 0` and `stock_doses = -1` (`3819`). **Actual:** `ERROR 3819` twice. |
| R5 | The report view shows current data | `views.sql` (`v_pet_vaccination_report`, `v_vaccine_stock_usage`) | `evidence/02_view_before_after.txt` | **Expected:** view reflects base-table changes without recreating, then resets on `ROLLBACK`. **Actual:** "Buddy" became "Buddy Jr.", Bella gained a row, Rabies `doses_given` went `2 → 3`, then reverted. |
| R5b | I cannot write through my views | `views.sql` (`LEFT JOIN` and `GROUP BY` views) | `evidence/04_view_update_limits.txt` | **Expected:** view `UPDATE`/`INSERT` fail (`1288`/`1471`), base-table `UPDATE` reflects in view. **Actual:** `ERROR 1288` (U1, U2), `ERROR 1471` (U3), and Rabies stock `24` appeared in view (U4). |
| R6 | The app shows what SQL returns | `PetController.java`, `OwnerController.java`, `VaccinationController.java`, `static/js/app.js`, `compare_queries.sql` | `evidence/05_sql_side.txt`, `06_app_api_response.json`, `07_app_pet_list.png`, `08_app_pet_detail.png` | **Expected:** SQL, API JSON, and UI show identical counts and Pet #1 details. **Actual:** all three match (8 pets total; Pet #1 Buddy with owner `maria.santos` and 3 vaccinations). |
| - | Schema and constraint inspection | `schema.sql`, `views.sql` | `evidence/01_schema_inspection.txt` | **Expected:** MySQL 26.7.0, 4 tables, 2 views, all PK/FK/UNIQUE/CHECK constraints. **Actual:** verified in `SHOW CREATE TABLE` and `information_schema.table_constraints`. |

## 5. How I captured the evidence

The full step-by-step is in `evidence/README.md`. In short, I ran these in Git Bash from this `week13` folder, against the test database:

```
read -s -p "MySQL password: " MYSQL_PWD; export MYSQL_PWD; echo
mysql -u root --commands -t webdev2_clinic_test < evidence/01_schema_inspection.sql > evidence/01_schema_inspection.txt 2>&1
mysql -u root -t -vvv webdev2_clinic_test < evidence/02_view_before_after.sql > evidence/02_view_before_after.txt 2>&1
mysql -u root -t -vvv --force webdev2_clinic_test < evidence/03_rejected_inputs.sql > evidence/03_rejected_inputs.txt 2>&1
mysql -u root -t -vvv --force webdev2_clinic_test < evidence/04_view_update_limits.sql > evidence/04_view_update_limits.txt 2>&1
mysql -u root -t webdev2_clinic_test < compare_queries.sql > evidence/05_sql_side.txt 2>&1
unset MYSQL_PWD
curl -s http://localhost:8080/api/pets/1 > evidence/06_app_api_response.json
```

`-vvv` writes each statement before its result, so my files show the exact input and the real database answer. `--force` keeps the rejection scripts going after each expected error. I type the password once and never save it in a file. The two screenshots (`07_` and `08_`) are of my running app, taken while it was connected to the same test database.

## 6. My known problems

- My app connects as MySQL `root`. I will switch to a limited account in week 15.
- My old MySQL password is still in older Git commits of my WEBDEV2 repository. I replaced it in MySQL, but the old text stays in the history.
- My rejection tests make MySQL skip some id numbers, because a failed insert still uses one up. That is normal and does not change my data.
- `CHECK` cannot stop a vaccination date in the future, because MySQL does not allow `CURRENT_DATE` inside a check.
- The database stops stock going below 0, but it does not stop me from recording a vaccination when stock is 0 (Bordetella is 0 on purpose). I will fix that in week 14 with a transaction.
- `species` is free text, so "Dog" and "dog" are different values to the database.
- I have no login and no write screen yet (weeks 14 and 15).

## 7. My change log (week 11 to week 13)

- Wrote `schema.sql`, `seed.sql`, `views.sql` and `compare_queries.sql`. I keep identical copies in WEBDEV2 `db/` so the app builds the same database.
- The tables are now owned by my SQL files. The app only validates them.
- Added `stock_doses` to `vaccine`.
- Added my rejection tests, my view before/after test, my view update-limit test and my schema inspection script in `evidence/`.
- Moved my database settings out of the code into `.env`.