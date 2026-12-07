# INFOMAN1 Week 17 – Acceptance / UAT (≥5 scenarios)

**Student:** Stephanie Mhay D. De Leon (2510576) · **Date:** 7 December 2026 · **Tester:** self, clean session against the running packaged release (`clinic-0.0.1-SNAPSHOT.jar`, `prod` profile)
**System under test:** WEBDEV2 branch `week17` + this folder's `release/` SQL bundle; primary DB `webdev2_clinic`, restore-verified DB `webdev2_clinic_restore_check`.
**Evidence:** `evidence/acceptance_run.txt` (this folder), `evidence/restore_verification.txt`, and the full API/DB transcript `webdev2/docs/week17/evidence/uat_api_transcript.txt` on the paired branch.

| # | Scenario | Steps | Expected | Actual | Result |
|---|---|---|---|---|---|
| A1 | Create / read | `POST /api/pets` valid body → `GET /api/pets/{id}` | `201` create (+`Location`), identical read-back | Pet `id=11 "UAT Release Pup"` created (`201`) and read back field-for-field | **Pass** |
| A2 | Update | `PATCH /api/pets/{id}` `{contactEmail}` | partial update, other fields untouched | `contactEmail` → `uat2@example.com`; name/species/microchip/owner unchanged | **Pass** |
| A3 | Delete-policy behaviour | `DELETE /api/pets/1` (has vaccination records); direct SQL `DELETE FROM pet WHERE id=1` | refused: API `409`, DB `ERROR 1451` FK RESTRICT | API `409`; SQL `ERROR 1451 (23000)`; pet row survives | **Pass** |
| A4 | Report | `GET /api/pets/1/vaccinations`; `v_pet_vaccination_report`, `v_vaccine_stock_usage` on restore target | chronological history; joined report preserves unvaccinated pets; stock math correct | 3 history rows for Buddy; view shows 10 rows incl. 4 NULL-vaccine pets; stock view Rabies 24/3/3, DHPP 17/4/3, FVRCP 12/1/1, Bordetella 0/0/0 (post-restore-usage values) | **Pass** |
| A5 | Atomic workflow incl. rollback | `POST /api/vaccinations` in-stock vaccine, then stock=0 vaccine; verify DB after each | both writes commit together; rejection writes nothing | DHPP: record id 7 + stock 18→17 + records 6→7; Bordetella: `409`, stock stays 0, records stay 7, no orphan row | **Pass** |
| A6 | Restricted runtime after restore | `CREATE TABLE`, negative `UPDATE`, `SHOW GRANTS` as `clinic_restore_app` | DDL denied, CHECK enforced, grants least-privilege | `ERROR 1142` CREATE denied; `ERROR 3819` CHECK denied; grants = DML on `webdev2_clinic_restore_check.*` only | **Pass** |

## Fixes applied during UAT

- **Test-script fix (not product):** CSRF token rotates at login — transcript re-fetches `GET /api/auth/csrf` post-login. Documented in WEBDEV2 `API.md`.
- **Environment fix (not product):** a stale packaged-jar process held port 8080 aimed at `webdev2_clinic_restore_check`; detected via row-count/`AUTO_INCREMENT` mismatch, killed, restarted against `webdev2_clinic`. Recorded in WEBDEV2 `docs/week17/lecture.md` §4.

## Remaining limitations (honest list)

- Deleting an owner/pet with history is refused **by design** (RESTRICT) — users must remove records first; there is no cascade or soft-delete.
- Sessions are in-memory: app restart logs users out (data persists — verified).
- Backup/restore is a documented manual procedure; no scheduling, no PITR.
- Views carry `SQL SECURITY DEFINER`; portability handled by reinstalling `views.sql`, not by editing dumps.
- Local rehearsal only; no public hosting was required or used.
