# INFOMAN1 Week 16 Evidence Index

| File | What it shows | Status |
|---|---|---|
| `readonly_queries_and_explain.txt` | Real MySQL `26.7.0` (`clinic_app@localhost`) output for the 10-row pet vaccination join, 4-row vaccine aggregate (`COUNT(r.id)` vs `COUNT(DISTINCT r.pet_id)` vs `COUNT(*)`), and `EXPLAIN` plan | **Collected (6 Dec 2026)** |
| `verification_run.txt` | Real MySQL `26.7.0` (`clinic_test@localhost` on `webdev2_clinic_test`) output of `verification.sql` (§1 reports + `WHERE` vs `ON`, §3 `ROLLBACK`, §4 `EXPLAIN`) plus deliberate §2 constraint errors (`ERROR 1062`, `1452`, `1451`, `3819`) | **Collected (7 Dec 2026)** |
| `../../webdev2/docs/week16/evidence/full_suite_run2.txt` (in WEBDEV2 repo `week16` branch) | `.\mvnw.cmd test` (`21/21 PASS`, including `VaccinationMySqlIntegrationTest` commit, rollback, and MySQL constraint assertions) | **Collected (7 Dec 2026)** |
