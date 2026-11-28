# My Week 13 evidence (INFOMAN1)

I ran everything on my test database `webdev2_clinic_test`, which I built from `schema.sql`, `seed.sql` and `views.sql` in the folder above. The data is fictional, and none of these files show passwords.

The `.sql` files are my exact inputs. The `.txt` and `.json` files are the actual results. The two `.png` files are screenshots of my running application.

## Evidence map

| File | What it is | Requirement |
|---|---|---|
| `01_schema_inspection.sql` / `.txt` | Version, tables and views, `SHOW CREATE TABLE` for every table, and the constraint list | all |
| `02_view_before_after.sql` / `.txt` | My view before and after I change base rows (rolled back at the end) | R5 |
| `03_rejected_inputs.sql` / `.txt` | 9 bad inserts or changes that MySQL must refuse, with the real error codes | R1-R4 |
| `04_view_update_limits.sql` / `.txt` | My attempts to write through the views (refused), then the correct write to the base table | R5b |
| `05_sql_side.txt` | Output of `../compare_queries.sql`: the SQL side of my comparison | R6 |
| `06_app_api_response.json` | The JSON my API returned for `GET /api/pets/1` (the application side, as text) | R6 |
| `07_app_pet_list.png` | My web page showing the pet list read from MySQL | R6 |
| `08_app_pet_detail.png` | My web page showing pet 1 (Buddy) with owner and 3 vaccinations | R6 |

## How I made each file

**Before I start:** I open Git Bash in the `week13` folder, and I use a new empty database so the counts are exactly 3 owners, 4 vaccines, 8 pets and 6 vaccination records.

```
mysql -u root -p -e "CREATE DATABASE webdev2_clinic_test CHARACTER SET utf8mb4"
mysql -u root -p webdev2_clinic_test < schema.sql
mysql -u root -p webdev2_clinic_test < seed.sql
mysql -u root -p webdev2_clinic_test < views.sql
read -s -p "MySQL password: " MYSQL_PWD; export MYSQL_PWD; echo
```

**Files 01 to 05 (SQL side):**

```
mysql -u root --commands -t webdev2_clinic_test < evidence/01_schema_inspection.sql > evidence/01_schema_inspection.txt 2>&1
mysql -u root -t -vvv webdev2_clinic_test < evidence/02_view_before_after.sql > evidence/02_view_before_after.txt 2>&1
mysql -u root -t -vvv --force webdev2_clinic_test < evidence/03_rejected_inputs.sql > evidence/03_rejected_inputs.txt 2>&1
mysql -u root -t -vvv --force webdev2_clinic_test < evidence/04_view_update_limits.sql > evidence/04_view_update_limits.txt 2>&1
mysql -u root -t webdev2_clinic_test < compare_queries.sql > evidence/05_sql_side.txt 2>&1
unset MYSQL_PWD
```

I used `-vvv` so each statement is printed before its result, and `--force` so the rejection scripts continue after each expected error.

**Files 06 to 08 (application side):**

1. In my application's local `.env`, I set `DB_URL` to end with `/webdev2_clinic_test`, so the app reads the same database.
2. I start the app (`./mvnw spring-boot:run`) and check that the log line `Database JDBC URL [...]` names `webdev2_clinic_test`.
3. With the app running, I save the API answer as text:
   ```
   curl -s http://localhost:8080/api/pets/1 > evidence/06_app_api_response.json
   ```
4. I open http://localhost:8080/ and take a screenshot of the pet list, showing "8 total" in the pager, as `07_app_pet_list.png`.
5. I click **Details** on Buddy and take a screenshot of the panel (owner `maria.santos` and 3 vaccinations) as `08_app_pet_detail.png`.

## How I checked the results

| File | What I expect to see |
|---|---|
| `01` | Version `26.7.0`, 4 tables and 2 views, four `SHOW CREATE TABLE` blocks, and PK / UNIQUE / FOREIGN KEY / CHECK constraints |
| `02` | Buddy, then "Buddy Jr.", a new row for Bella, Rabies `doses_given` 2 then 3, and the data restored after `ROLLBACK` |
| `03` | `1062` (T1, T2, T5), `1452` (T3, T4), `3819` (T6, T7), `1048` (T8), `1451` (T9), and a control of 3 / 4 / 8 / 6 |
| `04` | `1288` twice, `1471`, then Rabies stock 24 in the view, then back to 25 |
| `05` | Database `webdev2_clinic_test`, counts 3 / 4 / 8 / 6, and pet 1 Buddy with 3 vaccinations |
| `06` | JSON for pet 1 with the same name, species, microchip and owner as the SQL row in `05` |
| `07` / `08` | The same 8 pets and the same Buddy details as `05` and `06` |