# ARGUS Stage Experts (side project)

Two-session crossover reader study for glaucoma experts.

| Session | Material | Storage bucket |
|---|---|---|
| A | AGR2.1 reports **without** DL (480 cases) | `images_480_NoDL` (private) |
| B | AGR2.1 reports **with** DL (480 cases) | `images_480_DL` (private) |

Each reader's arm (`A_first` / `B_first`) and per-session case order come from
`rando_arm` / `rando_case_order`. The second session unlocks once the first is complete.

Derived from the stage 0 site; it uses its **own** Supabase project (`argus_stage_experts`)
and does not touch stage 0 or stage I.

## Registration and login
1. The study team adds each expert's email to `approved_emails` (Supabase dashboard).
2. The expert registers with their email and a password, then clicks the confirmation email.
3. The database assigns the next Reader ID (`ARGUS001`…) and crossover arm when the account is created.
4. The expert logs in with Reader ID + email + password.

## Database
`supabase/migrations/` holds the schema (base copied from stage 0, then the experts/security migration).
The browser's public key cannot read or change any table directly; each signed-in reader
can see only their own registry row, randomisation, responses and survey.
`responses.case_file` records the real `CASE_XXX` shown, alongside the positional `case_id`.

Never commit study PDFs, case keys, seed data or credentials (see `.gitignore`).
