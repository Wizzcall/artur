-- Tests de sécurité des données (RLS, protections, quota atomique).
-- Toute assertion en échec lève une exception et fait échouer le script (ON_ERROR_STOP).
\set ON_ERROR_STOP on

-- Deux élèves et un abonnement
insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.test'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.test');

do $$ begin
  assert (select count(*) from public.profiles) = 2, 'le trigger doit créer les profils';
  assert (select count(*) from public.subscriptions where plan_id = 'free') = 2, 'le trigger doit créer les abonnements gratuits';
end $$;

-- Données d'Alice
insert into public.exercises (id, user_id, subject_id, difficulty, skill, statement, answer_type, source)
  select 'aaaaaaaa-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', id, 1, 'calcul', 'Combien font 2+2 ?', 'number', 'demo'
  from public.subjects where slug = 'maths' and cycle = 'college';
insert into public.exercise_solutions (exercise_id, expected_answer, solution) values ('aaaaaaaa-0000-0000-0000-000000000001', '4', '2+2=4');
insert into public.reports (user_id, target_type, reason) values ('11111111-1111-1111-1111-111111111111', 'other', 'Signalement de test');

-- ---------- En tant que Bob (authenticated) ----------
set role authenticated;
select set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}', false);

do $$ begin
  assert (select count(*) from public.profiles) = 1, 'Bob ne doit voir que son profil';
  assert (select count(*) from public.exercises) = 0, 'Bob ne doit pas voir les exercices d''Alice';
  assert (select count(*) from public.exercise_solutions) = 0, 'les corrigés sont inaccessibles côté client';
  assert (select count(*) from public.reports) = 0, 'Bob ne voit pas les signalements d''Alice';
  assert (select count(*) from public.subscriptions) = 1, 'Bob ne voit que son abonnement';
  assert (select count(*) from public.subjects) > 0, 'le catalogue est lisible';
end $$;

-- Bob ne peut pas se promouvoir administrateur
do $$ begin
  begin
    update public.profiles set role = 'admin' where id = '22222222-2222-2222-2222-222222222222';
    raise exception 'ECHEC: élévation de privilège possible';
  exception when others then
    if sqlerrm like 'ECHEC%' then raise; end if;
  end;
end $$;

-- Bob peut modifier ses champs non sensibles
update public.profiles set target_average = 15 where id = '22222222-2222-2222-2222-222222222222';

-- Bob ne peut pas modifier le profil d'Alice (0 ligne visible => 0 ligne modifiée)
update public.profiles set target_average = 1 where id = '11111111-1111-1111-1111-111111111111';

-- Bob ne peut pas s'attribuer un abonnement payant
do $$ begin
  begin
    update public.subscriptions set plan_id = 'maximum' where user_id = '22222222-2222-2222-2222-222222222222';
    if exists (select 1 from public.subscriptions where plan_id = 'maximum') then raise exception 'ECHEC: abonnement modifiable par le client'; end if;
  exception when insufficient_privilege then null;
  end;
end $$;

-- Bob ne peut pas insérer de consommation ni appeler la fonction de quota
do $$ begin
  begin
    insert into public.usage_events (user_id, kind, units) values ('22222222-2222-2222-2222-222222222222', 'tutor', 1);
    raise exception 'ECHEC: insertion directe de consommation possible';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.consume_ai_quota('22222222-2222-2222-2222-222222222222', 'tutor', 1);
    raise exception 'ECHEC: fonction de quota appelable par le client';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.admin_global_stats();
    raise exception 'ECHEC: statistiques admin accessibles au client';
  exception when insufficient_privilege then null;
  end;
end $$;

-- Bob peut créer un signalement pour lui-même, pas au nom d'Alice
insert into public.reports (user_id, target_type, reason) values ('22222222-2222-2222-2222-222222222222', 'other', 'Contenu incorrect');
do $$ begin
  begin
    insert into public.reports (user_id, target_type, reason) values ('11111111-1111-1111-1111-111111111111', 'other', 'Usurpation');
    raise exception 'ECHEC: signalement au nom d''un autre';
  exception when insufficient_privilege then null;
  end;
end $$;

reset role;
select set_config('request.jwt.claims', '', false);

do $$ begin
  assert (select target_average from public.profiles where id = '11111111-1111-1111-1111-111111111111') is null, 'Alice ne doit pas avoir été modifiée';
  assert (select target_average from public.profiles where id = '22222222-2222-2222-2222-222222222222') = 15, 'Bob a pu modifier son objectif';
  assert (select role from public.profiles where id = '22222222-2222-2222-2222-222222222222') = 'student', 'Bob reste élève';
end $$;

-- ---------- Quota atomique (rôle service) ----------
set role service_role;
select set_config('request.jwt.claims', '{"role":"service_role"}', false);
do $$
declare i int;
begin
  -- formule gratuite : 20 crédits
  for i in 1..20 loop perform public.consume_ai_quota('11111111-1111-1111-1111-111111111111', 'tutor', 1); end loop;
  begin
    perform public.consume_ai_quota('11111111-1111-1111-1111-111111111111', 'tutor', 1);
    raise exception 'ECHEC: quota dépassé sans erreur';
  exception when others then
    if sqlerrm not like '%QUOTA_EXCEEDED%' then raise; end if;
  end;
  -- passage à Expert : 600 crédits => la consommation repart
  update public.subscriptions set plan_id = 'expert', provider = 'stripe', current_period_end = now() + interval '20 days' where user_id = '11111111-1111-1111-1111-111111111111';
  perform public.consume_ai_quota('11111111-1111-1111-1111-111111111111', 'assessment_generation', 2);
  -- abonnement Stripe échu depuis plus de 3 jours => retour au quota gratuit
  update public.subscriptions set current_period_end = now() - interval '5 days' where user_id = '11111111-1111-1111-1111-111111111111';
  begin
    perform public.consume_ai_quota('11111111-1111-1111-1111-111111111111', 'tutor', 1);
    raise exception 'ECHEC: abonnement échu toujours actif';
  exception when others then
    if sqlerrm not like '%QUOTA_EXCEEDED%' then raise; end if;
  end;
  -- l'admin peut promouvoir via le rôle service
  update public.profiles set role = 'admin' where id = '11111111-1111-1111-1111-111111111111';
end $$;

do $$
declare s jsonb;
begin
  s := public.admin_global_stats();
  assert (s ->> 'users')::int = 2, 'stats : 2 utilisateurs';
  assert (s ->> 'usageUnitsMonth')::int = 22, 'stats : 22 crédits consommés';
  assert (s ->> 'openReports')::int = 2, 'stats : 2 signalements ouverts';
  assert jsonb_array_length(s -> 'signups') = 30, 'stats : 30 jours d''inscriptions';
end $$;
reset role;

-- Suppression de compte : cascade complète
delete from auth.users where id = '11111111-1111-1111-1111-111111111111';
do $$ begin
  assert (select count(*) from public.profiles where id = '11111111-1111-1111-1111-111111111111') = 0, 'profil supprimé';
  assert (select count(*) from public.exercises where user_id = '11111111-1111-1111-1111-111111111111') = 0, 'exercices supprimés';
  assert (select count(*) from public.exercise_solutions) = 0, 'corrigés supprimés';
  assert (select count(*) from public.usage_events where user_id = '11111111-1111-1111-1111-111111111111') = 0, 'consommation supprimée';
end $$;

select 'TOUS LES TESTS RLS / SÉCURITÉ SONT PASSÉS' as resultat;
