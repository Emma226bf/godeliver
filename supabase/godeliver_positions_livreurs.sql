-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Position des livreurs en temps réel (rejouable)
--
--  • Le livreur EN LIGNE envoie sa position GPS (≈ toutes les 10 s).
--  • Chaque livreur n'écrit QUE sa propre ligne, et seulement s'il est
--    validé par l'administration.
--  • Les clients ne voient que les livreurs en ligne dont la position a
--    moins de 2 minutes (un livreur hors service n'est jamais localisé).
--  • L'heure de mise à jour est fixée par le serveur (non falsifiable).
-- ════════════════════════════════════════════════════════════════════════

create table if not exists public.positions_livreurs (
  livreur_id  uuid primary key references auth.users(id) on delete cascade,
  latitude    double precision not null,
  longitude   double precision not null,
  precision_m real,
  cap         real,
  vitesse     real,
  en_ligne    boolean not null default true,
  occupe      boolean not null default false,
  maj_le      timestamptz not null default now()
);

alter table public.positions_livreurs enable row level security;

-- Heure serveur + coordonnées plausibles
create or replace function public._gd_position_livreur()
returns trigger language plpgsql as $$
begin
  if new.latitude  not between -90  and 90
     or new.longitude not between -180 and 180 then
    raise exception 'Coordonnées invalides';
  end if;
  new.maj_le := now();
  return new;
end $$;

drop trigger if exists gd_position_livreur on public.positions_livreurs;
create trigger gd_position_livreur
  before insert or update on public.positions_livreurs
  for each row execute function public._gd_position_livreur();

-- Politiques
drop policy if exists pos_lecture  on public.positions_livreurs;
drop policy if exists pos_ajout    on public.positions_livreurs;
drop policy if exists pos_maj      on public.positions_livreurs;
drop policy if exists pos_suppr    on public.positions_livreurs;

create policy pos_lecture on public.positions_livreurs
  for select to authenticated
  using (
    livreur_id = auth.uid()
    or (en_ligne and maj_le > now() - interval '2 minutes')
  );

create policy pos_ajout on public.positions_livreurs
  for insert to authenticated
  with check (
    livreur_id = auth.uid()
    and exists (select 1 from public.profiles p
                where p.id = auth.uid()
                  and p.role = 'livreur'
                  and p.statut_validation = 'valide')
  );

create policy pos_maj on public.positions_livreurs
  for update to authenticated
  using (livreur_id = auth.uid())
  with check (
    livreur_id = auth.uid()
    and exists (select 1 from public.profiles p
                where p.id = auth.uid()
                  and p.role = 'livreur'
                  and p.statut_validation = 'valide')
  );

create policy pos_suppr on public.positions_livreurs
  for delete to authenticated
  using (livreur_id = auth.uid());

revoke all on public.positions_livreurs from anon;
grant select, insert, update, delete on public.positions_livreurs to authenticated;

-- Temps réel (Supabase Realtime)
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime'
                       and schemaname = 'public'
                       and tablename = 'positions_livreurs') then
    execute 'alter publication supabase_realtime add table public.positions_livreurs';
  end if;
end $$;
