-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Contrôle du code par la BOUTIQUE (vendeur)
--  À exécuter APRÈS godeliver_codes_marketplace.sql (rejouable).
--
--  Une seule fonction pour le vendeur, qui saisit le code qu'on lui présente :
--   • commande en RETRAIT (statut 'retrait_boutique') : l'acheteur présente
--     son code de retrait → la commande passe en 'termine' ;
--   • commande en LIVRAISON (livreur assigné, en cours) : le livreur présente
--     le code de collecte → la collecte est validée (code_collecte_verifie).
--  Seul le propriétaire de la boutique de la commande peut l'appeler.
--  5 essais maximum, comme pour les autres codes.
-- ════════════════════════════════════════════════════════════════════════

-- nom_boutique existe déjà chez vous (le checkout la remplit) ; ligne sans effet dans ce cas.
alter table public.livraisons add column if not exists nom_boutique text;

create or replace function public.verifier_code_boutique(p_livraison_id text, p_code text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  l record; c record;
  v_max constant int := 5;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Commande introuvable');
  end if;

  -- nom_boutique contient l'identifiant de la boutique (voir checkout)
  if not exists (
    select 1 from shops s
    where s.id::text = l.nom_boutique
      and s.owner_id::text = auth.uid()::text
  ) then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise',
      'message', 'Cette commande ne concerne pas votre boutique');
  end if;

  select * into c from livraison_codes where livraison_id = l.id for update;
  if not found or c.code_collecte is null then
    return jsonb_build_object('ok', false, 'erreur', 'sans_code',
      'message', 'Aucun code pour cette commande');
  end if;

  if l.statut = 'retrait_boutique' then
    null; -- retrait par l'acheteur
  elsif l.statut in ('en_cours', 'accepte') and l.livreur_id is not null then
    if coalesce(l.code_collecte_verifie, false) then
      return jsonb_build_object('ok', true, 'type', 'collecte', 'deja', true);
    end if;
  elsif l.statut in ('termine', 'livre') then
    return jsonb_build_object('ok', false, 'erreur', 'termine', 'message', 'Commande déjà remise');
  else
    return jsonb_build_object('ok', false, 'erreur', 'statut',
      'message', 'Aucun retrait ni collecte attendu pour cette commande');
  end if;

  if c.tentatives_collecte >= v_max then
    return jsonb_build_object('ok', false, 'erreur', 'bloque',
      'message', 'Trop d''essais incorrects. Contactez le support GoDeliver.');
  end if;

  if upper(trim(p_code)) <> upper(c.code_collecte) then
    update livraison_codes set tentatives_collecte = tentatives_collecte + 1 where livraison_id = l.id;
    return jsonb_build_object('ok', false, 'erreur', 'code_incorrect',
      'message', format('Code incorrect. %s essai(s) restant(s).', v_max - c.tentatives_collecte - 1));
  end if;

  perform set_config('godeliver.rpc', 'on', true);

  if l.statut = 'retrait_boutique' then
    update livraisons set
      statut = 'termine',
      code_collecte_verifie = true,
      date_collecte = now(),
      date_livraison = now()
    where id = l.id;
    return jsonb_build_object('ok', true, 'type', 'retrait');
  end if;

  update livraisons set code_collecte_verifie = true, date_collecte = now() where id = l.id;
  return jsonb_build_object('ok', true, 'type', 'collecte');
end $$;

revoke all on function public.verifier_code_boutique(text, text) from public, anon;
grant execute on function public.verifier_code_boutique(text, text) to authenticated;
