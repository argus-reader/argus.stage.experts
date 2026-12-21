-- Expert survey: years in practice as a glaucoma specialist since fellowship training.
alter table public.survey_responses add column if not exists years_glaucoma text;
