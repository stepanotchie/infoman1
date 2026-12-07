# Release SQL Bundle (`infoman1/week17/release/`)

This folder contains the reviewed, exact SQL definitions matching **WEBDEV2 branch `week17`** (`spring.jpa.hibernate.ddl-auto=validate`). No destructive `DROP DATABASE` or `DROP TABLE` statements are included.

## Execution Order (into a new empty database)

1. Create an empty database as MySQL administrator (`root`):
   ```sql
   CREATE DATABASE webdev2_clinic CHARACTER SET utf8mb4;
   ```
2. Install schema, seed, views, and staff authentication table in exact parent-before-child order:
   - `schema.sql` (creates `app_user`, `vaccine`, `pet`, `vaccination_record` with PKs, FKs `ON DELETE RESTRICT`, `UNIQUE`, `CHECK`)
   - `seed.sql` (loads fictional deterministic baseline data: 3 owners, 4 vaccines, 8 pets, 6 vaccination records)
   - `views.sql` (creates `v_pet_vaccination_report` and `v_vaccine_stock_usage`)
   - `week15_auth.sql` (creates `staff_account` with BCrypt format `CHECK`; contains no accounts or passwords)
3. Copy `access_control.sql` to a git-ignored `access_control.local.sql`, replace placeholders (`<LOCAL_*_PASSWORD>`), run as `root`, then delete `access_control.local.sql`.
4. Provision the two fictional staff accounts using WEBDEV2's `provision` profile (see `../setup.md`).
