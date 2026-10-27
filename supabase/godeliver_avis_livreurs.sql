-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Notation des livreurs sécurisée (rejouable)
--
--  L'acheteur note le livreur (1 à 5 étoiles + commentaire) APRÈS une
--  livraison terminée. Tout est vérifié par le serveur (fonction
--  noter_livreur) :
--    • la commande appartient bien à l'acheteur connecté ;
--    • elle est terminée (termine / livre) ;
--    • le livreur noté est celui de la commande (pris dans la commande,
--      jamais envoyé par l'application) ;
--    • note entière de 1 à 5, commentaire de 200 caractères maximum ;
--    • un seul avis par commande (impossible d'écraser celui d'un autre).
--  La note moyenne du livreur (profiles.note_moyenne) est recalculée par
--  le serveur : l'application ne peut plus l'écrire elle-même.
-- ════════════════════════════════════════════════════════════════════════

alter table public.profiles add column if not exists note_moyenne numeric;
alter table public.profiles add column if not exists nb_avis integer;

-- Un seul avis par commande (on garde le plus ancien s'il y a des doublons)
delete from public.avis_livreurs a
using public.avis_livreurs b
where a.commande_id = b.commande_id
  and (a.created_at, a.id::text) > (b.created_at, b.id::text);

create unique index if not exists avis_livreurs_commande_unique
  on public.avis_livreurs (commande_id);

-- ── Droits : lecture seulement, l'écriture passe par noter_livreur ──────
alter table public.avis_livreurs enable row level security;

do $$
declare p record;
begin
  for p in select policyname from pg_policies
           where schemaname = 'public' and tablename = 'avis_livreurs' loop
    execute format('drop policy %I on public.avis_livreurs', p.policyname);
  end loop;
end $$;

-- L'acheteur voit ses avis, le livreur voit ceux qu'il a reçus
create policy avis_lecture_concernes on public.avis_livreurs
  for select to authenticated
  using (acheteur_id = auth.uid() or livreur_id = auth.uid());

-- L'administration voit tout
create or replace function public._gd_est_admin()
returns boolean language plpgsql stable security definer set search_path = public as $$
begin
  if to_regclass('public.admins') is null then
    return false;
  end if;
  return exists (select 1 from public.admins where id = auth.uid());
end $$;
revoke all on function public._gd_est_admin() from public, anon;
grant execute on function public._gd_est_admin() to authenticated;

create policy avis_lecture_admin on public.avis_livreurs
  for select to authenticated
  using (public._gd_est_admin());

revoke insert, update, delete on public.avis_livreurs from anon, authenticated;
grant select on public.avis_livreurs to authenticated;

-- ── Recalcul de la note moyenne d'un livreur ────────────────────────────
create or replace function public._gd_recalculer_note(p_livreur_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform set_config('godeliver.rpc', 'on', true);
  update profiles p set
    note_moyenne = s.moyenne,
    nb_avis      = s.nb
  from (select round(avg(note)::numeric, 2) as moyenne, count(*)::int as nb
        from avis_livreurs where livreur_id = p_livreur_id) s
  where p.id = p_livreur_id;
end $$;

revoke all on function public._gd_recalculer_note(uuid) from public, anon, authenticated;

-- ── Noter le livreur d'une commande (acheteur) ──────────────────────────
create or replace function public.noter_livreur(
  p_commande_id text, p_note int, p_commentaire text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  l record;
  v_com text := nullif(left(trim(coalesce(p_commentaire, '')), 200), '');
begin
  if auth.uid() is null then
    return jsonb_build_object('ok', false, 'erreur', 'non_connecte', 'message', 'Connectez-vous pour noter');
  end if;
  if p_note is null or p_note < 1 or p_note > 5 then
    return jsonb_build_object('ok', false, 'erreur', 'note_invalide', 'message', 'La note doit être entre 1 et 5 étoiles');
  end if;

  select * into l from livraisons where id::text = p_commande_id;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Commande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette commande ne vous appartient pas');
  end if;
  if l.statut not in ('termine', 'livre') then
    return jsonb_build_object('ok', false, 'erreur', 'pas_termine',
      'message', 'Vous pourrez noter le livreur une fois la commande livrée');
  end if;
  if l.livreur_id is null then
    return jsonb_build_object('ok', false, 'erreur', 'sans_livreur', 'message', 'Aucun livreur pour cette commande');
  end if;
  if exists (select 1 from avis_livreurs where commande_id = l.id::text) then
    return jsonb_build_object('ok', false, 'erreur', 'deja_note', 'message', 'Vous avez déjà noté cette livraison');
  end if;

  insert into avis_livreurs (commande_id, livreur_id, acheteur_id, note, commentaire, created_at)
  values (l.id::text, l.livreur_id::text::uuid, auth.uid(), p_note, v_com, now());

  perform _gd_recalculer_note(l.livreur_id::text::uuid);

  return jsonb_build_object('ok', true, 'message', 'Merci pour votre évaluation !');
exception
  when unique_violation then
    return jsonb_build_object('ok', false, 'erreur', 'deja_note', 'message', 'Vous avez déjà noté cette livraison');
end $$;

revoke all on function public.noter_livreur(text, int, text) from public, anon;
grant execute on function public.noter_livreur(text, int, text) to authenticated;

-- Remet à jour les moyennes à partir des avis déjà enregistrés
do $$
declare r record;
begin
  for r in select distinct livreur_id from public.avis_livreurs where livreur_id is not null loop
    perform public._gd_recalculer_note(r.livreur_id);
  end loop;
end $$;
