-- ARGUS stage experts: two-session crossover (A = AGR2.1 No-DL, B = AGR2.1 DL)
-- and tightened security. Applied on top of 20261204000001_base_schema_from_stage0.sql.
--
-- Summary
--   * The anon (public) key can no longer read or change any table.
--   * Sign-up is restricted to approved_emails by a trigger on auth.users, which also
--     assigns the Reader ID, so the browser never touches the counter or the allowlist.
--   * Each signed-in reader sees only their own registry row, randomisation,
--     responses and survey. No updates or deletes from the browser.
--   * Study PDFs are in private buckets, readable only by registered readers.

begin;

-- ── 1. Structure changes ─────────────────────────────────────────────
alter table public.reader_registry add column if not exists user_id uuid unique;
alter table public.responses       add column if not exists case_file text;  -- the real CASE_XXX shown
alter table public.responses        alter column user_id set default auth.uid();
alter table public.survey_responses alter column user_id set default auth.uid();

alter table public.rando_arm        add constraint rando_arm_reader_id_key unique (reader_id);
alter table public.rando_arm        add constraint rando_arm_arm_chk      check (crossover_arm in ('A_first','B_first'));
alter table public.reader_registry  add constraint reader_registry_arm_chk check (crossover_arm in ('A_first','B_first'));
alter table public.rando_case_order add constraint rando_case_order_session_chk check (session in ('A','B'));
alter table public.responses        add constraint responses_session_chk  check (session in ('A','B'));

create index if not exists rando_case_order_reader_idx on public.rando_case_order (reader_id, session, presentation_order);
create index if not exists responses_user_idx          on public.responses (user_id);
create index if not exists survey_responses_user_idx   on public.survey_responses (user_id);

-- ── 2. Remove every policy inherited from stage 0 ────────────────────
drop policy if exists "Allow anon read counter"              on public.reader_counter;
drop policy if exists "Allow anon update counter"            on public.reader_counter;
drop policy if exists "Authenticated read counter"           on public.reader_counter;
drop policy if exists "Authenticated update counter"         on public.reader_counter;
drop policy if exists "Allow anon select on registry"        on public.reader_registry;
drop policy if exists "Allow registry insert"                on public.reader_registry;
drop policy if exists "Allow select registry"                on public.reader_registry;
drop policy if exists "Allow public read of approved emails" on public.approved_emails;
drop policy if exists "Allow update approved emails"         on public.approved_emails;
drop policy if exists "Authenticated insert own survey"      on public.survey_responses;
drop policy if exists "Readers view own survey"              on public.survey_responses;
drop policy if exists "Authenticated insert responses"       on public.responses;
drop policy if exists "Readers view own responses"           on public.responses;
drop policy if exists "Authenticated read arm"               on public.rando_arm;
drop policy if exists "Authenticated read case order"        on public.rando_case_order;

-- ── 3. Remove the blanket GRANT ALLs ─────────────────────────────────
revoke all on all tables    in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;
alter default privileges for role postgres in schema public revoke all on tables    from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on functions from public, anon, authenticated;

-- ── 4. Functions ─────────────────────────────────────────────────────
-- Reader ID generator: now callable only from inside the database.
create or replace function public.generate_reader_id() returns text
  language plpgsql security definer set search_path = ''
as $$
declare next_num int;
begin
  update public.reader_counter set last_number = last_number + 1
   where id = 1 returning last_number into next_num;
  if next_num is null then
    raise exception 'ARGUS: reader_counter row missing';
  end if;
  return 'ARGUS' || lpad(next_num::text, 3, '0');
end $$;
revoke all on function public.generate_reader_id() from public, anon, authenticated;

-- The signed-in reader's ID (from the registry, never from editable user metadata).
create or replace function public.my_reader_id() returns text
  language sql stable security definer set search_path = ''
as $$ select reader_id from public.reader_registry where user_id = auth.uid() $$;
revoke all on function public.my_reader_id() from public, anon;
grant execute on function public.my_reader_id() to authenticated;

-- Pre-check for the registration form: returns only 'ok', 'not_approved',
-- 'registered' or 'invalid'. Never returns any email or ID.
create or replace function public.registration_status(p_email text) returns text
  language plpgsql stable security definer set search_path = ''
as $$
declare e text := lower(trim(p_email));
begin
  if e is null or e = '' then return 'invalid'; end if;
  if not exists (select 1 from public.approved_emails where lower(email) = e) then return 'not_approved'; end if;
  if exists (select 1 from public.reader_registry where lower(email) = e) then return 'registered'; end if;
  return 'ok';
end $$;
revoke all on function public.registration_status(text) from public;
grant execute on function public.registration_status(text) to anon, authenticated;

-- Runs inside Supabase Auth when an account is created: enforces the allowlist,
-- assigns the next Reader ID and its crossover arm, and records the registration.
create or replace function public.handle_new_reader() returns trigger
  language plpgsql security definer set search_path = ''
as $$
declare
  e   text := lower(new.email);
  rid text;
  arm text;
begin
  if not exists (select 1 from public.approved_emails where lower(email) = e) then
    raise exception 'ARGUS: email not approved for this study';
  end if;
  if exists (select 1 from public.reader_registry where lower(email) = e) then
    raise exception 'ARGUS: email already registered';
  end if;
  rid := public.generate_reader_id();
  select crossover_arm into arm from public.rando_arm where reader_id = rid;
  if arm is null then
    raise exception 'ARGUS: no randomisation available for %', rid;
  end if;
  insert into public.reader_registry (reader_id, email, crossover_arm, user_id)
       values (rid, e, arm, new.id);
  update public.approved_emails set reader_id = rid where lower(email) = e;
  new.raw_user_meta_data := coalesce(new.raw_user_meta_data, '{}'::jsonb)
                            || jsonb_build_object('reader_id', rid);
  return new;
end $$;
revoke all on function public.handle_new_reader() from public, anon, authenticated;

drop trigger if exists argus_on_auth_user_created on auth.users;
create trigger argus_on_auth_user_created
  before insert on auth.users
  for each row execute function public.handle_new_reader();

-- ── 5. Policies: signed-in readers, own rows only ────────────────────
-- approved_emails and reader_counter: RLS on, no policies, no grants => no browser access.

grant select on public.reader_registry to authenticated;
create policy "Reader reads own registry row" on public.reader_registry
  for select to authenticated using (user_id = (select auth.uid()));

grant select on public.rando_arm to authenticated;
create policy "Reader reads own arm" on public.rando_arm
  for select to authenticated using (reader_id = (select public.my_reader_id()));

grant select on public.rando_case_order to authenticated;
create policy "Reader reads own case order" on public.rando_case_order
  for select to authenticated using (reader_id = (select public.my_reader_id()));

grant select, insert on public.responses to authenticated;
grant usage on sequence public.responses_id_seq to authenticated;
create policy "Reader inserts own responses" on public.responses
  for insert to authenticated
  with check (user_id = (select auth.uid()) and reader_id = (select public.my_reader_id()));
create policy "Reader reads own responses" on public.responses
  for select to authenticated using (user_id = (select auth.uid()));

grant select, insert on public.survey_responses to authenticated;
grant usage on sequence public.survey_responses_id_seq to authenticated;
create policy "Reader inserts own survey" on public.survey_responses
  for insert to authenticated
  with check (user_id = (select auth.uid()) and reader_id = (select public.my_reader_id()));
create policy "Reader reads own survey" on public.survey_responses
  for select to authenticated using (user_id = (select auth.uid()));

-- ── 6. Storage: two private buckets, registered readers only ─────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('images_480_NoDL', 'images_480_NoDL', false, 5242880, array['application/pdf']),  -- Session A
  ('images_480_DL',   'images_480_DL',   false, 5242880, array['application/pdf'])   -- Session B
on conflict (id) do nothing;

create policy "Registered readers read study PDFs" on storage.objects
  for select to authenticated
  using (bucket_id in ('images_480_NoDL', 'images_480_DL')
         and (select public.my_reader_id()) is not null);

commit;
