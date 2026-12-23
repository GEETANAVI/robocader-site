-- RoboCADer schema export (structure only, no data)
set check_function_bodies = false;
set client_min_messages = warning;


create extension if not exists btree_gist with schema public;

create extension if not exists pg_stat_statements with schema extensions;

create extension if not exists pgcrypto with schema extensions;

create extension if not exists supabase_vault with schema vault;

create extension if not exists "uuid-ossp" with schema extensions;

create type public.role_type as enum ('technician', 'client', 'admin');

create type public.verified_status as enum ('pending', 'verified', 'rejected');

create type public.project_status as enum ('draft', 'open', 'matching', 'offers_sent', 'partially_filled', 'filled', 'matched', 'in_progress', 'paused', 'completed', 'cancelled', 'disputed');

create type public.milestone_stage as enum ('arrival_30', 'mid_project_40', 'completion_30');

create type public.escrow_status as enum ('locked', 'released', 'disputed');

create type public.milestone_work_status as enum ('not_started', 'in_progress', 'submitted', 'approved');

create type public.match_response as enum ('sent', 'accepted', 'declined', 'expired');

create type public.work_verification as enum ('self_declared', 'pending', 'verified', 'disputed');

create type public.billing_mode as enum ('timesheet', 'milestone', 'project_lumpsum');

create type public.invoice_kind as enum ('client_tax_invoice', 'technician_payment_advice', 'credit_note');

create type public.invoice_status as enum ('draft', 'issued', 'paid', 'cancelled');

create type public.timesheet_status as enum ('draft', 'submitted', 'approved', 'invoiced', 'rejected');

create type public.skill_level as enum ('L1', 'L2', 'L3', 'L4');

create type public.assignment_status as enum ('offered', 'accepted', 'client_confirmed', 'deployment_ready', 'deployed', 'in_progress', 'paused', 'completed', 'cancelled', 'disputed');

create type public.requirement_status as enum ('open', 'partially_filled', 'filled', 'cancelled');

create sequence if not exists public.passport_no_seq as bigint increment 1 minvalue 1 maxvalue 9223372036854775807 start 1;

create table public.profiles (
  id uuid not null,
  full_name text not null,
  role_type public.role_type not null,
  phone_number text not null,
  location_city text,
  location_lat numeric(9,6),
  location_lng numeric(9,6),
  daily_rate numeric(10,2),
  availability_status boolean not null,
  reliability_score numeric(3,2) not null,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  archived_at timestamp with time zone,
  archived_by uuid,
  archive_reason text,
  emergency_contact_name text,
  emergency_contact_phone text
);

create table public.skill_passports (
  id uuid not null,
  technician_id uuid not null,
  verified_status public.verified_status not null,
  skills_array text[] not null,
  certificate_url text,
  video_passport_url text,
  years_experience numeric(4,1),
  verified_by uuid,
  verified_at timestamp with time zone,
  review_notes text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  passport_no text not null,
  primary_skill_tag text,
  cv_path text
);

create table public.projects (
  id uuid not null,
  client_id uuid not null,
  title text not null,
  description text,
  required_skills text[] not null,
  location_city text,
  location_lat numeric(9,6),
  location_lng numeric(9,6),
  duration_days integer not null,
  total_budget numeric(12,2) not null,
  status public.project_status not null,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  technician_cost numeric(12,2),
  platform_margin numeric(12,2) generated always as ((total_budget - COALESCE(technician_cost, total_budget))) stored,
  min_skill_level public.skill_level not null,
  archived_at timestamp with time zone,
  archived_by uuid,
  archive_reason text
);

create table public.milestones (
  id uuid not null,
  project_id uuid not null,
  technician_id uuid not null,
  milestone_stage public.milestone_stage not null,
  escrow_status public.escrow_status not null,
  amount numeric(12,2) not null,
  released_at timestamp with time zone,
  dispute_reason text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  work_status public.milestone_work_status not null,
  assignment_id uuid
);

create table public.project_matches (
  id uuid not null,
  project_id uuid not null,
  technician_id uuid not null,
  match_score numeric(5,2) not null,
  score_breakdown jsonb not null,
  rank integer,
  response public.match_response not null,
  alert_sent_at timestamp with time zone,
  responded_at timestamp with time zone,
  expires_at timestamp with time zone not null,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null
);

create table public.work_history (
  id uuid not null,
  technician_id uuid not null,
  plant_name text not null,
  client_company text,
  role_title text not null,
  location_city text,
  started_on date not null,
  ended_on date,
  is_current boolean not null,
  summary text,
  skills_used text[] not null,
  verified_status public.work_verification not null,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  assignment_id uuid,
  reference_name text,
  reference_phone text,
  reference_role text
);

create table public.org_settings (
  id boolean not null,
  legal_name text not null,
  address text,
  state_code text not null,
  state_name text not null,
  gstin text,
  pan text,
  default_sac text not null,
  invoice_prefix text not null,
  gst_rate numeric(4,2) not null,
  default_tds_section text not null,
  default_tds_rate numeric(4,2) not null,
  updated_at timestamp with time zone not null
);

create table public.client_billing (
  client_id uuid not null,
  legal_name text not null,
  billing_address text not null,
  state_code text not null,
  state_name text not null,
  gstin text,
  contact_email text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  cin text,
  contact_person text,
  contact_role text,
  department text,
  contact_phone text
);

create table public.timesheets (
  id uuid not null,
  project_id uuid not null,
  technician_id uuid not null,
  period_start date not null,
  period_end date not null,
  days_worked numeric(5,1) not null,
  holidays integer not null,
  extra_hours numeric(6,2) not null,
  client_day_rate numeric(10,2) not null,
  client_ot_hour_rate numeric(10,2) not null,
  technician_day_rate numeric(10,2) not null,
  technician_ot_hour_rate numeric(10,2) not null,
  client_amount numeric(12,2) generated always as (round(((days_worked * client_day_rate) + (extra_hours * client_ot_hour_rate)), 2)) stored,
  technician_amount numeric(12,2) generated always as (round(((days_worked * technician_day_rate) + (extra_hours * technician_ot_hour_rate)), 2)) stored,
  status public.timesheet_status not null,
  approved_by uuid,
  approved_at timestamp with time zone,
  notes text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  assignment_id uuid,
  archived_at timestamp with time zone,
  archived_by uuid,
  archive_reason text
);

create table public.invoice_counters (
  fin_year text not null,
  kind text not null,
  last_no integer not null
);

create table public.invoices (
  id uuid not null,
  invoice_no text not null,
  kind public.invoice_kind not null,
  billing_mode public.billing_mode not null,
  status public.invoice_status not null,
  project_id uuid,
  client_id uuid,
  technician_id uuid,
  timesheet_id uuid,
  issue_date date not null,
  due_date date,
  fin_year text not null,
  seller_name text not null,
  seller_gstin text,
  seller_state text not null,
  seller_address text,
  buyer_name text not null,
  buyer_gstin text,
  buyer_state text not null,
  buyer_address text,
  place_of_supply text not null,
  taxable_value numeric(12,2) not null,
  cgst numeric(12,2) not null,
  sgst numeric(12,2) not null,
  igst numeric(12,2) not null,
  total_amount numeric(12,2) not null,
  tds_section text,
  tds_rate numeric(5,2),
  tds_amount numeric(12,2) not null,
  net_payable numeric(12,2) not null,
  notes text,
  issued_at timestamp with time zone,
  paid_at timestamp with time zone,
  cancelled_reason text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null
);

create table public.invoice_lines (
  id uuid not null,
  invoice_id uuid not null,
  line_no integer not null,
  description text not null,
  sac_code text,
  quantity numeric(10,2) not null,
  unit text not null,
  rate numeric(12,2) not null,
  amount numeric(12,2) generated always as (round((quantity * rate), 2)) stored
);

create table public.skill_level_guide (
  level public.skill_level not null,
  label text not null,
  short_name text not null,
  description text not null,
  sort_order integer not null
);

create table public.technician_skills (
  id uuid not null,
  technician_id uuid not null,
  skill_tag text not null,
  self_level public.skill_level not null,
  assessed_level public.skill_level,
  assessed_by uuid,
  assessed_at timestamp with time zone,
  assessor_notes text,
  years_on_skill numeric(4,1),
  last_used_on date,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  kind text
);

create table public.technician_answers (
  id uuid not null,
  technician_id uuid not null,
  question_key text not null,
  skill_tag text,
  answer text not null,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null
);

create table public.admin_allowlist (
  email text not null,
  note text,
  added_by uuid,
  added_at timestamp with time zone not null
);

create table public.admin_audit (
  id uuid not null,
  action text not null,
  subject_id uuid not null,
  subject_email text,
  actor_id uuid,
  actor_email text,
  created_at timestamp with time zone not null
);

create table public.project_requirements (
  id uuid not null,
  project_id uuid not null,
  role_title text not null,
  headcount integer not null,
  required_skills text[] not null,
  preferred_skills text[] not null,
  min_skill_level public.skill_level not null,
  min_years numeric(4,1),
  location_city text,
  location_lat numeric(9,6),
  location_lng numeric(9,6),
  starts_on date not null,
  ends_on date not null,
  shift text,
  client_day_rate numeric(10,2) not null,
  client_ot_hour_rate numeric(10,2) not null,
  technician_day_rate numeric(10,2),
  technician_ot_hour_rate numeric(10,2),
  travel_required boolean not null,
  accommodation_provided boolean not null,
  notes text,
  status public.requirement_status not null,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null,
  scope_of_work text,
  working_hours text,
  ot_expected boolean not null
);

create table public.assignments (
  id uuid not null,
  requirement_id uuid not null,
  project_id uuid not null,
  technician_id uuid not null,
  status public.assignment_status not null,
  agreed_day_rate numeric(10,2) not null,
  agreed_ot_hour_rate numeric(10,2) not null,
  client_day_rate numeric(10,2) not null,
  client_ot_hour_rate numeric(10,2) not null,
  starts_on date not null,
  ends_on date not null,
  offered_at timestamp with time zone not null,
  accepted_at timestamp with time zone,
  client_confirmed_at timestamp with time zone,
  deployed_at timestamp with time zone,
  completed_at timestamp with time zone,
  cancelled_at timestamp with time zone,
  cancelled_by uuid,
  cancellation_stage text,
  cancellation_reason text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null
);

create table public.assignment_ratings (
  assignment_id uuid not null,
  technician_id uuid not null,
  project_id uuid not null,
  rated_by uuid not null,
  stars smallint not null,
  comment text,
  created_at timestamp with time zone not null,
  updated_at timestamp with time zone not null
);

create table public.availability_windows (
  id uuid not null,
  technician_id uuid not null,
  starts_on date not null,
  ends_on date not null,
  created_at timestamp with time zone not null
);

create table public.skill_tags (
  tag text not null,
  kind text not null,
  parent_tag text,
  label text not null
);

create table public.eligibility_settings (
  key text not null,
  value numeric not null,
  description text not null,
  updated_at timestamp with time zone not null,
  updated_by uuid
);

create table public.skill_rate_card (
  skill_tag text not null,
  level public.skill_level not null,
  candidate_cost numeric(10,2) not null,
  target_margin_pct numeric(5,2) not null,
  client_rate numeric(10,2) generated always as (round((candidate_cost * ((1)::numeric + (target_margin_pct / 100.0))), 0)) stored,
  active boolean not null,
  notes text,
  updated_at timestamp with time zone not null,
  updated_by uuid
);

create table public.rate_card_audit (
  id bigint generated always as identity not null,
  skill_tag text not null,
  level public.skill_level not null,
  old_cost numeric(10,2),
  new_cost numeric(10,2),
  old_margin numeric(5,2),
  new_margin numeric(5,2),
  old_active boolean,
  new_active boolean,
  reason text,
  changed_by uuid not null,
  changed_at timestamp with time zone not null
);

create table public.skill_questions (
  id uuid not null,
  skill_tag text not null,
  level public.skill_level not null,
  question text not null,
  options jsonb not null,
  correct_index integer not null,
  seconds integer not null,
  status text not null,
  created_at timestamp with time zone not null,
  created_by uuid
);

create table public.assessment_attempts (
  id uuid not null,
  technician_id uuid not null,
  skill_tag text not null,
  level public.skill_level not null,
  status text not null,
  total_questions integer not null,
  correct_count integer not null,
  score_pct numeric(5,1),
  started_at timestamp with time zone not null,
  finished_at timestamp with time zone,
  images_required integer not null,
  images_uploaded integer not null,
  proctor_flags jsonb not null
);

create table public.attempt_questions (
  attempt_id uuid not null,
  "position" integer not null,
  question_id uuid not null,
  served_at timestamp with time zone,
  deadline_at timestamp with time zone,
  answered_at timestamp with time zone,
  answer_index integer,
  is_correct boolean
);

create table public.terms_acceptances (
  id bigint generated always as identity not null,
  client_id uuid not null,
  terms_version text not null,
  accepted_at timestamp with time zone not null
);

alter table public.profiles add constraint profiles_full_name_check CHECK (((length(btrim(full_name)) >= 2) AND (length(btrim(full_name)) <= 120)));

alter table public.profiles add constraint profiles_phone_number_check CHECK ((phone_number ~ '^\+[1-9]\d{7,14}$'::text));

alter table public.profiles add constraint profiles_location_lat_check CHECK (((location_lat >= ('-90'::integer)::numeric) AND (location_lat <= (90)::numeric)));

alter table public.profiles add constraint profiles_location_lng_check CHECK (((location_lng >= ('-180'::integer)::numeric) AND (location_lng <= (180)::numeric)));

alter table public.profiles add constraint profiles_daily_rate_check CHECK ((daily_rate >= (0)::numeric));

alter table public.profiles add constraint profiles_reliability_score_check CHECK (((reliability_score >= (0)::numeric) AND (reliability_score <= (5)::numeric)));

alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);

alter table public.profiles add constraint profiles_phone_number_key UNIQUE (phone_number);

alter table public.skill_passports add constraint skill_passports_certificate_url_check CHECK (((certificate_url IS NULL) OR (certificate_url ~* '^https?://'::text)));

alter table public.skill_passports add constraint skill_passports_video_passport_url_check CHECK (((video_passport_url IS NULL) OR (video_passport_url ~* '^https?://'::text)));

alter table public.skill_passports add constraint skill_passports_years_experience_check CHECK ((years_experience >= (0)::numeric));

alter table public.skill_passports add constraint skill_passports_verified_meta_chk CHECK ((((verified_status = 'pending'::public.verified_status) AND (verified_at IS NULL)) OR (verified_status <> 'pending'::public.verified_status)));

alter table public.skill_passports add constraint skill_passports_pkey PRIMARY KEY (id);

alter table public.skill_passports add constraint skill_passports_technician_id_key UNIQUE (technician_id);

alter table public.projects add constraint projects_title_check CHECK (((length(btrim(title)) >= 3) AND (length(btrim(title)) <= 160)));

alter table public.projects add constraint projects_location_lat_check CHECK (((location_lat >= ('-90'::integer)::numeric) AND (location_lat <= (90)::numeric)));

alter table public.projects add constraint projects_location_lng_check CHECK (((location_lng >= ('-180'::integer)::numeric) AND (location_lng <= (180)::numeric)));

alter table public.projects add constraint projects_duration_days_check CHECK (((duration_days >= 1) AND (duration_days <= 365)));

alter table public.projects add constraint projects_total_budget_check CHECK ((total_budget >= (0)::numeric));

alter table public.projects add constraint projects_pkey PRIMARY KEY (id);

alter table public.milestones add constraint milestones_amount_check CHECK ((amount >= (0)::numeric));

alter table public.milestones add constraint milestones_released_at_chk CHECK ((((escrow_status = 'released'::public.escrow_status) AND (released_at IS NOT NULL)) OR ((escrow_status <> 'released'::public.escrow_status) AND (released_at IS NULL))));

alter table public.milestones add constraint milestones_dispute_reason_chk CHECK (((escrow_status <> 'disputed'::public.escrow_status) OR (dispute_reason IS NOT NULL)));

alter table public.milestones add constraint milestones_pkey PRIMARY KEY (id);

alter table public.project_matches add constraint project_matches_match_score_check CHECK (((match_score >= (0)::numeric) AND (match_score <= (100)::numeric)));

alter table public.project_matches add constraint project_matches_rank_check CHECK ((rank > 0));

alter table public.project_matches add constraint project_matches_responded_chk CHECK ((((response = ANY (ARRAY['sent'::public.match_response, 'expired'::public.match_response])) AND (responded_at IS NULL)) OR ((response = ANY (ARRAY['accepted'::public.match_response, 'declined'::public.match_response])) AND (responded_at IS NOT NULL))));

alter table public.project_matches add constraint project_matches_pkey PRIMARY KEY (id);

alter table public.project_matches add constraint project_matches_unique UNIQUE (project_id, technician_id);

alter table public.work_history add constraint work_history_plant_name_check CHECK (((length(btrim(plant_name)) >= 2) AND (length(btrim(plant_name)) <= 160)));

alter table public.work_history add constraint work_history_client_company_check CHECK (((client_company IS NULL) OR (length(btrim(client_company)) <= 160)));

alter table public.work_history add constraint work_history_role_title_check CHECK (((length(btrim(role_title)) >= 2) AND (length(btrim(role_title)) <= 120)));

alter table public.work_history add constraint work_history_summary_check CHECK (((summary IS NULL) OR (length(summary) <= 600)));

alter table public.work_history add constraint work_history_dates_chk CHECK (((ended_on IS NULL) OR (ended_on >= started_on)));

alter table public.work_history add constraint work_history_current_chk CHECK ((((is_current = true) AND (ended_on IS NULL)) OR (is_current = false)));

alter table public.work_history add constraint work_history_started_sane_chk CHECK ((started_on >= '1970-01-01'::date));

alter table public.work_history add constraint work_history_pkey PRIMARY KEY (id);

alter table public.projects add constraint projects_technician_cost_check CHECK ((technician_cost >= (0)::numeric));

alter table public.org_settings add constraint org_settings_id_check CHECK (id);

alter table public.org_settings add constraint org_settings_gstin_check CHECK (((gstin IS NULL) OR (gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$'::text)));

alter table public.org_settings add constraint org_settings_pan_check CHECK (((pan IS NULL) OR (pan ~ '^[A-Z]{5}[0-9]{4}[A-Z]$'::text)));

alter table public.org_settings add constraint org_settings_pkey PRIMARY KEY (id);

alter table public.client_billing add constraint client_billing_legal_name_check CHECK ((length(btrim(legal_name)) >= 2));

alter table public.client_billing add constraint client_billing_gstin_check CHECK (((gstin IS NULL) OR (gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$'::text)));

alter table public.client_billing add constraint client_billing_pkey PRIMARY KEY (client_id);

alter table public.timesheets add constraint timesheets_days_worked_check CHECK (((days_worked >= (0)::numeric) AND (days_worked <= (366)::numeric)));

alter table public.timesheets add constraint timesheets_holidays_check CHECK ((holidays >= 0));

alter table public.timesheets add constraint timesheets_extra_hours_check CHECK ((extra_hours >= (0)::numeric));

alter table public.timesheets add constraint timesheets_client_day_rate_check CHECK ((client_day_rate >= (0)::numeric));

alter table public.timesheets add constraint timesheets_client_ot_hour_rate_check CHECK ((client_ot_hour_rate >= (0)::numeric));

alter table public.timesheets add constraint timesheets_technician_day_rate_check CHECK ((technician_day_rate >= (0)::numeric));

alter table public.timesheets add constraint timesheets_technician_ot_hour_rate_check CHECK ((technician_ot_hour_rate >= (0)::numeric));

alter table public.timesheets add constraint timesheets_notes_check CHECK (((notes IS NULL) OR (length(notes) <= 1000)));

alter table public.timesheets add constraint timesheets_period_chk CHECK ((period_end >= period_start));

alter table public.timesheets add constraint timesheets_pkey PRIMARY KEY (id);

alter table public.invoice_counters add constraint invoice_counters_pkey PRIMARY KEY (fin_year);

alter table public.invoices add constraint invoices_taxable_value_check CHECK ((taxable_value >= (0)::numeric));

alter table public.invoices add constraint invoices_tax_split_chk CHECK (((igst = (0)::numeric) OR ((cgst = (0)::numeric) AND (sgst = (0)::numeric))));

alter table public.invoices add constraint invoices_cancelled_chk CHECK (((status <> 'cancelled'::public.invoice_status) OR (cancelled_reason IS NOT NULL)));

alter table public.invoices add constraint invoices_pkey PRIMARY KEY (id);

alter table public.invoices add constraint invoices_invoice_no_key UNIQUE (invoice_no);

alter table public.invoice_lines add constraint invoice_lines_line_no_check CHECK ((line_no > 0));

alter table public.invoice_lines add constraint invoice_lines_quantity_check CHECK ((quantity >= (0)::numeric));

alter table public.invoice_lines add constraint invoice_lines_rate_check CHECK ((rate >= (0)::numeric));

alter table public.invoice_lines add constraint invoice_lines_pkey PRIMARY KEY (id);

alter table public.invoice_lines add constraint invoice_lines_unique UNIQUE (invoice_id, line_no);

alter table public.skill_level_guide add constraint skill_level_guide_pkey PRIMARY KEY (level);

alter table public.technician_skills add constraint technician_skills_skill_tag_check CHECK ((skill_tag ~ '^[A-Za-z0-9_]+$'::text));

alter table public.technician_skills add constraint technician_skills_assessor_notes_check CHECK (((assessor_notes IS NULL) OR (length(assessor_notes) <= 1000)));

alter table public.technician_skills add constraint technician_skills_years_on_skill_check CHECK (((years_on_skill IS NULL) OR ((years_on_skill >= (0)::numeric) AND (years_on_skill <= (60)::numeric))));

alter table public.technician_skills add constraint technician_skills_assessed_chk CHECK ((((assessed_level IS NULL) AND (assessed_at IS NULL)) OR ((assessed_level IS NOT NULL) AND (assessed_at IS NOT NULL))));

alter table public.technician_skills add constraint technician_skills_pkey PRIMARY KEY (id);

alter table public.technician_skills add constraint technician_skills_unique UNIQUE (technician_id, skill_tag);

alter table public.technician_answers add constraint technician_answers_question_key_check CHECK ((question_key ~ '^[a-z0-9_.]+$'::text));

alter table public.technician_answers add constraint technician_answers_answer_check CHECK (((length(btrim(answer)) >= 1) AND (length(btrim(answer)) <= 1000)));

alter table public.technician_answers add constraint technician_answers_pkey PRIMARY KEY (id);

alter table public.technician_answers add constraint technician_answers_unique UNIQUE (technician_id, question_key);

alter table public.admin_allowlist add constraint admin_allowlist_email_check CHECK (((email = lower(btrim(email))) AND (email ~~ '%@%'::text)));

alter table public.admin_allowlist add constraint admin_allowlist_pkey PRIMARY KEY (email);

alter table public.admin_audit add constraint admin_audit_action_check CHECK ((action = ANY (ARRAY['claimed'::text, 'promoted'::text, 'demoted'::text])));

alter table public.admin_audit add constraint admin_audit_pkey PRIMARY KEY (id);

alter table public.skill_passports add constraint skill_passports_skills_array_1d CHECK (((skills_array IS NULL) OR (array_ndims(skills_array) = 1)));

alter table public.project_requirements add constraint project_requirements_role_title_check CHECK (((length(btrim(role_title)) >= 2) AND (length(btrim(role_title)) <= 120)));

alter table public.project_requirements add constraint project_requirements_headcount_check CHECK (((headcount >= 1) AND (headcount <= 200)));

alter table public.project_requirements add constraint project_requirements_min_years_check CHECK (((min_years IS NULL) OR ((min_years >= (0)::numeric) AND (min_years <= (60)::numeric))));

alter table public.project_requirements add constraint project_requirements_location_lat_check CHECK (((location_lat >= ('-90'::integer)::numeric) AND (location_lat <= (90)::numeric)));

alter table public.project_requirements add constraint project_requirements_location_lng_check CHECK (((location_lng >= ('-180'::integer)::numeric) AND (location_lng <= (180)::numeric)));

alter table public.project_requirements add constraint project_requirements_shift_check CHECK (((shift IS NULL) OR (shift = ANY (ARRAY['day'::text, 'night'::text, 'rotating'::text, 'flexible'::text]))));

alter table public.project_requirements add constraint project_requirements_client_day_rate_check CHECK ((client_day_rate >= (0)::numeric));

alter table public.project_requirements add constraint project_requirements_client_ot_hour_rate_check CHECK ((client_ot_hour_rate >= (0)::numeric));

alter table public.project_requirements add constraint project_requirements_technician_day_rate_check CHECK ((technician_day_rate >= (0)::numeric));

alter table public.project_requirements add constraint project_requirements_technician_ot_hour_rate_check CHECK ((technician_ot_hour_rate >= (0)::numeric));

alter table public.project_requirements add constraint project_requirements_notes_check CHECK (((notes IS NULL) OR (length(notes) <= 2000)));

alter table public.project_requirements add constraint project_requirements_dates_chk CHECK ((ends_on >= starts_on));

alter table public.project_requirements add constraint project_requirements_pkey PRIMARY KEY (id);

alter table public.assignments add constraint assignments_agreed_day_rate_check CHECK ((agreed_day_rate >= (0)::numeric));

alter table public.assignments add constraint assignments_agreed_ot_hour_rate_check CHECK ((agreed_ot_hour_rate >= (0)::numeric));

alter table public.assignments add constraint assignments_client_day_rate_check CHECK ((client_day_rate >= (0)::numeric));

alter table public.assignments add constraint assignments_client_ot_hour_rate_check CHECK ((client_ot_hour_rate >= (0)::numeric));

alter table public.assignments add constraint assignments_cancellation_reason_check CHECK (((cancellation_reason IS NULL) OR (length(cancellation_reason) <= 1000)));

alter table public.assignments add constraint assignments_dates_chk CHECK ((ends_on >= starts_on));

alter table public.assignments add constraint assignments_margin_chk CHECK ((client_day_rate >= agreed_day_rate));

alter table public.assignments add constraint assignments_cancelled_chk CHECK (((status = 'cancelled'::public.assignment_status) = (cancelled_at IS NOT NULL)));

alter table public.assignments add constraint assignments_pkey PRIMARY KEY (id);

alter table public.assignments add constraint assignments_unique_per_requirement UNIQUE (requirement_id, technician_id);

alter table public.assignments add constraint assignments_no_overlap EXCLUDE USING gist (technician_id WITH =, daterange(starts_on, ends_on, '[]'::text) WITH &&) WHERE ((status = ANY (ARRAY['accepted'::public.assignment_status, 'client_confirmed'::public.assignment_status, 'deployment_ready'::public.assignment_status, 'deployed'::public.assignment_status, 'in_progress'::public.assignment_status, 'paused'::public.assignment_status])));

alter table public.project_requirements add constraint project_requirements_margin_chk CHECK (((technician_day_rate IS NULL) OR (client_day_rate >= technician_day_rate)));

alter table public.skill_passports add constraint skill_passports_passport_no_key UNIQUE (passport_no);

alter table public.assignment_ratings add constraint assignment_ratings_stars_check CHECK (((stars >= 1) AND (stars <= 5)));

alter table public.assignment_ratings add constraint assignment_ratings_comment_check CHECK (((comment IS NULL) OR (length(comment) <= 600)));

alter table public.assignment_ratings add constraint assignment_ratings_pkey PRIMARY KEY (assignment_id);

alter table public.availability_windows add constraint availability_windows_dates_chk CHECK ((ends_on >= starts_on));

alter table public.availability_windows add constraint availability_windows_pkey PRIMARY KEY (id);

alter table public.availability_windows add constraint availability_windows_no_overlap EXCLUDE USING gist (technician_id WITH =, daterange(starts_on, ends_on, '[]'::text) WITH &&);

alter table public.skill_tags add constraint skill_tags_tag_check CHECK ((tag ~ '^[A-Za-z0-9_]+$'::text));

alter table public.skill_tags add constraint skill_tags_kind_check CHECK ((kind = ANY (ARRAY['competency'::text, 'detail'::text])));

alter table public.skill_tags add constraint skill_tags_pkey PRIMARY KEY (tag);

alter table public.profiles add constraint profiles_daily_rate_sane_chk CHECK (((daily_rate IS NULL) OR (daily_rate <= (50000)::numeric)));

alter table public.eligibility_settings add constraint eligibility_settings_pkey PRIMARY KEY (key);

alter table public.skill_rate_card add constraint skill_rate_card_candidate_cost_check CHECK ((candidate_cost > (0)::numeric));

alter table public.skill_rate_card add constraint skill_rate_card_target_margin_pct_check CHECK (((target_margin_pct >= (0)::numeric) AND (target_margin_pct <= (90)::numeric)));

alter table public.skill_rate_card add constraint skill_rate_card_pkey PRIMARY KEY (skill_tag, level);

alter table public.rate_card_audit add constraint rate_card_audit_pkey PRIMARY KEY (id);

alter table public.skill_questions add constraint skill_questions_options_check CHECK (((jsonb_array_length(options) >= 3) AND (jsonb_array_length(options) <= 5)));

alter table public.skill_questions add constraint skill_questions_correct_index_check CHECK ((correct_index >= 0));

alter table public.skill_questions add constraint skill_questions_seconds_check CHECK (((seconds >= 15) AND (seconds <= 180)));

alter table public.skill_questions add constraint skill_questions_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'approved'::text, 'retired'::text])));

alter table public.skill_questions add constraint skill_questions_pkey PRIMARY KEY (id);

alter table public.assessment_attempts add constraint assessment_attempts_status_check CHECK ((status = ANY (ARRAY['in_progress'::text, 'passed'::text, 'failed'::text, 'abandoned'::text])));

alter table public.assessment_attempts add constraint assessment_attempts_pkey PRIMARY KEY (id);

alter table public.attempt_questions add constraint attempt_questions_pkey PRIMARY KEY (attempt_id, "position");

alter table public.profiles add constraint profiles_emergency_contact_phone_check CHECK (((emergency_contact_phone IS NULL) OR (emergency_contact_phone ~ '^\+?[0-9][0-9 ]{8,14}$'::text)));

alter table public.work_history add constraint work_history_reference_phone_check CHECK (((reference_phone IS NULL) OR (reference_phone ~ '^\+?[0-9][0-9 ]{8,14}$'::text)));

alter table public.terms_acceptances add constraint terms_acceptances_pkey PRIMARY KEY (id);

alter table public.terms_acceptances add constraint terms_acceptances_client_id_terms_version_key UNIQUE (client_id, terms_version);

alter table public.client_billing add constraint client_billing_cin_chk CHECK (((cin IS NULL) OR ((length(btrim(cin)) >= 5) AND (length(btrim(cin)) <= 25))));

alter table public.client_billing add constraint client_billing_phone_chk CHECK (((contact_phone IS NULL) OR (contact_phone ~ '^[+0-9][0-9 ()-]{7,19}$'::text)));

alter table public.project_requirements add constraint project_requirements_sow_chk CHECK (((scope_of_work IS NULL) OR (length(scope_of_work) <= 4000)));

alter table public.project_requirements add constraint project_requirements_hours_chk CHECK (((working_hours IS NULL) OR (length(btrim(working_hours)) <= 120)));

alter table public.org_settings add constraint org_settings_state_gstin_chk CHECK (((gstin IS NULL) OR (state_code = SUBSTRING(gstin FROM 1 FOR 2))));

alter table public.client_billing add constraint client_billing_state_gstin_chk CHECK (((gstin IS NULL) OR (state_code = SUBSTRING(gstin FROM 1 FOR 2))));

alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.skill_passports add constraint skill_passports_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.skill_passports add constraint skill_passports_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.projects add constraint projects_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.milestones add constraint milestones_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;

alter table public.milestones add constraint milestones_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE RESTRICT;

alter table public.project_matches add constraint project_matches_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;

alter table public.project_matches add constraint project_matches_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.work_history add constraint work_history_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.work_history add constraint work_history_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.client_billing add constraint client_billing_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.timesheets add constraint timesheets_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;

alter table public.timesheets add constraint timesheets_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE RESTRICT;

alter table public.timesheets add constraint timesheets_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.invoices add constraint invoices_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;

alter table public.invoices add constraint invoices_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.invoices add constraint invoices_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.invoices add constraint invoices_timesheet_id_fkey FOREIGN KEY (timesheet_id) REFERENCES public.timesheets(id) ON DELETE SET NULL;

alter table public.invoice_lines add constraint invoice_lines_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES public.invoices(id) ON DELETE CASCADE;

alter table public.technician_skills add constraint technician_skills_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.technician_skills add constraint technician_skills_assessed_by_fkey FOREIGN KEY (assessed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.technician_answers add constraint technician_answers_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.admin_allowlist add constraint admin_allowlist_added_by_fkey FOREIGN KEY (added_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.project_requirements add constraint project_requirements_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;

alter table public.assignments add constraint assignments_requirement_id_fkey FOREIGN KEY (requirement_id) REFERENCES public.project_requirements(id) ON DELETE RESTRICT;

alter table public.assignments add constraint assignments_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE RESTRICT;

alter table public.assignments add constraint assignments_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE RESTRICT;

alter table public.assignments add constraint assignments_cancelled_by_fkey FOREIGN KEY (cancelled_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

alter table public.timesheets add constraint timesheets_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE RESTRICT;

alter table public.milestones add constraint milestones_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE RESTRICT;

alter table public.work_history add constraint work_history_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE SET NULL;

alter table public.assignment_ratings add constraint assignment_ratings_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE CASCADE;

alter table public.assignment_ratings add constraint assignment_ratings_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.assignment_ratings add constraint assignment_ratings_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;

alter table public.assignment_ratings add constraint assignment_ratings_rated_by_fkey FOREIGN KEY (rated_by) REFERENCES public.profiles(id) ON DELETE RESTRICT;

alter table public.availability_windows add constraint availability_windows_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.skill_tags add constraint skill_tags_parent_tag_fkey FOREIGN KEY (parent_tag) REFERENCES public.skill_tags(tag);

alter table public.skill_passports add constraint skill_passports_primary_skill_tag_fkey FOREIGN KEY (primary_skill_tag) REFERENCES public.skill_tags(tag);

alter table public.eligibility_settings add constraint eligibility_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id);

alter table public.skill_rate_card add constraint skill_rate_card_skill_tag_fkey FOREIGN KEY (skill_tag) REFERENCES public.skill_tags(tag);

alter table public.skill_rate_card add constraint skill_rate_card_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id);

alter table public.skill_questions add constraint skill_questions_skill_tag_fkey FOREIGN KEY (skill_tag) REFERENCES public.skill_tags(tag);

alter table public.skill_questions add constraint skill_questions_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);

alter table public.assessment_attempts add constraint assessment_attempts_technician_id_fkey FOREIGN KEY (technician_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

alter table public.assessment_attempts add constraint assessment_attempts_skill_tag_fkey FOREIGN KEY (skill_tag) REFERENCES public.skill_tags(tag);

alter table public.attempt_questions add constraint attempt_questions_attempt_id_fkey FOREIGN KEY (attempt_id) REFERENCES public.assessment_attempts(id) ON DELETE CASCADE;

alter table public.attempt_questions add constraint attempt_questions_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.skill_questions(id);

alter table public.terms_acceptances add constraint terms_acceptances_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

CREATE INDEX idx_profiles_location_city ON public.profiles USING btree (location_city);

CREATE INDEX idx_profiles_match_pool ON public.profiles USING btree (location_city, reliability_score DESC) WHERE ((role_type = 'technician'::public.role_type) AND (availability_status = true));

CREATE INDEX idx_profiles_geo ON public.profiles USING btree (location_lat, location_lng) WHERE ((location_lat IS NOT NULL) AND (location_lng IS NOT NULL));

CREATE INDEX idx_profiles_role_type ON public.profiles USING btree (role_type);

CREATE INDEX idx_skill_passports_skills_array ON public.skill_passports USING gin (skills_array);

CREATE INDEX idx_skill_passports_verified_status ON public.skill_passports USING btree (verified_status);

CREATE INDEX idx_projects_required_skills ON public.projects USING gin (required_skills);

CREATE INDEX idx_projects_client_id ON public.projects USING btree (client_id, created_at DESC);

CREATE INDEX idx_projects_open_pool ON public.projects USING btree (location_city, created_at DESC) WHERE (status = 'open'::public.project_status);

CREATE INDEX idx_projects_status ON public.projects USING btree (status);

CREATE INDEX idx_milestones_project_id ON public.milestones USING btree (project_id);

CREATE INDEX idx_milestones_technician_id ON public.milestones USING btree (technician_id, updated_at DESC);

CREATE INDEX idx_milestones_escrow_status ON public.milestones USING btree (escrow_status) WHERE (escrow_status <> 'released'::public.escrow_status);

CREATE INDEX idx_milestones_work_status ON public.milestones USING btree (work_status) WHERE (work_status <> 'approved'::public.milestone_work_status);

CREATE INDEX idx_project_matches_project ON public.project_matches USING btree (project_id, match_score DESC);

CREATE INDEX idx_project_matches_pending ON public.project_matches USING btree (technician_id, alert_sent_at DESC) WHERE (response = 'sent'::public.match_response);

CREATE INDEX idx_work_history_technician ON public.work_history USING btree (technician_id, started_on DESC);

CREATE INDEX idx_work_history_skills ON public.work_history USING gin (skills_used);

CREATE INDEX idx_work_history_pending ON public.work_history USING btree (verified_status) WHERE (verified_status = 'pending'::public.work_verification);

CREATE INDEX idx_timesheets_project ON public.timesheets USING btree (project_id, period_start DESC);

CREATE INDEX idx_timesheets_billable ON public.timesheets USING btree (status) WHERE (status = 'approved'::public.timesheet_status);

CREATE INDEX idx_invoices_client ON public.invoices USING btree (client_id, issue_date DESC);

CREATE INDEX idx_invoices_technician ON public.invoices USING btree (technician_id, issue_date DESC);

CREATE INDEX idx_invoices_status ON public.invoices USING btree (status, issue_date DESC);

CREATE INDEX idx_invoices_fin_year ON public.invoices USING btree (fin_year, kind);

CREATE INDEX idx_invoice_lines_invoice ON public.invoice_lines USING btree (invoice_id, line_no);

CREATE INDEX idx_technician_skills_tech ON public.technician_skills USING btree (technician_id);

CREATE INDEX idx_technician_skills_tag_level ON public.technician_skills USING btree (skill_tag, COALESCE(assessed_level, self_level));

CREATE INDEX idx_technician_answers_tech ON public.technician_answers USING btree (technician_id);

CREATE INDEX idx_requirements_project ON public.project_requirements USING btree (project_id);

CREATE INDEX idx_requirements_open ON public.project_requirements USING btree (status, starts_on) WHERE (status = ANY (ARRAY['open'::public.requirement_status, 'partially_filled'::public.requirement_status]));

CREATE INDEX idx_requirements_skills ON public.project_requirements USING gin (required_skills);

CREATE INDEX idx_assignments_technician ON public.assignments USING btree (technician_id, status);

CREATE INDEX idx_assignments_project ON public.assignments USING btree (project_id, status);

CREATE INDEX idx_assignments_requirement ON public.assignments USING btree (requirement_id);

CREATE INDEX idx_timesheets_assignment ON public.timesheets USING btree (assignment_id);

CREATE INDEX idx_milestones_assignment ON public.milestones USING btree (assignment_id);

CREATE UNIQUE INDEX timesheets_unique_assignment_period ON public.timesheets USING btree (assignment_id, period_start, period_end) WHERE (assignment_id IS NOT NULL);

CREATE UNIQUE INDEX milestones_unique_assignment_stage ON public.milestones USING btree (assignment_id, milestone_stage) WHERE (assignment_id IS NOT NULL);

CREATE UNIQUE INDEX uq_work_history_assignment ON public.work_history USING btree (assignment_id) WHERE (assignment_id IS NOT NULL);

CREATE INDEX idx_ratings_technician ON public.assignment_ratings USING btree (technician_id);

CREATE UNIQUE INDEX technician_one_declared_l4 ON public.technician_skills USING btree (technician_id) WHERE ((self_level = 'L4'::public.skill_level) AND (kind = 'competency'::text));

CREATE UNIQUE INDEX technician_one_assessed_l4 ON public.technician_skills USING btree (technician_id) WHERE ((assessed_level = 'L4'::public.skill_level) AND (kind = 'competency'::text));

CREATE OR REPLACE FUNCTION public.touch_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.updated_at = now();
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO ''
AS $function$
  select case
    when lat1 is null or lng1 is null or lat2 is null or lng2 is null then null
    else round((
      6371 * 2 * asin(
        least(1, sqrt(
          power(sin(radians(lat2 - lat1) / 2), 2) +
          cos(radians(lat1)) * cos(radians(lat2)) *
          power(sin(radians(lng2 - lng1) / 2), 2)
        ))
      )
    )::numeric, 2)
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_verification_authority()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller uuid := (select auth.uid());
  caller_role public.role_type;
begin
  -- Service-role / SQL-console contexts have no JWT: trust them.
  if caller is null then
    return new;
  end if;

  if tg_op = 'UPDATE' and new.verified_status is distinct from old.verified_status then
    select p.role_type into caller_role from public.profiles p where p.id = caller;
    if caller_role is distinct from 'admin' then
      raise exception 'Only an admin may change verified_status (attempted % -> %)',
        old.verified_status, new.verified_status
        using errcode = '42501';
    end if;
    new.verified_by = caller;
    new.verified_at = now();
  end if;

  if tg_op = 'INSERT' and new.verified_status <> 'pending' then
    select p.role_type into caller_role from public.profiles p where p.id = caller;
    if caller_role is distinct from 'admin' then
      new.verified_status = 'pending';
      new.verified_by = null;
      new.verified_at = null;
    end if;
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.stamp_escrow_release()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if new.escrow_status = 'released' and new.released_at is null then
    new.released_at = now();
  elsif new.escrow_status <> 'released' then
    new.released_at = null;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.create_escrow_ladder(p_project_id uuid, p_technician_id uuid, p_amount numeric DEFAULT NULL::numeric)
 RETURNS SETOF public.milestones
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_total numeric(12,2); v_a numeric(12,2); v_b numeric(12,2); v_c numeric(12,2);
begin
  if not public.is_admin() then
    raise exception 'Only an administrator may create a payment ladder' using errcode = '42501';
  end if;

  select coalesce(p_amount, pr.technician_cost, pr.total_budget) into v_total
  from public.projects pr where pr.id = p_project_id;
  if v_total is null then
    raise exception 'Project % not found or has no budget', p_project_id using errcode = '22023';
  end if;

  v_a := round(v_total * 0.30, 2);
  v_b := round(v_total * 0.40, 2);
  v_c := v_total - v_a - v_b;

  return query
  insert into public.milestones (project_id, technician_id, milestone_stage, amount)
  values (p_project_id, p_technician_id, 'arrival_30',     v_a),
         (p_project_id, p_technician_id, 'mid_project_40', v_b),
         (p_project_id, p_technician_id, 'completion_30',  v_c)
  on conflict do nothing
  returning *;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role_type = 'admin'
  );
$function$
;

CREATE OR REPLACE FUNCTION public.owns_project(p_project_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.projects pr
    where pr.id = p_project_id and pr.client_id = (select auth.uid())
  );
$function$
;

CREATE OR REPLACE FUNCTION public.is_engaged_technician(p_technician_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1
    from public.milestones m
    join public.projects pr on pr.id = m.project_id
    where m.technician_id = p_technician_id
      and pr.client_id = (select auth.uid())
  );
$function$
;

CREATE OR REPLACE FUNCTION public.current_role_type()
 RETURNS public.role_type
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p.role_type from public.profiles p where p.id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.is_client()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select public.current_role_type() = 'client';
$function$
;

CREATE OR REPLACE FUNCTION public.is_technician()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select public.current_role_type() = 'technician';
$function$
;

CREATE OR REPLACE FUNCTION public.is_matched_technician(p_project_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.milestones m
    where m.project_id = p_project_id
      and m.technician_id = (select auth.uid())
  );
$function$
;

CREATE OR REPLACE FUNCTION public.guard_milestone_authority()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller      uuid := (select auth.uid());
  caller_role public.role_type;
  is_owner    boolean;
begin
  -- No JWT => service-role or SQL console. The payment backend runs here.
  if caller is null then
    return new;
  end if;

  select p.role_type into caller_role from public.profiles p where p.id = caller;

  if caller_role = 'admin' then
    return new;
  end if;

  -- Contractual fields are frozen for every non-admin caller. Belt and braces
  -- with the column grants in §9, which also block these.
  if new.amount          is distinct from old.amount
     or new.project_id    is distinct from old.project_id
     or new.technician_id is distinct from old.technician_id
     or new.milestone_stage is distinct from old.milestone_stage then
    raise exception 'Milestone contract fields are immutable'
      using errcode = '42501';
  end if;

  select public.owns_project(new.project_id) into is_owner;

  -- ---- escrow_status ------------------------------------------------------
  if new.escrow_status is distinct from old.escrow_status then
    -- Releasing funds is never a party decision; it follows PSP confirmation.
    if new.escrow_status = 'released' then
      raise exception 'Escrow release requires admin or service-role authority'
        using errcode = '42501';
    end if;

    -- Either party may raise a dispute, with a reason.
    if new.escrow_status = 'disputed' then
      if not (caller = old.technician_id or is_owner) then
        raise exception 'Only the assigned technician or the owning client may dispute'
          using errcode = '42501';
      end if;
      if coalesce(btrim(new.dispute_reason), '') = '' then
        raise exception 'A dispute requires dispute_reason'
          using errcode = '23514';
      end if;
    else
      raise exception 'Illegal escrow transition % -> %', old.escrow_status, new.escrow_status
        using errcode = '42501';
    end if;
  end if;

  -- ---- work_status --------------------------------------------------------
  if new.work_status is distinct from old.work_status then
    if caller = old.technician_id then
      -- Technician reports progress; only the buyer signs off.
      if new.work_status not in ('in_progress', 'submitted') then
        raise exception 'Technician may only set work_status to in_progress or submitted'
          using errcode = '42501';
      end if;
    elsif is_owner then
      -- Client approves submitted work; approval is what unlocks admin release.
      if not (old.work_status = 'submitted' and new.work_status = 'approved') then
        raise exception 'Client may only approve work that has been submitted'
          using errcode = '42501';
      end if;
    else
      raise exception 'Not a party to this milestone'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.stamp_match_response()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if new.response in ('accepted', 'declined') and new.responded_at is null then
    new.responded_at = now();
  elsif new.response in ('sent', 'expired') then
    new.responded_at = null;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_match_response()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller uuid := (select auth.uid());
begin
  if caller is null then
    return new;   -- service-role / SQL console
  end if;

  if exists (select 1 from public.profiles p
             where p.id = caller and p.role_type = 'admin') then
    return new;
  end if;

  if new.response is distinct from old.response then
    if old.response <> 'sent' then
      raise exception 'Offer already resolved as %', old.response
        using errcode = '42501';
    end if;
    if new.response not in ('accepted', 'declined') then
      raise exception 'A technician may only accept or decline'
        using errcode = '42501';
    end if;
    if old.expires_at < now() then
      raise exception 'This offer expired at %', old.expires_at
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_work_verification()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller uuid := (select auth.uid());
  caller_role public.role_type;
begin
  if caller is null then return new; end if;   -- service-role / SQL console

  -- A SECURITY DEFINER function that has vouched for THIS row (sign-off):
  -- the flag carries the assignment id, and the row must be for it. A flag
  -- set by anything else vouches for nothing.
  if tg_op = 'INSERT'
     and new.assignment_id is not null
     and current_setting('robocader.system_write', true) = new.assignment_id::text then
    return new;
  end if;

  select p.role_type into caller_role from public.profiles p where p.id = caller;
  if caller_role = 'admin' then
    if tg_op = 'UPDATE' and new.verified_status is distinct from old.verified_status then
      new.verified_by = caller;
      new.verified_at = now();
    end if;
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.verified_status = 'self_declared';
    new.verified_by = null;
    new.verified_at = null;
  elsif new.verified_status is distinct from old.verified_status then
    raise exception 'Only an admin may change work history verification'
      using errcode = '42501';
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.work_experience_summary(p_technician_id uuid)
 RETURNS TABLE(total_months integer, plant_count integer, latest_role text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not (
    p_technician_id = (select auth.uid())
    or public.is_admin()
    or (public.is_client() and exists (
          select 1 from public.skill_passports sp
          where sp.technician_id = p_technician_id
            and sp.verified_status = 'verified'))
  ) then
    raise exception 'Not authorised to read this work history'
      using errcode = '42501';
  end if;

  return query
  with spans as (
    select
      date_trunc('month', started_on)::date as s,
      date_trunc('month', coalesce(ended_on, current_date))::date as e,
      plant_name, role_title, started_on
    from public.work_history
    where technician_id = p_technician_id
  )
  select
    coalesce(sum((extract(year from age(e, s)) * 12 + extract(month from age(e, s)))::int), 0)::int,
    count(distinct plant_name)::int,
    (select role_title from spans order by started_on desc limit 1)
  from spans;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.create_my_profile(p_full_name text, p_phone text, p_role text, p_city text DEFAULT NULL::text, p_daily_rate numeric DEFAULT NULL::numeric)
 RETURNS public.profiles
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid      uuid := (select auth.uid());
  v_role     public.role_type;
  v_existing public.role_type;
  v_row      public.profiles;
begin
  if v_uid is null then
    raise exception 'You must be signed in to create a profile'
      using errcode = '42501';
  end if;

  if p_role not in ('technician', 'client') then
    raise exception 'Role must be technician or client'
      using errcode = '22023';
  end if;
  v_role := p_role::public.role_type;

  select role_type into v_existing from public.profiles where id = v_uid;
  if v_existing is not null and v_existing <> v_role then
    raise exception 'This account is already registered as % — use a different email address to register as %',
      case v_existing when 'admin' then 'an administrator'
                      when 'technician' then 'a professional'
                      else 'a plant' end,
      case v_role     when 'technician' then 'a professional' else 'a plant' end;
  end if;

  if coalesce(length(btrim(p_full_name)), 0) < 2 then
    raise exception 'Full name is required' using errcode = '22023';
  end if;

  if p_phone !~ '^\+[1-9]\d{7,14}$' then
    raise exception 'Phone must be in international format, e.g. +919876543210'
      using errcode = '22023';
  end if;

  insert into public.profiles (
    id, full_name, phone_number, role_type, location_city, daily_rate
  )
  values (
    v_uid, btrim(p_full_name), p_phone, v_role, nullif(btrim(coalesce(p_city, '')), ''), p_daily_rate
  )
  on conflict (id) do update
    set full_name     = excluded.full_name,
        location_city = excluded.location_city,
        -- A NULL from onboarding means "no change"; the admin owns this rate.
        daily_rate    = coalesce(excluded.daily_rate, public.profiles.daily_rate)
        -- role_type and phone_number intentionally NOT updated. Set once.
  returning * into v_row;

  return v_row;

exception
  when unique_violation then
    raise exception 'That phone number is already registered to another account'
      using errcode = '23505';
end;
$function$
;

CREATE OR REPLACE FUNCTION public.set_project_margin(p_project_id uuid, p_margin_pct numeric)
 RETURNS TABLE(client_bill numeric, technician_cost numeric, platform_margin numeric)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  -- SECURITY DEFINER means this runs as the owner and bypasses RLS entirely.
  -- Without this check, any authenticated user could set any project's margin
  -- to 0 and hand the whole budget to the technician.
  if not public.is_admin() then
    raise exception 'Only an admin may price a project' using errcode = '42501';
  end if;

  if p_margin_pct < 0 or p_margin_pct >= 100 then
    raise exception 'Margin must be between 0 and 99.99, got %', p_margin_pct
      using errcode = '22023';
  end if;

  update public.projects
     set technician_cost = round(total_budget * (1 - p_margin_pct / 100.0), 2)
   where id = p_project_id;

  if not found then
    raise exception 'Project % not found', p_project_id using errcode = '22023';
  end if;

  return query
  select pr.total_budget, pr.technician_cost, pr.platform_margin
  from public.projects pr where pr.id = p_project_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.fin_year_label(p_date date DEFAULT CURRENT_DATE)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case
    when extract(month from p_date) >= 4
      then to_char(p_date, 'YY') || '-' || to_char(p_date + interval '1 year', 'YY')
    else to_char(p_date - interval '1 year', 'YY') || '-' || to_char(p_date, 'YY')
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.next_invoice_number(p_kind text DEFAULT 'client'::text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_fy     text := public.fin_year_label(current_date);
  v_prefix text;
  v_key    text := v_fy || ':' || p_kind;
  v_no     integer;
begin
  select invoice_prefix into v_prefix from public.org_settings where id;

  insert into public.invoice_counters (fin_year, kind, last_no)
  values (v_key, p_kind, 1)
  on conflict (fin_year) do update set last_no = public.invoice_counters.last_no + 1
  returning last_no into v_no;

  return v_prefix
       || case when p_kind = 'client' then '/' else '/PA/' end
       || v_fy || '/' || lpad(v_no::text, 4, '0');
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_invoice_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if old.status in ('issued', 'paid', 'cancelled') then
    -- Only the lifecycle fields may move after issue.
    if row(new.*) is distinct from row(old.*)
       and (new.invoice_no, new.taxable_value, new.cgst, new.sgst, new.igst,
            new.total_amount, new.seller_name, new.buyer_name, new.issue_date)
           is distinct from
           (old.invoice_no, old.taxable_value, old.cgst, old.sgst, old.igst,
            old.total_amount, old.seller_name, old.buyer_name, old.issue_date)
    then
      raise exception 'Invoice % is issued and cannot be amended. Raise a credit note instead.', old.invoice_no
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_invoice_lines_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_status public.invoice_status;
begin
  select status into v_status from public.invoices
   where id = coalesce(new.invoice_id, old.invoice_id);
  if v_status in ('issued', 'paid', 'cancelled') then
    raise exception 'Cannot modify lines of an issued invoice' using errcode = '42501';
  end if;
  return coalesce(new, old);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.issue_client_invoice(p_timesheet_id uuid)
 RETURNS public.invoices
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  ts   public.timesheets;
  org  public.org_settings;
  cb   public.client_billing;
  proj public.projects;
  inv  public.invoices;
  v_taxable numeric(12,2);
  v_gst     numeric(12,2);
  v_intra   boolean;
begin
  -- Raising a tax invoice is an act of the operator, not of either party to
  -- the engagement. A client must not be able to invoice themselves and a
  -- technician must not be able to invoice a client.
  if not public.is_admin() then
    raise exception 'Only an administrator may raise a tax invoice'
      using errcode = '42501';
  end if;

  select * into ts from public.timesheets where id = p_timesheet_id;
  if not found then raise exception 'Timesheet not found' using errcode='22023'; end if;
  if ts.status <> 'approved' then
    raise exception 'Timesheet must be approved before invoicing (currently %)', ts.status
      using errcode='22023';
  end if;

  select * into org  from public.org_settings where id;
  select * into proj from public.projects where id = ts.project_id;
  select * into cb   from public.client_billing where client_id = proj.client_id;
  if not found then
    raise exception 'Client billing details missing — legal name, address and state are required'
      using errcode='22023';
  end if;

  v_taxable := ts.client_amount;
  v_gst     := round(v_taxable * org.gst_rate / 100.0, 2);
  v_intra   := (cb.state_code = org.state_code);

  insert into public.invoices (
    invoice_no, kind, billing_mode, status,
    project_id, client_id, timesheet_id,
    seller_name, seller_gstin, seller_state, seller_address,
    buyer_name, buyer_gstin, buyer_state, buyer_address, place_of_supply,
    taxable_value,
    cgst, sgst, igst, total_amount,
    due_date
  ) values (
    public.next_invoice_number('client'), 'client_tax_invoice', 'timesheet', 'draft',
    ts.project_id, proj.client_id, ts.id,
    org.legal_name, org.gstin, org.state_name, org.address,
    cb.legal_name, cb.gstin, cb.state_name, cb.billing_address, cb.state_name,
    v_taxable,
    case when v_intra then round(v_gst/2, 2) else 0 end,
    case when v_intra then v_gst - round(v_gst/2, 2) else 0 end,
    case when v_intra then 0 else v_gst end,
    v_taxable + v_gst,
    current_date + 30
  )
  returning * into inv;

  insert into public.invoice_lines (invoice_id, line_no, description, sac_code, quantity, unit, rate)
  values (inv.id, 1,
          coalesce(proj.title, 'Technical manpower services') || ' — ' ||
          to_char(ts.period_start,'DD Mon YYYY') || ' to ' || to_char(ts.period_end,'DD Mon YYYY'),
          org.default_sac, ts.days_worked, 'days', ts.client_day_rate);

  if ts.extra_hours > 0 then
    insert into public.invoice_lines (invoice_id, line_no, description, sac_code, quantity, unit, rate)
    values (inv.id, 2, 'Additional hours', org.default_sac, ts.extra_hours, 'hours', ts.client_ot_hour_rate);
  end if;

  update public.timesheets set status = 'invoiced' where id = ts.id;
  return inv;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.issue_payment_advice(p_timesheet_id uuid)
 RETURNS public.invoices
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  ts   public.timesheets;
  org  public.org_settings;
  proj public.projects;
  tech public.profiles;
  adv  public.invoices;
  v_gross numeric(12,2);
  v_tds   numeric(12,2);
begin
  if not public.is_admin() then
    raise exception 'Only an administrator may raise a payment advice'
      using errcode = '42501';
  end if;

  select * into ts from public.timesheets where id = p_timesheet_id;
  if not found then raise exception 'Timesheet not found' using errcode='22023'; end if;

  select * into org  from public.org_settings where id;
  select * into proj from public.projects where id = ts.project_id;
  select * into tech from public.profiles where id = ts.technician_id;

  v_gross := ts.technician_amount;
  v_tds   := round(v_gross * org.default_tds_rate / 100.0, 2);

  insert into public.invoices (
    invoice_no, kind, billing_mode, status,
    project_id, technician_id, timesheet_id,
    seller_name, seller_gstin, seller_state, seller_address,
    buyer_name, buyer_gstin, buyer_state, buyer_address, place_of_supply,
    taxable_value, total_amount,
    tds_section, tds_rate, tds_amount, net_payable
  ) values (
    public.next_invoice_number('advice'), 'technician_payment_advice', 'timesheet', 'draft',
    ts.project_id, ts.technician_id, ts.id,
    -- InChi is the payer/issuer of the advice; the consultant is the payee.
    org.legal_name, org.gstin, org.state_name, org.address,
    tech.full_name, null, coalesce(tech.location_city, '-'), coalesce(tech.location_city, '-'), org.state_name,
    v_gross, v_gross,
    org.default_tds_section, org.default_tds_rate, v_tds, v_gross - v_tds
  )
  returning * into adv;

  insert into public.invoice_lines (invoice_id, line_no, description, sac_code, quantity, unit, rate)
  values (adv.id, 1,
          'Professional fees — ' || coalesce(proj.title,'engagement') || ' — ' ||
          to_char(ts.period_start,'DD Mon YYYY') || ' to ' || to_char(ts.period_end,'DD Mon YYYY'),
          org.default_sac, ts.days_worked, 'days', ts.technician_day_rate);

  if ts.extra_hours > 0 then
    insert into public.invoice_lines (invoice_id, line_no, description, sac_code, quantity, unit, rate)
    values (adv.id, 2, 'Additional hours', org.default_sac, ts.extra_hours, 'hours', ts.technician_ot_hour_rate);
  end if;

  return adv;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.promote_to_admin(p_profile_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_actor uuid := (select auth.uid());
begin
  if not public.is_admin() then
    raise exception 'Only an admin may promote another user' using errcode = '42501';
  end if;

  update public.profiles set role_type = 'admin' where id = p_profile_id;
  if not found then raise exception 'Profile not found' using errcode = '22023'; end if;

  insert into public.admin_audit (action, subject_id, subject_email, actor_id, actor_email)
  values ('promoted', p_profile_id,
          (select lower(u.email) from auth.users u where u.id = p_profile_id),
          v_actor,
          (select lower(u.email) from auth.users u where u.id = v_actor));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_create_timesheet(p_project_id uuid, p_technician_id uuid, p_period_start date, p_period_end date, p_days_worked numeric, p_holidays integer, p_extra_hours numeric, p_client_day_rate numeric, p_technician_day_rate numeric, p_client_ot_hour_rate numeric DEFAULT 0, p_technician_ot_hour_rate numeric DEFAULT 0)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid;
begin
  if p_technician_id is null then
    raise exception 'Choose the professional this timesheet is for' using errcode = '22023';
  end if;
  if p_project_id is null then
    raise exception 'Choose the project this timesheet is for' using errcode = '22023';
  end if;
  if p_period_end < p_period_start then
    raise exception 'The period ends before it starts' using errcode = '22023';
  end if;
  if not public.is_admin() then
    raise exception 'Admin only' using errcode = '42501';
  end if;
  if p_client_day_rate < p_technician_day_rate then
    raise exception 'Client rate (%) is below the technician rate (%) — that is a loss on every day billed',
      p_client_day_rate, p_technician_day_rate using errcode = '22023';
  end if;

  insert into public.timesheets (
    project_id, technician_id, period_start, period_end,
    days_worked, holidays, extra_hours,
    client_day_rate, client_ot_hour_rate,
    technician_day_rate, technician_ot_hour_rate, status
  ) values (
    p_project_id, p_technician_id, p_period_start, p_period_end,
    p_days_worked, p_holidays, p_extra_hours,
    p_client_day_rate, p_client_ot_hour_rate,
    p_technician_day_rate, p_technician_ot_hour_rate, 'draft'
  )
  returning id into v_id;

  return v_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_skill_assessment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare caller uuid := (select auth.uid());
begin
  if caller is null then return new; end if;          -- service role / console

  if public.is_admin() then
    if tg_op = 'UPDATE' and new.assessed_level is distinct from old.assessed_level
       and new.assessed_level is not null then
      new.assessed_by := caller;
      new.assessed_at := now();
    end if;
    return new;
  end if;

  -- Everyone else: assessment fields are untouchable.
  if tg_op = 'INSERT' then
    new.assessed_level := null;
    new.assessed_by    := null;
    new.assessed_at    := null;
  elsif new.assessed_level is distinct from old.assessed_level then
    if coalesce(current_setting('robocader.earned_grant', true), '') = new.technician_id::text
       and new.assessed_level <= 'L2'::public.skill_level then
      new.assessed_by := null; new.assessed_at := now(); return new;
    end if;
    if coalesce(current_setting('robocader.assessment_grant', true), '') <> '' then
      if exists (select 1 from public.assessment_attempts aa
                  where aa.id::text = current_setting('robocader.assessment_grant', true)
                    and aa.technician_id = new.technician_id
                    and aa.skill_tag = new.skill_tag
                    and aa.status = 'passed'
                    and new.assessed_level = aa.level) then
        new.assessed_by := null;
        new.assessed_at := now();
        return new;
      end if;
    end if;
    raise exception 'Only an assessor may set an assessed level'
      using errcode = '42501';
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.sync_skills_array()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_tech uuid := coalesce(new.technician_id, old.technician_id);
begin
  insert into public.skill_passports (technician_id, skills_array)
  values (v_tech, coalesce((
    select array_agg(distinct ts.skill_tag order by ts.skill_tag)
    from public.technician_skills ts where ts.technician_id = v_tech
  ), '{}'::text[]))
  on conflict (technician_id) do update
    set skills_array = excluded.skills_array;

  return coalesce(new, old);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.level_fit(p_have public.skill_level, p_need public.skill_level)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO ''
AS $function$
  select case
    -- Nobody has assessed or declared a level. Neutral: an old passport that
    -- predates per-skill levels should not be punished as if it were L1, and
    -- must not be rewarded as if it were L4.
    when p_have is null then 0.70
    when p_have >= p_need then 1.00
    -- One level short is a conversation. Two or more is a different job.
    when array_position(enum_range(null::public.skill_level), p_need)
       - array_position(enum_range(null::public.skill_level), p_have) = 1 then 0.60
    else 0.25
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO ''
AS $function$
  select case
    -- Same city beats any distance calculation. Someone already in Hosur
    -- sleeps at home; the coordinates cannot tell you that.
    when p_tech_city is not null and p_site_city is not null
     and lower(btrim(p_tech_city)) = lower(btrim(p_site_city)) then 1.00
    when public.geo_distance_km(p_tech_lat, p_tech_lng, p_site_lat, p_site_lng) is null then 0.10
    when public.geo_distance_km(p_tech_lat, p_tech_lng, p_site_lat, p_site_lng) <=  50 then 0.85
    when public.geo_distance_km(p_tech_lat, p_tech_lng, p_site_lat, p_site_lng) <= 150 then 0.60
    when public.geo_distance_km(p_tech_lat, p_tech_lng, p_site_lat, p_site_lng) <= 300 then 0.35
    when public.geo_distance_km(p_tech_lat, p_tech_lng, p_site_lat, p_site_lng) <= 600 then 0.15
    else 0.05
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.rank_candidates(p_project_id uuid, p_limit integer DEFAULT 25)
 RETURNS TABLE(technician_id uuid, full_name text, location_city text, rate_band text, reliability_score numeric, verified_status text, matched_skills text[], missing_skills text[], meets_min_level boolean, skill_score numeric, location_score numeric, reliability_points numeric, match_score numeric, distance_km numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_project public.projects;
begin
  select * into v_project from public.projects where id = p_project_id;
  if not found then
    raise exception 'Project not found' using errcode = '22023';
  end if;

  if not (public.owns_project(p_project_id) or public.is_admin()) then
    raise exception 'You may only rank candidates for your own project'
      using errcode = '42501';
  end if;

  if coalesce(array_length(v_project.required_skills, 1), 0) = 0 then
    raise exception 'This project lists no required skills, so there is nothing to match on'
      using errcode = '22023';
  end if;

  return query
  with pool as (
    select
      p.id, p.full_name, p.location_city, p.location_lat, p.location_lng,
      p.daily_rate, p.reliability_score,
      sp.skills_array, sp.verified_status, sp.passport_no
    from public.profiles p
    join public.skill_passports sp on sp.technician_id = p.id
    where p.role_type = 'technician'
      and p.availability_status = true
      and sp.skills_array && v_project.required_skills
  ),
  scored as (
    select
      pool.*,
      (
        select coalesce(avg(
          case when pool.skills_array @> array[t.req] then public.level_fit(
            (select coalesce(ts.assessed_level, ts.self_level)
               from public.technician_skills ts
              where ts.technician_id = pool.id and ts.skill_tag = t.req),
            v_project.min_skill_level
          ) else 0 end
        ), 0)
        from unnest(v_project.required_skills) as t(req)
      ) as skill_fit,

      public.proximity_fit(
        pool.location_city, pool.location_lat, pool.location_lng,
        v_project.location_city, v_project.location_lat, v_project.location_lng
      ) as location_fit,

      public.geo_distance_km(
        pool.location_lat, pool.location_lng,
        v_project.location_lat, v_project.location_lng
      ) as km,

      array(
        select t.req from unnest(v_project.required_skills) as t(req)
        where pool.skills_array @> array[t.req]
      ) as have,

      array(
        select t.req from unnest(v_project.required_skills) as t(req)
        where not (pool.skills_array @> array[t.req])
      ) as lack,

      not exists (
        select 1 from unnest(v_project.required_skills) as t(req)
        where pool.skills_array @> array[t.req]
          and coalesce(
                (select coalesce(ts.assessed_level, ts.self_level)
                   from public.technician_skills ts
                  where ts.technician_id = pool.id and ts.skill_tag = t.req),
                v_project.min_skill_level
              ) < v_project.min_skill_level
      ) as clears_bar
    from pool
  ),
  totalled as (
    select
      scored.*,
      round(
        scored.skill_fit * 50
        + scored.location_fit * 30
        + (scored.reliability_score / 5.0) * 20
      , 2) as total
    from scored
  )
  select
    s.id,
    -- H5: the plant sees the passport, never the real name (admins excepted).
    case when public.is_admin() then s.full_name else s.passport_no end,
    s.location_city,
    case
      when s.daily_rate is null then 'Not stated'
      when s.daily_rate < 2500  then 'Entry'
      when s.daily_rate < 4000  then 'Experienced'
      when s.daily_rate < 6000  then 'Senior'
      else                           'Specialist'
    end::text,
    s.reliability_score,
    s.verified_status::text,
    s.have,
    s.lack,
    s.clears_bar,
    round(s.skill_fit  * 100, 1),
    round(s.location_fit * 100, 1),
    round((s.reliability_score / 5.0) * 100, 1),
    s.total,
    s.km
  from totalled s
  order by s.total desc, s.reliability_score desc, s.full_name
  limit greatest(1, least(coalesce(p_limit, 25), 200));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.run_matching(p_project_id uuid, p_limit integer DEFAULT 10)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_written integer;
begin
  if not (public.owns_project(p_project_id) or public.is_admin()) then
    raise exception 'You may only run matching on your own project'
      using errcode = '42501';
  end if;

  with ranked as (
    select *, row_number() over (order by match_score desc) as position
    from public.rank_candidates(p_project_id, p_limit)
  )
  insert into public.project_matches (
    project_id, technician_id, match_score, score_breakdown, rank
  )
  select
    p_project_id,
    r.technician_id,
    r.match_score,
    jsonb_build_object(
      'skill',           r.skill_score,
      'location',        r.location_score,
      'reliability',     r.reliability_points,
      'matched_skills',  to_jsonb(r.matched_skills),
      'missing_skills',  to_jsonb(r.missing_skills),
      'meets_min_level', r.meets_min_level,
      'distance_km',     r.distance_km
    ),
    r.position::integer
  from ranked r
  on conflict (project_id, technician_id) do update
    -- Re-running re-scores. It must NOT reset response or alert_sent_at:
    -- a technician who already declined stays declined, and nobody gets
    -- alerted twice because the ledger row already exists.
    set match_score     = excluded.match_score,
        score_breakdown = excluded.score_breakdown,
        rank            = excluded.rank;

  get diagnostics v_written = row_count;
  return v_written;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.my_matching_projects(p_limit integer DEFAULT 20)
 RETURNS TABLE(project_id uuid, title text, location_city text, duration_days integer, required_skills text[], min_skill_level public.skill_level, matched_skills text[], missing_skills text[], meets_min_level boolean, match_score numeric, distance_km numeric, my_indicative_earning numeric, already_matched boolean, posted_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_me public.profiles;
  v_skills text[];
begin
  select * into v_me from public.profiles where id = (select auth.uid());
  if not found then
    raise exception 'Create your profile first' using errcode = '22023';
  end if;
  if v_me.role_type <> 'technician' then
    raise exception 'This is for professionals only' using errcode = '42501';
  end if;

  select sp.skills_array into v_skills
  from public.skill_passports sp where sp.technician_id = v_me.id;

  if coalesce(array_length(v_skills, 1), 0) = 0 then
    return;                     -- no skills declared: nothing can match
  end if;

  return query
  with fits as (
    select
      pr.id, pr.title, pr.location_city, pr.duration_days,
      pr.required_skills, pr.min_skill_level, pr.created_at,
      (
        select coalesce(avg(
          case when v_skills @> array[t.req] then public.level_fit(
            (select coalesce(ts.assessed_level, ts.self_level)
               from public.technician_skills ts
              where ts.technician_id = v_me.id and ts.skill_tag = t.req),
            pr.min_skill_level
          ) else 0 end
        ), 0)
        from unnest(pr.required_skills) as t(req)
      ) as skill_fit,
      public.proximity_fit(
        v_me.location_city, v_me.location_lat, v_me.location_lng,
        pr.location_city, pr.location_lat, pr.location_lng
      ) as location_fit,
      public.geo_distance_km(
        v_me.location_lat, v_me.location_lng, pr.location_lat, pr.location_lng
      ) as km,
      array(select t.req from unnest(pr.required_skills) as t(req) where v_skills @> array[t.req]) as have,
      array(select t.req from unnest(pr.required_skills) as t(req) where not (v_skills @> array[t.req])) as lack,
      not exists (
        select 1 from unnest(pr.required_skills) as t(req)
        where v_skills @> array[t.req]
          and coalesce(
                (select coalesce(ts.assessed_level, ts.self_level)
                   from public.technician_skills ts
                  where ts.technician_id = v_me.id and ts.skill_tag = t.req),
                pr.min_skill_level
              ) < pr.min_skill_level
      ) as clears_bar,
      exists (
        select 1 from public.project_matches pm
        where pm.project_id = pr.id and pm.technician_id = v_me.id
      ) as matched
    from public.projects pr
    where pr.status = 'open'
      and pr.archived_at is null
      and pr.required_skills && v_skills
  )
  select
    f.id, f.title, f.location_city, f.duration_days,
    f.required_skills, f.min_skill_level,
    f.have, f.lack, f.clears_bar,
    round(f.skill_fit * 50 + f.location_fit * 30
          + (v_me.reliability_score / 5.0) * 20, 2),
    f.km,
    -- The technician's own rate, never the client's budget.
    case when v_me.daily_rate is null then null
         else round(v_me.daily_rate * f.duration_days, 2) end,
    f.matched,
    f.created_at
  from fits f
  order by 10 desc, f.created_at desc
  limit greatest(1, least(coalesce(p_limit, 20), 100));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.can_claim_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1
    from auth.users u
    join public.admin_allowlist a on a.email = lower(btrim(u.email))
    where u.id = (select auth.uid())
      and u.email_confirmed_at is not null
  );
$function$
;

CREATE OR REPLACE FUNCTION public.claim_admin()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid       uuid := (select auth.uid());
  v_email     text;
  v_confirmed timestamptz;
  v_name      text;
  v_phone     text;
begin
  if v_uid is null then
    raise exception 'You must be signed in' using errcode = '42501';
  end if;

  select lower(btrim(u.email)), u.email_confirmed_at
    into v_email, v_confirmed
  from auth.users u where u.id = v_uid;

  if not exists (select 1 from public.admin_allowlist a where a.email = v_email) then
    -- Deliberately vague. Naming the allowlist to someone not on it tells them
    -- what to aim at.
    raise exception 'This account cannot be made an administrator'
      using errcode = '42501';
  end if;

  if v_confirmed is null then
    raise exception 'Confirm your email address first, then try again'
      using errcode = '42501',
            hint = 'An allowlisted address only proves anything once it is verified.';
  end if;

  if not exists (select 1 from public.profiles where id = v_uid) then
    -- Name: local part of the email, tidied. "shreenath.vn" -> "Shreenath Vn".
    v_name := initcap(replace(replace(split_part(v_email, '@', 1), '.', ' '), '_', ' '));
    if length(btrim(v_name)) < 2 then v_name := 'Administrator'; end if;

    -- Placeholder E.164 number, unique per user, outside any real range:
    -- +999 is not an assigned country code. 12 digits from the uid keeps it
    -- within the 8–15 digit rule.
    v_phone := '+999' || lpad((('x' || substr(replace(v_uid::text, '-', ''), 1, 8))::bit(32)::bigint % 100000000)::text, 8, '0');

    insert into public.profiles (id, full_name, role_type, phone_number, availability_status)
    values (v_uid, v_name, 'admin', v_phone, false);
  else
    update public.profiles set role_type = 'admin' where id = v_uid;
  end if;

  insert into public.admin_audit (action, subject_id, subject_email, actor_id, actor_email)
  values ('claimed', v_uid, v_email, v_uid, v_email);

  return 'You are now an administrator.';
end;
$function$
;

CREATE OR REPLACE FUNCTION public.demote_admin(p_profile_id uuid, p_new_role text DEFAULT 'client'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := (select auth.uid());
  v_admins int;
begin
  if not public.is_admin() then
    raise exception 'Only an admin may remove another admin' using errcode = '42501';
  end if;
  if p_new_role not in ('technician', 'client') then
    raise exception 'New role must be technician or client' using errcode = '22023';
  end if;

  select count(*) into v_admins from public.profiles where role_type = 'admin';
  if v_admins <= 1 then
    -- Removing the last admin leaves a platform nobody can operate, and with
    -- bootstrap gone there is no way back in except the SQL console.
    raise exception 'Cannot remove the last administrator' using errcode = '42501';
  end if;

  update public.profiles set role_type = p_new_role::public.role_type
   where id = p_profile_id and role_type = 'admin';
  if not found then raise exception 'That profile is not an admin' using errcode = '22023'; end if;

  insert into public.admin_audit (action, subject_id, subject_email, actor_id, actor_email)
  values ('demoted', p_profile_id,
          (select lower(u.email) from auth.users u where u.id = p_profile_id),
          v_actor,
          (select lower(u.email) from auth.users u where u.id = v_actor));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.assignments_denormalise()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  select r.project_id into new.project_id
  from public.project_requirements r where r.id = new.requirement_id;

  if new.status = 'accepted'         and new.accepted_at is null         then new.accepted_at := now(); end if;
  if new.status = 'client_confirmed' and new.client_confirmed_at is null then new.client_confirmed_at := now(); end if;
  if new.status = 'deployed'         and new.deployed_at is null         then new.deployed_at := now(); end if;
  if new.status = 'completed'        and new.completed_at is null        then new.completed_at := now(); end if;
  if new.status = 'cancelled'        and new.cancelled_at is null        then new.cancelled_at := now(); end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_requirement_headcount()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_headcount integer;
  v_taken     integer;
begin
  if new.status not in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused','completed') then
    return new;
  end if;

  select headcount into v_headcount
  from public.project_requirements where id = new.requirement_id;

  select count(*) into v_taken
  from public.assignments a
  where a.requirement_id = new.requirement_id
    and a.id <> new.id
    and a.status in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused','completed');

  if v_taken >= v_headcount then
    raise exception 'This requirement is already filled (% of % places taken)', v_taken, v_headcount
      using errcode = '23505';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.sync_requirement_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_req uuid := coalesce(new.requirement_id, old.requirement_id);
  v_headcount integer;
  v_taken integer;
begin
  select headcount into v_headcount from public.project_requirements where id = v_req;

  select count(*) into v_taken from public.assignments
  where requirement_id = v_req
    and status in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused','completed');

  -- Every branch is cast explicitly. An untyped literal in a CASE assigned to
  -- an enum column raises "column is of type requirement_status but expression
  -- is of type text" — and only at RUNTIME, because a plpgsql body is not
  -- planned when the function is created. The migration's own assertions
  -- cannot catch this; the functional test did.
  update public.project_requirements
     set status = case
                    when status = 'cancelled'      then 'cancelled'::public.requirement_status
                    when v_taken >= v_headcount    then 'filled'::public.requirement_status
                    when v_taken > 0               then 'partially_filled'::public.requirement_status
                    else                                'open'::public.requirement_status
                  end
   where id = v_req;

  return coalesce(new, old);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.sync_from_assignment()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare a public.assignments;
begin
  if new.assignment_id is null then return new; end if;

  select * into a from public.assignments where id = new.assignment_id;
  if not found then
    raise exception 'Assignment not found' using errcode = '23503';
  end if;

  new.project_id    := a.project_id;
  new.technician_id := a.technician_id;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.create_assignment_ladder(p_assignment_id uuid)
 RETURNS SETOF public.milestones
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a       public.assignments;
  v_days  numeric;
  v_total numeric(12,2);
  v_a numeric(12,2); v_b numeric(12,2); v_c numeric(12,2);
begin
  if not public.is_admin() then
    raise exception 'Only an administrator may create a payment ladder' using errcode = '42501';
  end if;

  select * into a from public.assignments where id = p_assignment_id;
  if not found then
    raise exception 'Assignment not found' using errcode = '22023';
  end if;

  v_days  := (a.ends_on - a.starts_on) + 1;
  v_total := round(a.agreed_day_rate * v_days, 2);

  v_a := round(v_total * 0.30, 2);
  v_b := round(v_total * 0.40, 2);
  v_c := v_total - v_a - v_b;   -- remainder lands here so the three sum exactly

  return query
  insert into public.milestones (
    assignment_id, project_id, technician_id, milestone_stage, amount
  ) values
    (a.id, a.project_id, a.technician_id, 'arrival_30',     v_a),
    (a.id, a.project_id, a.technician_id, 'mid_project_40', v_b),
    (a.id, a.project_id, a.technician_id, 'completion_30',  v_c)
  on conflict do nothing
  returning *;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.price_requirement(p_requirement_id uuid, p_technician_day_rate numeric, p_technician_ot_hour_rate numeric DEFAULT 0)
 RETURNS public.project_requirements
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r public.project_requirements;
begin
  if not public.is_admin() then
    raise exception 'Only an administrator may price a role' using errcode = '42501';
  end if;

  select * into r from public.project_requirements where id = p_requirement_id;
  if not found then
    raise exception 'Requirement not found' using errcode = '22023';
  end if;
  if p_technician_day_rate is null or p_technician_day_rate <= 0 then
    raise exception 'The payout rate must be greater than zero' using errcode = '22023';
  end if;
  if p_technician_day_rate > r.client_day_rate then
    raise exception 'Payout (%) exceeds what the client pays (%) — that loses money every day',
      p_technician_day_rate, r.client_day_rate using errcode = '22023';
  end if;

  update public.project_requirements
     set technician_day_rate = p_technician_day_rate,
         technician_ot_hour_rate = coalesce(p_technician_ot_hour_rate, 0)
   where id = p_requirement_id
  returning * into r;

  return r;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.next_passport_no()
 RETURNS text
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select 'RCP-' || lpad(nextval('public.passport_no_seq')::text, 6, '0');
$function$
;

CREATE OR REPLACE FUNCTION public.sign_off_assignment(p_assignment_id uuid, p_note text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid    uuid := (select auth.uid());
  v_a      public.assignments%rowtype;
  v_req    public.project_requirements%rowtype;
  v_proj   public.projects%rowtype;
  v_plant  text;
  v_entry  uuid;
begin
  if v_uid is null then
    raise exception 'You must be signed in' using errcode = '42501';
  end if;

  select * into v_a from public.assignments where id = p_assignment_id;
  if not found then
    raise exception 'Assignment not found' using errcode = '22023';
  end if;

  -- Only the plant that hired, or InChi. Never the professional themselves.
  if not (public.owns_project(v_a.project_id) or public.is_admin()) then
    raise exception 'Only the plant that hired this professional, or an administrator, may sign off the work'
      using errcode = '42501';
  end if;

  -- Idempotent: already signed off → return the existing entry.
  select id into v_entry from public.work_history where assignment_id = p_assignment_id;
  if v_entry is not null then
    -- Earned verification (046): promote L1/L2 skills now backed by two
  -- client-verified sign-offs. Capped at L2; L3/L4 stay human.
  perform set_config('robocader.earned_grant', v_a.technician_id::text, true);
  update public.technician_skills ts set assessed_level = ts.self_level
   where ts.technician_id = v_a.technician_id
     and ts.self_level in ('L1','L2')
     and (ts.assessed_level is null or ts.assessed_level < ts.self_level)
     and ts.kind = 'competency'
     and (select count(*) from public.work_history w
           where w.technician_id = v_a.technician_id
             and w.verified_status = 'verified'
             and w.assignment_id is not null
             and w.skills_used @> array[ts.skill_tag]) >= 2;
  perform set_config('robocader.earned_grant', '', true);

  return v_entry;
  end if;

  if v_a.status not in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused') then
    raise exception 'This assignment is % and cannot be signed off', v_a.status
      using errcode = '22023';
  end if;

  select * into v_req  from public.project_requirements where id = v_a.requirement_id;
  select * into v_proj from public.projects where id = v_a.project_id;

  -- The plant's legal name if they have entered billing details; else the
  -- project title, which is the only name the professional has seen.
  select cb.legal_name into v_plant
    from public.client_billing cb where cb.client_id = v_proj.client_id;
  v_plant := coalesce(nullif(btrim(v_plant), ''), v_proj.title);

  -- Vouch for this one row, for this transaction only.
  perform set_config('robocader.system_write', p_assignment_id::text, true);

  insert into public.work_history (
    technician_id, plant_name, client_company, role_title, location_city,
    started_on, ended_on, is_current, summary, skills_used,
    verified_status, verified_by, verified_at, assignment_id
  ) values (
    v_a.technician_id,
    v_plant,
    v_plant,
    coalesce(v_req.role_title, v_proj.title),
    coalesce(v_req.location_city, v_proj.location_city),
    v_a.starts_on,
    -- Signed off early: the record ends today. Signed off late: it ends on
    -- the agreed end. Signed off before it began (odd, but allowed): a
    -- one-day record rather than a constraint violation.
    greatest(v_a.starts_on, least(v_a.ends_on, current_date)),
    false,
    nullif(btrim(coalesce(p_note, '')), ''),
    coalesce(v_req.required_skills, v_proj.required_skills, '{}'::text[]),
    'verified', v_uid, now(), p_assignment_id
  )
  returning id into v_entry;

  perform set_config('robocader.system_write', '', true);

  update public.assignments
     set status = 'completed', completed_at = coalesce(completed_at, now())
   where id = p_assignment_id;

  -- Earned verification (046): promote L1/L2 skills now backed by two
  -- client-verified sign-offs. Capped at L2; L3/L4 stay human.
  perform set_config('robocader.earned_grant', v_a.technician_id::text, true);
  update public.technician_skills ts set assessed_level = ts.self_level
   where ts.technician_id = v_a.technician_id
     and ts.self_level in ('L1','L2')
     and (ts.assessed_level is null or ts.assessed_level < ts.self_level)
     and ts.kind = 'competency'
     and (select count(*) from public.work_history w
           where w.technician_id = v_a.technician_id
             and w.verified_status = 'verified'
             and w.assignment_id is not null
             and w.skills_used @> array[ts.skill_tag]) >= 2;
  perform set_config('robocader.earned_grant', '', true);

  return v_entry;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.recompute_reliability(p_technician_id uuid)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_n     integer;
  v_mean  numeric;
  v_score numeric;
  c_prior_n constant numeric := 3;
  c_prior   constant numeric := 5.0;
begin
  select count(*), avg(stars) into v_n, v_mean
    from public.assignment_ratings where technician_id = p_technician_id;

  v_score := case when coalesce(v_n, 0) = 0 then c_prior
                  else round((c_prior_n * c_prior + v_n * v_mean) / (c_prior_n + v_n), 2) end;

  update public.profiles set reliability_score = v_score where id = p_technician_id;
  return v_score;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.rate_assignment(p_assignment_id uuid, p_stars integer, p_comment text DEFAULT NULL::text)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  v_a   public.assignments%rowtype;
begin
  if v_uid is null then
    raise exception 'You must be signed in' using errcode = '42501';
  end if;
  if p_stars is null or p_stars < 1 or p_stars > 5 then
    raise exception 'Rate from 1 to 5 stars' using errcode = '22023';
  end if;

  select * into v_a from public.assignments where id = p_assignment_id;
  if not found then
    raise exception 'Assignment not found' using errcode = '22023';
  end if;
  if not (public.owns_project(v_a.project_id) or public.is_admin()) then
    raise exception 'Only the plant that hired this professional, or an administrator, may rate the work'
      using errcode = '42501';
  end if;
  if v_a.status <> 'completed' then
    raise exception 'Rate the work after you have confirmed it is complete'
      using errcode = '22023';
  end if;

  insert into public.assignment_ratings (assignment_id, technician_id, project_id, rated_by, stars, comment)
  values (p_assignment_id, v_a.technician_id, v_a.project_id, v_uid, p_stars, nullif(btrim(coalesce(p_comment,'')), ''))
  on conflict (assignment_id) do update
    set stars = excluded.stars, comment = excluded.comment, rated_by = excluded.rated_by;

  return public.recompute_reliability(v_a.technician_id);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_archive(p_kind text, p_id uuid, p_archive boolean DEFAULT true, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  v_live int;
  v_ts   public.timesheets%rowtype;
begin
  if not public.is_admin() then
    raise exception 'Only an administrator may archive' using errcode = '42501';
  end if;

  if p_kind = 'project' then
    if p_archive then
      select count(*) into v_live from public.assignments
       where project_id = p_id
         and status in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused');
      if v_live > 0 then
        raise exception 'This project has % live assignment(s). Finish or cancel them before archiving.', v_live
          using errcode = '22023';
      end if;
    end if;
    update public.projects
       set archived_at = case when p_archive then now() else null end,
           archived_by = case when p_archive then v_uid else null end,
           archive_reason = case when p_archive then nullif(btrim(coalesce(p_reason,'')),'') else null end
     where id = p_id;
    if not found then raise exception 'Project not found' using errcode = '22023'; end if;

  elsif p_kind = 'technician' then
    if p_archive then
      select count(*) into v_live from public.assignments
       where technician_id = p_id
         and status in ('accepted','client_confirmed','deployment_ready','deployed','in_progress','paused');
      if v_live > 0 then
        raise exception 'This professional holds % live assignment(s). Finish or cancel them before archiving.', v_live
          using errcode = '22023';
      end if;
    end if;
    update public.profiles
       set archived_at = case when p_archive then now() else null end,
           archived_by = case when p_archive then v_uid else null end,
           archive_reason = case when p_archive then nullif(btrim(coalesce(p_reason,'')),'') else null end,
           -- an archived professional is not available, whatever the toggle said
           availability_status = case when p_archive then false else availability_status end
     where id = p_id and role_type = 'technician';
    if not found then raise exception 'Professional not found' using errcode = '22023'; end if;

  elsif p_kind = 'timesheet' then
    select * into v_ts from public.timesheets where id = p_id;
    if not found then raise exception 'Timesheet not found' using errcode = '22023'; end if;
    if p_archive and v_ts.status = 'invoiced' then
      raise exception 'This timesheet has been invoiced and cannot be archived — the invoice number must remain traceable'
        using errcode = '22023';
    end if;
    update public.timesheets
       set archived_at = case when p_archive then now() else null end,
           archived_by = case when p_archive then v_uid else null end,
           archive_reason = case when p_archive then nullif(btrim(coalesce(p_reason,'')),'') else null end
     where id = p_id;

  else
    raise exception 'Unknown kind: %', p_kind using errcode = '22023';
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.check_skill_limits()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_unknown text;
  v_comps   integer;
begin
  if new.skills_array is null then
    return new;
  end if;

  select t.tag into v_unknown
    from unnest(new.skills_array) as t(tag)
   where not exists (select 1 from public.skill_tags st where st.tag = t.tag)
   limit 1;
  if v_unknown is not null then
    raise exception '"%" is not a recognised skill tag', v_unknown
      using errcode = '23514';
  end if;

  select count(distinct t.tag) into v_comps
    from unnest(new.skills_array) as t(tag)
    join public.skill_tags st on st.tag = t.tag
   where st.kind = 'competency';
  if v_comps > 3 then
    raise exception 'A passport holds at most 3 competencies (% given) - pick your strongest three. Brands under a skill are not capped.', v_comps
      using errcode = '23514';
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.check_technician_skill_limits()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_kind  text;
  v_comps integer;
begin
  select kind into v_kind from public.skill_tags where tag = new.skill_tag;
  if v_kind is null then
    raise exception '"%" is not a recognised skill tag', new.skill_tag
      using errcode = '23514';
  end if;

  if v_kind = 'competency' then
    select count(*) into v_comps
      from public.technician_skills ts
      join public.skill_tags st on st.tag = ts.skill_tag
     where ts.technician_id = new.technician_id
       and st.kind = 'competency'
       and ts.id <> new.id
       and ts.skill_tag <> new.skill_tag;
    if v_comps >= 3 then
      raise exception 'At most 3 competencies per professional - remove one before adding another.'
        using errcode = '23514';
    end if;
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_view_profile(p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_role text;
begin
  if not public.is_admin() then
    raise exception 'Only an administrator can view another profile'
      using errcode = '42501';
  end if;

  select role_type into v_role from public.profiles where id = p_profile_id;
  if v_role is null then
    raise exception 'Profile not found' using errcode = '22023';
  end if;

  if v_role = 'technician' then
    return jsonb_build_object(
      'role_type', 'technician',
      'profile',  (select to_jsonb(p) from public.profiles p where p.id = p_profile_id),
      'passport', (select to_jsonb(sp) from public.skill_passports sp where sp.technician_id = p_profile_id),
      'skills',   coalesce((select jsonb_agg(to_jsonb(ts))
                              from public.technician_skills ts
                             where ts.technician_id = p_profile_id), '[]'::jsonb),
      'work_history', coalesce((select jsonb_agg(to_jsonb(w))
                                  from public.work_history w
                                 where w.technician_id = p_profile_id), '[]'::jsonb),
      -- Same columns as my_assignments (026), unscoped from auth.uid().
      'assignments', coalesce((select jsonb_agg(jsonb_build_object(
                        'id', a.id, 'requirement_id', a.requirement_id,
                        'project_id', a.project_id, 'status', a.status,
                        'agreed_day_rate', a.agreed_day_rate,
                        'agreed_ot_hour_rate', a.agreed_ot_hour_rate,
                        'starts_on', a.starts_on, 'ends_on', a.ends_on,
                        'offered_at', a.offered_at, 'accepted_at', a.accepted_at,
                        'client_confirmed_at', a.client_confirmed_at,
                        'deployed_at', a.deployed_at, 'completed_at', a.completed_at,
                        'cancelled_at', a.cancelled_at,
                        'cancellation_stage', a.cancellation_stage,
                        'cancellation_reason', a.cancellation_reason,
                        'role_title', r.role_title, 'location_city', r.location_city,
                        'project_title', p.title))
                        from public.assignments a
                        join public.project_requirements r on r.id = a.requirement_id
                        join public.projects p on p.id = a.project_id
                       where a.technician_id = p_profile_id), '[]'::jsonb),
      -- Same columns as my_ratings (027).
      'ratings', coalesce((select jsonb_agg(jsonb_build_object(
                        'assignment_id', r.assignment_id, 'stars', r.stars,
                        'comment', r.comment, 'created_at', r.created_at,
                        'role_title', req.role_title, 'project_title', p.title))
                        from public.assignment_ratings r
                        join public.assignments a on a.id = r.assignment_id
                        left join public.project_requirements req on req.id = a.requirement_id
                        join public.projects p on p.id = r.project_id
                       where r.technician_id = p_profile_id), '[]'::jsonb),
      'windows', coalesce((select jsonb_agg(to_jsonb(w) order by w.starts_on)
                             from public.availability_windows w
                            where w.technician_id = p_profile_id), '[]'::jsonb)
    );
  else
    -- client and admin profiles: the plant-side bundle
    return jsonb_build_object(
      'role_type', v_role,
      'profile', (select to_jsonb(p) from public.profiles p where p.id = p_profile_id),
      'billing', (select to_jsonb(b) from public.client_billing b where b.client_id = p_profile_id),
      'projects', coalesce((select jsonb_agg(to_jsonb(p) order by p.created_at desc)
                              from public.projects p
                             where p.client_id = p_profile_id
                               and p.archived_at is null), '[]'::jsonb),
      -- Shape of ratings.mineAsPlant: keyed client-side by assignment_id.
      'ratings_given', coalesce((select jsonb_agg(jsonb_build_object(
                        'assignment_id', r.assignment_id, 'stars', r.stars,
                        'comment', r.comment, 'updated_at', r.updated_at))
                        from public.assignment_ratings r
                        join public.projects p on p.id = r.project_id
                       where p.client_id = p_profile_id), '[]'::jsonb)
    );
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.stamp_skill_kind()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  select kind into new.kind from public.skill_tags where tag = new.skill_tag;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.check_primary_skill()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_l4   text;
  v_kind text;
begin
  select ts.skill_tag into v_l4
    from public.technician_skills ts
   where ts.technician_id = new.technician_id
     and coalesce(ts.assessed_level, ts.self_level) = 'L4'
     and ts.kind = 'competency'
   limit 1;

  if new.primary_skill_tag is null then
    -- an L4 holder never has a blank identity
    if v_l4 is not null then new.primary_skill_tag := v_l4; end if;
    return new;
  end if;

  select kind into v_kind from public.skill_tags where tag = new.primary_skill_tag;
  if v_kind is distinct from 'competency' then
    raise exception 'The primary skill must be a competency, not a brand'
      using errcode = '23514';
  end if;

  if not exists (select 1 from public.technician_skills ts
                  where ts.technician_id = new.technician_id
                    and ts.skill_tag = new.primary_skill_tag) then
    raise exception 'Pick a primary skill from the skills on the passport'
      using errcode = '23514';
  end if;

  if v_l4 is not null and new.primary_skill_tag <> v_l4 then
    raise exception 'Your L4 skill is your professional identity - it must be your primary skill'
      using errcode = '23514';
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.follow_l4_identity()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if coalesce(new.assessed_level, new.self_level) = 'L4' and new.kind = 'competency' then
    update public.skill_passports
       set primary_skill_tag = new.skill_tag
     where technician_id = new.technician_id
       and primary_skill_tag is distinct from new.skill_tag;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_set_eligibility(p_key text, p_value numeric)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_admin() then
    raise exception 'Only an administrator can change eligibility rules'
      using errcode = '42501';
  end if;
  update public.eligibility_settings
     set value = p_value, updated_at = now(), updated_by = (select auth.uid())
   where key = p_key;
  if not found then
    raise exception 'Unknown eligibility setting: %', p_key using errcode = '22023';
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.is_market_ready(p_technician_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((select sp.years_experience * 12 from public.skill_passports sp
                    where sp.technician_id = p_technician_id), 0)
         >= (select value from public.eligibility_settings where key = 'fresher_min_months')
      or (select count(*) from public.work_history w
           where w.technician_id = p_technician_id)
         >= (select value from public.eligibility_settings where key = 'fresher_min_work_entries');
$function$
;

CREATE OR REPLACE FUNCTION public.my_market_standing()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'ready', public.is_market_ready((select auth.uid())),
    'months', coalesce((select sp.years_experience * 12 from public.skill_passports sp
                         where sp.technician_id = (select auth.uid())), 0),
    'months_needed', (select value from public.eligibility_settings where key = 'fresher_min_months'),
    'entries', (select count(*) from public.work_history w
                 where w.technician_id = (select auth.uid())),
    'entries_needed', (select value from public.eligibility_settings where key = 'fresher_min_work_entries')
  );
$function$
;

CREATE OR REPLACE FUNCTION public.guard_fresher_assignment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if (select auth.uid()) is null then return new; end if;
  if not public.is_market_ready(new.technician_id) then
    raise exception 'Add your work experience first - a fresher profile cannot take consultant assignments yet'
      using errcode = '42501';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_set_rate(p_skill_tag text, p_level public.skill_level, p_candidate_cost numeric, p_target_margin_pct numeric DEFAULT NULL::numeric, p_active boolean DEFAULT true, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_old public.skill_rate_card;
  v_new public.skill_rate_card;
begin
  if not public.is_admin() then
    raise exception 'Only an administrator can set commercial rates'
      using errcode = '42501';
  end if;
  if not exists (select 1 from public.skill_tags where tag = p_skill_tag) then
    raise exception '"%" is not a recognised skill tag', p_skill_tag
      using errcode = '22023';
  end if;

  select * into v_old from public.skill_rate_card
   where skill_tag = p_skill_tag and level = p_level;

  insert into public.skill_rate_card
         (skill_tag, level, candidate_cost, target_margin_pct, active, notes, updated_at, updated_by)
  values (p_skill_tag, p_level, p_candidate_cost,
          coalesce(p_target_margin_pct, v_old.target_margin_pct, 25),
          p_active, p_reason, now(), (select auth.uid()))
  on conflict (skill_tag, level) do update
     set candidate_cost    = excluded.candidate_cost,
         target_margin_pct = excluded.target_margin_pct,
         active            = excluded.active,
         notes             = excluded.notes,
         updated_at        = now(),
         updated_by        = excluded.updated_by;

  select * into v_new from public.skill_rate_card
   where skill_tag = p_skill_tag and level = p_level;

  insert into public.rate_card_audit
         (skill_tag, level, old_cost, new_cost, old_margin, new_margin,
          old_active, new_active, reason, changed_by)
  values (p_skill_tag, p_level, v_old.candidate_cost, v_new.candidate_cost,
          v_old.target_margin_pct, v_new.target_margin_pct,
          v_old.active, v_new.active, p_reason, (select auth.uid()));

  return jsonb_build_object(
    'skill_tag', v_new.skill_tag, 'level', v_new.level,
    'candidate_cost', v_new.candidate_cost,
    'target_margin_pct', v_new.target_margin_pct,
    'client_rate', v_new.client_rate, 'active', v_new.active
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_assignment_eligibility()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_min    public.skill_level;
  v_skills text[];
  v_req    text;
  v_have   public.skill_level;
  v_label  text;
begin
  if (select auth.uid()) is null then return new; end if;

  select r.min_skill_level, r.required_skills into v_min, v_skills
    from public.project_requirements r where r.id = new.requirement_id;
  if v_min is null then return new; end if;

  foreach v_req in array coalesce(v_skills, '{}'::text[]) loop
    select coalesce(st.label, v_req) into v_label
      from public.skill_tags st where st.tag = v_req;

    if v_min >= 'L3'::public.skill_level then
      -- verified only: a declared level buys nothing at L3/L4
      select ts.assessed_level into v_have
        from public.technician_skills ts
       where ts.technician_id = new.technician_id and ts.skill_tag = v_req;
      if v_have is null or v_have < v_min then
        raise exception 'This role requires a VERIFIED % in % - your level there is not assessed yet. Completed, signed-off projects count towards assessment.',
          v_min, v_label using errcode = '42501';
      end if;
    else
      select greatest(ts.assessed_level, ts.self_level) into v_have
        from public.technician_skills ts
       where ts.technician_id = new.technician_id and ts.skill_tag = v_req;
      if v_have is null or v_have < v_min then
        raise exception 'This role requires % in % and your passport shows %.',
          v_min, v_label, coalesce(v_have::text, 'no level') using errcode = '42501';
      end if;
    end if;
  end loop;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_add_question(p_skill_tag text, p_level public.skill_level, p_question text, p_options jsonb, p_correct_index integer, p_seconds integer DEFAULT 45, p_status text DEFAULT 'draft'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid;
begin
  if not public.is_admin() then
    raise exception 'Only an administrator can manage the question bank' using errcode = '42501';
  end if;
  if p_correct_index >= jsonb_array_length(p_options) then
    raise exception 'correct_index is outside the options' using errcode = '22023';
  end if;
  insert into public.skill_questions (skill_tag, level, question, options, correct_index, seconds, status, created_by)
  values (p_skill_tag, p_level, p_question, p_options, p_correct_index, p_seconds, p_status, (select auth.uid()))
  returning id into v_id;
  return v_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.start_assessment(p_skill_tag text, p_level public.skill_level)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid      uuid := (select auth.uid());
  v_ts       public.technician_skills;
  v_months   numeric;
  v_need     numeric;
  v_qcount   integer;
  v_bank     integer;
  v_cool     numeric;
  v_last     public.assessment_attempts;
  v_attempt  uuid;
  v_q        record;
  v_label    text;
begin
  if p_level not in ('L1','L2') then
    raise exception 'L3 and L4 are granted by a human assessor, not a test - completed, signed-off projects count towards that assessment' using errcode = '22023';
  end if;
  select coalesce(st.label, p_skill_tag) into v_label from public.skill_tags st where st.tag = p_skill_tag;

  select * into v_ts from public.technician_skills
   where technician_id = v_uid and skill_tag = p_skill_tag;
  if not found then
    raise exception 'Add % to your Skill Passport first, then take its test', v_label using errcode = '22023';
  end if;
  if v_ts.assessed_level is not null and v_ts.assessed_level >= p_level then
    raise exception 'You are already verified at % in %', v_ts.assessed_level, v_label using errcode = '22023';
  end if;

  -- Experience the gate will accept: the best of overall years, per-skill
  -- years, and dated work history. Overall years (what the passport shows) is
  -- what a professional expects to count, so a "5 years" passport clears the
  -- 12-month L1 bar without a separate per-skill entry.
  v_months := greatest(
    coalesce((select sp.years_experience from public.skill_passports sp
               where sp.technician_id = v_uid), 0) * 12,
    coalesce(v_ts.years_on_skill, 0) * 12,
    coalesce((select sum((least(coalesce(w.ended_on, current_date), current_date) - w.started_on) / 30.0)
                from public.work_history w
               where w.technician_id = v_uid
                 and w.started_on <= current_date), 0));
  v_months := round(v_months);

  select value into v_need from public.eligibility_settings
   where key = case when p_level = 'L1' then 'l1_min_months' else 'l2_min_months' end;
  if v_months < v_need then
    raise exception 'The % test in % needs % months of experience - your record shows about %. Add your years of experience (or years on this skill), or a previous job covering that period.',
      p_level, v_label, v_need, v_months using errcode = '22023';
  end if;
  if (select count(*) from public.work_history w where w.technician_id = v_uid) < 1 then
    raise exception 'Add at least one previous job (plant, role and dates) before taking a test' using errcode = '22023';
  end if;

  if exists (select 1 from public.assessment_attempts a
              where a.technician_id = v_uid and a.status = 'in_progress') then
    raise exception 'Finish your test in progress first' using errcode = '22023';
  end if;

  select value into v_cool from public.eligibility_settings where key = 'test_cooldown_days';
  select * into v_last from public.assessment_attempts a
   where a.technician_id = v_uid and a.skill_tag = p_skill_tag and a.level = p_level
     and a.status = 'failed'
   order by a.finished_at desc limit 1;
  if found and v_last.finished_at > now() - make_interval(days => v_cool::int) then
    raise exception 'You can retake this test on % - use the time to practise', to_char(v_last.finished_at + make_interval(days => v_cool::int), 'DD Mon') using errcode = '22023';
  end if;

  select value into v_qcount from public.eligibility_settings where key = 'test_questions';
  select count(*) into v_bank from public.skill_questions q
   where q.skill_tag = p_skill_tag and q.level = p_level and q.status = 'approved';
  if v_bank < v_qcount then
    raise exception 'The % % test is not available yet - RoboCADer is preparing it', v_label, p_level using errcode = '22023';
  end if;

  insert into public.assessment_attempts (technician_id, skill_tag, level, total_questions)
  values (v_uid, p_skill_tag, p_level, v_qcount)
  returning id into v_attempt;

  insert into public.attempt_questions (attempt_id, position, question_id)
  select v_attempt, row_number() over (), q.id
    from (select id from public.skill_questions
           where skill_tag = p_skill_tag and level = p_level and status = 'approved'
           order by random() limit v_qcount) q;

  update public.attempt_questions aq
     set served_at = now(),
         deadline_at = now() + make_interval(secs => q.seconds)
    from public.skill_questions q
   where aq.attempt_id = v_attempt and aq.position = 1 and q.id = aq.question_id;

  select q.question, q.options, q.seconds into v_q
    from public.attempt_questions aq join public.skill_questions q on q.id = aq.question_id
   where aq.attempt_id = v_attempt and aq.position = 1;

  return jsonb_build_object(
    'attempt_id', v_attempt, 'total', v_qcount, 'position', 1,
    'question', v_q.question, 'options', v_q.options, 'seconds', v_q.seconds);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.answer_question(p_attempt_id uuid, p_position integer, p_answer_index integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid     uuid := (select auth.uid());
  v_a       public.assessment_attempts;
  v_aq      public.attempt_questions;
  v_correct integer;
  v_ok      boolean;
  v_next    record;
  v_pass    numeric;
  v_score   numeric;
begin
  select * into v_a from public.assessment_attempts where id = p_attempt_id;
  if not found or v_a.technician_id <> v_uid then
    raise exception 'Not your test' using errcode = '42501';
  end if;
  if v_a.status <> 'in_progress' then
    raise exception 'This test is already finished' using errcode = '22023';
  end if;

  select * into v_aq from public.attempt_questions
   where attempt_id = p_attempt_id and position = p_position;
  if not found or v_aq.served_at is null then
    raise exception 'That question has not been served' using errcode = '22023';
  end if;
  if v_aq.answered_at is not null then
    raise exception 'Already answered' using errcode = '22023';
  end if;

  select correct_index into v_correct from public.skill_questions where id = v_aq.question_id;
  -- The server clock decides. A late answer is wrong, whatever the page said.
  v_ok := (now() <= v_aq.deadline_at) and (p_answer_index = v_correct);

  update public.attempt_questions
     set answered_at = now(), answer_index = p_answer_index, is_correct = v_ok
   where attempt_id = p_attempt_id and position = p_position;
  if v_ok then
    update public.assessment_attempts set correct_count = correct_count + 1 where id = p_attempt_id;
  end if;

  if p_position < v_a.total_questions then
    update public.attempt_questions aq
       set served_at = now(), deadline_at = now() + make_interval(secs => q.seconds)
      from public.skill_questions q
     where aq.attempt_id = p_attempt_id and aq.position = p_position + 1 and q.id = aq.question_id;
    select q.question, q.options, q.seconds into v_next
      from public.attempt_questions aq join public.skill_questions q on q.id = aq.question_id
     where aq.attempt_id = p_attempt_id and aq.position = p_position + 1;
    return jsonb_build_object(
      'finished', false, 'position', p_position + 1, 'total', v_a.total_questions,
      'question', v_next.question, 'options', v_next.options, 'seconds', v_next.seconds);
  end if;

  -- last question: finish and grade
  select value into v_pass from public.eligibility_settings where key = 'test_pass_pct';
  select round(100.0 * correct_count / total_questions, 1) into v_score
    from public.assessment_attempts where id = p_attempt_id;
  update public.assessment_attempts
     set finished_at = now(), score_pct = v_score,
         status = case when v_score >= v_pass then 'passed' else 'failed' end
   where id = p_attempt_id;

  if v_score >= v_pass then
    -- photos are counted from storage at the moment of truth
    perform public.sync_proctor_images(p_attempt_id);
    select * into v_a from public.assessment_attempts where id = p_attempt_id;
    if v_a.images_uploaded < v_a.images_required then
      update public.assessment_attempts
         set proctor_flags = proctor_flags || jsonb_build_object(
               'flag', 'photo review', 'uploaded', v_a.images_uploaded, 'required', v_a.images_required)
       where id = p_attempt_id;
      return jsonb_build_object(
        'finished', true, 'score', v_score, 'passed', true, 'pass_mark', v_pass,
        'pending_review', true);
    end if;
    perform set_config('robocader.assessment_grant', p_attempt_id::text, true);
    update public.technician_skills
       set assessed_level = v_a.level
     where technician_id = v_uid and skill_tag = v_a.skill_tag
       and (assessed_level is null or assessed_level < v_a.level);
    perform set_config('robocader.assessment_grant', '', true);
  end if;

  return jsonb_build_object(
    'finished', true, 'score', v_score, 'passed', v_score >= v_pass,
    'pass_mark', v_pass);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.sync_proctor_images(p_attempt_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid   uuid := (select auth.uid());
  v_count integer;
begin
  if not exists (select 1 from public.assessment_attempts a
                  where a.id = p_attempt_id
                    and (a.technician_id = v_uid or public.is_admin())) then
    raise exception 'Not your test' using errcode = '42501';
  end if;
  select count(*) into v_count from storage.objects o
   where o.bucket_id = 'proctoring'
     and (storage.foldername(o.name))[1] = p_attempt_id::text;
  update public.assessment_attempts
     set images_uploaded = v_count
   where id = p_attempt_id;
  return v_count;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.my_phone()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p.phone_number from public.profiles p where p.id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.my_contact()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'phone_number', p.phone_number,
    'emergency_contact_name', p.emergency_contact_name,
    'emergency_contact_phone', p.emergency_contact_phone)
  from public.profiles p where p.id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.guard_assignment_contact()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if (select auth.uid()) is null then return new; end if;
  if (select p.emergency_contact_phone from public.profiles p
       where p.id = new.technician_id) is null then
    raise exception 'Add an emergency contact (name and number) to your profile before taking an assignment - the site must know who to call.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.auto_price_requirement()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_client uuid;
  v_cost   numeric;
begin
  -- explicit price given, or nothing to match on: leave it alone
  if new.technician_day_rate is not null
     or coalesce(array_length(new.required_skills, 1), 0) = 0 then
    return new;
  end if;

  select p.client_id into v_client from public.projects p where p.id = new.project_id;

  -- only plants with a billing history get instant pricing
  if not exists (select 1 from public.invoices i
                  where i.client_id = v_client
                    and i.kind = 'client_tax_invoice'
                    and i.status <> 'cancelled') then
    return new;
  end if;

  select c.candidate_cost into v_cost
    from public.skill_rate_card c
   where c.skill_tag = new.required_skills[1]
     and c.level = coalesce(new.min_skill_level, 'L2')
     and c.active;

  -- never price a loss: the card payout must fit under the client's rate
  if found and v_cost <= new.client_day_rate then
    new.technician_day_rate := v_cost;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_client_terms()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if (select auth.uid()) is null then return new; end if;
  if not public.is_admin()
     and not exists (select 1 from public.terms_acceptances t
                      where t.client_id = new.client_id
                        and t.terms_version = 'v1') then
    raise exception 'Accept the RoboCADer service terms first - your registration is not complete without them.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_technician_terms()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if (select auth.uid()) is null then return new; end if;
  if not exists (select 1 from public.terms_acceptances t
                  where t.client_id = new.technician_id
                    and t.terms_version = 'tech-v1') then
    raise exception 'Accept the RoboCADer professional terms first - open your passport and tick the agreement.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_client_billing_intake()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if coalesce(btrim(new.contact_person), '') = '' then
    raise exception 'A contact person is required on the billing profile.'
      using errcode = 'check_violation';
  end if;
  if coalesce(btrim(new.contact_phone), '') = '' then
    raise exception 'A contact phone number is required on the billing profile.'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.guard_requirement_intake()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if coalesce(btrim(new.scope_of_work), '') = '' then
    raise exception 'A scope of work is required for a new requirement.'
      using errcode = 'check_violation';
  end if;
  if coalesce(btrim(new.working_hours), '') = '' then
    raise exception 'Working hours are required for a new requirement.'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.my_profile()
 RETURNS public.profiles
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select * from public.profiles where id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.accept_requirement(p_requirement_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  r     public.project_requirements;
  a     public.assignments;
begin
  if v_uid is null then
    raise exception 'You must be signed in' using errcode = '42501';
  end if;
  if not public.is_technician() then
    raise exception 'Only a professional may accept an assignment' using errcode = '42501';
  end if;

  select * into r from public.project_requirements where id = p_requirement_id;
  if not found then
    raise exception 'Requirement not found' using errcode = '22023';
  end if;
  if r.status not in ('open','partially_filled') then
    raise exception 'This role is no longer available' using errcode = '22023';
  end if;

  if r.technician_day_rate is null then
    raise exception 'This role has not been priced yet. RoboCADer will confirm your rate before you accept.'
      using errcode = '22023';
  end if;

  insert into public.assignments (
    requirement_id, project_id, technician_id, status,
    agreed_day_rate, agreed_ot_hour_rate,
    client_day_rate, client_ot_hour_rate,
    starts_on, ends_on, accepted_at
  ) values (
    r.id, r.project_id, v_uid, 'accepted',
    r.technician_day_rate, coalesce(r.technician_ot_hour_rate, 0),
    r.client_day_rate, r.client_ot_hour_rate,
    r.starts_on, r.ends_on, now()
  )
  returning * into a;

  update public.project_matches
     set response = 'accepted'
   where project_id = r.project_id and technician_id = v_uid and response = 'sent';

  return a.id;

exception
  when unique_violation then
    raise exception 'You have already accepted this role' using errcode = '23505';
  when exclusion_violation then
    raise exception 'You already have an assignment between % and %. Finish or cancel it before accepting this one.',
      r.starts_on, r.ends_on using errcode = '23P01';
end;
$function$
;

alter table public.profiles alter column role_type set default 'technician'::public.role_type;

alter table public.profiles alter column availability_status set default true;

alter table public.profiles alter column reliability_score set default 5.0;

alter table public.profiles alter column created_at set default now();

alter table public.profiles alter column updated_at set default now();

alter table public.skill_passports alter column id set default gen_random_uuid();

alter table public.skill_passports alter column verified_status set default 'pending'::public.verified_status;

alter table public.skill_passports alter column skills_array set default '{}'::text[];

alter table public.skill_passports alter column created_at set default now();

alter table public.skill_passports alter column updated_at set default now();

alter table public.skill_passports alter column passport_no set default public.next_passport_no();

alter table public.projects alter column id set default gen_random_uuid();

alter table public.projects alter column required_skills set default '{}'::text[];

alter table public.projects alter column status set default 'open'::public.project_status;

alter table public.projects alter column created_at set default now();

alter table public.projects alter column updated_at set default now();

alter table public.projects alter column min_skill_level set default 'L2'::public.skill_level;

alter table public.milestones alter column id set default gen_random_uuid();

alter table public.milestones alter column escrow_status set default 'locked'::public.escrow_status;

alter table public.milestones alter column created_at set default now();

alter table public.milestones alter column updated_at set default now();

alter table public.milestones alter column work_status set default 'not_started'::public.milestone_work_status;

alter table public.project_matches alter column id set default gen_random_uuid();

alter table public.project_matches alter column score_breakdown set default '{}'::jsonb;

alter table public.project_matches alter column response set default 'sent'::public.match_response;

alter table public.project_matches alter column expires_at set default (now() + '48:00:00'::interval);

alter table public.project_matches alter column created_at set default now();

alter table public.project_matches alter column updated_at set default now();

alter table public.work_history alter column id set default gen_random_uuid();

alter table public.work_history alter column is_current set default false;

alter table public.work_history alter column skills_used set default '{}'::text[];

alter table public.work_history alter column verified_status set default 'self_declared'::public.work_verification;

alter table public.work_history alter column created_at set default now();

alter table public.work_history alter column updated_at set default now();

alter table public.org_settings alter column id set default true;

alter table public.org_settings alter column legal_name set default 'InChi Solutions Pvt Ltd'::text;

alter table public.org_settings alter column state_code set default '29'::text;

alter table public.org_settings alter column state_name set default 'Karnataka'::text;

alter table public.org_settings alter column default_sac set default '998519'::text;

alter table public.org_settings alter column invoice_prefix set default 'ISPL'::text;

alter table public.org_settings alter column gst_rate set default 18.00;

alter table public.org_settings alter column default_tds_section set default '194C'::text;

alter table public.org_settings alter column default_tds_rate set default 1.00;

alter table public.org_settings alter column updated_at set default now();

alter table public.client_billing alter column created_at set default now();

alter table public.client_billing alter column updated_at set default now();

alter table public.timesheets alter column id set default gen_random_uuid();

alter table public.timesheets alter column days_worked set default 0;

alter table public.timesheets alter column holidays set default 0;

alter table public.timesheets alter column extra_hours set default 0;

alter table public.timesheets alter column client_ot_hour_rate set default 0;

alter table public.timesheets alter column technician_ot_hour_rate set default 0;

alter table public.timesheets alter column status set default 'draft'::public.timesheet_status;

alter table public.timesheets alter column created_at set default now();

alter table public.timesheets alter column updated_at set default now();

alter table public.invoice_counters alter column kind set default 'client'::text;

alter table public.invoice_counters alter column last_no set default 0;

alter table public.invoices alter column id set default gen_random_uuid();

alter table public.invoices alter column billing_mode set default 'timesheet'::public.billing_mode;

alter table public.invoices alter column status set default 'draft'::public.invoice_status;

alter table public.invoices alter column issue_date set default CURRENT_DATE;

alter table public.invoices alter column fin_year set default public.fin_year_label();

alter table public.invoices alter column taxable_value set default 0;

alter table public.invoices alter column cgst set default 0;

alter table public.invoices alter column sgst set default 0;

alter table public.invoices alter column igst set default 0;

alter table public.invoices alter column total_amount set default 0;

alter table public.invoices alter column tds_amount set default 0;

alter table public.invoices alter column net_payable set default 0;

alter table public.invoices alter column created_at set default now();

alter table public.invoices alter column updated_at set default now();

alter table public.invoice_lines alter column id set default gen_random_uuid();

alter table public.invoice_lines alter column quantity set default 1;

alter table public.invoice_lines alter column unit set default 'days'::text;

alter table public.technician_skills alter column id set default gen_random_uuid();

alter table public.technician_skills alter column created_at set default now();

alter table public.technician_skills alter column updated_at set default now();

alter table public.technician_answers alter column id set default gen_random_uuid();

alter table public.technician_answers alter column created_at set default now();

alter table public.technician_answers alter column updated_at set default now();

alter table public.admin_allowlist alter column added_at set default now();

alter table public.admin_audit alter column id set default gen_random_uuid();

alter table public.admin_audit alter column created_at set default now();

alter table public.project_requirements alter column id set default gen_random_uuid();

alter table public.project_requirements alter column headcount set default 1;

alter table public.project_requirements alter column required_skills set default '{}'::text[];

alter table public.project_requirements alter column preferred_skills set default '{}'::text[];

alter table public.project_requirements alter column min_skill_level set default 'L2'::public.skill_level;

alter table public.project_requirements alter column client_ot_hour_rate set default 0;

alter table public.project_requirements alter column technician_ot_hour_rate set default 0;

alter table public.project_requirements alter column travel_required set default false;

alter table public.project_requirements alter column accommodation_provided set default false;

alter table public.project_requirements alter column status set default 'open'::public.requirement_status;

alter table public.project_requirements alter column created_at set default now();

alter table public.project_requirements alter column updated_at set default now();

alter table public.project_requirements alter column ot_expected set default false;

alter table public.assignments alter column id set default gen_random_uuid();

alter table public.assignments alter column status set default 'offered'::public.assignment_status;

alter table public.assignments alter column agreed_ot_hour_rate set default 0;

alter table public.assignments alter column client_ot_hour_rate set default 0;

alter table public.assignments alter column offered_at set default now();

alter table public.assignments alter column created_at set default now();

alter table public.assignments alter column updated_at set default now();

alter table public.assignment_ratings alter column created_at set default now();

alter table public.assignment_ratings alter column updated_at set default now();

alter table public.availability_windows alter column id set default gen_random_uuid();

alter table public.availability_windows alter column technician_id set default auth.uid();

alter table public.availability_windows alter column created_at set default now();

alter table public.eligibility_settings alter column updated_at set default now();

alter table public.skill_rate_card alter column target_margin_pct set default 25;

alter table public.skill_rate_card alter column active set default true;

alter table public.skill_rate_card alter column updated_at set default now();

alter table public.rate_card_audit alter column changed_at set default now();

alter table public.skill_questions alter column id set default gen_random_uuid();

alter table public.skill_questions alter column seconds set default 45;

alter table public.skill_questions alter column status set default 'draft'::text;

alter table public.skill_questions alter column created_at set default now();

alter table public.assessment_attempts alter column id set default gen_random_uuid();

alter table public.assessment_attempts alter column status set default 'in_progress'::text;

alter table public.assessment_attempts alter column correct_count set default 0;

alter table public.assessment_attempts alter column started_at set default now();

alter table public.assessment_attempts alter column images_required set default 0;

alter table public.assessment_attempts alter column images_uploaded set default 0;

alter table public.assessment_attempts alter column proctor_flags set default '[]'::jsonb;

alter table public.terms_acceptances alter column accepted_at set default now();

create or replace view public.admin_profile_contacts with (security_invoker=off) as
 SELECT id,
    full_name,
    role_type,
    phone_number,
    location_city,
    availability_status,
    reliability_score,
    created_at
   FROM public.profiles p
  WHERE public.is_admin();

create or replace view public.project_margins with (security_invoker=off) as
 SELECT id AS project_id,
    title,
    status,
    location_city,
    duration_days,
    total_budget AS client_bill,
    technician_cost,
    platform_margin,
        CASE
            WHEN (total_budget > (0)::numeric) THEN round(((platform_margin / total_budget) * (100)::numeric), 1)
            ELSE NULL::numeric
        END AS margin_pct,
    round((total_budget / (NULLIF(duration_days, 0))::numeric), 2) AS client_day_rate,
    (( SELECT count(*) AS count
           FROM public.milestones m
          WHERE ((m.project_id = pr.id) AND (m.escrow_status = 'released'::public.escrow_status))))::integer AS milestones_paid,
    created_at
   FROM public.projects pr
  WHERE public.is_admin();

create or replace view public.admin_technicians with (security_invoker=off) as
 SELECT p.id,
    p.full_name,
    p.phone_number,
    p.location_city,
    p.daily_rate,
    p.availability_status,
    p.reliability_score,
    p.created_at,
    sp.verified_status,
    sp.skills_array,
    sp.years_experience,
    sp.certificate_url,
    sp.video_passport_url,
    sp.updated_at AS passport_updated_at,
    (( SELECT count(*) AS count
           FROM public.work_history w
          WHERE (w.technician_id = p.id)))::integer AS work_entries,
    (( SELECT count(*) AS count
           FROM public.milestones m
          WHERE (m.technician_id = p.id)))::integer AS milestones,
    p.archived_at,
    p.archive_reason,
    sp.passport_no
   FROM (public.profiles p
     LEFT JOIN public.skill_passports sp ON ((sp.technician_id = p.id)))
  WHERE ((p.role_type = 'technician'::public.role_type) AND public.is_admin());

create or replace view public.admin_timesheets with (security_invoker=off) as
 SELECT t.id,
    t.project_id,
    t.technician_id,
    t.period_start,
    t.period_end,
    t.days_worked,
    t.holidays,
    t.extra_hours,
    t.client_day_rate,
    t.client_ot_hour_rate,
    t.technician_day_rate,
    t.technician_ot_hour_rate,
    t.client_amount,
    t.technician_amount,
    t.status,
    t.approved_by,
    t.approved_at,
    t.notes,
    t.created_at,
    t.updated_at,
    round((t.client_amount - t.technician_amount), 2) AS margin_amount,
        CASE
            WHEN (t.client_amount > (0)::numeric) THEN round((((t.client_amount - t.technician_amount) / t.client_amount) * (100)::numeric), 1)
            ELSE NULL::numeric
        END AS margin_pct,
    pr.title AS project_title,
    pr.location_city AS project_city,
    tech.full_name AS technician_name,
    cl.full_name AS client_name
   FROM (((public.timesheets t
     JOIN public.projects pr ON ((pr.id = t.project_id)))
     JOIN public.profiles tech ON ((tech.id = t.technician_id)))
     JOIN public.profiles cl ON ((cl.id = pr.client_id)))
  WHERE public.is_admin();

create or replace view public.admin_invoices with (security_invoker=off) as
 SELECT i.id,
    i.invoice_no,
    i.kind,
    i.billing_mode,
    i.status,
    i.project_id,
    i.client_id,
    i.technician_id,
    i.timesheet_id,
    i.issue_date,
    i.due_date,
    i.fin_year,
    i.seller_name,
    i.seller_gstin,
    i.seller_state,
    i.seller_address,
    i.buyer_name,
    i.buyer_gstin,
    i.buyer_state,
    i.buyer_address,
    i.place_of_supply,
    i.taxable_value,
    i.cgst,
    i.sgst,
    i.igst,
    i.total_amount,
    i.tds_section,
    i.tds_rate,
    i.tds_amount,
    i.net_payable,
    i.notes,
    i.issued_at,
    i.paid_at,
    i.cancelled_reason,
    i.created_at,
    i.updated_at,
        CASE i.kind
            WHEN 'technician_payment_advice'::public.invoice_kind THEN i.net_payable
            ELSE i.total_amount
        END AS amount_due,
    pr.title AS project_title
   FROM (public.invoices i
     LEFT JOIN public.projects pr ON ((pr.id = i.project_id)))
  WHERE public.is_admin();

create or replace view public.admin_projects with (security_invoker=off) as
 SELECT pr.id,
    pr.title,
    pr.status,
    pr.location_city,
    pr.duration_days,
    pr.total_budget,
    pr.technician_cost,
    pr.platform_margin,
    pr.required_skills,
    pr.created_at,
    cl.full_name AS client_name,
    (( SELECT count(*) AS count
           FROM public.project_matches pm
          WHERE (pm.project_id = pr.id)))::integer AS matches,
    (( SELECT count(*) AS count
           FROM public.timesheets t
          WHERE (t.project_id = pr.id)))::integer AS timesheets,
    (( SELECT count(*) AS count
           FROM public.invoices iv
          WHERE ((iv.project_id = pr.id) AND (iv.kind = 'client_tax_invoice'::public.invoice_kind))))::integer AS invoices,
    pr.archived_at,
    pr.archive_reason
   FROM (public.projects pr
     JOIN public.profiles cl ON ((cl.id = pr.client_id)))
  WHERE public.is_admin();

create or replace view public.technician_directory with (security_invoker=off) as
 SELECT p.id AS technician_id,
        CASE
            WHEN public.is_admin() THEN p.full_name
            ELSE sp.passport_no
        END AS full_name,
    p.location_city,
    p.location_lat,
    p.location_lng,
        CASE
            WHEN (p.daily_rate IS NULL) THEN 'Not stated'::text
            WHEN (p.daily_rate < (2500)::numeric) THEN 'Entry'::text
            WHEN (p.daily_rate < (4000)::numeric) THEN 'Experienced'::text
            WHEN (p.daily_rate < (6000)::numeric) THEN 'Senior'::text
            ELSE 'Specialist'::text
        END AS rate_band,
    p.availability_status,
    p.reliability_score,
    sp.skills_array,
    sp.verified_status,
        CASE
            WHEN public.is_admin() THEN sp.certificate_url
            ELSE NULL::text
        END AS certificate_url,
        CASE
            WHEN public.is_admin() THEN sp.video_passport_url
            ELSE NULL::text
        END AS video_passport_url,
    COALESCE(( SELECT jsonb_agg(jsonb_build_object('tag', ts.skill_tag, 'level', COALESCE(ts.assessed_level, ts.self_level), 'assessed', (ts.assessed_level IS NOT NULL)) ORDER BY COALESCE(ts.assessed_level, ts.self_level) DESC, ts.skill_tag) AS jsonb_agg
           FROM public.technician_skills ts
          WHERE (ts.technician_id = p.id)), '[]'::jsonb) AS skill_levels,
    ( SELECT max(COALESCE(ts.assessed_level, ts.self_level)) AS max
           FROM public.technician_skills ts
          WHERE (ts.technician_id = p.id)) AS top_level,
    sp.passport_no,
        CASE
            WHEN public.is_admin() THEN p.full_name
            ELSE sp.passport_no
        END AS display_id
   FROM (public.profiles p
     JOIN public.skill_passports sp ON ((sp.technician_id = p.id)))
  WHERE (p.role_type = 'technician'::public.role_type);

create or replace view public.admin_users with (security_invoker=off) as
 SELECT p.id,
    p.full_name,
    u.email,
    p.created_at,
    u.last_sign_in_at,
    (u.email_confirmed_at IS NOT NULL) AS email_verified
   FROM (public.profiles p
     JOIN auth.users u ON ((u.id = p.id)))
  WHERE ((p.role_type = 'admin'::public.role_type) AND public.is_admin());

create or replace view public.admin_assignments with (security_invoker=off) as
 SELECT a.id,
    a.requirement_id,
    a.project_id,
    a.technician_id,
    a.status,
    a.agreed_day_rate,
    a.agreed_ot_hour_rate,
    a.client_day_rate,
    a.client_ot_hour_rate,
    a.starts_on,
    a.ends_on,
    a.offered_at,
    a.accepted_at,
    a.client_confirmed_at,
    a.deployed_at,
    a.completed_at,
    a.cancelled_at,
    a.cancelled_by,
    a.cancellation_stage,
    a.cancellation_reason,
    a.created_at,
    a.updated_at,
    round(((a.client_day_rate - a.agreed_day_rate) * (((a.ends_on - a.starts_on) + 1))::numeric), 2) AS margin_amount,
        CASE
            WHEN (a.client_day_rate > (0)::numeric) THEN round((((a.client_day_rate - a.agreed_day_rate) / a.client_day_rate) * (100)::numeric), 1)
            ELSE NULL::numeric
        END AS margin_pct,
    r.role_title,
    r.headcount,
    pr.title AS project_title,
    tech.full_name AS technician_name,
    cl.full_name AS client_name
   FROM ((((public.assignments a
     JOIN public.project_requirements r ON ((r.id = a.requirement_id)))
     JOIN public.projects pr ON ((pr.id = a.project_id)))
     JOIN public.profiles tech ON ((tech.id = a.technician_id)))
     JOIN public.profiles cl ON ((cl.id = pr.client_id)))
  WHERE public.is_admin();

create or replace view public.admin_requirements with (security_invoker=off) as
 SELECT r.id,
    r.project_id,
    r.role_title,
    r.headcount,
    r.required_skills,
    r.preferred_skills,
    r.min_skill_level,
    r.min_years,
    r.location_city,
    r.location_lat,
    r.location_lng,
    r.starts_on,
    r.ends_on,
    r.shift,
    r.client_day_rate,
    r.client_ot_hour_rate,
    r.technician_day_rate,
    r.technician_ot_hour_rate,
    r.travel_required,
    r.accommodation_provided,
    r.notes,
    r.status,
    r.created_at,
    r.updated_at,
    round((r.client_day_rate - r.technician_day_rate), 2) AS day_margin,
    (( SELECT count(*) AS count
           FROM public.assignments a
          WHERE ((a.requirement_id = r.id) AND (a.status = ANY (ARRAY['accepted'::public.assignment_status, 'client_confirmed'::public.assignment_status, 'deployment_ready'::public.assignment_status, 'deployed'::public.assignment_status, 'in_progress'::public.assignment_status, 'paused'::public.assignment_status, 'completed'::public.assignment_status])))))::integer AS filled,
    pr.title AS project_title,
    cl.full_name AS client_name
   FROM ((public.project_requirements r
     JOIN public.projects pr ON ((pr.id = r.project_id)))
     JOIN public.profiles cl ON ((cl.id = pr.client_id)))
  WHERE public.is_admin();

create or replace view public.open_roles with (security_invoker=off) as
 SELECT r.id AS requirement_id,
    r.project_id,
    r.role_title,
    r.headcount,
    r.required_skills,
    r.preferred_skills,
    r.min_skill_level,
    r.min_years,
    r.location_city,
    r.location_lat,
    r.location_lng,
    r.starts_on,
    r.ends_on,
    ((r.ends_on - r.starts_on) + 1) AS duration_days,
    r.shift,
    r.travel_required,
    r.accommodation_provided,
    r.notes,
    r.status,
    r.technician_day_rate AS day_rate,
    r.technician_ot_hour_rate AS ot_hour_rate,
        CASE
            WHEN (r.technician_day_rate IS NULL) THEN NULL::numeric
            ELSE round((r.technician_day_rate * (((r.ends_on - r.starts_on) + 1))::numeric), 2)
        END AS indicative_total,
    pr.title AS project_title,
    (( SELECT count(*) AS count
           FROM public.assignments a
          WHERE ((a.requirement_id = r.id) AND (a.status = ANY (ARRAY['accepted'::public.assignment_status, 'client_confirmed'::public.assignment_status, 'deployment_ready'::public.assignment_status, 'deployed'::public.assignment_status, 'in_progress'::public.assignment_status, 'paused'::public.assignment_status, 'completed'::public.assignment_status])))))::integer AS filled,
    r.scope_of_work,
    r.working_hours,
    r.ot_expected
   FROM (public.project_requirements r
     JOIN public.projects pr ON ((pr.id = r.project_id)))
  WHERE ((r.status = ANY (ARRAY['open'::public.requirement_status, 'partially_filled'::public.requirement_status])) AND (r.technician_day_rate IS NOT NULL) AND (pr.archived_at IS NULL) AND public.is_technician() AND public.is_market_ready(( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
           FROM public.skill_passports sp
          WHERE ((sp.technician_id = ( SELECT auth.uid() AS uid)) AND (sp.skills_array && r.required_skills)))));

create or replace view public.my_assignments with (security_invoker=off) as
 SELECT a.id,
    a.requirement_id,
    a.project_id,
    a.status,
    a.agreed_day_rate,
    a.agreed_ot_hour_rate,
    a.starts_on,
    a.ends_on,
    a.offered_at,
    a.accepted_at,
    a.client_confirmed_at,
    a.deployed_at,
    a.completed_at,
    a.cancelled_at,
    a.cancellation_stage,
    a.cancellation_reason,
    r.role_title,
    r.location_city,
    p.title AS project_title
   FROM ((public.assignments a
     JOIN public.project_requirements r ON ((r.id = a.requirement_id)))
     JOIN public.projects p ON ((p.id = a.project_id)))
  WHERE (a.technician_id = ( SELECT auth.uid() AS uid));

create or replace view public.my_ratings with (security_invoker=off) as
 SELECT r.assignment_id,
    r.stars,
    r.comment,
    r.created_at,
    req.role_title,
    p.title AS project_title
   FROM (((public.assignment_ratings r
     JOIN public.assignments a ON ((a.id = r.assignment_id)))
     LEFT JOIN public.project_requirements req ON ((req.id = a.requirement_id)))
     JOIN public.projects p ON ((p.id = r.project_id)))
  WHERE (r.technician_id = ( SELECT auth.uid() AS uid));

create or replace view public.client_escrow with (security_invoker=off) as
 SELECT m.id,
    m.project_id,
    m.technician_id,
    m.milestone_stage,
    m.escrow_status,
    m.work_status,
    m.amount,
    m.released_at,
    m.dispute_reason,
    m.updated_at
   FROM (public.milestones m
     JOIN public.projects pr ON ((pr.id = m.project_id)))
  WHERE ((pr.client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin());

CREATE TRIGGER trg_profiles_touch BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_skill_passports_touch BEFORE UPDATE ON public.skill_passports FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_skill_passports_guard_verification BEFORE INSERT OR UPDATE ON public.skill_passports FOR EACH ROW EXECUTE FUNCTION public.guard_verification_authority();

CREATE TRIGGER trg_projects_touch BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_milestones_touch BEFORE UPDATE ON public.milestones FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_milestones_stamp_release BEFORE INSERT OR UPDATE ON public.milestones FOR EACH ROW EXECUTE FUNCTION public.stamp_escrow_release();

CREATE TRIGGER trg_milestones_guard_authority BEFORE UPDATE ON public.milestones FOR EACH ROW EXECUTE FUNCTION public.guard_milestone_authority();

CREATE TRIGGER trg_project_matches_touch BEFORE UPDATE ON public.project_matches FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_project_matches_stamp_response BEFORE INSERT OR UPDATE ON public.project_matches FOR EACH ROW EXECUTE FUNCTION public.stamp_match_response();

CREATE TRIGGER trg_project_matches_guard BEFORE UPDATE ON public.project_matches FOR EACH ROW EXECUTE FUNCTION public.guard_match_response();

CREATE TRIGGER trg_work_history_touch BEFORE UPDATE ON public.work_history FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_work_history_guard BEFORE INSERT OR UPDATE ON public.work_history FOR EACH ROW EXECUTE FUNCTION public.guard_work_verification();

CREATE TRIGGER trg_client_billing_touch BEFORE UPDATE ON public.client_billing FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_timesheets_touch BEFORE UPDATE ON public.timesheets FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_invoices_touch BEFORE UPDATE ON public.invoices FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_invoices_immutable BEFORE UPDATE ON public.invoices FOR EACH ROW EXECUTE FUNCTION public.guard_invoice_immutable();

CREATE TRIGGER trg_invoice_lines_immutable BEFORE INSERT OR DELETE OR UPDATE ON public.invoice_lines FOR EACH ROW EXECUTE FUNCTION public.guard_invoice_lines_immutable();

CREATE TRIGGER trg_technician_skills_touch BEFORE UPDATE ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_technician_skills_guard BEFORE INSERT OR UPDATE ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.guard_skill_assessment();

CREATE TRIGGER trg_technician_skills_sync AFTER INSERT OR DELETE OR UPDATE ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.sync_skills_array();

CREATE TRIGGER trg_technician_answers_touch BEFORE UPDATE ON public.technician_answers FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_project_requirements_touch BEFORE UPDATE ON public.project_requirements FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_assignments_touch BEFORE UPDATE ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER trg_assignments_denormalise BEFORE INSERT OR UPDATE ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.assignments_denormalise();

CREATE TRIGGER trg_assignments_headcount BEFORE INSERT OR UPDATE OF status ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.guard_requirement_headcount();

CREATE TRIGGER trg_assignments_sync_requirement AFTER INSERT OR DELETE OR UPDATE ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.sync_requirement_status();

CREATE TRIGGER trg_timesheets_from_assignment BEFORE INSERT OR UPDATE OF assignment_id ON public.timesheets FOR EACH ROW EXECUTE FUNCTION public.sync_from_assignment();

CREATE TRIGGER trg_milestones_from_assignment BEFORE INSERT OR UPDATE OF assignment_id ON public.milestones FOR EACH ROW EXECUTE FUNCTION public.sync_from_assignment();

CREATE TRIGGER trg_ratings_touch BEFORE UPDATE ON public.assignment_ratings FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TRIGGER skill_passports_limits BEFORE INSERT OR UPDATE OF skills_array ON public.skill_passports FOR EACH ROW EXECUTE FUNCTION public.check_skill_limits();

CREATE TRIGGER technician_skills_limits BEFORE INSERT OR UPDATE ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.check_technician_skill_limits();

CREATE TRIGGER technician_skills_kind BEFORE INSERT OR UPDATE OF skill_tag ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.stamp_skill_kind();

CREATE TRIGGER skill_passports_primary BEFORE INSERT OR UPDATE OF primary_skill_tag ON public.skill_passports FOR EACH ROW EXECUTE FUNCTION public.check_primary_skill();

CREATE TRIGGER trg_follow_l4 AFTER INSERT OR UPDATE ON public.technician_skills FOR EACH ROW EXECUTE FUNCTION public.follow_l4_identity();

CREATE TRIGGER assignments_fresher_guard BEFORE INSERT ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.guard_fresher_assignment();

CREATE TRIGGER assignments_eligibility_guard BEFORE INSERT ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.guard_assignment_eligibility();

CREATE TRIGGER assignments_contact_guard BEFORE INSERT ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.guard_assignment_contact();

CREATE TRIGGER requirements_auto_price BEFORE INSERT ON public.project_requirements FOR EACH ROW EXECUTE FUNCTION public.auto_price_requirement();

CREATE TRIGGER projects_terms_guard BEFORE INSERT ON public.projects FOR EACH ROW EXECUTE FUNCTION public.guard_client_terms();

CREATE TRIGGER assignments_zz_terms_guard BEFORE INSERT ON public.assignments FOR EACH ROW EXECUTE FUNCTION public.guard_technician_terms();

CREATE TRIGGER trg_client_billing_intake BEFORE INSERT OR UPDATE ON public.client_billing FOR EACH ROW EXECUTE FUNCTION public.guard_client_billing_intake();

CREATE TRIGGER trg_requirement_intake BEFORE INSERT ON public.project_requirements FOR EACH ROW EXECUTE FUNCTION public.guard_requirement_intake();

alter table public.profiles enable row level security;

alter table public.skill_passports enable row level security;

alter table public.projects enable row level security;

alter table public.milestones enable row level security;

alter table public.project_matches enable row level security;

alter table public.work_history enable row level security;

alter table public.org_settings enable row level security;

alter table public.client_billing enable row level security;

alter table public.timesheets enable row level security;

alter table public.invoice_counters enable row level security;

alter table public.invoices enable row level security;

alter table public.invoice_lines enable row level security;

alter table public.skill_level_guide enable row level security;

alter table public.technician_skills enable row level security;

alter table public.technician_answers enable row level security;

alter table public.admin_allowlist enable row level security;

alter table public.admin_audit enable row level security;

alter table public.project_requirements enable row level security;

alter table public.assignments enable row level security;

alter table public.assignment_ratings enable row level security;

alter table public.availability_windows enable row level security;

alter table public.skill_tags enable row level security;

alter table public.eligibility_settings enable row level security;

alter table public.skill_rate_card enable row level security;

alter table public.rate_card_audit enable row level security;

alter table public.skill_questions enable row level security;

alter table public.assessment_attempts enable row level security;

alter table public.attempt_questions enable row level security;

alter table public.terms_acceptances enable row level security;

create policy admin_allowlist_admin_only on public.admin_allowlist as permissive for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy admin_audit_read_admin on public.admin_audit as permissive for select to authenticated
  using (public.is_admin());

create policy attempts_own_or_admin on public.assessment_attempts as permissive for select to public
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy ratings_select_rater_or_admin on public.assignment_ratings as permissive for select to authenticated
  using (((rated_by = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy assignments_delete_admin on public.assignments as permissive for delete to authenticated
  using (public.is_admin());

create policy assignments_insert_admin on public.assignments as permissive for insert to authenticated
  with check (public.is_admin());

create policy assignments_select on public.assignments as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy assignments_update on public.assignments as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy attempt_q_own_or_admin on public.attempt_questions as permissive for select to public
  using ((EXISTS ( SELECT 1
   FROM public.assessment_attempts a
  WHERE ((a.id = attempt_questions.attempt_id) AND ((a.technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin())))));

create policy windows_own_delete on public.availability_windows as permissive for delete to public
  using ((technician_id = auth.uid()));

create policy windows_own_insert on public.availability_windows as permissive for insert to public
  with check ((technician_id = auth.uid()));

create policy windows_own_select on public.availability_windows as permissive for select to public
  using (((technician_id = auth.uid()) OR public.is_admin()));

create policy client_billing_own_or_admin on public.client_billing as permissive for select to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy client_billing_update_own_or_admin on public.client_billing as permissive for update to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy client_billing_write_own_or_admin on public.client_billing as permissive for insert to authenticated
  with check (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy eligibility_read on public.eligibility_settings as permissive for select to public
  using (true);

create policy invoice_lines_select_via_invoice on public.invoice_lines as permissive for select to authenticated
  using ((EXISTS ( SELECT 1
   FROM public.invoices i
  WHERE ((i.id = invoice_lines.invoice_id) AND ((i.client_id = ( SELECT auth.uid() AS uid)) OR (i.technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin())))));

create policy invoice_lines_write_admin on public.invoice_lines as permissive for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy invoices_select_party_or_admin on public.invoices as permissive for select to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR (technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy invoices_update_admin on public.invoices as permissive for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy invoices_write_admin on public.invoices as permissive for insert to authenticated
  with check (public.is_admin());

create policy milestones_delete_admin on public.milestones as permissive for delete to authenticated
  using (public.is_admin());

create policy milestones_insert_admin on public.milestones as permissive for insert to authenticated
  with check (public.is_admin());

create policy milestones_select_party_or_admin on public.milestones as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy milestones_update_party_or_admin on public.milestones as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy org_settings_admin on public.org_settings as permissive for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy profiles_delete_admin on public.profiles as permissive for delete to authenticated
  using (public.is_admin());

create policy profiles_insert_self on public.profiles as permissive for insert to authenticated
  with check ((id = ( SELECT auth.uid() AS uid)));

create policy profiles_select_active_technicians on public.profiles as permissive for select to authenticated
  using ((((role_type = 'technician'::public.role_type) AND (availability_status = true)) OR (id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR public.is_engaged_technician(id)));

create policy profiles_update_own_only on public.profiles as permissive for update to authenticated
  using (((id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy project_matches_delete_admin on public.project_matches as permissive for delete to authenticated
  using (public.is_admin());

create policy project_matches_insert_admin on public.project_matches as permissive for insert to authenticated
  with check (public.is_admin());

create policy project_matches_select_party_or_admin on public.project_matches as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy project_matches_update_own_or_admin on public.project_matches as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy requirements_delete on public.project_requirements as permissive for delete to authenticated
  using ((public.is_admin() OR (public.owns_project(project_id) AND (status = 'open'::public.requirement_status))));

create policy requirements_insert on public.project_requirements as permissive for insert to authenticated
  with check ((public.owns_project(project_id) OR public.is_admin()));

create policy requirements_select on public.project_requirements as permissive for select to authenticated
  using ((public.owns_project(project_id) OR public.is_admin() OR (EXISTS ( SELECT 1
   FROM public.assignments a
  WHERE ((a.requirement_id = project_requirements.id) AND (a.technician_id = ( SELECT auth.uid() AS uid))))) OR (public.is_technician() AND (status = ANY (ARRAY['open'::public.requirement_status, 'partially_filled'::public.requirement_status])))));

create policy requirements_update on public.project_requirements as permissive for update to authenticated
  using ((public.owns_project(project_id) OR public.is_admin()))
  with check ((public.owns_project(project_id) OR public.is_admin()));

create policy projects_delete_own_while_open on public.projects as permissive for delete to authenticated
  using ((public.is_admin() OR ((client_id = ( SELECT auth.uid() AS uid)) AND (status = 'open'::public.project_status))));

create policy projects_insert_own_client on public.projects as permissive for insert to authenticated
  with check (((client_id = ( SELECT auth.uid() AS uid)) AND (public.is_client() OR public.is_admin())));

create policy projects_select_own_matched_or_admin on public.projects as permissive for select to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR public.is_matched_technician(id)));

create policy projects_update_own_client on public.projects as permissive for update to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy rate_audit_admin_only on public.rate_card_audit as permissive for select to public
  using (public.is_admin());

create policy skill_level_guide_read on public.skill_level_guide as permissive for select to authenticated
  using (true);

create policy skill_passports_delete_admin on public.skill_passports as permissive for delete to authenticated
  using (public.is_admin());

create policy skill_passports_insert_own on public.skill_passports as permissive for insert to authenticated
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy skill_passports_select_own_or_verified_for_buyers on public.skill_passports as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR ((verified_status = 'verified'::public.verified_status) AND public.is_client())));

create policy skill_passports_update_own on public.skill_passports as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy questions_admin_only on public.skill_questions as permissive for select to public
  using (public.is_admin());

create policy rate_card_admin_only on public.skill_rate_card as permissive for select to public
  using (public.is_admin());

create policy skill_tags_read on public.skill_tags as permissive for select to public
  using (true);

create policy technician_answers_delete_own on public.technician_answers as permissive for delete to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy technician_answers_insert_own on public.technician_answers as permissive for insert to authenticated
  with check ((technician_id = ( SELECT auth.uid() AS uid)));

create policy technician_answers_select on public.technician_answers as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR (public.is_client() AND (EXISTS ( SELECT 1
   FROM public.skill_passports sp
  WHERE ((sp.technician_id = technician_answers.technician_id) AND (sp.verified_status = 'verified'::public.verified_status)))))));

create policy technician_answers_update_own on public.technician_answers as permissive for update to authenticated
  using ((technician_id = ( SELECT auth.uid() AS uid)))
  with check ((technician_id = ( SELECT auth.uid() AS uid)));

create policy technician_skills_delete_own on public.technician_skills as permissive for delete to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy technician_skills_insert_own on public.technician_skills as permissive for insert to authenticated
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy technician_skills_select_own_admin_or_buyer on public.technician_skills as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR (public.is_client() AND (EXISTS ( SELECT 1
   FROM public.skill_passports sp
  WHERE ((sp.technician_id = technician_skills.technician_id) AND (sp.verified_status = 'verified'::public.verified_status)))))));

create policy technician_skills_update_own on public.technician_skills as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy terms_own_insert on public.terms_acceptances as permissive for insert to authenticated
  with check ((client_id = ( SELECT auth.uid() AS uid)));

create policy terms_own_or_admin_select on public.terms_acceptances as permissive for select to authenticated
  using (((client_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy timesheets_select_party_or_admin on public.timesheets as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.owns_project(project_id) OR public.is_admin()));

create policy timesheets_update_party_or_admin on public.timesheets as permissive for update to authenticated
  using ((public.owns_project(project_id) OR public.is_admin()))
  with check ((public.owns_project(project_id) OR public.is_admin()));

create policy timesheets_write_admin on public.timesheets as permissive for insert to authenticated
  with check (public.is_admin());

create policy work_history_delete_own_or_admin on public.work_history as permissive for delete to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy work_history_insert_own on public.work_history as permissive for insert to authenticated
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy work_history_select_own_admin_or_buyer on public.work_history as permissive for select to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin() OR (public.is_client() AND (EXISTS ( SELECT 1
   FROM public.skill_passports sp
  WHERE ((sp.technician_id = work_history.technician_id) AND (sp.verified_status = 'verified'::public.verified_status)))))));

create policy work_history_update_own on public.work_history as permissive for update to authenticated
  using (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()))
  with check (((technician_id = ( SELECT auth.uid() AS uid)) OR public.is_admin()));

create policy certificates_delete_admin on storage.objects as permissive for delete to authenticated
  using (((bucket_id = 'certificates'::text) AND public.is_admin()));

create policy certificates_insert_own_folder on storage.objects as permissive for insert to authenticated
  with check (((bucket_id = 'certificates'::text) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));

create policy certificates_select_own_admin_or_engaged on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'certificates'::text) AND (((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text) OR public.is_admin() OR public.is_engaged_technician(((storage.foldername(name))[1])::uuid))));

create policy certificates_update_own_folder on storage.objects as permissive for update to authenticated
  using (((bucket_id = 'certificates'::text) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)))
  with check (((bucket_id = 'certificates'::text) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));

create policy cv_delete_own_or_admin on storage.objects as permissive for delete to authenticated
  using (((bucket_id = 'cv'::text) AND (((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text) OR public.is_admin())));

create policy cv_insert_own_folder on storage.objects as permissive for insert to authenticated
  with check (((bucket_id = 'cv'::text) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));

create policy cv_select_own_or_admin on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'cv'::text) AND (((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text) OR public.is_admin())));

create policy cv_update_own_folder on storage.objects as permissive for update to authenticated
  using (((bucket_id = 'cv'::text) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));

create policy proctoring_delete_admin on storage.objects as permissive for delete to authenticated
  using (((bucket_id = 'proctoring'::text) AND public.is_admin()));

create policy proctoring_insert_own_attempt on storage.objects as permissive for insert to authenticated
  with check (((bucket_id = 'proctoring'::text) AND (EXISTS ( SELECT 1
   FROM public.assessment_attempts a
  WHERE (((a.id)::text = (storage.foldername(objects.name))[1]) AND (a.technician_id = ( SELECT auth.uid() AS uid)) AND (a.status = 'in_progress'::text))))));

create policy proctoring_select_admin on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'proctoring'::text) AND public.is_admin()));

revoke all on public.profiles from public, anon, authenticated; grant delete, insert, maintain on public.profiles to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.profiles to service_role;

revoke all on public.skill_passports from public, anon, authenticated; grant delete, insert, maintain, select on public.skill_passports to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.skill_passports to service_role;

revoke all on public.projects from public, anon, authenticated; grant delete, insert, maintain on public.projects to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.projects to service_role;

revoke all on public.milestones from public, anon, authenticated; grant delete, insert, maintain on public.milestones to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.milestones to service_role;

revoke all on public.admin_profile_contacts from public, anon, authenticated; grant maintain, select on public.admin_profile_contacts to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_profile_contacts to service_role;

revoke all on public.project_matches from public, anon, authenticated; grant delete, insert, maintain, select on public.project_matches to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.project_matches to service_role;

revoke all on public.work_history from public, anon, authenticated; grant delete, insert, maintain, select, update on public.work_history to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.work_history to service_role;

revoke all on public.project_margins from public, anon, authenticated; grant maintain, select on public.project_margins to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.project_margins to service_role;

revoke all on public.org_settings from public, anon, authenticated; grant insert, maintain, select on public.org_settings to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.org_settings to service_role;

revoke all on public.client_billing from public, anon, authenticated; grant insert, maintain, select, update on public.client_billing to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.client_billing to service_role;

revoke all on public.timesheets from public, anon, authenticated; grant insert, maintain on public.timesheets to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.timesheets to service_role;

revoke all on public.invoice_counters from public, anon, authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.invoice_counters to service_role;

revoke all on public.invoices from public, anon, authenticated; grant insert, maintain, select, update on public.invoices to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.invoices to service_role;

revoke all on public.invoice_lines from public, anon, authenticated; grant delete, insert, maintain, select, update on public.invoice_lines to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.invoice_lines to service_role;

revoke all on public.admin_technicians from public, anon, authenticated; grant maintain, select on public.admin_technicians to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_technicians to service_role;

revoke all on public.admin_timesheets from public, anon, authenticated; grant maintain, select on public.admin_timesheets to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_timesheets to service_role;

revoke all on public.admin_invoices from public, anon, authenticated; grant maintain, select on public.admin_invoices to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_invoices to service_role;

revoke all on public.admin_projects from public, anon, authenticated; grant maintain, select on public.admin_projects to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_projects to service_role;

revoke all on public.skill_level_guide from public, anon, authenticated; grant maintain, select on public.skill_level_guide to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.skill_level_guide to service_role;

revoke all on public.technician_skills from public, anon, authenticated; grant delete, insert, maintain, select, update on public.technician_skills to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.technician_skills to service_role;

revoke all on public.technician_directory from public, anon, authenticated; grant maintain, select on public.technician_directory to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.technician_directory to service_role;

revoke all on public.technician_answers from public, anon, authenticated; grant delete, insert, maintain, select, update on public.technician_answers to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.technician_answers to service_role;

revoke all on public.admin_allowlist from public, anon, authenticated; grant delete, insert, maintain, select, update on public.admin_allowlist to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_allowlist to service_role;

revoke all on public.admin_audit from public, anon, authenticated; grant maintain, select on public.admin_audit to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_audit to service_role;

revoke all on public.admin_users from public, anon, authenticated; grant delete, insert, maintain, select, update on public.admin_users to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_users to service_role;

revoke all on public.project_requirements from public, anon, authenticated; grant delete on public.project_requirements to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.project_requirements to service_role;

revoke all on public.assignments from public, anon, authenticated; grant delete, insert on public.assignments to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.assignments to service_role;

revoke all on public.admin_assignments from public, anon, authenticated; grant maintain, select on public.admin_assignments to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_assignments to service_role;

revoke all on public.admin_requirements from public, anon, authenticated; grant maintain, select on public.admin_requirements to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.admin_requirements to service_role;

revoke all on public.open_roles from public, anon, authenticated; grant maintain, select on public.open_roles to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.open_roles to service_role;

revoke all on public.passport_no_seq from public, anon, authenticated; grant select, update, usage on public.passport_no_seq to service_role;

revoke all on public.my_assignments from public, anon, authenticated; grant maintain, select on public.my_assignments to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.my_assignments to service_role;

revoke all on public.assignment_ratings from public, anon, authenticated; grant select on public.assignment_ratings to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.assignment_ratings to service_role;

revoke all on public.my_ratings from public, anon, authenticated; grant maintain, select on public.my_ratings to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.my_ratings to service_role;

revoke all on public.availability_windows from public, anon, authenticated; grant delete, insert, maintain, select, update on public.availability_windows to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.availability_windows to service_role;

revoke all on public.skill_tags from public, anon, authenticated; grant select on public.skill_tags to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.skill_tags to service_role;

revoke all on public.eligibility_settings from public, anon, authenticated; grant select on public.eligibility_settings to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.eligibility_settings to service_role;

revoke all on public.skill_rate_card from public, anon, authenticated; grant select on public.skill_rate_card to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.skill_rate_card to service_role;

revoke all on public.rate_card_audit_id_seq from public, anon, authenticated; grant select, update, usage on public.rate_card_audit_id_seq to anon; grant select, update, usage on public.rate_card_audit_id_seq to authenticated; grant select, update, usage on public.rate_card_audit_id_seq to service_role;

revoke all on public.rate_card_audit from public, anon, authenticated; grant select on public.rate_card_audit to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.rate_card_audit to service_role;

revoke all on public.skill_questions from public, anon, authenticated; grant select on public.skill_questions to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.skill_questions to service_role;

revoke all on public.assessment_attempts from public, anon, authenticated; grant select on public.assessment_attempts to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.assessment_attempts to service_role;

revoke all on public.attempt_questions from public, anon, authenticated; grant select on public.attempt_questions to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.attempt_questions to service_role;

revoke all on public.terms_acceptances_id_seq from public, anon, authenticated; grant select, update, usage on public.terms_acceptances_id_seq to anon; grant select, update, usage on public.terms_acceptances_id_seq to authenticated; grant select, update, usage on public.terms_acceptances_id_seq to service_role;

revoke all on public.terms_acceptances from public, anon, authenticated; grant select on public.terms_acceptances to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.terms_acceptances to service_role;

revoke all on public.client_escrow from public, anon, authenticated; grant delete, insert, maintain, select, update on public.client_escrow to authenticated; grant delete, insert, maintain, references, select, trigger, truncate, update on public.client_escrow to service_role;

grant select (id) on public.profiles to authenticated;
grant update (full_name) on public.profiles to authenticated;
grant select (role_type) on public.profiles to authenticated;
grant select (location_city) on public.profiles to authenticated;
grant update (location_city) on public.profiles to authenticated;
grant update (location_lat) on public.profiles to authenticated;
grant update (location_lng) on public.profiles to authenticated;
grant update (daily_rate) on public.profiles to authenticated;
grant update (availability_status) on public.profiles to authenticated;
grant select (availability_status) on public.profiles to authenticated;
grant select (reliability_score) on public.profiles to authenticated;
grant select (created_at) on public.profiles to authenticated;
grant select (updated_at) on public.profiles to authenticated;
grant select (archived_at) on public.profiles to authenticated;
grant update (emergency_contact_name) on public.profiles to authenticated;
grant update (emergency_contact_phone) on public.profiles to authenticated;

grant update (verified_status) on public.skill_passports to authenticated;
grant update (skills_array) on public.skill_passports to authenticated;
grant update (certificate_url) on public.skill_passports to authenticated;
grant update (video_passport_url) on public.skill_passports to authenticated;
grant update (years_experience) on public.skill_passports to authenticated;
grant update (verified_by) on public.skill_passports to authenticated;
grant update (verified_at) on public.skill_passports to authenticated;
grant update (review_notes) on public.skill_passports to authenticated;
grant update (updated_at) on public.skill_passports to authenticated;
grant update (primary_skill_tag) on public.skill_passports to authenticated;
grant select (primary_skill_tag) on public.skill_passports to authenticated;
grant select (cv_path) on public.skill_passports to authenticated;
grant update (cv_path) on public.skill_passports to authenticated;

grant select (id) on public.projects to authenticated;
grant select (client_id) on public.projects to authenticated;
grant select (title) on public.projects to authenticated;
grant update (title) on public.projects to authenticated;
grant select (description) on public.projects to authenticated;
grant update (description) on public.projects to authenticated;
grant select (required_skills) on public.projects to authenticated;
grant update (required_skills) on public.projects to authenticated;
grant select (location_city) on public.projects to authenticated;
grant update (location_city) on public.projects to authenticated;
grant select (location_lat) on public.projects to authenticated;
grant update (location_lat) on public.projects to authenticated;
grant select (location_lng) on public.projects to authenticated;
grant update (location_lng) on public.projects to authenticated;
grant select (duration_days) on public.projects to authenticated;
grant update (duration_days) on public.projects to authenticated;
grant select (total_budget) on public.projects to authenticated;
grant update (total_budget) on public.projects to authenticated;
grant select (status) on public.projects to authenticated;
grant update (status) on public.projects to authenticated;
grant select (created_at) on public.projects to authenticated;
grant select (updated_at) on public.projects to authenticated;
grant update (min_skill_level) on public.projects to authenticated;
grant select (min_skill_level) on public.projects to authenticated;
grant select (archived_at) on public.projects to authenticated;

grant select (id) on public.milestones to authenticated;
grant select (project_id) on public.milestones to authenticated;
grant select (technician_id) on public.milestones to authenticated;
grant select (milestone_stage) on public.milestones to authenticated;
grant select (escrow_status) on public.milestones to authenticated;
grant update (escrow_status) on public.milestones to authenticated;
grant select (released_at) on public.milestones to authenticated;
grant select (dispute_reason) on public.milestones to authenticated;
grant update (dispute_reason) on public.milestones to authenticated;
grant select (created_at) on public.milestones to authenticated;
grant select (updated_at) on public.milestones to authenticated;
grant update (work_status) on public.milestones to authenticated;
grant select (work_status) on public.milestones to authenticated;
grant select (assignment_id) on public.milestones to authenticated;

grant update (response) on public.project_matches to authenticated;

grant update (legal_name) on public.org_settings to authenticated;
grant update (address) on public.org_settings to authenticated;
grant update (gstin) on public.org_settings to authenticated;
grant update (pan) on public.org_settings to authenticated;
grant update (default_sac) on public.org_settings to authenticated;
grant update (gst_rate) on public.org_settings to authenticated;
grant update (default_tds_section) on public.org_settings to authenticated;
grant update (default_tds_rate) on public.org_settings to authenticated;
grant update (updated_at) on public.org_settings to authenticated;

grant select (id) on public.timesheets to authenticated;
grant select (project_id) on public.timesheets to authenticated;
grant select (technician_id) on public.timesheets to authenticated;
grant select (period_start) on public.timesheets to authenticated;
grant select (period_end) on public.timesheets to authenticated;
grant select (days_worked) on public.timesheets to authenticated;
grant select (holidays) on public.timesheets to authenticated;
grant select (extra_hours) on public.timesheets to authenticated;
grant select (client_day_rate) on public.timesheets to authenticated;
grant select (client_ot_hour_rate) on public.timesheets to authenticated;
grant select (client_amount) on public.timesheets to authenticated;
grant select (status) on public.timesheets to authenticated;
grant update (status) on public.timesheets to authenticated;
grant update (approved_by) on public.timesheets to authenticated;
grant select (approved_by) on public.timesheets to authenticated;
grant update (approved_at) on public.timesheets to authenticated;
grant select (approved_at) on public.timesheets to authenticated;
grant select (notes) on public.timesheets to authenticated;
grant update (notes) on public.timesheets to authenticated;
grant select (created_at) on public.timesheets to authenticated;
grant select (updated_at) on public.timesheets to authenticated;

grant select (id) on public.project_requirements to authenticated;
grant insert (project_id) on public.project_requirements to authenticated;
grant select (project_id) on public.project_requirements to authenticated;
grant update (role_title) on public.project_requirements to authenticated;
grant insert (role_title) on public.project_requirements to authenticated;
grant select (role_title) on public.project_requirements to authenticated;
grant insert (headcount) on public.project_requirements to authenticated;
grant select (headcount) on public.project_requirements to authenticated;
grant update (headcount) on public.project_requirements to authenticated;
grant update (required_skills) on public.project_requirements to authenticated;
grant insert (required_skills) on public.project_requirements to authenticated;
grant select (required_skills) on public.project_requirements to authenticated;
grant select (preferred_skills) on public.project_requirements to authenticated;
grant insert (preferred_skills) on public.project_requirements to authenticated;
grant update (preferred_skills) on public.project_requirements to authenticated;
grant select (min_skill_level) on public.project_requirements to authenticated;
grant insert (min_skill_level) on public.project_requirements to authenticated;
grant update (min_skill_level) on public.project_requirements to authenticated;
grant insert (min_years) on public.project_requirements to authenticated;
grant select (min_years) on public.project_requirements to authenticated;
grant update (min_years) on public.project_requirements to authenticated;
grant insert (location_city) on public.project_requirements to authenticated;
grant select (location_city) on public.project_requirements to authenticated;
grant update (location_city) on public.project_requirements to authenticated;
grant update (location_lat) on public.project_requirements to authenticated;
grant insert (location_lat) on public.project_requirements to authenticated;
grant select (location_lat) on public.project_requirements to authenticated;
grant select (location_lng) on public.project_requirements to authenticated;
grant insert (location_lng) on public.project_requirements to authenticated;
grant update (location_lng) on public.project_requirements to authenticated;
grant insert (starts_on) on public.project_requirements to authenticated;
grant select (starts_on) on public.project_requirements to authenticated;
grant update (starts_on) on public.project_requirements to authenticated;
grant update (ends_on) on public.project_requirements to authenticated;
grant insert (ends_on) on public.project_requirements to authenticated;
grant select (ends_on) on public.project_requirements to authenticated;
grant insert (shift) on public.project_requirements to authenticated;
grant update (shift) on public.project_requirements to authenticated;
grant select (shift) on public.project_requirements to authenticated;
grant insert (client_day_rate) on public.project_requirements to authenticated;
grant select (client_day_rate) on public.project_requirements to authenticated;
grant update (client_day_rate) on public.project_requirements to authenticated;
grant update (client_ot_hour_rate) on public.project_requirements to authenticated;
grant insert (client_ot_hour_rate) on public.project_requirements to authenticated;
grant select (client_ot_hour_rate) on public.project_requirements to authenticated;
grant select (travel_required) on public.project_requirements to authenticated;
grant insert (travel_required) on public.project_requirements to authenticated;
grant update (travel_required) on public.project_requirements to authenticated;
grant select (accommodation_provided) on public.project_requirements to authenticated;
grant insert (accommodation_provided) on public.project_requirements to authenticated;
grant update (accommodation_provided) on public.project_requirements to authenticated;
grant select (notes) on public.project_requirements to authenticated;
grant insert (notes) on public.project_requirements to authenticated;
grant update (notes) on public.project_requirements to authenticated;
grant select (status) on public.project_requirements to authenticated;
grant update (status) on public.project_requirements to authenticated;
grant select (created_at) on public.project_requirements to authenticated;
grant select (updated_at) on public.project_requirements to authenticated;
grant select (scope_of_work) on public.project_requirements to authenticated;
grant insert (scope_of_work) on public.project_requirements to authenticated;
grant update (scope_of_work) on public.project_requirements to authenticated;
grant select (working_hours) on public.project_requirements to authenticated;
grant insert (working_hours) on public.project_requirements to authenticated;
grant update (working_hours) on public.project_requirements to authenticated;
grant insert (ot_expected) on public.project_requirements to authenticated;
grant select (ot_expected) on public.project_requirements to authenticated;
grant update (ot_expected) on public.project_requirements to authenticated;

grant select (id) on public.assignments to authenticated;
grant select (requirement_id) on public.assignments to authenticated;
grant select (project_id) on public.assignments to authenticated;
grant select (technician_id) on public.assignments to authenticated;
grant update (status) on public.assignments to authenticated;
grant select (status) on public.assignments to authenticated;
grant select (starts_on) on public.assignments to authenticated;
grant select (ends_on) on public.assignments to authenticated;
grant select (offered_at) on public.assignments to authenticated;
grant select (accepted_at) on public.assignments to authenticated;
grant select (client_confirmed_at) on public.assignments to authenticated;
grant select (deployed_at) on public.assignments to authenticated;
grant select (completed_at) on public.assignments to authenticated;
grant select (cancelled_at) on public.assignments to authenticated;
grant select (cancelled_by) on public.assignments to authenticated;
grant update (cancelled_by) on public.assignments to authenticated;
grant select (cancellation_stage) on public.assignments to authenticated;
grant update (cancellation_stage) on public.assignments to authenticated;
grant update (cancellation_reason) on public.assignments to authenticated;
grant select (cancellation_reason) on public.assignments to authenticated;
grant select (created_at) on public.assignments to authenticated;
grant select (updated_at) on public.assignments to authenticated;

grant insert (client_id) on public.terms_acceptances to authenticated;
grant insert (terms_version) on public.terms_acceptances to authenticated;

revoke all on function public.touch_updated_at() from public, anon, authenticated; grant execute on function public.touch_updated_at() to public; grant execute on function public.touch_updated_at() to anon; grant execute on function public.touch_updated_at() to authenticated; grant execute on function public.touch_updated_at() to service_role;

revoke all on function public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) from public, anon, authenticated; grant execute on function public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) to public; grant execute on function public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) to anon; grant execute on function public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) to authenticated; grant execute on function public.geo_distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) to service_role;

revoke all on function public.guard_verification_authority() from public, anon, authenticated; grant execute on function public.guard_verification_authority() to public; grant execute on function public.guard_verification_authority() to anon; grant execute on function public.guard_verification_authority() to authenticated; grant execute on function public.guard_verification_authority() to service_role;

revoke all on function public.stamp_escrow_release() from public, anon, authenticated; grant execute on function public.stamp_escrow_release() to public; grant execute on function public.stamp_escrow_release() to anon; grant execute on function public.stamp_escrow_release() to authenticated; grant execute on function public.stamp_escrow_release() to service_role;

revoke all on function public.create_escrow_ladder(p_project_id uuid, p_technician_id uuid, p_amount numeric) from public, anon, authenticated; grant execute on function public.create_escrow_ladder(p_project_id uuid, p_technician_id uuid, p_amount numeric) to service_role; grant execute on function public.create_escrow_ladder(p_project_id uuid, p_technician_id uuid, p_amount numeric) to authenticated;

revoke all on function public.is_admin() from public, anon, authenticated; grant execute on function public.is_admin() to public; grant execute on function public.is_admin() to anon; grant execute on function public.is_admin() to authenticated; grant execute on function public.is_admin() to service_role;

revoke all on function public.owns_project(p_project_id uuid) from public, anon, authenticated; grant execute on function public.owns_project(p_project_id uuid) to public; grant execute on function public.owns_project(p_project_id uuid) to anon; grant execute on function public.owns_project(p_project_id uuid) to authenticated; grant execute on function public.owns_project(p_project_id uuid) to service_role;

revoke all on function public.is_engaged_technician(p_technician_id uuid) from public, anon, authenticated; grant execute on function public.is_engaged_technician(p_technician_id uuid) to public; grant execute on function public.is_engaged_technician(p_technician_id uuid) to anon; grant execute on function public.is_engaged_technician(p_technician_id uuid) to authenticated; grant execute on function public.is_engaged_technician(p_technician_id uuid) to service_role;

revoke all on function public.current_role_type() from public, anon, authenticated; grant execute on function public.current_role_type() to public; grant execute on function public.current_role_type() to anon; grant execute on function public.current_role_type() to authenticated; grant execute on function public.current_role_type() to service_role;

revoke all on function public.is_client() from public, anon, authenticated; grant execute on function public.is_client() to public; grant execute on function public.is_client() to anon; grant execute on function public.is_client() to authenticated; grant execute on function public.is_client() to service_role;

revoke all on function public.is_technician() from public, anon, authenticated; grant execute on function public.is_technician() to public; grant execute on function public.is_technician() to anon; grant execute on function public.is_technician() to authenticated; grant execute on function public.is_technician() to service_role;

revoke all on function public.is_matched_technician(p_project_id uuid) from public, anon, authenticated; grant execute on function public.is_matched_technician(p_project_id uuid) to public; grant execute on function public.is_matched_technician(p_project_id uuid) to anon; grant execute on function public.is_matched_technician(p_project_id uuid) to authenticated; grant execute on function public.is_matched_technician(p_project_id uuid) to service_role;

revoke all on function public.guard_milestone_authority() from public, anon, authenticated; grant execute on function public.guard_milestone_authority() to public; grant execute on function public.guard_milestone_authority() to anon; grant execute on function public.guard_milestone_authority() to authenticated; grant execute on function public.guard_milestone_authority() to service_role;

revoke all on function public.stamp_match_response() from public, anon, authenticated; grant execute on function public.stamp_match_response() to public; grant execute on function public.stamp_match_response() to anon; grant execute on function public.stamp_match_response() to authenticated; grant execute on function public.stamp_match_response() to service_role;

revoke all on function public.guard_match_response() from public, anon, authenticated; grant execute on function public.guard_match_response() to public; grant execute on function public.guard_match_response() to anon; grant execute on function public.guard_match_response() to authenticated; grant execute on function public.guard_match_response() to service_role;

revoke all on function public.guard_work_verification() from public, anon, authenticated; grant execute on function public.guard_work_verification() to public; grant execute on function public.guard_work_verification() to anon; grant execute on function public.guard_work_verification() to authenticated; grant execute on function public.guard_work_verification() to service_role;

revoke all on function public.work_experience_summary(p_technician_id uuid) from public, anon, authenticated; grant execute on function public.work_experience_summary(p_technician_id uuid) to public; grant execute on function public.work_experience_summary(p_technician_id uuid) to anon; grant execute on function public.work_experience_summary(p_technician_id uuid) to authenticated; grant execute on function public.work_experience_summary(p_technician_id uuid) to service_role;

revoke all on function public.create_my_profile(p_full_name text, p_phone text, p_role text, p_city text, p_daily_rate numeric) from public, anon, authenticated; grant execute on function public.create_my_profile(p_full_name text, p_phone text, p_role text, p_city text, p_daily_rate numeric) to authenticated; grant execute on function public.create_my_profile(p_full_name text, p_phone text, p_role text, p_city text, p_daily_rate numeric) to service_role;

revoke all on function public.set_project_margin(p_project_id uuid, p_margin_pct numeric) from public, anon, authenticated; grant execute on function public.set_project_margin(p_project_id uuid, p_margin_pct numeric) to service_role; grant execute on function public.set_project_margin(p_project_id uuid, p_margin_pct numeric) to authenticated;

revoke all on function public.fin_year_label(p_date date) from public, anon, authenticated; grant execute on function public.fin_year_label(p_date date) to public; grant execute on function public.fin_year_label(p_date date) to anon; grant execute on function public.fin_year_label(p_date date) to authenticated; grant execute on function public.fin_year_label(p_date date) to service_role;

revoke all on function public.next_invoice_number(p_kind text) from public, anon, authenticated; grant execute on function public.next_invoice_number(p_kind text) to service_role;

revoke all on function public.guard_invoice_immutable() from public, anon, authenticated; grant execute on function public.guard_invoice_immutable() to public; grant execute on function public.guard_invoice_immutable() to anon; grant execute on function public.guard_invoice_immutable() to authenticated; grant execute on function public.guard_invoice_immutable() to service_role;

revoke all on function public.guard_invoice_lines_immutable() from public, anon, authenticated; grant execute on function public.guard_invoice_lines_immutable() to public; grant execute on function public.guard_invoice_lines_immutable() to anon; grant execute on function public.guard_invoice_lines_immutable() to authenticated; grant execute on function public.guard_invoice_lines_immutable() to service_role;

revoke all on function public.issue_client_invoice(p_timesheet_id uuid) from public, anon, authenticated; grant execute on function public.issue_client_invoice(p_timesheet_id uuid) to authenticated; grant execute on function public.issue_client_invoice(p_timesheet_id uuid) to service_role;

revoke all on function public.issue_payment_advice(p_timesheet_id uuid) from public, anon, authenticated; grant execute on function public.issue_payment_advice(p_timesheet_id uuid) to authenticated; grant execute on function public.issue_payment_advice(p_timesheet_id uuid) to service_role;

revoke all on function public.promote_to_admin(p_profile_id uuid) from public, anon, authenticated; grant execute on function public.promote_to_admin(p_profile_id uuid) to authenticated; grant execute on function public.promote_to_admin(p_profile_id uuid) to service_role;

revoke all on function public.admin_create_timesheet(p_project_id uuid, p_technician_id uuid, p_period_start date, p_period_end date, p_days_worked numeric, p_holidays integer, p_extra_hours numeric, p_client_day_rate numeric, p_technician_day_rate numeric, p_client_ot_hour_rate numeric, p_technician_ot_hour_rate numeric) from public, anon, authenticated; grant execute on function public.admin_create_timesheet(p_project_id uuid, p_technician_id uuid, p_period_start date, p_period_end date, p_days_worked numeric, p_holidays integer, p_extra_hours numeric, p_client_day_rate numeric, p_technician_day_rate numeric, p_client_ot_hour_rate numeric, p_technician_ot_hour_rate numeric) to authenticated; grant execute on function public.admin_create_timesheet(p_project_id uuid, p_technician_id uuid, p_period_start date, p_period_end date, p_days_worked numeric, p_holidays integer, p_extra_hours numeric, p_client_day_rate numeric, p_technician_day_rate numeric, p_client_ot_hour_rate numeric, p_technician_ot_hour_rate numeric) to service_role;

revoke all on function public.guard_skill_assessment() from public, anon, authenticated; grant execute on function public.guard_skill_assessment() to public; grant execute on function public.guard_skill_assessment() to anon; grant execute on function public.guard_skill_assessment() to authenticated; grant execute on function public.guard_skill_assessment() to service_role;

revoke all on function public.sync_skills_array() from public, anon, authenticated; grant execute on function public.sync_skills_array() to public; grant execute on function public.sync_skills_array() to anon; grant execute on function public.sync_skills_array() to authenticated; grant execute on function public.sync_skills_array() to service_role;

revoke all on function public.level_fit(p_have public.skill_level, p_need public.skill_level) from public, anon, authenticated; grant execute on function public.level_fit(p_have public.skill_level, p_need public.skill_level) to public; grant execute on function public.level_fit(p_have public.skill_level, p_need public.skill_level) to anon; grant execute on function public.level_fit(p_have public.skill_level, p_need public.skill_level) to authenticated; grant execute on function public.level_fit(p_have public.skill_level, p_need public.skill_level) to service_role;

revoke all on function public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric) from public, anon, authenticated; grant execute on function public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric) to public; grant execute on function public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric) to anon; grant execute on function public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric) to authenticated; grant execute on function public.proximity_fit(p_tech_city text, p_tech_lat numeric, p_tech_lng numeric, p_site_city text, p_site_lat numeric, p_site_lng numeric) to service_role;

revoke all on function public.rank_candidates(p_project_id uuid, p_limit integer) from public, anon, authenticated; grant execute on function public.rank_candidates(p_project_id uuid, p_limit integer) to authenticated; grant execute on function public.rank_candidates(p_project_id uuid, p_limit integer) to service_role;

revoke all on function public.run_matching(p_project_id uuid, p_limit integer) from public, anon, authenticated; grant execute on function public.run_matching(p_project_id uuid, p_limit integer) to authenticated; grant execute on function public.run_matching(p_project_id uuid, p_limit integer) to service_role;

revoke all on function public.my_matching_projects(p_limit integer) from public, anon, authenticated; grant execute on function public.my_matching_projects(p_limit integer) to authenticated; grant execute on function public.my_matching_projects(p_limit integer) to service_role;

revoke all on function public.can_claim_admin() from public, anon, authenticated; grant execute on function public.can_claim_admin() to authenticated; grant execute on function public.can_claim_admin() to service_role;

revoke all on function public.claim_admin() from public, anon, authenticated; grant execute on function public.claim_admin() to authenticated; grant execute on function public.claim_admin() to service_role;

revoke all on function public.demote_admin(p_profile_id uuid, p_new_role text) from public, anon, authenticated; grant execute on function public.demote_admin(p_profile_id uuid, p_new_role text) to authenticated; grant execute on function public.demote_admin(p_profile_id uuid, p_new_role text) to service_role;

revoke all on function public.assignments_denormalise() from public, anon, authenticated; grant execute on function public.assignments_denormalise() to public; grant execute on function public.assignments_denormalise() to authenticated; grant execute on function public.assignments_denormalise() to service_role;

revoke all on function public.guard_requirement_headcount() from public, anon, authenticated; grant execute on function public.guard_requirement_headcount() to public; grant execute on function public.guard_requirement_headcount() to authenticated; grant execute on function public.guard_requirement_headcount() to service_role;

revoke all on function public.sync_requirement_status() from public, anon, authenticated; grant execute on function public.sync_requirement_status() to public; grant execute on function public.sync_requirement_status() to authenticated; grant execute on function public.sync_requirement_status() to service_role;

revoke all on function public.sync_from_assignment() from public, anon, authenticated; grant execute on function public.sync_from_assignment() to public; grant execute on function public.sync_from_assignment() to authenticated; grant execute on function public.sync_from_assignment() to service_role;

revoke all on function public.create_assignment_ladder(p_assignment_id uuid) from public, anon, authenticated; grant execute on function public.create_assignment_ladder(p_assignment_id uuid) to authenticated; grant execute on function public.create_assignment_ladder(p_assignment_id uuid) to service_role;

revoke all on function public.price_requirement(p_requirement_id uuid, p_technician_day_rate numeric, p_technician_ot_hour_rate numeric) from public, anon, authenticated; grant execute on function public.price_requirement(p_requirement_id uuid, p_technician_day_rate numeric, p_technician_ot_hour_rate numeric) to authenticated; grant execute on function public.price_requirement(p_requirement_id uuid, p_technician_day_rate numeric, p_technician_ot_hour_rate numeric) to service_role;

revoke all on function public.next_passport_no() from public, anon, authenticated; grant execute on function public.next_passport_no() to authenticated; grant execute on function public.next_passport_no() to service_role;

revoke all on function public.sign_off_assignment(p_assignment_id uuid, p_note text) from public, anon, authenticated; grant execute on function public.sign_off_assignment(p_assignment_id uuid, p_note text) to authenticated; grant execute on function public.sign_off_assignment(p_assignment_id uuid, p_note text) to service_role;

revoke all on function public.recompute_reliability(p_technician_id uuid) from public, anon, authenticated; grant execute on function public.recompute_reliability(p_technician_id uuid) to service_role;

revoke all on function public.rate_assignment(p_assignment_id uuid, p_stars integer, p_comment text) from public, anon, authenticated; grant execute on function public.rate_assignment(p_assignment_id uuid, p_stars integer, p_comment text) to authenticated; grant execute on function public.rate_assignment(p_assignment_id uuid, p_stars integer, p_comment text) to service_role;

revoke all on function public.admin_archive(p_kind text, p_id uuid, p_archive boolean, p_reason text) from public, anon, authenticated; grant execute on function public.admin_archive(p_kind text, p_id uuid, p_archive boolean, p_reason text) to authenticated; grant execute on function public.admin_archive(p_kind text, p_id uuid, p_archive boolean, p_reason text) to service_role;

revoke all on function public.check_skill_limits() from public, anon, authenticated; grant execute on function public.check_skill_limits() to public; grant execute on function public.check_skill_limits() to authenticated; grant execute on function public.check_skill_limits() to service_role;

revoke all on function public.check_technician_skill_limits() from public, anon, authenticated; grant execute on function public.check_technician_skill_limits() to public; grant execute on function public.check_technician_skill_limits() to authenticated; grant execute on function public.check_technician_skill_limits() to service_role;

revoke all on function public.admin_view_profile(p_profile_id uuid) from public, anon, authenticated; grant execute on function public.admin_view_profile(p_profile_id uuid) to authenticated; grant execute on function public.admin_view_profile(p_profile_id uuid) to service_role;

revoke all on function public.stamp_skill_kind() from public, anon, authenticated; grant execute on function public.stamp_skill_kind() to public; grant execute on function public.stamp_skill_kind() to authenticated; grant execute on function public.stamp_skill_kind() to service_role;

revoke all on function public.check_primary_skill() from public, anon, authenticated; grant execute on function public.check_primary_skill() to public; grant execute on function public.check_primary_skill() to authenticated; grant execute on function public.check_primary_skill() to service_role;

revoke all on function public.follow_l4_identity() from public, anon, authenticated; grant execute on function public.follow_l4_identity() to public; grant execute on function public.follow_l4_identity() to authenticated; grant execute on function public.follow_l4_identity() to service_role;

revoke all on function public.admin_set_eligibility(p_key text, p_value numeric) from public, anon, authenticated; grant execute on function public.admin_set_eligibility(p_key text, p_value numeric) to authenticated; grant execute on function public.admin_set_eligibility(p_key text, p_value numeric) to service_role;

revoke all on function public.is_market_ready(p_technician_id uuid) from public, anon, authenticated; grant execute on function public.is_market_ready(p_technician_id uuid) to authenticated; grant execute on function public.is_market_ready(p_technician_id uuid) to service_role;

revoke all on function public.my_market_standing() from public, anon, authenticated; grant execute on function public.my_market_standing() to authenticated; grant execute on function public.my_market_standing() to service_role;

revoke all on function public.guard_fresher_assignment() from public, anon, authenticated; grant execute on function public.guard_fresher_assignment() to public; grant execute on function public.guard_fresher_assignment() to authenticated; grant execute on function public.guard_fresher_assignment() to service_role;

revoke all on function public.admin_set_rate(p_skill_tag text, p_level public.skill_level, p_candidate_cost numeric, p_target_margin_pct numeric, p_active boolean, p_reason text) from public, anon, authenticated; grant execute on function public.admin_set_rate(p_skill_tag text, p_level public.skill_level, p_candidate_cost numeric, p_target_margin_pct numeric, p_active boolean, p_reason text) to authenticated; grant execute on function public.admin_set_rate(p_skill_tag text, p_level public.skill_level, p_candidate_cost numeric, p_target_margin_pct numeric, p_active boolean, p_reason text) to service_role;

revoke all on function public.guard_assignment_eligibility() from public, anon, authenticated; grant execute on function public.guard_assignment_eligibility() to public; grant execute on function public.guard_assignment_eligibility() to authenticated; grant execute on function public.guard_assignment_eligibility() to service_role;

revoke all on function public.admin_add_question(p_skill_tag text, p_level public.skill_level, p_question text, p_options jsonb, p_correct_index integer, p_seconds integer, p_status text) from public, anon, authenticated; grant execute on function public.admin_add_question(p_skill_tag text, p_level public.skill_level, p_question text, p_options jsonb, p_correct_index integer, p_seconds integer, p_status text) to authenticated; grant execute on function public.admin_add_question(p_skill_tag text, p_level public.skill_level, p_question text, p_options jsonb, p_correct_index integer, p_seconds integer, p_status text) to service_role;

revoke all on function public.start_assessment(p_skill_tag text, p_level public.skill_level) from public, anon, authenticated; grant execute on function public.start_assessment(p_skill_tag text, p_level public.skill_level) to authenticated; grant execute on function public.start_assessment(p_skill_tag text, p_level public.skill_level) to service_role;

revoke all on function public.answer_question(p_attempt_id uuid, p_position integer, p_answer_index integer) from public, anon, authenticated; grant execute on function public.answer_question(p_attempt_id uuid, p_position integer, p_answer_index integer) to authenticated; grant execute on function public.answer_question(p_attempt_id uuid, p_position integer, p_answer_index integer) to service_role;

revoke all on function public.sync_proctor_images(p_attempt_id uuid) from public, anon, authenticated; grant execute on function public.sync_proctor_images(p_attempt_id uuid) to authenticated; grant execute on function public.sync_proctor_images(p_attempt_id uuid) to service_role;

revoke all on function public.my_phone() from public, anon, authenticated; grant execute on function public.my_phone() to authenticated; grant execute on function public.my_phone() to service_role;

revoke all on function public.my_contact() from public, anon, authenticated; grant execute on function public.my_contact() to authenticated; grant execute on function public.my_contact() to service_role;

revoke all on function public.guard_assignment_contact() from public, anon, authenticated; grant execute on function public.guard_assignment_contact() to public; grant execute on function public.guard_assignment_contact() to authenticated; grant execute on function public.guard_assignment_contact() to service_role;

revoke all on function public.auto_price_requirement() from public, anon, authenticated; grant execute on function public.auto_price_requirement() to public; grant execute on function public.auto_price_requirement() to authenticated; grant execute on function public.auto_price_requirement() to service_role;

revoke all on function public.guard_client_terms() from public, anon, authenticated; grant execute on function public.guard_client_terms() to public; grant execute on function public.guard_client_terms() to authenticated; grant execute on function public.guard_client_terms() to service_role;

revoke all on function public.guard_technician_terms() from public, anon, authenticated; grant execute on function public.guard_technician_terms() to public; grant execute on function public.guard_technician_terms() to authenticated; grant execute on function public.guard_technician_terms() to service_role;

revoke all on function public.guard_client_billing_intake() from public, anon, authenticated; grant execute on function public.guard_client_billing_intake() to public; grant execute on function public.guard_client_billing_intake() to authenticated; grant execute on function public.guard_client_billing_intake() to service_role;

revoke all on function public.guard_requirement_intake() from public, anon, authenticated; grant execute on function public.guard_requirement_intake() to public; grant execute on function public.guard_requirement_intake() to authenticated; grant execute on function public.guard_requirement_intake() to service_role;

revoke all on function public.my_profile() from public, anon, authenticated; grant execute on function public.my_profile() to authenticated; grant execute on function public.my_profile() to service_role;

revoke all on function public.accept_requirement(p_requirement_id uuid) from public, anon, authenticated; grant execute on function public.accept_requirement(p_requirement_id uuid) to authenticated; grant execute on function public.accept_requirement(p_requirement_id uuid) to service_role;

comment on table public.admin_allowlist is 'Email addresses permitted to claim administrator. Membership is necessary but not sufficient ‚Äî the address must also be verified.';

comment on table public.admin_audit is 'Append-only record of who gained or lost admin, and who did it. Nothing here is ever updated or deleted.';

comment on view public.admin_profile_contacts is 'Admin-only contact directory. Non-admin callers receive an empty result set.';

comment on table public.assignments is 'The engagement of one professional against one requirement. Rates are locked at acceptance. Overlapping live assignments are refused by the database, not by application code.';

comment on table public.availability_windows is 'Date ranges when a professional can take work. No rows = available any time (the toggle still rules). Read by rank_candidates.';

comment on view public.client_escrow is 'A client''s own escrow ladder WITH amounts. amount is revoked from the milestones base table so a matched technician can never read the client bill (051).';

comment on table public.milestones is 'Escrow ledger. Payout split is fixed at 30% arrival / 40% mid-project / 30% completion.';

comment on view public.my_assignments is 'The calling professional''s own assignments with THEIR payout. The payout column is not readable on the table itself (026): a plant must never see it.';

comment on view public.open_roles is 'Offerable roles for market-ready professionals holding a required skill: now also carries scope_of_work, working_hours and ot_expected so the job is visible before acceptance. Payout only, never the client rate (043 + 048).';

comment on table public.org_settings is 'Operator billing identity. SAC defaults to 998519 (manpower supply) ‚Äî confirm with your CA.';

comment on table public.profiles is 'Single identity table for technicians, plant clients and InChi admins.';

comment on view public.project_margins is 'Operator P&L per project. Admin-only ‚Äî the predicate returns no rows to anyone else.';

comment on table public.project_matches is 'Ledger of outbound match alerts. Gives the engine idempotency and gives inbound WhatsApp replies their project context.';

comment on table public.project_requirements is 'A role on a project, with a headcount. Five skills and five people are different things; this is what makes them different.';

comment on table public.projects is 'Short-term plant assignments posted by client plant heads.';

comment on table public.rate_card_audit is 'Every rate change: who, old, new, when, why. Written only by admin_set_rate; nobody edits history.';

comment on table public.skill_passports is 'One verifiable skill passport per technician. skills_array holds normalised tags.';

comment on table public.skill_questions is 'MCQ bank per skill+level. correct_index never reaches a browser: professionals have no read path at all; serving and grading happen in definer functions. Admin reads all via RLS.';

comment on table public.skill_rate_card is 'Admin-only catalog: payout + margin -> client rate per SKILL+LEVEL. Pre-fills requirement pricing; the requirement stays the contract. Professionals and plants can never read it.';

comment on table public.skill_tags is 'Mirror of api/lib/skill-taxonomy.js (the single source of truth). Extend only by migration, never by hand.';

comment on table public.technician_answers is 'Short answers that make a passport say more than three tags. Question wording lives in the client; only a stable key is stored.';

comment on table public.terms_acceptances is 'Insert-only ledger of client terms acceptances. The current version is checked by the projects guard; bump the version in a migration to force re-acceptance.';

comment on table public.timesheets is 'Days deployed, holidays and overtime. Deputation bills on actual deployment, not a flat fee.';

comment on table public.work_history is 'Prior engagements, self-declared then verifiable. Distinct from milestones, which record work done through the platform.';