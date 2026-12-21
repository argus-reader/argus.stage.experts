-- Expert survey: age, gender, years in practice since specialist training, country of practice.
-- The stage_0 optometry columns (year_of_qualification, therapeutic_endorsement,
-- glaucoma_expertise) are kept but no longer filled in.
alter table public.survey_responses add column if not exists country text;
