# INFOMAN1 Week 14 Lecture Notes (F2)

**Name:** Stephanie Mhay D. De Leon
**Folder:** `week14/`

## 1. Business Invariant and Transaction Boundary

- **Business invariant:** Vaccine stock must never go below 0, and every dose taken from stock must have exactly one `vaccination_record`. A pet cannot get the same vaccine dose number twice.
- **Transaction boundary in SQL:** In `transactions.sql` I start with `START TRANSACTION`. Both the `vaccine` update and the `vaccination_record` insert run on the same connection. I `COMMIT` if both worked and `ROLLBACK` if something failed.
- **Transaction boundary in the app:** In my WEBDEV2 project, `VaccinationService.vaccinate()` has `@Transactional`. The controller calls it directly, so the call goes through Spring's proxy. I do not catch the exceptions inside it, and they are all `RuntimeException`s, so a failure rolls back both writes.

## 2. ACID Properties in This Implementation

- **Atomicity:** In scenario 2, DHPP stock went from 18 to 17, then the record insert failed (`ERROR 1062`). After `ROLLBACK` the stock was 18 again and no record was added. My app does the same: after a forced failure it returned `500`, and DHPP stayed at 16 with 11 records.
- **Consistency:** The database keeps the rules true with `CHECK (stock_doses >= 0)`, the `UNIQUE (pet_id, vaccine_id, dose_number)` rule and the foreign keys. After all scenarios, `stock_doses + doses_given` is still 27 / 21 / 13 / 0, the same as the seed totals.
- **Isolation:** `SELECT ... FOR UPDATE` locks the vaccine row until I commit or roll back, so another transaction cannot change that stock in the middle of my work. Other connections also cannot see my uncommitted changes.
- **Durability:** After the `COMMIT` in scenario 1, a separate connection showed FVRCP at 11 and Milo's new record. I did not restart MySQL to test this further.

## 3. Full Rollback vs. Savepoint Rollback

- `ROLLBACK` undoes everything since `START TRANSACTION` and ends the transaction. In scenario 2, the insert failed, but the stock change was still waiting (DHPP showed 17) until I ran `ROLLBACK`. Then it went back to 18.
- `SAVEPOINT` marks a point inside the same transaction. In scenario 3:
  1. Rabies stock went from 25 to 24, and I created `SAVEPOINT after_stock_update`.
  2. I inserted a record for Coco. Both changes were visible inside the transaction.
  3. `ROLLBACK TO SAVEPOINT` removed only Coco's record. Rabies stayed at 24, and the transaction was still open.
  4. The final `ROLLBACK` brought Rabies back to 25.

## 4. Concurrency Risk and Safe CRUD Decisions

- **Race condition:** Two people giving the last dose at the same time can both read "1 left", both save "0" and both add a record, so there would be 1 dose and 2 records. I avoid it with `SELECT ... FOR UPDATE` and a guarded update (`WHERE id = ? AND stock_doses > 0`) that must change exactly 1 row. I explained this but did not test it with two sessions.
- **Safe CRUD:** The app uses bound parameters (Spring Data/Hibernate), never SQL built from text. Before an update or delete, the service finds the record by primary key (`404` if missing). Deleting an owner who has pets, or a pet that has vaccination records, returns `409`, and the foreign keys (`ON DELETE RESTRICT`) refuse it too. I did not disable foreign key checks and I did not delete history silently.
