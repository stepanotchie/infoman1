# INFOMAN1 Week 14 Checkpoint Report (F2)

**Name:** Stephanie Mhay D. De Leon

**INFOMAN1 Repo:** https://github.com/stepanotchie/infoman1 (`week14/`)

**Linked WEBDEV2 Application:** https://github.com/stepanotchie/webdev2 (branch `week14`, application root `/`)

## 1. Prerequisites and Execution Order

Run in this order on a new disposable database (I used `webdev2_clinic_f2`):
1. `week13/schema.sql`
2. `week13/seed.sql`
3. `week13/views.sql`
4. `week14/transactions.sql` (commit, failure with rollback, and savepoint)

No new migration this week. My week 13 schema already has InnoDB, `CHECK (stock_doses >= 0)`, the `UNIQUE` rules and the `ON DELETE RESTRICT` foreign keys.

```bash
mysql -u root -p -e "CREATE DATABASE webdev2_clinic_f2 CHARACTER SET utf8mb4"
mysql -u root -p webdev2_clinic_f2 < week13/schema.sql
mysql -u root -p webdev2_clinic_f2 < week13/seed.sql
mysql -u root -p webdev2_clinic_f2 < week13/views.sql
mysql -u root -p --force -v -t webdev2_clinic_f2 < week14/transactions.sql > week14/evidence/sql_transactions_output.txt
# a NEW command = a separate connection, to check the committed result
mysql -u root -p -v -t webdev2_clinic_f2 -e "SELECT CONNECTION_ID() AS my_connection_id; SELECT id, name, stock_doses FROM vaccine ORDER BY id; SELECT id, pet_id, vaccine_id, dose_number, date_given FROM vaccination_record WHERE pet_id IN (1, 3, 5) ORDER BY id; SELECT COUNT(*) AS vaccination_records FROM vaccination_record;" > week14/evidence/second_connection_check.txt
```

I ran these commands inside the mysql client using `tee`, so the evidence files show the `mysql>` prompts. The comment at the top of `transactions.sql` names `webdev2_clinic_test` only as an example; I ran it on `webdev2_clinic_f2`.

## 2. Requirements and Evidence Mapping

| Requirement | Database / App Artifact | Evidence File |
|---|---|---|
| REQ-1: Persisted CRUD for `pet` and `app_user` (owner) | `PetController`, `OwnerController`, `PetService`, `OwnerService` (`webdev2` `week14`) | Pet: `evidence/01_create_pet.png` (create `201`, row in MySQL), `02_update_pet.png` (update `200`), `03_delete_pet.png` (delete `204`, then an empty set in MySQL). Owner: `04_add_owner.png`, `05_edit_owner.png`, `06_delete_owner.png`. Postman run of the API: `pet_api_run_01.png` |
| REQ-2: Delete policy with `409`, without disabling FK checks | `PetService.delete`, `OwnerService.delete`, `ON DELETE RESTRICT` | `evidence/10_owner_has_pets_409.png` (owner with pets cannot be deleted; the owner is still in MySQL), `evidence/11_pet_has_records_409.png` (pet with 3 records cannot be deleted; MySQL still shows 3 records) |
| REQ-3: Atomic vaccination workflow | `VaccinationController` -> `VaccinationService.vaccinate` (`@Transactional`) -> `VaccineRepository.findByIdForUpdate` -> `saveAndFlush` | code path in section 4 below, `evidence/vaccine_stock_before.png`, `vaccine_used.png`, `vaccine_stock_after.png` |
| REQ-4: Commit and failure rollback after the first write (SQL + app) | `week14/transactions.sql` scenarios 1 and 2, forced failure in the app | `evidence/sql_transactions_output.txt`, `evidence/w3_before.png`, `w3_500.png`, `w3_after.png` |
| REQ-5: Savepoint partial rollback vs full rollback | `week14/transactions.sql` scenario 3 (`SAVEPOINT after_stock_update`) | `evidence/sql_transactions_output.txt` |

## 3. Actual vs Expected Results

| Check | Expected | Actual Observed Result | Status |
|---|---|---|---|
| SQL scenario 1 (`COMMIT`) | FVRCP `12 -> 11` (`ROW_COUNT() = 1`), record #7 for Milo added | A separate connection showed FVRCP 11, 7 records, and Milo's record | Pass |
| SQL scenario 2 (failure + `ROLLBACK`) | DHPP lowered to 17, duplicate dose fails, `ROLLBACK` restores 18 | `ERROR 1062` happened, DHPP was 17 until `ROLLBACK`, then 18, and no row was added | Pass |
| SQL scenario 3 (savepoint) | `ROLLBACK TO SAVEPOINT` removes Coco's record and keeps Rabies at 24, final `ROLLBACK` restores 25 | Confirmed step by step in `sql_transactions_output.txt` | Pass |
| Invariant after all scenarios | `stock_doses + doses_given` stays 27 / 21 / 13 / 0 | Matched the seed totals | Pass |
| App CRUD (`pet` and `owner`) | `201`, `200`, `204`, `400`, `404`, `409` where expected | Status codes and MySQL rows matched (create, update, delete and owner screenshots `01` to `06`, invalid input `07_invalid_fields.png`, missing record `08_missing_404.png`, duplicate microchip `09_duplicate_409.png`, and `pet_api_run_01.png`) | Pass |
| App vaccination commit | One `POST` lowers FVRCP 12 -> 11 and adds a record | `vaccine_stock_before.png`, `vaccine_used.png`, `vaccine_stock_after.png` | Pass |
| App out of stock | Vaccine with 0 stock returns `409` and records nothing | `vaccine_out_of_stock.png`: "No vaccination was recorded" | Pass |
| App failure rollback | A forced failure after both writes leaves no change | `500` returned, DHPP stayed 16 and records stayed 11 (`w3_before.png`, `w3_500.png`, `w3_after.png`) | Pass |

## 4. Application Transaction Code Path

`POST /api/vaccinations` -> `VaccinationController.vaccinate` -> `VaccinationService.vaccinate()` (`@Transactional`, lines 76-107). Inside the method, in order: load the pet, lock the vaccine with `findByIdForUpdate` (`SELECT ... FOR UPDATE`), return `409` if stock is 0, pick the dose number, lower the stock (write 1), `saveAndFlush` the record (write 2), then commit when the method returns. The controller calls the service directly, so Spring's proxy is used. Nothing is caught inside the method, and all exceptions are `RuntimeException`s, so a failure rolls back both writes. Code: https://github.com/stepanotchie/webdev2/blob/week14/src/main/java/com/clinic/service/VaccinationService.java

## 5. Known Issues and Notes

- I explained the last-dose race in `lecture.md`, but I did not test it with two sessions.
- I did not restart MySQL to test durability.
- My app still connects as `root` and has no login. I will fix that in week 15.
- The test switch `FAIL_AFTER_WRITE` must stay off outside my rollback test.

## 6. Evidence Files

- [evidence/sql_transactions_output.txt](evidence/sql_transactions_output.txt)
- [evidence/second_connection_check.txt](evidence/second_connection_check.txt)
- CRUD screenshots: `01_create_pet.png`, `02_update_pet.png`, `03_delete_pet.png`, `04_add_owner.png`, `05_edit_owner.png`, `06_delete_owner.png`, `07_invalid_fields.png`, `08_missing_404.png`, `09_duplicate_409.png`, `10_owner_has_pets_409.png`, `11_pet_has_records_409.png`, `pet_api_run_01.png`
- Transaction screenshots: `vaccine_stock_before.png`, `vaccine_used.png`, `vaccine_stock_after.png`, `vaccine_out_of_stock.png`, `w3_before.png`, `w3_500.png`, `w3_after.png`
- Code path: https://github.com/stepanotchie/webdev2/blob/week14/src/main/java/com/clinic/service/VaccinationService.java