-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — Correctif : validation du code de livraison (rejouable)
--
--  Erreur corrigée : « column "wallet_balance" does not exist ».
--  _gd_liberer_fonds créditait profiles.wallet_balance, colonne absente de
--  votre base : la validation du code de livraison échouait (« Erreur
--  réseau, réessayez »). Le gain du livreur et la part de la boutique sont
--  toujours enregistrés dans `transactions`, d'où l'application calcule le
--  solde.
-- ════════════════════════════════════════════════════════════════════════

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
      -- Le solde affiché est calculé à partir de `transactions`. La colonne
      -- profiles.wallet_balance n'existe pas dans toutes les bases : on ne la
      -- met à jour que si elle est présente (sinon la livraison échouait).
      if exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'profiles'
                   and column_name = 'wallet_balance') then
        perform set_config('godeliver.rpc', 'on', true);
        execute 'update public.profiles set wallet_balance = coalesce(wallet_balance, 0) + $1 where id::text = $2'
          using v_livreur, l.livreur_id::text;
      end if;
    end if;
  end if;

  perform set_config('godeliver.rpc', 'on', true);
  update livraisons set fonds_liberes = true, fonds_liberes_le = now() where id = l.id;
  return jsonb_build_object('ok', true, 'vendeur', v_vendeur, 'livreur', v_livreur);
end $$;

-- Personne ne l'appelle directement depuis l'app
revoke all on function public._gd_liberer_fonds(text) from public, anon, authenticated;
