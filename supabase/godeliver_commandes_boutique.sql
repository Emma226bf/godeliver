-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Achats en boutique livrés : même procédure que « Me faire
--  livrer un colis », avec argent bloqué jusqu'à la livraison.
--  À exécuter APRÈS les scripts précédents (rejouable).
--
--  Procédure (commande marketplace AVEC livreur) :
--   1. L'acheteur passe commande et choisit un livreur → rien n'est payé.
--   2. Le livreur accepte → l'acheteur a 10 min pour payer.
--      Si le livreur refuse ou si le délai passe → l'acheteur choisit un
--      autre livreur, sans refaire sa commande (changer_livreur_commande).
--   3. Paiement → codes générés, stock décrémenté. L'argent reste chez
--      GoDeliver (« bloqué »).
--   4. La boutique remet le colis au livreur (code de collecte contrôlé
--      par la boutique : verifier_code_boutique).
--   5. Le livreur saisit le code de livraison de l'acheteur
--      → l'argent est versé à la boutique (97 %) et au livreur.
--
--  Retrait en boutique : inchangé (paiement immédiat) ; le vendeur est payé
--  quand il contrôle le code de retrait.
-- ════════════════════════════════════════════════════════════════════════

alter table public.livraisons add column if not exists fonds_liberes    boolean default false;
alter table public.livraisons add column if not exists fonds_liberes_le timestamptz;
alter table public.livraisons add column if not exists livreur_nom      text;
alter table public.livraisons add column if not exists frais_livraison  numeric;
alter table public.livraisons add column if not exists montant_total    numeric;
alter table public.livraisons add column if not exists articles         jsonb;

-- ── 1. Versement des fonds (appelé UNIQUEMENT par les fonctions serveur) ──
--    Idempotent : une commande ne peut être payée qu'une fois.
--    Écritures dans `transactions` au même format que l'app
--    (« Vente (Commande #id) », « Gain (Livraison #id) »), pour que l'ancien
--    code ne crédite pas une deuxième fois.
create or replace function public._gd_liberer_fonds(p_livraison_id text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  l record;
  v_owner text;
  v_total numeric;
  v_frais numeric;
  v_vendeur numeric := 0;
  v_livreur numeric := 0;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found or coalesce(l.fonds_liberes, false) then
    return jsonb_build_object('ok', true, 'deja', true);
  end if;

  v_total := coalesce(l.montant_total, l.montant, 0);
  v_frais := coalesce(l.frais_livraison, 0);

  -- Boutique : 97 % du prix des articles (frais de livraison exclus)
  if l.nom_boutique is not null then
    select owner_id::text into v_owner from shops where id::text = l.nom_boutique;
    v_vendeur := round(greatest(v_total - v_frais, 0) * 0.97);
    if v_owner is not null and v_vendeur > 0
       and not exists (select 1 from transactions
                       where user_id::text = v_owner
                         and description like '%Commande #' || l.id::text || '%') then
      insert into transactions (user_id, amount, type, status, payment_method, description, executed_at)
      values (v_owner::uuid, v_vendeur, 'depot', 'Approved', 'GoDeliver Balance',
              'Vente (Commande #' || l.id::text || ')', now());
    end if;
  end if;

  -- Livreur : les frais de livraison (commande) ou le montant (demande de service)
  if l.livreur_id is not null and l.statut <> 'retrait_boutique' then
    v_livreur := case when l.nom_boutique is not null then v_frais
                      else coalesce(l.frais_livraison, l.montant, 0) end;
    if v_livreur > 0
       and not exists (select 1 from transactions
                       where user_id::text = l.livreur_id::text
                         and description like '%Livraison #' || l.id::text || '%') then
      insert into transactions (user_id, amount, type, status, payment_method, description, executed_at)
      values (l.livreur_id::text::uuid, v_livreur, 'depot', 'Approved', 'GoDeliver Balance',
              'Gain (Livraison #' || l.id::text || ')', now());
      perform set_config('godeliver.rpc', 'on', true);
      update profiles set wallet_balance = coalesce(wallet_balance, 0) + v_livreur
      where id::text = l.livreur_id::text;
    end if;
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons set fonds_liberes = true, fonds_liberes_le = now() where id = l.id;
  return jsonb_build_object('ok', true, 'vendeur', v_vendeur, 'livreur', v_livreur);
end $$;

-- Personne ne l'appelle directement depuis l'app
revoke all on function public._gd_liberer_fonds(text) from public, anon, authenticated;

-- ── 2. Paiement (acheteur) — demandes de service ET commandes boutique ───
create or replace function public.confirmer_paiement_demande(p_livraison_id text, p_moyen text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare
  l record;
  a jsonb;
  v_num text; v_col text; v_conf text; v_rec text;
  v_marketplace boolean;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'erreur', 'introuvable', 'message', 'Commande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'erreur', 'non_autorise', 'message', 'Cette commande ne vous appartient pas');
  end if;
  if l.paiement_statut = 'paye' then
    return jsonb_build_object('ok', false, 'erreur', 'deja_paye', 'message', 'Cette commande est déjà payée');
  end if;
  if l.statut in ('annule', 'refuse', 'refusee') then
    return jsonb_build_object('ok', false, 'erreur', 'annule',
      'message', 'Ce livreur n''est plus disponible : choisissez-en un autre');
  end if;
  if l.statut not in ('en_cours', 'accepte') or l.livreur_id is null then
    return jsonb_build_object('ok', false, 'erreur', 'pas_accepte', 'message', 'Le livreur n''a pas encore accepté');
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
      'message', 'Délai de paiement dépassé : choisissez à nouveau un livreur');
  end if;

  v_marketplace := l.nom_boutique is not null;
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
    -- Commande boutique : le livreur présente le code de collecte à la
    -- boutique (il doit donc le voir). Demande de service : l'expéditeur
    -- le reçoit de l'acheteur, il reste secret.
    code_collecte   = case when v_marketplace then v_col end,
    code_pin        = case when v_marketplace then v_col end,
    code_confirmation = null,
    code_reception  = null
  where id = l.id;

  -- Stock : décrémenté au paiement (pas à la commande, qui peut échouer)
  if v_marketplace and jsonb_typeof(l.articles) = 'array' then
    for a in select * from jsonb_array_elements(l.articles) loop
      if coalesce(a->>'product_id', a->>'productId') is not null then
        update products
        set stock = greatest(coalesce(stock, 0) - coalesce((a->>'quantity')::int, 1), 0)
        where id::text = coalesce(a->>'product_id', a->>'productId');
      end if;
    end loop;
  end if;

  return jsonb_build_object('ok', true, 'numero_commande', v_num,
                            'code_collecte', v_col, 'code_livraison', v_conf);
end $$;

-- ── 3. Changer de livreur (acheteur, tant que ce n'est pas payé) ──────────
create or replace function public.changer_livreur_commande(
  p_livraison_id text, p_livreur_id text, p_livreur_nom text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare l record;
begin
  select * into l from livraisons where id::text = p_livraison_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'message', 'Commande introuvable');
  end if;
  if l.acheteur_id::text is distinct from auth.uid()::text then
    return jsonb_build_object('ok', false, 'message', 'Cette commande ne vous appartient pas');
  end if;
  if l.paiement_statut is distinct from 'en_attente' then
    return jsonb_build_object('ok', false, 'message', 'Commande déjà payée : le livreur ne peut plus changer');
  end if;
  -- Possible si le livreur a refusé, si le délai est passé, ou s'il n'a pas
  -- encore répondu. Pas pendant les 10 min où l'acheteur doit payer.
  if l.statut in ('en_cours', 'accepte')
     and l.date_acceptation is not null
     and now() <= l.date_acceptation + interval '10 minutes' then
    return jsonb_build_object('ok', false,
      'message', 'Ce livreur a accepté : payez dans le délai, ou attendez la fin du délai pour en changer');
  end if;
  if l.statut in ('termine', 'livre', 'retrait_boutique') then
    return jsonb_build_object('ok', false, 'message', 'Cette commande ne peut plus changer de livreur');
  end if;
  if p_livreur_id::text = coalesce(l.livreur_id::text, '') and l.statut in ('refuse', 'annule') then
    return jsonb_build_object('ok', false, 'message', 'Ce livreur n''est pas disponible : choisissez-en un autre');
  end if;
  if not exists (select 1 from profiles
                 where id::text = p_livreur_id
                   and role = 'livreur'
                   and coalesce(statut_validation, 'valide') = 'valide'
                   and coalesce(is_active, true)) then
    return jsonb_build_object('ok', false, 'message', 'Ce livreur n''est pas disponible');
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons set
    livreur_id = p_livreur_id::uuid,
    livreur_nom = coalesce(p_livreur_nom, livreur_nom),
    statut = 'en_attente',
    note_refus = null,
    date_acceptation = null
  where id = l.id;
  return jsonb_build_object('ok', true);
end $$;

revoke all on function public.changer_livreur_commande(text, text, text) from public, anon;
grant execute on function public.changer_livreur_commande(text, text, text) to authenticated;

-- ── 3 bis. Le livreur ne valide pas lui-même la collecte en boutique ─────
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
  -- Commande boutique : c'est la BOUTIQUE qui valide la remise du colis
  -- (verifier_code_boutique). Le livreur voit ce code : il ne peut pas
  -- se valider lui-même.
  if l.nom_boutique is not null and l.paiement_statut is not null then
    return jsonb_build_object('ok', false, 'erreur', 'boutique',
      'message', 'Présentez ce code à la boutique : c''est elle qui valide la remise du colis');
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

-- ── 4. Code de livraison → livraison terminée + versement des fonds ──────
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
  if coalesce(l.paiement_statut, 'paye') <> 'paye' then
    return jsonb_build_object('ok', false, 'erreur', 'non_paye', 'message', 'Le client n''a pas encore payé');
  end if;
  if l.paiement_statut is not null and not coalesce(l.code_collecte_verifie, false) then
    return jsonb_build_object('ok', false, 'erreur', 'collecte',
      'message', case when l.nom_boutique is not null
                      then 'La boutique doit d''abord valider la remise du colis'
                      else 'Validez d''abord la collecte du colis' end);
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
  perform public._gd_liberer_fonds(l.id::text);   -- l'argent est débloqué ICI
  return jsonb_build_object('ok', true);
end $$;

-- ── 5. Contrôle par la boutique : exige le paiement, verse au retrait ────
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
      'message', case when l.paiement_statut = 'en_attente'
                      then 'Le client n''a pas encore payé : ne remettez pas le colis'
                      else 'Aucun code pour cette commande' end);
  end if;

  if l.statut = 'retrait_boutique' then
    null; -- retrait par l'acheteur
  elsif l.statut in ('en_cours', 'accepte') and l.livreur_id is not null then
    if coalesce(l.paiement_statut, 'paye') <> 'paye' then
      return jsonb_build_object('ok', false, 'erreur', 'non_paye',
        'message', 'Le client n''a pas encore payé : ne remettez pas le colis');
    end if;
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
    perform public._gd_liberer_fonds(l.id::text);   -- vendeur payé au retrait
    return jsonb_build_object('ok', true, 'type', 'retrait');
  end if;

  update livraisons set code_collecte_verifie = true, date_collecte = now() where id = l.id;
  return jsonb_build_object('ok', true, 'type', 'collecte');
end $$;

revoke all on function public.verifier_code_boutique(text, text) from public, anon;
grant execute on function public.verifier_code_boutique(text, text) to authenticated;
revoke all on function public.verifier_code_livraison(text, text) from public, anon;
grant execute on function public.verifier_code_livraison(text, text) to authenticated;
revoke all on function public.confirmer_paiement_demande(text, text) from public, anon;
grant execute on function public.confirmer_paiement_demande(text, text) to authenticated;
revoke all on function public.verifier_code_collecte(text, text) from public, anon;
grant execute on function public.verifier_code_collecte(text, text) to authenticated;
