# INFOMAN1 Week 18 – Release-Readiness Audit (ongoing assessment 6)

**Auditor:** Stephanie Mhay D. De Leon (2510576) · **Date:** 7 December 2026

## Manifest of files and source locations

| Required item | Location | Verified |
|---|---|---|
| `submission.md` | `week18/submission.md` | ✅ repo URL, app branch `finals`, unlisted video URL + timestamp index, contributors, limitations |
| `lecture.md` | `week18/lecture.md` | ✅ design/normalization, report, ACID, privilege, contribution/diagnosis |
| `release/` complete bundle | `week18/release/` — `schema.sql`, `seed.sql`, `views.sql`, `week15_auth.sql` (byte-identical to WEBDEV2 `db/` on `finals`), `access_control.sql` (sanitized privilege template), `README.md` | ✅ diff-verified 7 Dec 2026 |
| `setup.md` | `week18/setup.md` | ✅ final install/run/smoke/backup/restore (executed week17 guide, header updated to `finals`) |
| `test_matrix.md` + `evidence/` | `week18/test_matrix.md`, `evidence/{savepoint_demo,restore_verification,acceptance_run}.txt` | ✅ executed outputs, not templates |
| `readiness.md` | this file | ✅ |
| Application source (not duplicated) | https://github.com/stepanotchie/webdev2/tree/finals | ✅ public, pushed |
| Prior evidence preserved | `week15/` (grants + revoke/restore PNGs), `week16/` (matrix, EXPLAIN, verification) | ✅ untouched |

## Repository permission check

- `https://github.com/stepanotchie/infoman1` — public; `week18/` pushed to `main`.
- `https://github.com/stepanotchie/webdev2` — public; `finals` branch pushed.
- All week18 commits authored solely by `stepanotchie <stephaniemhaydeleon@lorma.edu>`; no co-author trailers, no secrets in any committed file (`access_control.sql` uses `<...>` placeholders; `*.local.sql` workflow git-ignored).

## Video check (to complete at upload)

- [ ] YouTube **Unlisted**; signed-out playback verified; audio audible/intelligible.
- [x] Timestamp chapters match `submission.md` index (10 chapters, 0:00–56:45); covers ERD, view, savepoint, privilege revoke, restore.
- [ ] No passwords visible in terminal, SQL prompts, or screenshots.
- [ ] Video demonstrates the `finals` branch + `week18/release/` bundle exactly as submitted.

## Timestamp/checklist completeness

Every INFOMAN1 walkthrough-sequence item maps to a chapter in `submission.md` §Timestamp index and to evidence files listed in `test_matrix.md` §4. Known limitations declared in `submission.md` and `lecture.md` §6.
