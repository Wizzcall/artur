-- =====================================================================
-- STUDYIA — schéma initial (PostgreSQL / Supabase)
-- Toutes les tables ont RLS activée. Un utilisateur ne voit que ses données.
-- Les tables « secrètes » (corrigés) n'ont AUCUNE politique : seul le rôle
-- service (serveur) y accède. Les droits admin sont contrôlés côté serveur.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Fonctions utilitaires ----------

create or replace function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ---------- Référentiel scolaire ----------

create table public.school_levels (
  id text primary key,
  cycle text not null check (cycle in ('college', 'lycee', 'universite')),
  label text not null,
  sort_order int not null default 0,
  is_active boolean not null default true
);

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  slug text not null,
  cycle text not null check (cycle in ('college', 'lycee', 'universite')),
  name text not null,
  category text not null default '',
  color text not null default '#6366f1',
  sort_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (cycle, slug)
);

create table public.curriculum_topics (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  level_id text references public.school_levels(id) on delete set null,
  parent_id uuid references public.curriculum_topics(id) on delete cascade,
  title text not null,
  description text,
  sort_order int not null default 0,
  verification_status text not null default 'unverified' check (verification_status in ('unverified', 'verified', 'needs_review')),
  verified_at timestamptz,
  source text,
  created_at timestamptz not null default now()
);
create index curriculum_topics_subject_idx on public.curriculum_topics(subject_id, level_id);

create table public.curriculum_units (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null references public.curriculum_topics(id) on delete cascade,
  kind text not null check (kind in ('subchapter', 'lesson', 'skill')),
  title text not null,
  content text,
  sort_order int not null default 0,
  verification_status text not null default 'unverified' check (verification_status in ('unverified', 'verified', 'needs_review')),
  created_at timestamptz not null default now()
);
create index curriculum_units_topic_idx on public.curriculum_units(topic_id);

-- ---------- Profils ----------

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text check (char_length(display_name) <= 40),
  role text not null default 'student' check (role in ('student', 'admin')),
  cycle text check (cycle in ('college', 'lycee', 'universite')),
  level_id text references public.school_levels(id) on delete set null,
  current_average numeric(4,2) check (current_average between 0 and 20),
  target_average numeric(4,2) check (target_average between 0 and 20),
  daily_minutes int check (daily_minutes in (15, 30, 45, 60, 90, 120)),
  study_days int[] not null default '{1,2,3,4,5,6}',
  onboarding_completed boolean not null default false,
  is_disabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index profiles_created_idx on public.profiles(created_at desc);
create index profiles_email_idx on public.profiles(lower(email));
create trigger profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();

-- Un utilisateur ne peut pas s'attribuer le rôle admin ni se réactiver lui-même.
create or replace function public.protect_profile_privileges() returns trigger
language plpgsql as $$
begin
  if coalesce(auth.role(), '') <> 'service_role' and current_user not in ('postgres', 'supabase_admin') then
    if new.role is distinct from old.role or new.is_disabled is distinct from old.is_disabled
       or new.email is distinct from old.email or new.id is distinct from old.id then
      raise exception 'Modification non autorisée de champs protégés';
    end if;
  end if;
  return new;
end $$;
create trigger profiles_protect before update on public.profiles for each row execute function public.protect_profile_privileges();

-- ---------- Objectifs et programme ----------

create table public.learning_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('subject', 'difficulty')),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid references public.curriculum_topics(id) on delete cascade,
  created_at timestamptz not null default now()
);
create index learning_goals_user_idx on public.learning_goals(user_id);

create table public.study_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'active' check (status in ('active', 'archived')),
  summary jsonb not null default '{}',
  generated_by text not null default 'algorithm' check (generated_by in ('algorithm', 'adaptive', 'manual')),
  created_at timestamptz not null default now()
);
create unique index study_plans_one_active on public.study_plans(user_id) where status = 'active';

create table public.study_sessions (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.study_plans(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  day_of_week int not null check (day_of_week between 1 and 7),
  subject_id uuid references public.subjects(id) on delete set null,
  topic_id uuid references public.curriculum_topics(id) on delete set null,
  minutes int not null check (minutes between 5 and 240),
  activity text not null check (activity in ('lesson', 'exercises', 'review', 'assessment')),
  objective text,
  status text not null default 'planned' check (status in ('planned', 'done', 'skipped')),
  completed_at timestamptz,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);
create index study_sessions_plan_idx on public.study_sessions(plan_id, day_of_week);
create index study_sessions_user_idx on public.study_sessions(user_id, completed_at);

-- ---------- Exercices ----------

create table public.exercises (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade, -- null = banque d'exercices
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid references public.curriculum_topics(id) on delete set null,
  level_id text references public.school_levels(id) on delete set null,
  difficulty int not null check (difficulty between 1 and 3),
  skill text not null,
  statement text not null,
  answer_type text not null check (answer_type in ('number', 'text', 'choice', 'open')),
  choices jsonb,
  points int not null default 2 check (points between 1 and 10),
  hint_count int not null default 0,
  hints_revealed int not null default 0,
  source text not null check (source in ('ai', 'demo', 'admin')),
  verification_status text not null default 'unverified' check (verification_status in ('unverified', 'verified', 'needs_review')),
  created_at timestamptz not null default now()
);
create index exercises_user_idx on public.exercises(user_id, created_at desc);
create index exercises_bank_idx on public.exercises(subject_id) where user_id is null;

-- Corrigés : jamais lisibles par le client (aucune politique RLS).
create table public.exercise_solutions (
  exercise_id uuid primary key references public.exercises(id) on delete cascade,
  expected_answer text not null,
  accepted_answers jsonb not null default '[]',
  hints jsonb not null default '[]',
  solution text not null
);

create table public.exercise_attempts (
  id uuid primary key default gen_random_uuid(),
  exercise_id uuid not null references public.exercises(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  answer text not null default '',
  is_correct boolean,
  score numeric(5,2) not null default 0,
  hints_used int not null default 0,
  feedback jsonb not null default '{}',
  created_at timestamptz not null default now()
);
create index exercise_attempts_user_idx on public.exercise_attempts(user_id, created_at desc);
create index exercise_attempts_exercise_idx on public.exercise_attempts(exercise_id);

-- ---------- Évaluations ----------

create table public.assessments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid references public.curriculum_topics(id) on delete set null,
  title text not null,
  difficulty int not null check (difficulty between 1 and 3),
  duration_minutes int not null check (duration_minutes between 5 and 180),
  questions jsonb not null, -- sans les réponses
  total_points int not null,
  source text not null check (source in ('ai', 'demo')),
  created_at timestamptz not null default now()
);
create index assessments_user_idx on public.assessments(user_id, created_at desc);

create table public.assessment_answer_keys (
  assessment_id uuid primary key references public.assessments(id) on delete cascade,
  keys jsonb not null
);

create table public.assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.assessments(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'in_progress' check (status in ('in_progress', 'submitted')),
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  answers jsonb not null default '{}',
  results jsonb,
  points_earned numeric(6,2),
  score_20 numeric(4,2),
  analysis jsonb,
  created_at timestamptz not null default now(),
  unique (assessment_id, user_id)
);
create index assessment_attempts_user_idx on public.assessment_attempts(user_id, submitted_at desc);

-- ---------- Abonnements et consommation IA ----------

create table public.subscription_plans (
  id text primary key check (id in ('free', 'standard', 'expert', 'maximum')),
  name text not null,
  tagline text not null default '',
  price_cents int not null check (price_cents >= 0),
  currency text not null default 'eur',
  monthly_ai_quota int not null check (monthly_ai_quota >= 0),
  features jsonb not null,
  highlights jsonb not null default '[]',
  stripe_price_id text unique,
  is_active boolean not null default true,
  sort_order int not null default 0,
  updated_at timestamptz not null default now()
);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  plan_id text not null default 'free' references public.subscription_plans(id),
  status text not null default 'active' check (status in ('active', 'trialing', 'past_due', 'canceled', 'incomplete')),
  provider text not null default 'free' check (provider in ('free', 'stripe', 'demo')),
  stripe_customer_id text unique,
  stripe_subscription_id text unique,
  current_period_start timestamptz,
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index subscriptions_plan_idx on public.subscriptions(plan_id, status);
create trigger subscriptions_updated_at before update on public.subscriptions for each row execute function public.set_updated_at();

create table public.usage_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('tutor', 'exercise_generation', 'open_correction', 'assessment_generation', 'assessment_analysis', 'revision_sheet', 'plan_objectives')),
  units int not null check (units > 0),
  created_at timestamptz not null default now()
);
create index usage_events_user_month_idx on public.usage_events(user_id, created_at);
create index usage_events_created_idx on public.usage_events(created_at);

create table public.user_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid references public.curriculum_topics(id) on delete cascade,
  mastery int not null default 0 check (mastery between 0 and 100),
  attempts_count int not null default 0,
  correct_count int not null default 0,
  minutes_spent int not null default 0,
  updated_at timestamptz not null default now()
);
create unique index user_progress_unique on public.user_progress(user_id, subject_id, coalesce(topic_id, '00000000-0000-0000-0000-000000000000'::uuid));

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('exercise', 'tutor_message', 'assessment', 'content', 'other')),
  target_id text,
  reason text not null check (char_length(reason) between 5 and 1000),
  excerpt text,
  status text not null default 'open' check (status in ('open', 'resolved', 'dismissed')),
  admin_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);
create index reports_status_idx on public.reports(status, created_at desc);
create index reports_user_idx on public.reports(user_id, created_at);

create table public.revision_sheets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid references public.curriculum_topics(id) on delete set null,
  title text not null,
  content jsonb not null,
  created_at timestamptz not null default now()
);
create index revision_sheets_user_idx on public.revision_sheets(user_id, created_at desc);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target text,
  details jsonb,
  created_at timestamptz not null default now()
);
create index audit_logs_created_idx on public.audit_logs(created_at desc);

create table public.stripe_events (
  id text primary key,
  type text not null,
  processed_at timestamptz not null default now()
);

-- =====================================================================
-- Row Level Security
-- =====================================================================

alter table public.school_levels enable row level security;
alter table public.subjects enable row level security;
alter table public.curriculum_topics enable row level security;
alter table public.curriculum_units enable row level security;
alter table public.profiles enable row level security;
alter table public.learning_goals enable row level security;
alter table public.study_plans enable row level security;
alter table public.study_sessions enable row level security;
alter table public.exercises enable row level security;
alter table public.exercise_solutions enable row level security;
alter table public.exercise_attempts enable row level security;
alter table public.assessments enable row level security;
alter table public.assessment_answer_keys enable row level security;
alter table public.assessment_attempts enable row level security;
alter table public.subscription_plans enable row level security;
alter table public.subscriptions enable row level security;
alter table public.usage_events enable row level security;
alter table public.user_progress enable row level security;
alter table public.reports enable row level security;
alter table public.revision_sheets enable row level security;
alter table public.audit_logs enable row level security;
alter table public.stripe_events enable row level security;

-- Catalogue : lecture publique des éléments actifs ; écriture réservée au serveur (rôle service).
create policy "levels_read" on public.school_levels for select using (is_active);
create policy "subjects_read" on public.subjects for select using (is_active);
create policy "topics_read" on public.curriculum_topics for select using (true);
create policy "units_read" on public.curriculum_units for select using (true);
create policy "plans_read" on public.subscription_plans for select using (is_active);

-- Profil : chacun lit et modifie le sien (champs sensibles protégés par trigger).
create policy "profiles_select_own" on public.profiles for select to authenticated using (id = auth.uid());
create policy "profiles_update_own" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Données pédagogiques personnelles : propriétaire uniquement.
create policy "goals_own" on public.learning_goals for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "plans_own" on public.study_plans for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "sessions_own" on public.study_sessions for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "progress_select_own" on public.user_progress for select to authenticated using (user_id = auth.uid());
create policy "sheets_select_own" on public.revision_sheets for select to authenticated using (user_id = auth.uid());
create policy "sheets_delete_own" on public.revision_sheets for delete to authenticated using (user_id = auth.uid());

-- Exercices : les siens + la banque vérifiée. Création réservée au serveur (corrigés séparés).
create policy "exercises_select" on public.exercises for select to authenticated
  using (user_id = auth.uid() or (user_id is null and verification_status = 'verified'));
create policy "attempts_select_own" on public.exercise_attempts for select to authenticated using (user_id = auth.uid());

create policy "assessments_select_own" on public.assessments for select to authenticated using (user_id = auth.uid());
create policy "assessment_attempts_select_own" on public.assessment_attempts for select to authenticated using (user_id = auth.uid());

-- Abonnement et consommation : lecture seule pour l'utilisateur ; écriture uniquement via le serveur / webhooks.
create policy "subscriptions_select_own" on public.subscriptions for select to authenticated using (user_id = auth.uid());
create policy "usage_select_own" on public.usage_events for select to authenticated using (user_id = auth.uid());

-- Signalements : l'utilisateur crée et voit les siens.
create policy "reports_insert_own" on public.reports for insert to authenticated with check (user_id = auth.uid() and status = 'open' and admin_note is null);
create policy "reports_select_own" on public.reports for select to authenticated using (user_id = auth.uid());

-- exercise_solutions, assessment_answer_keys, audit_logs, stripe_events : aucune politique => inaccessibles côté client.

-- =====================================================================
-- Création automatique du profil et de l'abonnement gratuit à l'inscription
-- =====================================================================

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email) values (new.id, lower(new.email)) on conflict (id) do nothing;
  insert into public.subscriptions (user_id, plan_id, status, provider, current_period_start)
    values (new.id, 'free', 'active', 'free', now()) on conflict (user_id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- =====================================================================
-- Consommation atomique du quota IA (sûre avec plusieurs instances serveur)
-- =====================================================================

create or replace function public.consume_ai_quota(p_user_id uuid, p_kind text, p_units int)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_sub public.subscriptions%rowtype;
  v_plan text;
  v_quota int;
  v_used int;
  v_id uuid;
begin
  -- Verrou sur la ligne d'abonnement : sérialise les consommations concurrentes d'un même utilisateur.
  select * into v_sub from public.subscriptions where user_id = p_user_id for update;
  if not found then raise exception 'NO_SUBSCRIPTION'; end if;

  v_plan := v_sub.plan_id;
  if v_sub.status not in ('active', 'trialing', 'past_due') then v_plan := 'free'; end if;
  if v_sub.provider = 'stripe' and v_sub.current_period_end is not null and v_sub.current_period_end < now() - interval '3 days' then v_plan := 'free'; end if;
  if v_sub.provider = 'demo' and v_sub.cancel_at_period_end and v_sub.current_period_end < now() then v_plan := 'free'; end if;

  select monthly_ai_quota into v_quota from public.subscription_plans where id = v_plan;
  select coalesce(sum(units), 0) into v_used from public.usage_events
    where user_id = p_user_id and created_at >= date_trunc('month', now() at time zone 'utc') at time zone 'utc';

  if v_used + p_units > coalesce(v_quota, 0) then raise exception 'QUOTA_EXCEEDED'; end if;

  insert into public.usage_events (user_id, kind, units) values (p_user_id, p_kind, p_units) returning id into v_id;
  return v_id;
end $$;

revoke all on function public.consume_ai_quota(uuid, text, int) from public, anon, authenticated;

-- =====================================================================
-- Statistiques globales pour l'administration (agrégats SQL)
-- =====================================================================

create or replace function public.admin_global_stats() returns jsonb
language sql security definer set search_path = public stable as $$
  with plans as (select * from public.subscription_plans),
  subs as (select * from public.subscriptions where status in ('active', 'trialing', 'past_due')),
  usage_month as (select * from public.usage_events where created_at >= date_trunc('month', now() at time zone 'utc') at time zone 'utc'),
  users as (select count(*)::int as n from public.profiles)
  select jsonb_build_object(
    'users', (select n from users),
    'onboarded', (select count(*)::int from public.profiles where onboarding_completed),
    'newUsers7', (select count(*)::int from public.profiles where created_at >= now() - interval '7 days'),
    'disabled', (select count(*)::int from public.profiles where is_disabled),
    'byPlan', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', p.id, 'name', p.name, 'price_cents', p.price_cents,
        'count', case when p.id = 'free' then (select n from users) - (select count(*) from subs where plan_id <> 'free')
                      else (select count(*) from subs s where s.plan_id = p.id) end,
        'demo', (select count(*) from subs s where s.plan_id = p.id and s.provider = 'demo')
      ) order by p.sort_order), '[]'::jsonb) from plans p),
    'mrrCents', (select coalesce(sum(p.price_cents), 0)::int from subs s join plans p on p.id = s.plan_id where s.provider = 'stripe' and s.plan_id <> 'free'),
    'usageUnitsMonth', (select coalesce(sum(units), 0)::int from usage_month),
    'usageByKind', (select coalesce(jsonb_object_agg(kind, total), '{}'::jsonb) from (select kind, sum(units)::int as total from usage_month group by kind) k),
    'exercises', (select count(*)::int from public.exercises),
    'exAttempts7', (select count(*)::int from public.exercise_attempts where created_at >= now() - interval '7 days'),
    'assessments', (select count(*)::int from public.assessment_attempts where status = 'submitted'),
    'openReports', (select count(*)::int from public.reports where status = 'open'),
    'activeUsersMonth', (select count(distinct user_id)::int from usage_month),
    'signups', (select jsonb_agg(jsonb_build_object('date', to_char(d, 'YYYY-MM-DD'), 'count',
        (select count(*) from public.profiles where created_at::date = d::date)) order by d)
      from generate_series((now() - interval '29 days')::date, now()::date, interval '1 day') d)
  );
$$;

revoke all on function public.admin_global_stats() from public, anon, authenticated;
