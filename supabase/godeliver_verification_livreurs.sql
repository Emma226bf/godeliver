-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Validation des livreurs par l'administration
--  À exécuter dans Supabase (SQL Editor). Rejouable sans risque.
--
--  1. profiles : statut de validation du dossier livreur
--       non_soumis → en_attente → valide | refuse
--  2. Un utilisateur ne peut PAS modifier lui-même son statut, son niveau
--     admin ni son activation (trigger).
--  3. Bucket PRIVÉ « pieces_identite » : CNIB, passeport, permis, plaque.
--     Chacun ne voit que ses fichiers ; l'admin voit tout (liens signés).
--  4. RPC soumettre_dossier_livreur()  : le livreur envoie son dossier.
--     RPC decider_dossier_livreur(...) : l'admin valide ou refuse (motif).
--  5. Un livreur non validé ne peut pas accepter de course (trigger).
-- ════════════════════════════════════════════════════════════════════════

-- ── 1. Colonnes ─────────────────────────────────────────────────────────
alter table public.profiles add column if not exists document_type     text;
alter table public.profiles add column if not exists cnib_verso_url    text;
alter table public.profiles add column if not exists permis_url        text;
alter table public.profiles add column if not exists statut_validation text default 'non_soumis';
alter table public.profiles add column if not exists motif_refus       text;
alter table public.profiles add column if not exists soumis_le         timestamptz;
alter table public.profiles add column if not exists valide_le         timestamptz;
alter table public.profiles add column if not exists valide_par        uuid;
-- Résultat des contrôles automatiques faits sur le téléphone (OCR, visage…)
alter table public.profiles add column if not exists verif_auto        jsonb;

do $$ begin
  alter table public.profiles add constraint profiles_statut_validation_chk
    check (statut_validation in ('non_soumis', 'en_attente', 'valide', 'refuse'));
exception when duplicate_object then null; end $$;

-- Livreurs DÉJÀ inscrits : considérés validés pour ne pas bloquer le service
-- du jour au lendemain. L'admin peut ensuite les repasser en revue.
-- (Commentez cette ligne si vous préférez tout faire revalider.)
update public.profiles set statut_validation = 'valide', valide_le = now()
where role = 'livreur' and coalesce(statut_validation, 'non_soumis') = 'non_soumis';

-- ── 2. Qui est admin ? ──────────────────────────────────────────────────
create or replace function public._gd_est_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from profiles
    where id::text = auth.uid()::text
      and admin_level in ('admin1', 'admin2', 'admin3', 'super_admin')
  );
$$;
grant execute on function public._gd_est_admin() to authenticated;

-- ── 3. Protection des champs sensibles du profil ────────────────────────
create or replace function public._gd_proteger_profil()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- RPC GoDeliver, service_role (pas d'utilisateur) ou admin : tout est permis
  if coalesce(current_setting('godeliver.rpc', true), '') = 'on'
     or auth.uid() is null
     or public._gd_est_admin() then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.statut_validation := 'non_soumis';
    new.motif_refus := null;
    new.valide_le := null;
    new.valide_par := null;
    new.admin_level := null;
    return new;
  end if;

  -- UPDATE par l'utilisateur lui-même : ces champs reviennent à leur valeur
  -- (silencieusement, pour ne pas casser les écrans qui envoient tout le profil)
  new.statut_validation := old.statut_validation;
  new.motif_refus       := old.motif_refus;
  new.soumis_le         := old.soumis_le;
  new.valide_le         := old.valide_le;
  new.valide_par        := old.valide_par;
  new.admin_level       := old.admin_level;
  new.is_active         := old.is_active;

  -- Un livreur validé qui remplace sa pièce d'identité repasse en contrôle
  if old.statut_validation = 'valide'
     and (new.document_url   is distinct from old.document_url
       or new.cnib_verso_url is distinct from old.cnib_verso_url
       or new.document_type  is distinct from old.document_type) then
    new.statut_validation := 'en_attente';
    new.soumis_le := now();
  end if;

  return new;
end $$;

drop trigger if exists gd_proteger_profil on public.profiles;
create trigger gd_proteger_profil
  before insert or update on public.profiles
  for each row execute function public._gd_proteger_profil();

-- ── 4. Bucket privé pour les pièces ─────────────────────────────────────
--    Chemin des fichiers : <id utilisateur>/<nom>.jpg
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('pieces_identite', 'pieces_identite', false, 8388608,
        array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update set public = false;

drop policy if exists "pieces_identite depot proprietaire"   on storage.objects;
drop policy if exists "pieces_identite maj proprietaire"     on storage.objects;
drop policy if exists "pieces_identite lecture"              on storage.objects;
drop policy if exists "pieces_identite suppression"          on storage.objects;

create policy "pieces_identite depot proprietaire" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'pieces_identite'
              and (storage.foldername(name))[1] = auth.uid()::text);

create policy "pieces_identite maj proprietaire" on storage.objects
  for update to authenticated
  using (bucket_id = 'pieces_identite'
         and (storage.foldername(name))[1] = auth.uid()::text);

create policy "pieces_identite lecture" on storage.objects
  for select to authenticated
  using (bucket_id = 'pieces_identite'
         and ((storage.foldername(name))[1] = auth.uid()::text
              or public._gd_est_admin()));

create policy "pieces_identite suppression" on storage.objects
  for delete to authenticated
  using (bucket_id = 'pieces_identite' and public._gd_est_admin());

-- ── 5. Le livreur envoie son dossier ────────────────────────────────────
create or replace function public.soumettre_dossier_livreur()
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  p record; v record;
begin
  select * into p from profiles where id::text = auth.uid()::text for update;
  if not found then
    return jsonb_build_object('ok', false, 'message', 'Profil introuvable');
  end if;
  if p.statut_validation = 'valide' then
    return jsonb_build_object('ok', true, 'statut', 'valide');
  end if;

  if p.document_url is null then
    return jsonb_build_object('ok', false, 'message', 'Pièce d''identité manquante');
  end if;
  if coalesce(p.document_type, 'CNIB') = 'CNIB' and p.cnib_verso_url is null then
    return jsonb_build_object('ok', false, 'message', 'Verso de la CNIB manquant');
  end if;

  select * into v from vehicles where driver_id::text = p.id::text limit 1;
  if found and v.type in ('Moto', 'Voiture', 'Tricycle')
     and (coalesce(v.license_plate, '') = '' or v.photo_url is null) then
    return jsonb_build_object('ok', false, 'message', 'Plaque d''immatriculation manquante');
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update profiles set
    statut_validation = 'en_attente',
    motif_refus = null,
    soumis_le = now()
  where id = p.id;

  return jsonb_build_object('ok', true, 'statut', 'en_attente');
end $$;

revoke all on function public.soumettre_dossier_livreur() from public, anon;
grant execute on function public.soumettre_dossier_livreur() to authenticated;

-- ── 6. L'admin valide ou refuse ─────────────────────────────────────────
create or replace function public.decider_dossier_livreur(
  p_user_id text, p_decision text, p_motif text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_titre text; v_corps text;
begin
  if not public._gd_est_admin() then
    return jsonb_build_object('ok', false, 'message', 'Réservé aux administrateurs');
  end if;
  if p_decision not in ('valide', 'refuse') then
    return jsonb_build_object('ok', false, 'message', 'Décision invalide');
  end if;
  if p_decision = 'refuse' and coalesce(trim(p_motif), '') = '' then
    return jsonb_build_object('ok', false, 'message', 'Indiquez le motif du refus');
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update profiles set
    statut_validation = p_decision,
    motif_refus = case when p_decision = 'refuse' then trim(p_motif) end,
    valide_le = now(),
    valide_par = auth.uid(),
    is_active = case when p_decision = 'valide' then true else is_active end
  where id::text = p_user_id;

  if not found then
    return jsonb_build_object('ok', false, 'message', 'Utilisateur introuvable');
  end if;

  -- Notification au livreur (ignorée si la table a un autre format)
  if p_decision = 'valide' then
    v_titre := 'Compte livreur validé ✅';
    v_corps := 'Vos documents ont été vérifiés. Vous pouvez accepter des courses.';
  else
    v_titre := 'Documents refusés';
    v_corps := 'Motif : ' || trim(p_motif) || '. Corrigez-les dans « Mes documents ».';
  end if;
  begin
    insert into notifications (user_id, titre, corps) values (p_user_id::uuid, v_titre, v_corps);
  exception when others then null;
  end;

  return jsonb_build_object('ok', true, 'statut', p_decision);
end $$;

revoke all on function public.decider_dossier_livreur(text, text, text) from public, anon;
grant execute on function public.decider_dossier_livreur(text, text, text) to authenticated;

-- ── 7. Pas de course pour un livreur non validé ─────────────────────────
create or replace function public._gd_livreur_doit_etre_valide()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if new.livreur_id is not null
     and new.livreur_id::text = auth.uid()::text
     and new.statut in ('en_cours', 'accepte')
     and old.statut is distinct from new.statut
     and not exists (
       select 1 from profiles
       where id::text = auth.uid()::text and statut_validation = 'valide')
  then
    raise exception 'Votre compte livreur est en attente de validation par GoDeliver.'
      using errcode = '42501';
  end if;
  return new;
end $$;

drop trigger if exists gd_livreur_valide on public.livraisons;
create trigger gd_livreur_valide
  before update on public.livraisons
  for each row execute function public._gd_livreur_doit_etre_valide();
