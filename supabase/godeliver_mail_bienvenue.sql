-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — E-mail de bienvenue après confirmation du compte (rejouable)
--
--  Dès que l'adresse e-mail est confirmée (code saisi dans l'application),
--  Supabase envoie via Brevo : « Votre compte est créé, vous pouvez vous
--  connecter ». Le message s'adapte au rôle (acheteur, livreur, vendeur).
--
--  PRÉREQUIS (une seule fois) :
--   1. Brevo → SMTP et API → onglet « Clés API et MCP » → « Générer une
--      nouvelle clé API » (nom : Supabase bienvenue). Copier la clé (xkeysib-…).
--   2. Dans le SQL Editor, en remplaçant COLLER_LA_CLE_ICI :
--        select vault.create_secret('COLLER_LA_CLE_ICI', 'brevo_api_key',
--                                   'Clé API Brevo (e-mail de bienvenue)');
--   3. Exécuter ce script.
--
--  Sans clé dans le coffre (vault), le script ne fait rien : la création du
--  compte n'est JAMAIS bloquée par l'envoi de cet e-mail.
-- ════════════════════════════════════════════════════════════════════════

create extension if not exists pg_net;

create or replace function public._gd_mail_bienvenue()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_cle    text;
  v_prenom text;
  v_role   text;
  v_message text;
  v_html   text;
begin
  -- Seulement au moment où l'adresse devient confirmée
  if new.email_confirmed_at is null then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.email_confirmed_at is not null then
    return new;
  end if;

  select decrypted_secret into v_cle
  from vault.decrypted_secrets
  where name = 'brevo_api_key'
  limit 1;
  if v_cle is null or v_cle = '' then
    return new;
  end if;

  select p.first_name, p.role into v_prenom, v_role
  from public.profiles p
  where p.id = new.id;

  v_prenom := coalesce(nullif(trim(v_prenom), ''),
                       nullif(trim(new.raw_user_meta_data->>'first_name'), ''), '');
  v_role   := coalesce(nullif(v_role, ''), new.raw_user_meta_data->>'role', 'acheteur');

  v_message := case
    when v_role = 'livreur' then
      'Votre dossier (pièce d''identité et véhicule) est en cours de vérification par notre équipe. '
      || 'Vous pourrez accepter des courses dès qu''il sera validé : vous suivez l''avancement dans « Mes documents ».'
    when v_role in ('vendeur', 'client_vendeur') then
      'Votre boutique est prête : connectez-vous pour ajouter vos produits et recevoir vos premières commandes. '
      || 'Pensez à vérifier la position de votre boutique dans « Paramètres boutique ».'
    else
      'Vous pouvez dès maintenant vous connecter, commander dans les boutiques ou vous faire livrer un colis.'
  end;

  v_html :=
    '<div style="margin:0;padding:24px 12px;background:#f4f8fd;font-family:Arial,Helvetica,sans-serif;">'
    || '<div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #e5edf7;">'
    || '<div style="background:linear-gradient(90deg,#2196F3,#00C48C);background-color:#2196F3;padding:20px 24px;">'
    || '<span style="color:#ffffff;font-size:22px;font-weight:bold;">GoDeliver</span></div>'
    || '<div style="padding:28px 24px;color:#1a1a2e;">'
    || '<h1 style="margin:0 0 12px;font-size:19px;">Bienvenue' || case when v_prenom <> '' then ' ' || v_prenom else '' end || ' !</h1>'
    || '<p style="margin:0 0 14px;font-size:14px;line-height:1.5;color:#374151;">'
    || 'Votre compte GoDeliver a été <b>créé avec succès</b>. Vous pouvez maintenant vous connecter '
    || 'à l''application avec votre adresse e-mail et votre mot de passe.</p>'
    || '<p style="margin:0 0 20px;font-size:14px;line-height:1.5;color:#374151;">' || v_message || '</p>'
    || '<div style="padding:12px 14px;background:#f0f6ff;border:1px solid #cbdcf8;border-radius:12px;font-size:13px;color:#1a1a2e;">'
    || 'Identifiant de connexion : <b>' || new.email || '</b></div>'
    || '<p style="margin:20px 0 0;font-size:12px;line-height:1.5;color:#6b7280;">'
    || 'Vous n''êtes pas à l''origine de cette inscription ? Répondez à cet e-mail pour nous le signaler.</p>'
    || '</div>'
    || '<div style="padding:14px 24px;background:#f9fafb;font-size:11px;color:#9ca3af;text-align:center;">'
    || 'GoDeliver — La livraison rapide à portée de main · Ouagadougou, Burkina Faso</div>'
    || '</div></div>';

  -- Envoi asynchrone : ne ralentit pas et ne bloque jamais la confirmation
  perform net.http_post(
    url     := 'https://api.brevo.com/v3/smtp/email',
    headers := jsonb_build_object(
                 'api-key', v_cle,
                 'content-type', 'application/json',
                 'accept', 'application/json'),
    body    := jsonb_build_object(
                 'sender', jsonb_build_object('name', 'GoDeliver', 'email', 'godeliver.bf@gmail.com'),
                 'to', jsonb_build_array(jsonb_build_object(
                         'email', new.email,
                         'name', coalesce(nullif(v_prenom, ''), new.email))),
                 'subject', 'Bienvenue sur GoDeliver : votre compte est créé',
                 'htmlContent', v_html)
  );
  return new;
exception when others then
  raise warning 'E-mail de bienvenue non envoyé (%): %', new.email, sqlerrm;
  return new;
end $$;

revoke all on function public._gd_mail_bienvenue() from public, anon, authenticated;

drop trigger if exists gd_mail_bienvenue on auth.users;
create trigger gd_mail_bienvenue
  after insert or update of email_confirmed_at on auth.users
  for each row execute function public._gd_mail_bienvenue();
