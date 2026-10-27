-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Sécurité des rôles, des admins et des anciennes pièces
--  À exécuter APRÈS godeliver_verification_livreurs.sql (rejouable).
--
--  1. Table admins : n'importe quel compte pouvait potentiellement s'y
--     inscrire ou changer son niveau. Désormais :
--       - lecture : tout utilisateur connecté (le chat Support en a besoin) ;
--       - création / suppression / changement de niveau : super_admin seul ;
--       - un admin peut mettre à jour sa propre ligne (last_seen) mais pas
--         son niveau.
--  2. profiles.role : un utilisateur ne peut plus se donner le rôle
--     « admin » (ni à l'inscription, ni ensuite).
--  3. Stockage : l'admin peut déplacer les anciennes pièces du bucket
--     public « documents » vers le bucket privé « pieces_identite ».
-- ════════════════════════════════════════════════════════════════════════

-- ── 1. Admins ───────────────────────────────────────────────────────────
create or replace function public._gd_est_super_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from admins
    where id::text = auth.uid()::text and admin_level = 'super_admin'
  );
$$;
grant execute on function public._gd_est_super_admin() to authenticated;

alter table public.admins enable row level security;

-- On remplace TOUTES les règles existantes sur admins par les suivantes
do $$
declare r record;
begin
  for r in select policyname from pg_policies where schemaname = 'public' and tablename = 'admins' loop
    execute format('drop policy %I on public.admins', r.policyname);
  end loop;
end $$;

create policy "admins lecture" on public.admins
  for select to authenticated using (true);
create policy "admins creation super_admin" on public.admins
  for insert to authenticated with check (public._gd_est_super_admin());
create policy "admins suppression super_admin" on public.admins
  for delete to authenticated using (public._gd_est_super_admin());
create policy "admins maj soi-meme ou super_admin" on public.admins
  for update to authenticated
  using (id::text = auth.uid()::text or public._gd_est_super_admin());

-- Seul un super_admin change un niveau ou un identifiant
create or replace function public._gd_proteger_admins()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or public._gd_est_super_admin() then
    return new;
  end if;
  new.id := old.id;
  new.admin_level := old.admin_level;
  return new;
end $$;

drop trigger if exists gd_proteger_admins on public.admins;
create trigger gd_proteger_admins
  before update on public.admins
  for each row execute function public._gd_proteger_admins();

-- ── 2. Rôle dans profiles (même fonction que dans le script précédent,
--       complétée par le contrôle du rôle) ─────────────────────────────────
create or replace function public._gd_proteger_profil()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  -- Rôles qu'un utilisateur peut avoir sans intervention d'un admin
  v_roles constant text[] := array['acheteur', 'client', 'livreur', 'client_vendeur', 'vendeur'];
  v_claims jsonb := nullif(current_setting('request.jwt.claims', true), '')::jsonb;
begin
  -- Accès privilégiés : RPC GoDeliver, SQL Editor de Supabase, clé service_role, admin
  if coalesce(current_setting('godeliver.rpc', true), '') = 'on'
     or (session_user in ('postgres', 'supabase_admin')
         and coalesce(current_setting('role', true), 'none') in ('none', 'postgres', 'supabase_admin'))
     or coalesce(v_claims ->> 'role', current_setting('request.jwt.claim.role', true), '') = 'service_role'
     or public._gd_est_admin() then
    return new;
  end if;

  -- Rôle : jamais « admin » ou autre valeur inconnue, y compris à l'inscription
  -- (les métadonnées de l'inscription viennent de l'app, donc de l'utilisateur)
  if new.role is not null and not (new.role = any(v_roles)) then
    if tg_op = 'INSERT' then
      new.role := 'acheteur';
    else
      new.role := old.role;
    end if;
  end if;

  if tg_op = 'INSERT' then
    new.statut_validation := 'non_soumis';
    new.motif_refus := null;
    new.valide_le := null;
    new.valide_par := null;
    return new;
  end if;

  -- UPDATE par l'utilisateur lui-même : ces champs reviennent à leur valeur
  -- (silencieusement, pour ne pas casser les écrans qui envoient tout le profil)
  new.statut_validation := old.statut_validation;
  new.motif_refus       := old.motif_refus;
  new.soumis_le         := old.soumis_le;
  new.valide_le         := old.valide_le;
  new.valide_par        := old.valide_par;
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

-- ── 3. Migration des anciennes pièces par l'admin ───────────────────────
drop policy if exists "pieces_identite depot admin" on storage.objects;
drop policy if exists "pieces_identite maj admin"   on storage.objects;
drop policy if exists "documents lecture admin"     on storage.objects;
drop policy if exists "documents suppression admin" on storage.objects;

create policy "pieces_identite depot admin" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'pieces_identite' and public._gd_est_admin());
create policy "pieces_identite maj admin" on storage.objects
  for update to authenticated
  using (bucket_id = 'pieces_identite' and public._gd_est_admin());
create policy "documents lecture admin" on storage.objects
  for select to authenticated
  using (bucket_id = 'documents' and public._gd_est_admin());
create policy "documents suppression admin" on storage.objects
  for delete to authenticated
  using (bucket_id = 'documents' and public._gd_est_admin());

-- Pour voir ce qu'il reste à migrer :
--   select id, first_name, last_name, document_url, cnib_verso_url, selfie_url, permis_url
--   from profiles
--   where document_url like 'http%' or cnib_verso_url like 'http%'
--      or selfie_url like 'http%' or permis_url like 'http%';
