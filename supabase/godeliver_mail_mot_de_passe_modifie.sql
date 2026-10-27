-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — E-mail « Votre mot de passe a été modifié » (rejouable)
--
--  Dès que le mot de passe d'un compte change (mot de passe oublié OU
--  changement depuis le profil), Supabase envoie un e-mail d'alerte via
--  Brevo. Si ce n'était pas la personne, elle est prévenue tout de suite.
--
--  Remplace l'appel 'mot_de_passe_modifie' de l'Edge Function send-email
--  (qui ne doit pas être déployée : elle permettait d'envoyer des e-mails
--  à n'importe quelle adresse).
--
--  PRÉREQUIS : secret « brevo_api_key » déjà dans le coffre (vault).
--  Un échec d'envoi ne bloque JAMAIS le changement de mot de passe.
-- ════════════════════════════════════════════════════════════════════════

create extension if not exists pg_net;

create or replace function public._gd_mail_mot_de_passe_modifie()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_cle    text;
  v_prenom text;
  v_date   text;
  v_html   text;
begin
  -- Seulement un vrai changement, sur un compte déjà actif
  if new.encrypted_password is not distinct from old.encrypted_password
     or coalesce(old.encrypted_password, '') = ''
     or new.email_confirmed_at is null
     or coalesce(new.email, '') = '' then
    return new;
  end if;

  select decrypted_secret into v_cle
  from vault.decrypted_secrets
  where name = 'brevo_api_key'
  limit 1;
  if coalesce(v_cle, '') = '' then
    return new;
  end if;

  select p.first_name into v_prenom from public.profiles p where p.id = new.id;
  v_prenom := coalesce(nullif(trim(v_prenom), ''),
                       nullif(trim(new.raw_user_meta_data->>'first_name'), ''), '');
  v_date := to_char(now() at time zone 'Africa/Ouagadougou', 'DD/MM/YYYY à HH24:MI');

  v_html :=
    '<div style="margin:0;padding:24px 12px;background:#f4f8fd;font-family:Arial,Helvetica,sans-serif;">'
    || '<div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #e5edf7;">'
    || '<div style="background:linear-gradient(90deg,#2196F3,#00C48C);background-color:#2196F3;padding:20px 24px;">'
    || '<span style="color:#ffffff;font-size:22px;font-weight:bold;">GoDeliver</span></div>'
    || '<div style="padding:28px 24px;color:#1a1a2e;">'
    || '<h1 style="margin:0 0 12px;font-size:19px;">Mot de passe modifié 🔐</h1>'
    || '<p style="margin:0 0 14px;font-size:14px;line-height:1.5;color:#374151;">Bonjour'
    || case when v_prenom <> '' then ' ' || replace(replace(v_prenom, '<', '&lt;'), '>', '&gt;') else '' end || ',</p>'
    || '<p style="margin:0 0 18px;font-size:14px;line-height:1.5;color:#374151;">'
    || 'Le mot de passe de votre compte GoDeliver (<b>' || new.email || '</b>) a été modifié le <b>'
    || v_date || '</b>. Vous pouvez maintenant vous connecter avec votre nouveau mot de passe.</p>'
    || '<div style="padding:14px 16px;background:#fff3e0;border:1px solid #ffe0b2;border-radius:12px;margin:0 0 18px;">'
    || '<p style="margin:0;font-size:13px;line-height:1.5;color:#e65100;">⚠️ <b>Ce n''était pas vous ?</b> '
    || 'Utilisez tout de suite « Mot de passe oublié » dans l''application pour reprendre la main sur votre compte, '
    || 'puis répondez à cet e-mail pour nous prévenir.</p></div>'
    || '<p style="margin:0;font-size:12px;line-height:1.5;color:#6b7280;">'
    || 'Pour votre sécurité, GoDeliver ne vous demandera jamais votre mot de passe.</p>'
    || '</div>'
    || '<div style="padding:14px 24px;background:#f9fafb;font-size:11px;color:#9ca3af;text-align:center;">'
    || 'GoDeliver — La livraison rapide à portée de main · Ouagadougou, Burkina Faso</div>'
    || '</div></div>';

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
                 'subject', 'Votre mot de passe GoDeliver a été modifié',
                 'htmlContent', v_html)
  );
  return new;
exception when others then
  raise warning 'E-mail mot de passe modifié non envoyé (%): %', new.email, sqlerrm;
  return new;
end $$;

revoke all on function public._gd_mail_mot_de_passe_modifie() from public, anon, authenticated;

drop trigger if exists gd_mail_mot_de_passe_modifie on auth.users;
create trigger gd_mail_mot_de_passe_modifie
  after update of encrypted_password on auth.users
  for each row execute function public._gd_mail_mot_de_passe_modifie();
