-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Sécurisation des codes et du flow des demandes de service
--  À exécuter UNE FOIS dans Supabase > SQL Editor (le script est rejouable).
--
--  1. Les codes (collecte, livraison, réception) quittent `livraisons`
--     → table `livraison_codes`, lisible UNIQUEMENT par l'acheteur.
--  2. Paiement, collecte, livraison, annulation passent par des fonctions
--     SECURITY DEFINER qui vérifient QUI appelle et DANS QUEL ÉTAT.
--  3. Un trigger empêche de modifier directement les colonnes sensibles
--     (paiement_statut, code_collecte_verifie, statut terminé...).
--  4. Le délai de 10 min est vérifié côté serveur, et date_acceptation
--     est horodatée par le serveur (non falsifiable par le livreur).
--  5. 5 essais maximum par code (anti force brute).
-- ════════════════════════════════════════════════════════════════════════

create extension if not exists pgcrypto;

-- ── 0. Colonnes du flow (au cas où la migration précédente n'a pas été lancée)
alter table public.livraisons
  add column if not exists paiement_statut       text,
  add column if not exists moyen_paiement        text,
  add column if not exists date_paiement         timestamptz,
  add column if not exists date_acceptation      timestamptz,
  add column if not exists code_collecte_verifie boolean default false,
  add column if not exists date_collecte         timestamptz,
  add column if not exists date_livraison        timestamptz,
  add column if not exists numero_commande       text,
  add column if not exists code_collecte         text,
  add column if not exists code_confirmation     text,
  add column if not exists code_reception        text,
  add column if not exists note_refus            text;

-- ── 1. Table des codes (même type d'id que livraisons.id, détecté automatiquement)
do $$
declare t text;
begin
  select format_type(atttypid, atttypmod) into t
  from pg_attribute
  where attrelid = 'public.livraisons'::regclass and attname = 'id';

  execute format($f$
    create table if not exists public.livraison_codes (
      livraison_id         %s primary key references public.livraisons(id) on delete cascade,
      code_collecte        text,
      code_confirmation    text,
      code_reception       text,
      tentatives_collecte  int not null default 0,
      tentatives_livraison int not null default 0,
      created_at           timestamptz not null default now()
    )$f$, t);
end $$;

alter table public.livraison_codes enable row level security;
revoke all on public.livraison_codes from anon, authenticated;
grant select on public.livraison_codes to authenticated;

drop policy if exists "acheteur lit ses codes" on public.livraison_codes;
create policy "acheteur lit ses codes" on public.livraison_codes
  for select to authenticated
  using (exists (
    select 1 from public.livraisons l
    where l.id = livraison_codes.livraison_id
      and l.acheteur_id::text = auth.uid()::text
  ));
-- Aucune policy insert/update/delete : seules les fonctions ci-dessous écrivent.

-- ── 2. Déplacer les codes des demandes de service déjà créées
insert into public.livraison_codes (livraison_id, code_collecte, code_confirmation, code_reception)
select id, code_collecte, code_confirmation, code_reception
from public.livraisons
where paiement_statut is not null
  and (code_collecte is not null or code_confirmation is not null)
on conflict (livraison_id) do nothing;

update public.livraisons
set code_collecte = null, code_confirmation = null, code_reception = null
where paiement_statut is not null
  and (code_collecte is not null or code_confirmation is not null or code_reception is not null);

-- ── 3. Générateurs de codes (aléatoire cryptographique)
create or replace function public._gd_code_alpha(n int)
returns text language plpgsql volatile set search_path = public, extensions as $$
declare
  chars constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; -- 32 car., sans 0/O/1/I
  b bytea := gen_random_bytes(n);
  r text := '';
begin
  for i in 0..n-1 loop
    r := r || substr(chars, (get_byte(b, i) % 32) + 1, 1);
  end loop;
  return r;
end $$;

create or replace function public._gd_code_num7()
returns text language plpgsql volatile set search_path = public, extensions as $$
declare b bytea := gen_random_bytes(4);
begin
  -- Parenthèses obligatoires : en SQL, << et | ont la même priorité
  return (1000000 + (( (get_byte(b,0)::bigint << 24)
                     | (get_byte(b,1)::bigint << 16)
                     | (get_byte(b,2)::bigint << 8)
                     |  get_byte(b,3)::bigint ) % 9000000))::text;
end $$;

revoke all on function public._gd_code_alpha(int) from public, anon, authenticated;
revoke all on function public._gd_code_num7()     from public, anon, authenticated;

-- ── 4. Trigger de protection des colonnes sensibles
create or replace function public._gd_proteger_livraison()
returns trigger language plpgsql as $$
begin
  -- Les fonctions GoDeliver (ci-dessous) lèvent ce drapeau pour leur transaction
  if coalesce(current_setting('godeliver.rpc', true), '') = 'on' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    -- Une demande ne peut pas naître payée ou collectée
    if new.paiement_statut is not null then new.paiement_statut := 'en_attente'; end if;
    new.code_collecte_verifie := false;
    new.date_paiement   := null;
    new.date_collecte   := null;
    new.date_acceptation := null;
    if new.paiement_statut is not null then
      new.code_collecte := null; new.code_confirmation := null; new.code_reception := null;
      new.numero_commande := null;
    end if;
    return new;
  end if;

  -- UPDATE : date_acceptation horodatée par le serveur uniquement
  if old.statut = 'en_attente' and new.statut in ('en_cours', 'accepte') then
    new.date_acceptation := now();
  else
    new.date_acceptation := old.date_acceptation;
  end if;

  -- Demandes de service (paiement_statut renseigné) : colonnes verrouillées
  if old.paiement_statut is not null then
    if new.paiement_statut       is distinct from old.paiement_statut
    or new.moyen_paiement        is distinct from old.moyen_paiement
    or new.date_paiement         is distinct from old.date_paiement
    or new.numero_commande       is distinct from old.numero_commande
    or new.code_collecte_verifie is distinct from old.code_collecte_verifie
    or new.date_collecte         is distinct from old.date_collecte
    or new.code_collecte         is distinct from old.code_collecte
    or new.code_confirmation     is distinct from old.code_confirmation
    or new.code_reception        is distinct from old.code_reception
    or (new.statut is distinct from old.statut and new.statut in ('termine', 'livre'))
    or (new.montant is distinct from old.montant and old.statut <> 'en_attente')
    then
      raise exception 'Modification non autorisée : utilisez les fonctions GoDeliver'
        using errcode = '42501';
    end if;
  end if;

  return new;
end $$;

drop trigger if exists gd_proteger_livraison on public.livraisons;
create trigger gd_proteger_livraison
  before insert or update on public.livraisons
  for each row execute function public._gd_proteger_livraison();

-- ── 5. Paiement (acheteur) : vérifie le délai, génère les codes, marque payé
create or replace function public.confirmer_paiement_demande(p_livraison_id text, p_moyen text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare
  l record;
  v_num text; v_col text; v_conf text; v_rec text;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Demande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette demande ne vous appartient pas');
  end if;
  if l.paiement_statut = 'paye' then
    return jsonb_build_object('ok', false, 'erreur', 'deja_paye', 'message', 'Cette demande est déjà payée');
  end if;
  if l.statut = 'annule' then
    return jsonb_build_object('ok', false, 'erreur', 'annule', 'message', 'Cette demande a été annulée');
  end if;
  if l.statut not in ('en_cours', 'accepte') or l.livreur_id is null then
    return jsonb_build_object('ok', false, 'erreur', 'pas_accepte', 'message', 'L''acteur n''a pas encore accepté la demande');
  end if;
  if p_moyen not in ('orange_money', 'moov_money', 'telecel_money', 'wave',
                     'sank_money', 'coris_money', 'carte_bancaire') then
    return jsonb_build_object('ok', false, 'erreur', 'moyen_invalide', 'message', 'Moyen de paiement invalide');
  end if;

  perform set_config('godeliver.rpc', 'on', true);

  -- Délai de 10 min vérifié côté serveur
  if l.date_acceptation is not null and now() > l.date_acceptation + interval '10 minutes' then
    update livraisons set statut = 'annule', note_refus = 'Délai de paiement dépassé' where id = l.id;
    return jsonb_build_object('ok', false, 'erreur', 'delai_depasse',
                              'message', 'Délai de paiement dépassé : la demande a été annulée');
  end if;

  v_num  := 'GD-' || _gd_code_num7();
  v_col  := _gd_code_alpha(7);
  v_conf := _gd_code_num7();
  v_rec  := _gd_code_alpha(7);

  insert into livraison_codes (livraison_id, code_collecte, code_confirmation, code_reception)
  values (l.id, v_col, v_conf, v_rec)
  on conflict (livraison_id) do update
    set code_collecte = excluded.code_collecte,
        code_confirmation = excluded.code_confirmation,
        code_reception = excluded.code_reception,
        tentatives_collecte = 0, tentatives_livraison = 0;

  update livraisons set
    paiement_statut = 'paye',
    moyen_paiement  = p_moyen,
    date_paiement   = now(),
    numero_commande = v_num,
    code_collecte = null, code_confirmation = null, code_reception = null
  where id = l.id;

  return jsonb_build_object('ok', true, 'numero_commande', v_num,
                            'code_collecte', v_col, 'code_livraison', v_conf);
end $$;

-- ── 6. Annulation par l'acheteur (seulement tant que ce n'est pas payé)
create or replace function public.annuler_demande_non_payee(p_livraison_id text, p_motif text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare l record;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'message', 'Demande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'message', 'Cette demande ne vous appartient pas');
  end if;
  if l.paiement_statut is distinct from 'en_attente' or l.statut in ('annule', 'termine', 'livre') then
    return jsonb_build_object('ok', false, 'message', 'Cette demande ne peut plus être annulée');
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons
  set statut = 'annule', note_refus = coalesce(p_motif, 'Annulée par le client')
  where id = l.id;
  return jsonb_build_object('ok', true);
end $$;

-- ── 7. Vérification du code de collecte (livreur, au point B)
create or replace function public.verifier_code_collecte(p_livraison_id text, p_code text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  l record; c record;
  v_max constant int := 5;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Mission introuvable');
  end if;
  if l.livreur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette mission ne vous est pas assignée');
  end if;
  if l.statut not in ('en_cours', 'accepte') then
    return jsonb_build_object('ok', false, 'erreur', 'statut', 'message', 'Cette mission n''est plus active');
  end if;
  -- paiement_statut NULL = ancienne commande marketplace, considérée payée
  if coalesce(l.paiement_statut, 'paye') <> 'paye' then
    return jsonb_build_object('ok', false, 'erreur', 'non_paye', 'message', 'Le client n''a pas encore payé');
  end if;
  if l.code_collecte_verifie then
    return jsonb_build_object('ok', true);
  end if;

  select * into c from livraison_codes where livraison_id = l.id for update;
  if not found then
    -- Ancienne commande : codes encore dans livraisons → on les recopie
    insert into livraison_codes (livraison_id, code_collecte, code_confirmation, code_reception)
    values (l.id, l.code_collecte, l.code_confirmation, l.code_reception)
    returning * into c;
  end if;

  if c.tentatives_collecte >= v_max then
    return jsonb_build_object('ok', false, 'erreur', 'bloque',
      'message', 'Trop d''essais incorrects. Contactez le support GoDeliver.');
  end if;

  if c.code_collecte is null or upper(trim(p_code)) <> upper(c.code_collecte) then
    update livraison_codes set tentatives_collecte = tentatives_collecte + 1 where livraison_id = l.id;
    return jsonb_build_object('ok', false, 'erreur', 'code_incorrect',
      'message', format('Code incorrect. %s essai(s) restant(s).', v_max - c.tentatives_collecte - 1));
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons set code_collecte_verifie = true, date_collecte = now() where id = l.id;
  return jsonb_build_object('ok', true);
end $$;

-- ── 8. Vérification du code de livraison (livreur, au point A)
create or replace function public.verifier_code_livraison(p_livraison_id text, p_code text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  l record; c record;
  v_max constant int := 5;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Mission introuvable');
  end if;
  if l.livreur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette mission ne vous est pas assignée');
  end if;
  if l.statut in ('termine', 'livre') then
    return jsonb_build_object('ok', true, 'deja_termine', true);
  end if;
  if l.statut not in ('en_cours', 'accepte') then
    return jsonb_build_object('ok', false, 'erreur', 'statut', 'message', 'Cette mission n''est plus active');
  end if;
  if l.paiement_statut is not null and not coalesce(l.code_collecte_verifie, false) then
    return jsonb_build_object('ok', false, 'erreur', 'collecte', 'message', 'Validez d''abord la collecte du colis');
  end if;

  select * into c from livraison_codes where livraison_id = l.id for update;
  if not found then
    insert into livraison_codes (livraison_id, code_collecte, code_confirmation, code_reception)
    values (l.id, l.code_collecte, l.code_confirmation, l.code_reception)
    returning * into c;
  end if;

  if c.tentatives_livraison >= v_max then
    return jsonb_build_object('ok', false, 'erreur', 'bloque',
      'message', 'Trop d''essais incorrects. Contactez le support GoDeliver.');
  end if;

  if c.code_confirmation is null or trim(p_code) <> c.code_confirmation then
    update livraison_codes set tentatives_livraison = tentatives_livraison + 1 where livraison_id = l.id;
    return jsonb_build_object('ok', false, 'erreur', 'code_incorrect',
      'message', format('Code incorrect. %s essai(s) restant(s).', v_max - c.tentatives_livraison - 1));
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons set statut = 'termine', date_livraison = now() where id = l.id;
  return jsonb_build_object('ok', true);
end $$;

-- ── 9. Droits d'exécution : utilisateurs connectés uniquement
revoke all on function public.confirmer_paiement_demande(text, text)  from public, anon;
revoke all on function public.annuler_demande_non_payee(text, text)   from public, anon;
revoke all on function public.verifier_code_collecte(text, text)      from public, anon;
revoke all on function public.verifier_code_livraison(text, text)     from public, anon;
grant execute on function public.confirmer_paiement_demande(text, text) to authenticated;
grant execute on function public.annuler_demande_non_payee(text, text)  to authenticated;
grant execute on function public.verifier_code_collecte(text, text)     to authenticated;
grant execute on function public.verifier_code_livraison(text, text)    to authenticated;

-- ── 10. (OPTIONNEL) Annulation automatique côté serveur toutes les minutes,
--        même si l'app du client est fermée. Nécessite l'extension pg_cron
--        (Database > Extensions > pg_cron). Décommentez pour l'activer.
--
-- select cron.schedule('gd-annuler-non-payees', '* * * * *', $cron$
--   select set_config('godeliver.rpc', 'on', true);
--   update public.livraisons
--   set statut = 'annule', note_refus = 'Délai de paiement dépassé'
--   where paiement_statut = 'en_attente'
--     and statut in ('en_cours', 'accepte')
--     and date_acceptation < now() - interval '10 minutes';
-- $cron$);
