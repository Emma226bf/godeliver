-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Codes des commandes MARKETPLACE générés par le serveur
--  À exécuter APRÈS godeliver_securite_codes.sql (rejouable sans risque).
--
--  Avant : l'app de l'acheteur générait elle-même ses codes (Random) et les
--  écrivait dans `livraisons`, que le livreur lit. Le livreur validait la
--  livraison en comparant localement — il pouvait donc connaître le code.
--
--  Maintenant :
--   • code_collecte (7 car.)  → dans livraisons : le livreur le présente à
--                                la boutique (ou l'acheteur, en retrait).
--   • code de livraison (7 chiffres) → UNIQUEMENT dans livraison_codes,
--                                lisible par l'acheteur seul.
--   • codes_commande() crée les codes à la commande (ou les relit), et la
--     livraison se valide par verifier_code_livraison() (5 essais max).
--   • Une commande qui a des codes serveur ne peut plus être passée en
--     « livrée » directement depuis l'app.
-- ════════════════════════════════════════════════════════════════════════

alter table public.livraisons
  add column if not exists code_pin text;

-- ── 1. Trigger de protection (remplace la version précédente)
--    SECURITY DEFINER : il doit voir livraison_codes même quand c'est le
--    livreur qui modifie la ligne (la table lui est invisible via RLS).
create or replace function public._gd_proteger_livraison()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_protege boolean;
begin
  if coalesce(current_setting('godeliver.rpc', true), '') = 'on' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    -- Les codes ne viennent JAMAIS de l'app : le serveur les génère.
    new.code_collecte := null;
    new.code_confirmation := null;
    new.code_reception := null;
    new.code_pin := null;
    new.code_collecte_verifie := false;
    new.date_paiement := null;
    new.date_collecte := null;
    new.date_acceptation := null;
    if new.paiement_statut is not null then
      new.paiement_statut := 'en_attente';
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

  -- Protégé : demande de service, ou commande qui a des codes serveur
  v_protege := old.paiement_statut is not null
    or exists (select 1 from livraison_codes c where c.livraison_id = old.id);

  if v_protege then
    if new.paiement_statut       is distinct from old.paiement_statut
    or new.moyen_paiement        is distinct from old.moyen_paiement
    or new.date_paiement         is distinct from old.date_paiement
    or new.numero_commande       is distinct from old.numero_commande
    or new.code_collecte_verifie is distinct from old.code_collecte_verifie
    or new.date_collecte         is distinct from old.date_collecte
    or new.code_collecte         is distinct from old.code_collecte
    or new.code_pin              is distinct from old.code_pin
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

-- ── 2. Codes d'une commande marketplace (acheteur uniquement)
--    Crée les codes au premier appel, les relit ensuite (idempotent).
--    Pour une demande de service : les codes n'existent qu'après paiement.
create or replace function public.codes_commande(p_livraison_id text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare
  l record; c record;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Commande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette commande ne vous appartient pas');
  end if;

  select * into c from livraison_codes where livraison_id = l.id;

  if l.paiement_statut is not null and not found then
    return jsonb_build_object('ok', false, 'erreur', 'non_paye',
      'message', 'Les codes seront disponibles après le paiement');
  end if;

  if not found then
    insert into livraison_codes (livraison_id, code_collecte, code_confirmation)
    values (l.id, _gd_code_alpha(7), _gd_code_num7())
    returning * into c;

    perform set_config('godeliver.rpc', 'on', true);
    update livraisons set
      numero_commande   = coalesce(nullif(numero_commande, ''), 'GD-' || _gd_code_num7()),
      code_collecte     = c.code_collecte,   -- présenté à la boutique
      code_pin          = c.code_collecte,   -- compatibilité anciens écrans
      code_confirmation = null,              -- le code de livraison ne vit plus ici
      code_reception    = null
    where id = l.id
    returning * into l;
  end if;

  return jsonb_build_object(
    'ok', true,
    'numero_commande', l.numero_commande,
    'code_collecte', c.code_collecte,
    'code_livraison', c.code_confirmation
  );
end $$;

revoke all on function public.codes_commande(text) from public, anon;
grant execute on function public.codes_commande(text) to authenticated;
