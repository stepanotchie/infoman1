# INFOMAN1 Week 16 (F4) – Defects and Tested Risks

**Student:** Stephanie Mhay D. De Leon (2510576)  
**Course:** INFOMAN1  
**Linked WEBDEV2 branch:** https://github.com/stepanotchie/webdev2/tree/week16

---

## 1. Fixed Cross-Layer Defects

### Defect 1 — Empty `contactEmail` (`""`) and padded short `name` (`" A "`) hit MySQL `CHECK` constraints (`ERROR 3819`) instead of clean save / `400`
- **Symptom:** An API caller sending `"contactEmail": ""` or `"name": " A "` received `409 Conflict` (`DataIntegrityViolationException`) even though the browser UI intentionally converts empty optional email to `null`.
- **Reproduction:** `POST /api/pets` with `{ "name": " A ", "species": "Dog", "microChipNumber": "MC-2004", "ownerId": 1, "contactEmail": "" }`.
- **Expected vs. Actual:** Empty optional email should save as `NULL` (satisfying `chk_pet_contact`), and a 1-char trimmed name should fail validation with `400 Bad Request` rather than reaching MySQL `chk_pet_name` and returning `409`.
- **Root Cause:** DTOs checked untrimmed string length (`@Size(min = 2)` counted leading/trailing spaces) and lacked `@Size(max = 100)` on `contactEmail`; `PetService` stored untrimmed values without normalizing `""` to `null`.
- **Fix (in WEBDEV2 `week16`):** Updated `CreatePetRequest.java`, `UpdatePetRequest.java`, `PatchPetRequest.java`, and `PetService.java` (`normalizeRequiredText`, `normalizeOptionalEmail`) while keeping all MySQL `CHECK` constraints untouched as the DB safety net.
- **Retest:** `PetServiceTest` and `SecurityAndApiIntegrationTest` both pass after the fix (`managerWithValidCsrfCreatesPetAndNormalizesEmptyEmail` → `201`, `invalidPetPayloadReturns400WithFieldErrors` → `400`).

### Defect 2 — Case-sensitive Java duplicate check vs. MySQL case-insensitive collation (`uk_pet_microchip`)
- **Symptom:** Sending `"mc-1001"` when `"MC-1001"` already existed bypassed `PetRepository.existsByMicroChipNumber("mc-1001")` on case-sensitive checks before hitting MySQL `uk_pet_microchip` (`ERROR 1062`), returning a generic constraint conflict instead of the friendly `DuplicateResourceException` message.
- **Root Cause:** `AppUserRepository` already used `IgnoreCase` for MySQL collation parity, but `PetRepository` did not.
- **Fix (in WEBDEV2 `week16`):** Added `existsByMicroChipNumberIgnoreCase` and `existsByMicroChipNumberIgnoreCaseAndIdNot` in `PetRepository.java` and updated `PetService.java`.
- **Retest:** `PetServiceTest#rejectsCreateWhenMicrochipAlreadyExistsIgnoringCase` and `SecurityAndApiIntegrationTest#duplicateMicrochipReturns409AndMissingPetReturns404` both pass with `409`.

---

## 2. Additional Tested Risks & Honest Limitations

1. **Multi-connection concurrency on last vaccine dose:** `VaccineRepository.findByIdForUpdate` emits `SELECT ... FOR UPDATE` inside `@Transactional`, preventing lost updates structurally, but I have not run a parallel multi-thread stress test on MySQL.
2. **Disposable test database setup (`webdev2_clinic_test`):** Failure/rollback SQL experiments must never run on `webdev2_clinic`. `VaccinationMySqlIntegrationTest` and `verification.sql` target `webdev2_clinic_test` and require a one-time `root` run of `webdev2/db/week16_test_db.sql` before executing locally.
3. **View definer (`root`):** `v_pet_vaccination_report` retains `SQL SECURITY DEFINER` from week 13/15 setup; in production a dedicated low-privilege definer account would be safer.
