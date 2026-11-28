# INFOMAN1 Week 13 (F1) - Lecture Notes: Connected Database and Views

**Student:** Stephanie Mhay D. De Leon (2510576) | **Project:** Pet Clinic (shared with WEBDEV2)
**My application:** https://github.com/stepanotchie/webdev2/tree/week13 (at the root of that branch)

## 1. Six requirements I can test

| # | My database or app must... | How I enforce it | How I test it |
|---|---|---|---|
| R1 | Give every pet one real owner | `pet.owner_id` is `NOT NULL` with a foreign key to `app_user` | T3 and T9 in `evidence/03_rejected_inputs.txt` |
| R2 | Never let two pets share a microchip number | `UNIQUE` on `pet.micro_chip_number` | T2 in `evidence/03_rejected_inputs.txt` |
| R3 | Never record the same dose of the same vaccine twice for one pet | `UNIQUE (pet_id, vaccine_id, dose_number)` | T5 in `evidence/03_rejected_inputs.txt` |
| R4 | Keep dose numbers at 1 or more and vaccine stock at 0 or more | `CHECK` constraints | T6 and T7 in `evidence/03_rejected_inputs.txt` |
| R5 | Report every pet with its owner and vaccinations, even pets with none | View `v_pet_vaccination_report` (and test view write limits in `R5b`) | `evidence/02_view_before_after.txt` and `evidence/04_view_update_limits.txt` |
| R6 | Show in the app the same pets that SQL returns | The app reads MySQL; I compare with `compare_queries.sql` | `evidence/05_sql_side.txt`, `06_app_api_response.json`, `07_*.png`, `08_*.png` |

## 2. My baseline audit (end of week 11) and repair plan

I audited my existing Week 11 Spring Boot project (tables, keys, JPA mappings, repositories, endpoints, and tests) and classified each item as **working**, **incomplete**, or **missing**:

| Item | State | What I found at the end of week 11 | What I did in week 13 | Where to check |
|---|---|---|---|---|
| Four tables (`app_user`, `vaccine`, `pet`, `vaccination_record`) | Incomplete | They worked, but Hibernate generated them (`ddl-auto=create`). Nobody could inspect the real SQL, and my data was wiped on every restart. | I wrote `schema.sql` by hand in parent-before-child order. Hibernate now only validates it (`ddl-auto=validate`). | `schema.sql`, `application.properties` |
| JPA entities & keys (`AppUser`, `Pet`, `Vaccine`, `VaccinationRecord`) | Incomplete | `@ManyToOne` FKs (`owner_id`, `pet_id`, `vaccine_id`) and unique constraints existed, but `Pet.species` and `VaccinationRecord.dateGiven` lacked `nullable = false` in Java and there were no SQL `CHECK` constraints. | I kept the JPA mappings aligned with my SQL types/columns and enforced `NOT NULL`, `UNIQUE`, `CHECK`, and `ON DELETE RESTRICT` in `schema.sql`. | `src/main/java/com/clinic/model/*.java`, `schema.sql`, `evidence/01_schema_inspection.txt` |
| Repositories & Pet CRUD API | Working | All four Spring Data JPA repositories existed, and `/api/pets` had working CRUD, DTOs, validation, and `GlobalExceptionHandler` (verified with Postman). | I kept `/api/pets` unchanged, reorganized classes into `controller/service/repository/model/dto/exception/config`, and added read endpoints for owners, vaccines, and pet vaccination history. | `src/main/java/com/clinic/controller/*.java`, `repository/*.java`, `API.md`, `docs/api/pet-clinic.postman_collection.json` |
| Seed data | Incomplete | A startup runner inserted rows on every boot. | I replaced it with a fixed `seed.sql` file and made `PetApiSmokeRunner` opt-in under the `smoke` profile (cleaning up its own test rows). | `seed.sql`, `src/main/java/com/clinic/smoke/PetApiSmokeRunner.java` |
| Views | Missing | None | I added two views (`v_pet_vaccination_report` and `v_vaccine_stock_usage`). | `views.sql` |
| Vaccine stock | Missing | `vaccine` had no stock column. | I added `stock_doses` (`INT NOT NULL DEFAULT 0`, `CHECK (stock_doses >= 0)`). | `schema.sql`, `Vaccine.java` |
| Database credentials | Incomplete | My MySQL `root` password was hard-coded in `application.properties`. | I moved settings to environment variables / `.env` (git-ignored) and added `.env.example` with placeholders. | `.env.example`, `.gitignore`, `application.properties` |
| Browser interface | Missing | I only tested the API in Postman. | I built a plain HTML/CSS/JS read interface in `static/` (`index.html`, `app.js`, `api.js`). | `src/main/resources/static/` |

**Who owns the tables?** My SQL files do. The app runs with `ddl-auto=validate`, so if a table or column is missing, Spring Boot refuses to start. That prevents Hibernate from silently overwriting my constraints or views.

**My feasible repair plan (weeks 13–16):**
- **Done in week 13:** Moved schema/seed/views into SQL scripts, removed secrets from tracked config, added `stock_doses`, added owner/vaccine/vaccination read endpoints, and built the vanilla JS read UI.
- **Planned for week 14:** Add an atomic vaccination workflow that checks `stock_doses > 0`, inserts the `vaccination_record`, and decrements `stock_doses` inside one transaction (fixing the gap where stock `0` does not yet block a new record), plus full browser CRUD.
- **Planned for week 15:** Replace the `root` database connection with a restricted MySQL application account (`GRANT`/`REVOKE`) and add application login/roles.
- **Planned for week 16:** Add automated service/API/database tests beyond manual checks and the opt-in smoke runner.

## 3. My ERD

```mermaid
erDiagram
  APP_USER ||--o{ PET : owns
  PET ||--o{ VACCINATION_RECORD : receives
  VACCINE ||--o{ VACCINATION_RECORD : "is given in"
  APP_USER {
    bigint id PK
    varchar username UK "NOT NULL"
    varchar email "NOT NULL"
    date created_at "NOT NULL"
  }
  VACCINE {
    bigint id PK
    varchar name UK "NOT NULL"
    int stock_doses "NOT NULL, 0 or more"
  }
  PET {
    bigint id PK
    bigint owner_id FK "NOT NULL"
    varchar name "NOT NULL"
    varchar species "NOT NULL"
    varchar micro_chip_number UK "NOT NULL"
    varchar contact_email "NULL"
  }
  VACCINATION_RECORD {
    bigint id PK
    bigint pet_id FK "NOT NULL"
    bigint vaccine_id FK "NOT NULL"
    date date_given "NOT NULL"
    int dose_number "NOT NULL, 1 or more"
  }
```

- One owner has zero or many pets (`app_user` → `pet`). One pet has zero or many vaccination records (`pet` → `vaccination_record`). One vaccine appears in zero or many records (`vaccine` → `vaccination_record`).
- A pet can receive many vaccines, and a vaccine can be given to many pets. That is a real domain many-to-many relationship, so I resolved it with `vaccination_record` in the middle. It is not an empty join table because it also stores `date_given`, `dose_number`, and a composite `UNIQUE (pet_id, vaccine_id, dose_number)` rule.
- Only `pet.contact_email` is nullable (`NULL`). Every other column is a required fact, so I marked it `NOT NULL`.
- My types: `BIGINT` for surrogate keys, bounded `VARCHAR(50/80/100)` for text, `DATE` for dates, and `INT` for counts. I do not store prices or payments yet, so I do not need `DECIMAL`.
- My `app_user` table represents the pet owner (a domain table). In week 15 I may extend it for login, but it does not replace my three other domain tables.
- A foreign key only guarantees that the referenced parent row exists. `CHECK (stock_doses >= 0)` stops negative stock, but it cannot prevent inserting a vaccination when `stock_doses = 0`. I will enforce that workflow rule in a week 14 transaction.

## 4. Functional dependencies, normalization and the anomalies I prevent

These are the functional dependencies in my four tables:

| Table | Dependency | Meaning |
|---|---|---|
| `app_user` | `id → username, email, created_at` | The owner ID determines all owner attributes (`username` is also a candidate key). |
| `vaccine` | `id → name, stock_doses` | The vaccine ID determines its name and remaining stock (`name` is also a candidate key). |
| `pet` | `id → owner_id, name, species, micro_chip_number, contact_email` | The pet ID determines the pet's attributes and its owner (`micro_chip_number` is also a candidate key). |
| `vaccination_record` | `(pet_id, vaccine_id, dose_number) → date_given` (and `id → pet_id, vaccine_id, date_given, dose_number`) | A specific dose of a vaccine for a pet has one `date_given`. |

All four tables are in **third normal form (3NF)**: every cell holds a single atomic value (1NF), every non-key column depends on the full key rather than part of a composite key (2NF), and no non-key column depends transitively on another non-key column (3NF).

- **Update anomaly I prevent:** If I stored `owner_email` directly inside every `pet` row, updating Maria's email would require updating all three of her pets; missing one row would leave conflicting emails for the same person. Storing `email` once in `app_user` means I update one row. The same holds for `vaccine.stock_doses`.
- **Deletion anomaly I prevent:** If owner details lived only inside `pet`, deleting an owner's last pet would erase the owner record too. Keeping `app_user` separate with `ON DELETE RESTRICT` prevents losing owners.
- **Insertion anomaly I prevent:** I can register a new owner in `app_user` or a new vaccine in `vaccine` without inventing a fake pet or dummy vaccination row.
- Repeating `owner_id` in `pet` is not a normalization mistake; foreign-key repetition is how relational tables link without duplicating non-key facts.
- `pet.contact_email` uses the same address as the owner for pet 1 in `seed.sql`, but it represents an optional per-pet emergency/contact email rather than a copy of `app_user.email`.
- One limitation I note honestly: `pet.species` is free text (`VARCHAR(50)`), so `"Dog"` and `"dog"` are distinct strings at the column level. In queries I normalize with `LOWER(species)` (matching Spring Data's `findBySpeciesIgnoreCase`).

## 5. A view is a saved query, not a copy

A view stores a `SELECT` definition, not a copied snapshot. Every time I query it, MySQL executes that `SELECT` against the live base tables.

- `v_pet_vaccination_report` inner-joins `pet` with `app_user` (since every pet must have an owner), then uses `LEFT JOIN` to `vaccination_record` and `vaccine`. The `LEFT JOIN` keeps pets with zero vaccinations (`Coco`, `Milo`, `Nala`, and `Bella` in `seed.sql`), showing `NULL` for their vaccine columns instead of hiding those pets.
- `v_vaccine_stock_usage` uses `GROUP BY v.id, v.name, v.stock_doses` with `COUNT(r.id)` and `COUNT(DISTINCT r.pet_id)`. I used `COUNT(r.id)` instead of `COUNT(*)` because `LEFT JOIN` produces one `NULL`-padded row for unused vaccines (`Bordetella`), and `COUNT(r.id)` returns `0` whereas `COUNT(*)` would wrongly count `1`. `WHERE` filters individual rows before grouping, while `HAVING` filters groups after aggregation (e.g., `HAVING COUNT(r.id) = 0` to find unused vaccines).
- **My live-data proof** (`evidence/02_view_before_after.sql` → `evidence/02_view_before_after.txt`): Inside a transaction, I renamed pet 1 from `"Buddy"` to `"Buddy Jr."` and inserted a Rabies dose 1 record for Bella (pet 8) without touching or recreating either view. Querying the views immediately showed `"Buddy Jr."` on all 3 of pet 1's rows, showed a new vaccination row for Bella, and showed Rabies `doses_given` rise from `2` to `3`. `ROLLBACK` then restored `"Buddy"` and `6` vaccination records.
- **My update-limit proof** (`evidence/04_view_update_limits.sql` → `evidence/04_view_update_limits.txt`): Attempting `UPDATE` on `v_vaccine_stock_usage` (`GROUP BY`) and `v_pet_vaccination_report` (`LEFT JOIN`) failed with `ERROR 1288` (target table not updatable), and `INSERT` into `v_pet_vaccination_report` failed with `ERROR 1471` (target table not insertable-into). Updating the base table `vaccine` (`stock_doses = 24`) succeeded and immediately appeared in `v_vaccine_stock_usage`. So my application writes only to base tables and uses views strictly for reporting.
- A view is also not an automatic security boundary: access depends on its `DEFINER` / `SQL SECURITY` behavior and the caller's privileges, which I will configure in week 15.

## 6. Following one read from the screen to the database and back

1. In the browser, `src/main/resources/static/js/app.js` runs `showPet(1)` when I click **Details** on Buddy and calls `getJson("/api/pets/1")` in `api.js` (alongside `getJson("/api/owners/1")` and `getJson("/api/pets/1/vaccinations")` for the detail panel).
2. `PetController.getPetById` (`@GetMapping("/{id}")`) receives the HTTP `GET` request.
3. `PetService.findById` runs inside `@Transactional(readOnly = true)` and calls `PetRepository.findById(1L)`.
4. Spring Data JPA and Hibernate generate a parameterized `SELECT` query with a bound `?` parameter (no string concatenation of user input).
5. The **JDBC driver** (MySQL Connector/J, managed through Spring Boot's HikariCP connection pool) connects to MySQL using `DB_URL`, `DB_USERNAME`, and `DB_PASSWORD` from `.env`, sends the prepared query, and manages closing the statement/result set and returning the connection to the pool (`open-in-view=false`).
6. MySQL returns the row, `PetService.toDTO` converts the `Pet` entity into `PetDTO` (avoiding lazy-loading or circular JSON issues), Spring serializes it to JSON, and `app.js` writes the fields into the DOM using `textContent`.

I verified this path end-to-end across SQL (`evidence/05_sql_side.txt`), the JSON API (`evidence/06_app_api_response.json`), and the browser (`evidence/07_app_pet_list.png`, `evidence/08_app_pet_detail.png`): all three show 8 pets total and pet 1 (`Buddy`, `Dog`, `MC-1001`, `maria.santos@example.com`) with 3 vaccinations.

An ORM like Hibernate does not replace the JDBC driver or MySQL: the driver still carries every SQL statement, and MySQL still enforces the schema constraints. If a database or runtime error occurs, `GlobalExceptionHandler` logs the details on the server and returns a safe `ErrorResponse` JSON message (`"An unexpected error occurred"` on `500`) without exposing connection strings or passwords, and `api.js` displays a short user-friendly message.

## 7. Why my password stays out of the repository

Anything I commit stays in Git history for anyone who clones the repository. Earlier in `webdev2`, my MySQL `root` password was committed inside `application.properties`. Now `application.properties` uses `${DB_PASSWORD:}`, while my real values live in a local `.env` file excluded by `.gitignore`. Only `.env.example` with placeholder values is committed. The browser never holds database credentials: it calls the Spring Boot API over HTTP, and only the backend connects to MySQL.

Because removing a password from the latest commit does not erase it from Git history, I treat that old password as leaked and replaced it in MySQL.

## 8. Connection problems I diagnosed

I troubleshoot in order: server running → host/port reachable → database exists → credentials accepted → tables exist → query/mapping correct.

1. **`Access denied for user 'root'@'localhost' (using password: NO)`** — *Credentials accepted* step. MySQL was running and reachable, but Spring Boot sent an empty password because `.env` was missing/not loaded. I fixed it by setting `DB_PASSWORD` in `.env` and launching `./mvnw spring-boot:run` from the repo root (so `spring.config.import=optional:file:./.env[.properties]` loads it), rather than bypassing credentials.
2. **`Unknown database 'webdev2_clinic_empty'`** — *Database exists* step. My `CREATE DATABASE` statement had not been executed yet. I ran `SHOW DATABASES;`, saw it was absent, created the empty database, loaded `schema.sql`/`seed.sql`/`views.sql`, and reconnected.
3. **App connected to `webdev2_clinic` instead of `webdev2_clinic_test`** — *Tables/target check*. The startup log (`Database JDBC URL [...]`) showed the wrong schema because I had exported `DB_URL` in a different terminal window. Setting `DB_URL` in `.env` fixed it, and renaming a test row confirmed the browser was reading `webdev2_clinic_test`.