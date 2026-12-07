# INFOMAN1 Week 16 (F4) – Lecture: Verified Database Integration

**Student:** Stephanie Mhay D. De Leon (2510576)  
**Course:** INFOMAN1  
**Folder:** `infoman1/week16/`  
**Linked WEBDEV2 submission:** https://github.com/stepanotchie/webdev2/tree/week16

In week 16 I turned my claims about the Pet Clinic database into a reproducible, verifiable test matrix across the application and MySQL `26.7.0`. My SQL checks are in [verification.sql](verification.sql), my 14-case matrix is in [test_matrix.md](test_matrix.md), and my defect diagnoses are in [defects.md](defects.md).

---

## 1. Three meaningful test choices

1. **Case-insensitive microchip uniqueness across Java and MySQL (`uk_pet_microchip`):**  
   Testing `"MC-1001"` vs `"mc-1001"` is more meaningful than "create pet works" because MySQL's `utf8mb4` default collation is case-insensitive (`ai_ci`), while Java string equality and some H2 setups are case-sensitive. Testing the lowercase variant proves that both `PetService` (`existsByMicroChipNumberIgnoreCase`) and MySQL `uk_pet_microchip` agree and return `409 Conflict` without leaving duplicate rows.
2. **Post-write transaction rollback (`vaccine` + `vaccination_record`):**  
   A service unit test with a mocked repository cannot prove that MySQL rolls back an `UPDATE vaccine` after a failure. In `VaccinationMySqlIntegrationTest`, I invoke the real Spring `@Transactional` proxy without `@Transactional` on the test method, throw `IllegalStateException` after `saveAndFlush(...)` sends both SQL writes, and query MySQL from an independent connection to verify both tables retain their before-state.
3. **Least-privilege separation (`clinic_app` vs `clinic_report` vs `clinic_test`):**  
   Testing only from `root` proves nothing about real privilege boundaries. My matrix tests both what the runtime account can do (CRUD + `SELECT ... FOR UPDATE`), what it is denied (DDL `CREATE TABLE`, altering `staff_account`), and what `clinic_report` is limited to (`SELECT` on `v_pet_vaccination_report` only).

---

## 2. Report & aggregate interpretation (hand-calculated vs. MySQL output)

Using the deterministic `seed.sql` dataset (3 owners, 8 pets, 4 vaccines, 6 vaccination records), I calculated the expected report totals by hand and verified them against MySQL `26.7.0` (`evidence/readonly_queries_and_explain.txt`):

| Vaccine (`id`) | Stock (`stock_doses`) | Expected `doses_given` (`COUNT(r.id)`) | Expected `pets_vaccinated` (`COUNT(DISTINCT r.pet_id)`) | Wrong `COUNT(*)` | Why |
|---|---:|---:|---:|---:|---|
| `Rabies` (`1`) | 25 | **2** | **2** | 2 | Buddy (1) and Max (4) each received 1 dose |
| `DHPP` (`2`) | 18 | **3** | **2** | 3 | Buddy received **2 doses** (`dose_number` 1 and 2) and Rocky received 1 → multi-row child join (`3 != 2`) |
| `FVRCP` (`3`) | 12 | **1** | **1** | 1 | Luna (2) received 1 dose |
| `Bordetella` (`4`) | 0 | **0** | **0** | **1** | Zero matching rows in `vaccination_record`; `LEFT JOIN` keeps the parent row so `COUNT(*)` wrongly returns `1`, while `COUNT(r.id)` correctly returns `0` |

Similarly, in `v_pet_vaccination_report` (8 pets): Buddy contributes **3** rows, Luna/Max/Rocky contribute **1** row each, and the 4 unvaccinated pets (Coco, Milo, Nala, Bella) contribute **1** row each with `NULL` vaccine columns (**10 total rows**).

**Why `WHERE` vs `ON` matters on `LEFT JOIN`:**  
If I filter vaccination dates in `WHERE r.date_given >= '2026-02-01'`, SQL rejects all rows where `r.date_given IS NULL`, silently turning the `LEFT JOIN` into an `INNER JOIN` and dropping Coco, Milo, Nala, and Bella (4 rows lost). Putting `AND r.date_given >= '2026-02-01'` inside the `ON` clause filters child matches *before* the outer join pads unmatched pets with `NULL`, preserving all 8 pets with `0` for unmatched pets.

---

## 3. Cross-layer diagnosis: empty `contactEmail` and padded `name` hitting MySQL `CHECK`

- **Symptom:** Sending `POST /api/pets` with `"contactEmail": ""` or `"name": " A "` returned `409 Conflict` (`DataIntegrityViolationException`) instead of saving `NULL` or returning `400 Validation failed`.
- **Cross-layer trace:** Browser/API JSON → Jackson deserialized `CreatePetRequest` → Jakarta `@Email` accepted `""` and `@Size(min = 2)` accepted `" A "` (length 3) → `PetService` passed the raw strings to Hibernate → MySQL `26.7.0` executed `INSERT INTO pet` and rejected them with `ERROR 3819` (`chk_pet_contact` / `chk_pet_name`) → `GlobalExceptionHandler` caught `DataIntegrityViolationException` as `409`.
- **Root-cause fix (at the responsible layer, without weakening constraints):** Kept both MySQL `CHECK` constraints intact, added `@Size(max = 100)` to the DTOs, and updated `PetService` (`normalizeOptionalEmail`, `normalizeRequiredText`) to trim strings, convert `""` to `null`, and reject trimmed names shorter than 2 characters with `400 InvalidRequestException`.
- **Regression:** Verified via `PetServiceTest` and `SecurityAndApiIntegrationTest` (`18/18` passing) and `scripts/security-matrix.ps1` (`10/10` passing).

---

## 4. `EXPLAIN` plan interpretation, index tradeoff & schema evolution

I ran `EXPLAIN` in MySQL `26.7.0` (`evidence/readonly_queries_and_explain.txt`) on the species-filtered vaccination join query:

```text
-> Nested loop left join  (cost=2.45 rows=1.5)
    -> Nested loop left join  (cost=1.93 rows=1.5)
        -> Nested loop inner join  (cost=1.4 rows=1)
            -> Filter: (p.species = 'Dog')  (cost=1.05 rows=1)
                -> Index scan on p using PRIMARY  (cost=1.05 rows=8)
            -> Single-row index lookup on u using PRIMARY (id = p.owner_id)  (cost=0.35 rows=1)
        -> Index lookup on r using uk_pet_vaccine_dose (pet_id = p.id)  (cost=0.525 rows=1.5)
    -> Single-row index lookup on v using PRIMARY (id = r.vaccine_id)  (cost=0.317 rows=1)
```

- **Plan interpretation:** MySQL scans `pet` via `PRIMARY` (`rows=8`) and filters `p.species = 'Dog'` because `species` is unindexed and scanning 8 clustered pages/rows in memory is cheaper than secondary index hops. Every join uses an existing index: `app_user.PRIMARY`, `vaccination_record.uk_pet_vaccine_dose` (leftmost prefix `pet_id`), and `vaccine.PRIMARY`.
- **Index candidate & tradeoff:** Adding `CREATE INDEX idx_pet_species ON pet (species)` would turn the `pet` scan into a ref lookup as `pet` grows into thousands of rows (`GET /api/pets?species=...`). The tradeoff is extra B-tree storage and slightly slower `INSERT`/`UPDATE`/`DELETE` on `pet` because MySQL must maintain the extra index. On 8 rows, adding it is unnecessary; I keep the schema clean and document it as the natural candidate when table size grows.
- **Schema evolution decision:** No additive migration was needed in week 16 because `db/schema.sql`, `db/views.sql`, and `db/week15_auth.sql` already enforce every PK, FK (`ON DELETE RESTRICT`), `UNIQUE`, `CHECK`, and view required by F4.
