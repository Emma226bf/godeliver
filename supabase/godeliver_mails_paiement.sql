-- ════════════════════════════════════════════════════════════════════════
--  GoDeliver — E-mails de paiement + reçu PDF (rejouable)
--
--  Dès que l'acheteur a payé une commande ou une demande de livraison
--  (livraisons.paiement_statut passe à 'paye'), Supabase envoie via Brevo :
--
--   • à l'ACHETEUR : le détail du paiement + le reçu en PDF joint ;
--   • au VENDEUR (commande boutique) : produits, quantités, montant, sa part,
--     le livreur assigné (nom, téléphone, véhicule) et le nom de l'acheteur ;
--   • au LIVREUR : où récupérer, où livrer, destinataire, colis, son gain.
--
--  Aucun code (collecte / livraison) n'est envoyé par e-mail : ils restent
--  dans l'application.
--
--  PRÉREQUIS : la clé Brevo est déjà dans le coffre (secret « brevo_api_key »,
--  créé pour l'e-mail de bienvenue). Sans clé : rien n'est envoyé.
--  Un échec d'envoi ne bloque JAMAIS le paiement.
-- ════════════════════════════════════════════════════════════════════════

create extension if not exists pg_net;

-- ── Petits utilitaires ──────────────────────────────────────────────────
create or replace function public._gd_html(t text)
returns text language sql immutable as $$
  select replace(replace(replace(replace(coalesce(t, ''), '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '"', '&quot;')
$$;

-- 12500 → « 12 500 FCFA »
create or replace function public._gd_fcfa(n numeric)
returns text language sql immutable as $$
  select regexp_replace(round(coalesce(n, 0))::bigint::text, '(\d)(?=(\d{3})+$)', '\1 ', 'g') || ' FCFA'
$$;

create or replace function public._gd_libelle_moyen(m text)
returns text language sql immutable as $$
  select case m
    when 'orange_money'  then 'Orange Money'
    when 'moov_money'    then 'Moov Money'
    when 'telecel_money' then 'Telecel Money'
    when 'wave'          then 'Wave'
    when 'sank_money'    then 'Sank Money'
    when 'coris_money'   then 'Coris Money'
    when 'carte_bancaire' then 'Carte bancaire'
    else coalesce(nullif(m, ''), '—') end
$$;

-- Texte → octets Windows-1252 (encodage des polices PDF standard).
-- Les caractères impossibles (emoji…) deviennent « ? ».
create or replace function public._gd_win1252(t text)
returns bytea language plpgsql immutable as $$
declare
  r bytea := '';
  c text;
begin
  begin
    return convert_to(coalesce(t, ''), 'WIN1252');
  exception when others then
    null;
  end;
  foreach c in array regexp_split_to_array(coalesce(t, ''), '') loop
    begin
      r := r || convert_to(c, 'WIN1252');
    exception when others then
      r := r || '\x3f'::bytea;
    end;
  end loop;
  return r;
end $$;

-- Largeur d'un texte en Helvetica (points), pour aligner à droite / couper.
create or replace function public._gd_pdf_largeur(t text, taille numeric, gras boolean default false)
returns numeric language plpgsql immutable as $$
declare
  reg int[] := array[278,278,355,556,556,889,667,191,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,584,350,556,350,222,556,333,1000,556,556,333,1000,667,333,1000,350,611,350,350,222,222,333,333,350,556,1000,333,1000,500,333,944,350,500,667,278,333,556,556,556,556,260,556,333,737,370,556,584,333,737,333,400,584,333,333,333,556,537,278,333,333,365,556,834,834,834,611,667,667,667,667,667,667,1000,722,667,667,667,667,278,278,278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,667,611,556,556,556,556,556,556,889,500,556,556,556,556,278,278,278,278,556,556,556,556,556,556,556,584,611,556,556,556,556,500,556,500];
  bol int[] := array[278,333,474,556,556,889,722,238,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,584,350,556,350,278,556,500,1000,556,556,333,1000,667,333,1000,350,611,350,350,278,278,500,500,350,556,1000,333,1000,556,333,944,350,500,667,278,333,556,556,556,556,280,556,333,737,370,556,584,333,737,333,400,584,333,333,333,611,556,278,333,333,365,556,834,834,834,611,722,722,722,722,722,722,1000,722,667,667,667,667,278,278,278,278,722,722,778,778,778,778,778,584,778,722,722,722,722,667,667,611,556,556,556,556,556,556,889,556,556,556,556,556,278,278,278,278,611,611,611,611,611,611,611,584,611,611,611,611,611,556,611,556];
  b bytea := public._gd_win1252(t);
  s int := 0;
  o int;
begin
  for i in 0 .. octet_length(b) - 1 loop
    o := get_byte(b, i);
    if o >= 32 then
      s := s + case when gras then bol[o - 31] else reg[o - 31] end;
    else
      s := s + 556;
    end if;
  end loop;
  return s * taille / 1000.0;
end $$;

-- Coupe un texte trop long pour une largeur donnée (ajoute « … »).
create or replace function public._gd_pdf_couper(t text, taille numeric, gras boolean, largeur_max numeric)
returns text language plpgsql immutable as $$
declare
  r text := coalesce(t, '');
begin
  if public._gd_pdf_largeur(r, taille, gras) <= largeur_max then
    return r;
  end if;
  while length(r) > 1 and public._gd_pdf_largeur(r || '…', taille, gras) > largeur_max loop
    r := left(r, length(r) - 1);
  end loop;
  return rtrim(r) || '…';
end $$;

-- Instruction PDF « afficher un texte » (police F1 = normal, F2 = gras).
-- aligne : 'g' gauche, 'd' droite (x = bord droit), 'c' centré (x = centre)
create or replace function public._gd_pdf_texte(
  x numeric, y numeric, taille numeric, t text,
  gras boolean default false, couleur text default '0.10 0.10 0.18', aligne text default 'g')
returns text language plpgsql immutable as $$
declare
  w numeric;
  px numeric := x;
  s text := coalesce(t, '');
begin
  if aligne in ('d', 'c') then
    w := public._gd_pdf_largeur(s, taille, gras);
    px := case aligne when 'd' then x - w else x - w / 2 end;
  end if;
  s := replace(replace(replace(s, '\', '\\'), '(', '\('), ')', '\)');
  s := regexp_replace(s, '[\r\n\t]+', ' ', 'g');
  return format(E'BT /%s %s Tf %s rg %s %s Td (%s) Tj ET\n',
                case when gras then 'F2' else 'F1' end, taille, couleur,
                round(px, 2), round(y, 2), s);
end $$;

-- ── Reçu PDF (une page A4) ──────────────────────────────────────────────
-- d : la commande (to_jsonb(livraisons)) enrichie de quelques champs calculés
create or replace function public._gd_pdf_recu(d jsonb)
returns bytea language plpgsql as $$
declare
  c text := '';
  y numeric;
  a jsonb;
  n int := 0;
  nb_articles int;
  q numeric; pu numeric;
  sous_total numeric := 0;
  frais numeric := coalesce((d->>'frais_livraison')::numeric, 0);
  total numeric := coalesce((d->>'montant_total')::numeric, (d->>'montant')::numeric, 0);
  remise numeric;
  boutique boolean := nullif(d->>'nom_boutique', '') is not null;
  gris text := '0.42 0.45 0.50';
  bleu text := '0.13 0.59 0.95';
  vert text := '0.00 0.66 0.42';
  blanc text := '1 1 1';
  lignes text[][];
  i int;
  pdf bytea;
  objets bytea[];
  pos int[] := '{}';
  flux bytea;
  xref text;
begin
  -- En-tête bleu
  c := c || bleu || E' rg 0 772 595 70 re f\n';
  c := c || public._gd_pdf_texte(40, 806, 24, 'GoDeliver', true, blanc);
  c := c || public._gd_pdf_texte(40, 786, 12, 'Reçu de paiement', false, blanc);
  c := c || public._gd_pdf_texte(555, 806, 13, 'N° ' || coalesce(d->>'numero_commande', '—'), true, blanc, 'd');
  c := c || public._gd_pdf_texte(555, 788, 10, coalesce(d->>'_date_txt', ''), false, blanc, 'd');

  c := c || public._gd_pdf_texte(40, 742, 11, 'PAIEMENT CONFIRMÉ', true, vert);
  c := c || public._gd_pdf_texte(40, 727, 9,
         'Montant conservé par GoDeliver et versé seulement après la remise du colis.', false, gris);

  -- Client / Paiement
  y := 695;
  c := c || public._gd_pdf_texte(40, y, 9, 'CLIENT', true, gris);
  c := c || public._gd_pdf_texte(310, y, 9, 'PAIEMENT', true, gris);
  c := c || public._gd_pdf_texte(40, y - 17, 11,
         public._gd_pdf_couper(coalesce(d->>'_acheteur_nom', 'Client GoDeliver'), 11, true, 250), true);
  c := c || public._gd_pdf_texte(40, y - 33, 10, public._gd_pdf_couper(coalesce(d->>'_acheteur_tel', ''), 10, false, 250));
  c := c || public._gd_pdf_texte(40, y - 48, 10, public._gd_pdf_couper(coalesce(d->>'_acheteur_email', ''), 10, false, 250));
  c := c || public._gd_pdf_texte(310, y - 17, 11, public._gd_libelle_moyen(d->>'moyen_paiement'), true);
  c := c || public._gd_pdf_texte(310, y - 33, 10, 'Payé le ' || coalesce(d->>'_date_txt', ''));
  c := c || public._gd_pdf_texte(310, y - 48, 10,
         'Réf. ' || public._gd_pdf_couper(coalesce(d->>'id', ''), 10, false, 220), false, gris);

  -- Livraison
  y := 610;
  c := c || '0.88 0.91 0.95 RG 0.8 w 40 ' || (y + 14) || E' m 555 ' || (y + 14) || E' l S\n';
  c := c || public._gd_pdf_texte(40, y, 9, 'LIVRAISON', true, gris);
  lignes := array[
    array['Boutique',    coalesce(d->>'_boutique_nom', '')],
    array['Livreur',     coalesce(d->>'_livreur_txt', '')],
    array['Départ',      coalesce(d->>'adresse_depart', '')],
    array['Arrivée',     coalesce(d->>'adresse_arrivee', '')],
    array['Destinataire', coalesce(d->>'_destinataire_txt', '')],
    array['Distance',    coalesce(d->>'_distance_txt', '')]];
  y := y - 18;
  for i in 1 .. array_length(lignes, 1) loop
    continue when coalesce(lignes[i][2], '') = '';
    c := c || public._gd_pdf_texte(40, y, 9, lignes[i][1], true, gris);
    c := c || public._gd_pdf_texte(125, y, 10, public._gd_pdf_couper(lignes[i][2], 10, false, 430));
    y := y - 16;
  end loop;

  -- Tableau des articles
  y := y - 14;
  c := c || '0.95 0.96 0.98 rg 40 ' || (y - 7) || E' 515 22 re f\n';
  c := c || public._gd_pdf_texte(48, y, 9, 'ARTICLE', true, gris);
  c := c || public._gd_pdf_texte(350, y, 9, 'QTÉ', true, gris, 'd');
  c := c || public._gd_pdf_texte(450, y, 9, 'PRIX UNIT.', true, gris, 'd');
  c := c || public._gd_pdf_texte(547, y, 9, 'TOTAL', true, gris, 'd');
  y := y - 24;

  if boutique and jsonb_typeof(d->'articles') = 'array' and jsonb_array_length(d->'articles') > 0 then
    nb_articles := jsonb_array_length(d->'articles');
    for a in select * from jsonb_array_elements(d->'articles') loop
      q  := coalesce(nullif(a->>'quantity', '')::numeric, nullif(a->>'quantite', '')::numeric, 1);
      pu := coalesce(nullif(a->>'price', '')::numeric, nullif(a->>'prix', '')::numeric, 0);
      sous_total := sous_total + q * pu;
      n := n + 1;
      if n <= 11 then
        c := c || public._gd_pdf_texte(48, y, 10,
               public._gd_pdf_couper(coalesce(a->>'name', a->>'nom', 'Article'), 10, false, 260));
        c := c || public._gd_pdf_texte(350, y, 10, round(q)::text, false, '0.10 0.10 0.18', 'd');
        c := c || public._gd_pdf_texte(450, y, 10, public._gd_fcfa(pu), false, '0.10 0.10 0.18', 'd');
        c := c || public._gd_pdf_texte(547, y, 10, public._gd_fcfa(q * pu), true, '0.10 0.10 0.18', 'd');
        c := c || '0.92 0.93 0.95 RG 0.5 w 40 ' || (y - 7) || ' m 555 ' || (y - 7) || E' l S\n';
        y := y - 20;
      end if;
    end loop;
    if nb_articles > 11 then
      c := c || public._gd_pdf_texte(48, y, 9, '… et ' || (nb_articles - 11) || ' autre(s) article(s)', false, gris);
      y := y - 20;
    end if;
  else
    -- Demande de livraison (service) : une seule ligne
    sous_total := greatest(total - frais, 0);
    c := c || public._gd_pdf_texte(48, y, 10,
           public._gd_pdf_couper('Livraison : ' || coalesce(nullif(d->>'nature_colis', ''), 'colis'), 10, false, 260));
    c := c || public._gd_pdf_texte(350, y, 10, '1', false, '0.10 0.10 0.18', 'd');
    c := c || public._gd_pdf_texte(450, y, 10, public._gd_fcfa(total), false, '0.10 0.10 0.18', 'd');
    c := c || public._gd_pdf_texte(547, y, 10, public._gd_fcfa(total), true, '0.10 0.10 0.18', 'd');
    c := c || '0.92 0.93 0.95 RG 0.5 w 40 ' || (y - 7) || ' m 555 ' || (y - 7) || E' l S\n';
    y := y - 20;
    frais := 0;
  end if;

  -- Totaux
  y := y - 8;
  if boutique then
    c := c || public._gd_pdf_texte(450, y, 10, 'Sous-total articles', false, gris, 'd');
    c := c || public._gd_pdf_texte(547, y, 10, public._gd_fcfa(sous_total), false, '0.10 0.10 0.18', 'd');
    y := y - 17;
    c := c || public._gd_pdf_texte(450, y, 10, 'Frais de livraison', false, gris, 'd');
    c := c || public._gd_pdf_texte(547, y, 10, public._gd_fcfa(frais), false, '0.10 0.10 0.18', 'd');
    y := y - 17;
    remise := sous_total + frais - total;
    if remise > 0 then
      c := c || public._gd_pdf_texte(450, y, 10, 'Remise', false, gris, 'd');
      c := c || public._gd_pdf_texte(547, y, 10, '- ' || public._gd_fcfa(remise), false, vert, 'd');
      y := y - 17;
    end if;
  end if;
  c := c || '0.91 0.95 1 rg 300 ' || (y - 9) || E' 255 26 re f\n';
  c := c || public._gd_pdf_texte(450, y, 12, 'TOTAL PAYÉ', true, bleu, 'd');
  c := c || public._gd_pdf_texte(547, y, 13, public._gd_fcfa(total), true, bleu, 'd');

  -- Pied de page
  c := c || E'0.88 0.91 0.95 RG 0.8 w 40 112 m 555 112 l S\n';
  c := c || public._gd_pdf_texte(40, 96, 9,
         'Vos codes de collecte et de livraison sont dans l''application GoDeliver (Mes commandes).', false, gris);
  c := c || public._gd_pdf_texte(40, 82, 9,
         'Ne donnez le code de livraison au livreur qu''au moment où vous recevez le colis.', false, gris);
  c := c || public._gd_pdf_texte(297.5, 50, 9,
         'GoDeliver — Ouagadougou, Burkina Faso · godeliver.bf@gmail.com', true, gris, 'c');
  c := c || public._gd_pdf_texte(297.5, 37, 8,
         'Reçu généré automatiquement — il n''a pas besoin de signature.', false, gris, 'c');

  -- Assemblage du fichier PDF
  flux := public._gd_win1252(c);
  objets := array[
    convert_to(E'<< /Type /Catalog /Pages 2 0 R >>', 'UTF8'),
    convert_to(E'<< /Type /Pages /Kids [3 0 R] /Count 1 >>', 'UTF8'),
    convert_to(E'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
               '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>', 'UTF8'),
    convert_to(E'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>', 'UTF8'),
    convert_to(E'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>', 'UTF8'),
    convert_to('<< /Length ' || octet_length(flux) || E' >>\nstream\n', 'UTF8') || flux
      || convert_to(E'\nendstream', 'UTF8'),
    convert_to('<< /Title (Recu ' || coalesce(d->>'numero_commande', '') || E') /Producer (GoDeliver) >>', 'UTF8')];

  pdf := '\x255044462d312e340a25e2e3cfd30a'::bytea;  -- %PDF-1.4 + octets binaires
  for i in 1 .. array_length(objets, 1) loop
    pos := pos || octet_length(pdf);
    pdf := pdf || convert_to(i || E' 0 obj\n', 'UTF8') || objets[i] || convert_to(E'\nendobj\n', 'UTF8');
  end loop;

  xref := 'xref' || E'\n0 ' || (array_length(objets, 1) + 1) || E'\n0000000000 65535 f \n';
  for i in 1 .. array_length(pos, 1) loop
    xref := xref || lpad(pos[i]::text, 10, '0') || E' 00000 n \n';
  end loop;
  xref := xref || 'trailer' || E'\n<< /Size ' || (array_length(objets, 1) + 1)
          || ' /Root 1 0 R /Info 7 0 R >>' || E'\nstartxref\n' || octet_length(pdf) || E'\n%%EOF\n';
  return pdf || convert_to(xref, 'UTF8');
end $$;

-- ── Mise en page commune des e-mails ────────────────────────────────────
create or replace function public._gd_mail_cadre(titre text, corps text)
returns text language sql immutable as $$
  select
    '<div style="margin:0;padding:24px 12px;background:#f4f8fd;font-family:Arial,Helvetica,sans-serif;">'
    || '<div style="max-width:560px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #e5edf7;">'
    || '<div style="background:linear-gradient(90deg,#2196F3,#00C48C);background-color:#2196F3;padding:20px 24px;">'
    || '<span style="color:#ffffff;font-size:22px;font-weight:bold;">GoDeliver</span></div>'
    || '<div style="padding:26px 24px;color:#1a1a2e;font-size:14px;line-height:1.5;">'
    || '<h1 style="margin:0 0 14px;font-size:19px;">' || titre || '</h1>'
    || corps
    || '</div>'
    || '<div style="padding:14px 24px;background:#f9fafb;font-size:11px;color:#9ca3af;text-align:center;">'
    || 'GoDeliver — La livraison rapide à portée de main · Ouagadougou, Burkina Faso</div>'
    || '</div></div>'
$$;

-- Ligne « libellé : valeur » (rien si la valeur est vide)
create or replace function public._gd_mail_ligne(libelle text, valeur text)
returns text language sql immutable as $$
  select case when coalesce(trim(valeur), '') = '' then '' else
    '<tr><td style="padding:5px 0;color:#6b7280;font-size:13px;width:38%;vertical-align:top;">' || libelle
    || '</td><td style="padding:5px 0;font-size:13px;font-weight:bold;">' || public._gd_html(valeur) || '</td></tr>' end
$$;

create or replace function public._gd_mail_bloc(titre text, lignes text)
returns text language sql immutable as $$
  select case when coalesce(lignes, '') = '' then '' else
    '<div style="margin:16px 0;padding:14px 16px;border:1px solid #e5edf7;border-radius:12px;">'
    || '<div style="font-size:11px;font-weight:bold;color:#6b7280;letter-spacing:.5px;margin-bottom:6px;">' || titre || '</div>'
    || '<table style="width:100%;border-collapse:collapse;">' || lignes || '</table></div>' end
$$;

create or replace function public._gd_mail_note(t text, fond text default '#f0f6ff', bord text default '#cbdcf8')
returns text language sql immutable as $$
  select '<div style="margin:16px 0;padding:12px 14px;background:' || fond || ';border:1px solid ' || bord
         || ';border-radius:12px;font-size:13px;color:#1a1a2e;">' || t || '</div>'
$$;

-- Tableau des articles (HTML). avec_prix = false : seulement nom + quantité
create or replace function public._gd_mail_articles(articles jsonb, avec_prix boolean default true)
returns text language plpgsql immutable as $$
declare
  a jsonb;
  r text := '';
  q numeric; pu numeric;
begin
  if jsonb_typeof(articles) <> 'array' or jsonb_array_length(articles) = 0 then
    return '';
  end if;
  r := '<table style="width:100%;border-collapse:collapse;margin:10px 0;font-size:13px;">'
       || '<tr style="background:#f1f5f9;color:#6b7280;font-size:11px;">'
       || '<td style="padding:7px 8px;">PRODUIT</td><td style="padding:7px 8px;text-align:center;">QTÉ</td>'
       || case when avec_prix then '<td style="padding:7px 8px;text-align:right;">PRIX UNIT.</td>'
                                || '<td style="padding:7px 8px;text-align:right;">TOTAL</td>' else '' end
       || '</tr>';
  for a in select * from jsonb_array_elements(articles) loop
    q  := coalesce(nullif(a->>'quantity', '')::numeric, nullif(a->>'quantite', '')::numeric, 1);
    pu := coalesce(nullif(a->>'price', '')::numeric, nullif(a->>'prix', '')::numeric, 0);
    r := r || '<tr style="border-bottom:1px solid #eef1f5;">'
           || '<td style="padding:8px;">' || public._gd_html(coalesce(a->>'name', a->>'nom', 'Article')) || '</td>'
           || '<td style="padding:8px;text-align:center;font-weight:bold;">' || round(q) || '</td>'
           || case when avec_prix then
                '<td style="padding:8px;text-align:right;white-space:nowrap;">' || public._gd_fcfa(pu) || '</td>'
                || '<td style="padding:8px;text-align:right;white-space:nowrap;font-weight:bold;">' || public._gd_fcfa(q * pu) || '</td>'
              else '' end
           || '</tr>';
  end loop;
  return r || '</table>';
end $$;

-- Envoi d'un e-mail via l'API Brevo (asynchrone, via pg_net)
create or replace function public._gd_brevo_envoyer(
  cle text, a_email text, a_nom text, sujet text, html text,
  pdf bytea default null, pdf_nom text default null)
returns void language plpgsql as $$
declare
  corps jsonb;
begin
  if coalesce(a_email, '') = '' then
    return;
  end if;
  corps := jsonb_build_object(
    'sender', jsonb_build_object('name', 'GoDeliver', 'email', 'godeliver.bf@gmail.com'),
    'to', jsonb_build_array(jsonb_build_object('email', a_email, 'name', coalesce(nullif(a_nom, ''), a_email))),
    'subject', sujet,
    'htmlContent', html);
  if pdf is not null then
    corps := corps || jsonb_build_object('attachment', jsonb_build_array(jsonb_build_object(
      'name', coalesce(pdf_nom, 'recu.pdf'),
      'content', translate(encode(pdf, 'base64'), E'\n\r', ''))));
  end if;
  perform net.http_post(
    url     := 'https://api.brevo.com/v3/smtp/email',
    headers := jsonb_build_object('api-key', cle, 'content-type', 'application/json', 'accept', 'application/json'),
    body    := corps,
    timeout_milliseconds := 10000);
end $$;

-- ── Déclencheur : paiement confirmé → 3 e-mails ─────────────────────────
create or replace function public._gd_mails_paiement()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  cle text;
  d jsonb := to_jsonb(new);
  boutique boolean := nullif(new.nom_boutique::text, '') is not null;
  num text;
  total numeric;
  frais numeric;
  sous_total numeric := 0;
  gain numeric;
  date_txt text;
  -- Acheteur
  ach_email text; ach_nom text; ach_tel text; ach_prof jsonb;
  -- Boutique / vendeur
  shop jsonb; bout_nom text; bout_adresse text; vend_email text; vend_id text;
  -- Livreur
  liv_email text; liv_nom text; liv_tel text; liv_prof jsonb; vehicule jsonb; vehicule_txt text;
  -- Destinataire
  dest_nom text; dest_tel text; dest_txt text; distance_txt text;
  a jsonb;
  pdf bytea;
  html text;
  infos text;
begin
  if new.paiement_statut is distinct from 'paye' or old.paiement_statut is not distinct from 'paye' then
    return new;
  end if;

  select decrypted_secret into cle from vault.decrypted_secrets where name = 'brevo_api_key' limit 1;
  if coalesce(cle, '') = '' then
    return new;
  end if;

  num   := coalesce(nullif(d->>'numero_commande', ''), left(new.id::text, 8));
  total := coalesce((d->>'montant_total')::numeric, (d->>'montant')::numeric, 0);
  frais := coalesce((d->>'frais_livraison')::numeric, 0);
  date_txt := to_char(coalesce((d->>'date_paiement')::timestamptz, now()) at time zone 'Africa/Ouagadougou',
                      'DD/MM/YYYY à HH24:MI');

  if jsonb_typeof(d->'articles') = 'array' then
    for a in select * from jsonb_array_elements(d->'articles') loop
      sous_total := sous_total
        + coalesce(nullif(a->>'quantity', '')::numeric, nullif(a->>'quantite', '')::numeric, 1)
        * coalesce(nullif(a->>'price', '')::numeric, nullif(a->>'prix', '')::numeric, 0);
    end loop;
  end if;

  -- Acheteur
  select email into ach_email from auth.users where id::text = d->>'acheteur_id';
  select to_jsonb(p) into ach_prof from profiles p where p.id::text = d->>'acheteur_id';
  ach_nom := coalesce(nullif(trim(d->>'acheteur_nom'), ''),
                      nullif(trim(concat_ws(' ', ach_prof->>'first_name', ach_prof->>'last_name')), ''),
                      'Client GoDeliver');
  ach_tel := coalesce(nullif(trim(d->>'acheteur_tel'), ''), ach_prof->>'phone', ach_prof->>'telephone', ach_prof->>'tel');

  -- Boutique
  if boutique then
    select to_jsonb(s) into shop from shops s where s.id::text = new.nom_boutique::text;
    bout_nom     := coalesce(shop->>'name', shop->>'nom', shop->>'shop_name', 'Boutique GoDeliver');
    bout_adresse := coalesce(shop->>'address', shop->>'adresse', shop->>'location', d->>'adresse_depart');
    vend_id      := shop->>'owner_id';
    if vend_id is not null then
      select email into vend_email from auth.users where id::text = vend_id;
    end if;
  end if;

  -- Livreur
  if new.livreur_id is not null then
    select email into liv_email from auth.users where id::text = new.livreur_id::text;
    select to_jsonb(p) into liv_prof from profiles p where p.id::text = new.livreur_id::text;
    liv_nom := coalesce(nullif(trim(d->>'livreur_nom'), ''),
                        nullif(trim(concat_ws(' ', liv_prof->>'first_name', liv_prof->>'last_name')), ''),
                        'Livreur GoDeliver');
    liv_tel := coalesce(liv_prof->>'phone', liv_prof->>'telephone', liv_prof->>'tel', liv_prof->>'phone_number');
    begin
      execute 'select to_jsonb(v) from vehicles v where v.driver_id::text = $1 limit 1'
        into vehicule using new.livreur_id::text;
    exception when others then
      vehicule := null;
    end;
    vehicule_txt := nullif(trim(concat_ws(' · ', vehicule->>'type', vehicule->>'license_plate')), '');
  end if;

  -- Destinataire (personne qui reçoit le colis)
  dest_nom := coalesce(nullif(trim(d->>'nom_destinataire'), ''), ach_nom);
  dest_tel := coalesce(nullif(trim(d->>'tel_destinataire'), ''), ach_tel);
  dest_txt := concat_ws(' · ', dest_nom, dest_tel);
  if coalesce((d->>'distance_km')::numeric, 0) > 0 then
    distance_txt := replace(round((d->>'distance_km')::numeric, 1)::text, '.', ',') || ' km';
  end if;

  -- ═══ 1. ACHETEUR : détail + reçu PDF ═══
  begin
    if ach_email is not null then
      pdf := public._gd_pdf_recu(d || jsonb_build_object(
        '_date_txt', date_txt,
        '_acheteur_nom', ach_nom, '_acheteur_tel', ach_tel, '_acheteur_email', ach_email,
        '_boutique_nom', bout_nom,
        '_livreur_txt', concat_ws(' · ', liv_nom, liv_tel),
        '_destinataire_txt', dest_txt,
        '_distance_txt', distance_txt));

      infos := public._gd_mail_ligne('N° de commande', num)
            || public._gd_mail_ligne('Payé le', date_txt)
            || public._gd_mail_ligne('Moyen de paiement', public._gd_libelle_moyen(new.moyen_paiement));
      html := '<p style="margin:0 0 6px;">Bonjour ' || public._gd_html(ach_nom) || ',</p>'
           || '<p style="margin:0 0 6px;">Votre paiement de <b>' || public._gd_fcfa(total) || '</b> a bien été reçu. '
           || case when boutique then 'Votre commande est confirmée et le livreur va la récupérer à la boutique.'
                   else 'Votre demande de livraison est confirmée : le livreur va récupérer le colis.' end || '</p>'
           || public._gd_mail_bloc('PAIEMENT', infos);
      if boutique then
        html := html || public._gd_mail_articles(d->'articles', true)
             || '<table style="width:100%;font-size:13px;">'
             || '<tr><td style="text-align:right;color:#6b7280;padding:3px 8px;">Sous-total</td><td style="text-align:right;width:120px;padding:3px 8px;">' || public._gd_fcfa(sous_total) || '</td></tr>'
             || '<tr><td style="text-align:right;color:#6b7280;padding:3px 8px;">Frais de livraison</td><td style="text-align:right;padding:3px 8px;">' || public._gd_fcfa(frais) || '</td></tr>'
             || '<tr><td style="text-align:right;font-weight:bold;color:#2196F3;padding:6px 8px;">Total payé</td><td style="text-align:right;font-weight:bold;color:#2196F3;font-size:15px;padding:6px 8px;">' || public._gd_fcfa(total) || '</td></tr></table>';
      else
        html := html || public._gd_mail_bloc('COLIS',
                  public._gd_mail_ligne('Nature', d->>'nature_colis')
               || public._gd_mail_ligne('Total payé', public._gd_fcfa(total)));
      end if;
      html := html || public._gd_mail_bloc('LIVRAISON',
                  public._gd_mail_ligne('Boutique', bout_nom)
               || public._gd_mail_ligne('Livreur', concat_ws(' · ', liv_nom, liv_tel))
               || public._gd_mail_ligne('Départ', d->>'adresse_depart')
               || public._gd_mail_ligne('Arrivée', d->>'adresse_arrivee')
               || public._gd_mail_ligne('Destinataire', dest_txt)
               || public._gd_mail_ligne('Distance', distance_txt))
           || public._gd_mail_note('🔒 <b>Votre argent est protégé.</b> GoDeliver le conserve et ne le verse à la boutique '
               || 'et au livreur qu''une fois le colis remis. Votre <b>code de livraison</b> est dans l''application '
               || '(Mes commandes) : ne le donnez au livreur qu''au moment où vous recevez le colis.')
           || '<p style="margin:14px 0 0;font-size:13px;color:#374151;">📎 Votre reçu PDF est joint à cet e-mail.</p>';

      perform public._gd_brevo_envoyer(cle, ach_email, ach_nom,
        'Paiement confirmé : commande ' || num,
        public._gd_mail_cadre('Paiement confirmé ✅', html),
        pdf, 'Recu-GoDeliver-' || regexp_replace(num, '[^A-Za-z0-9-]', '', 'g') || '.pdf');
    end if;
  exception when others then
    raise warning 'E-mail acheteur non envoyé (commande %): %', new.id, sqlerrm;
  end;

  -- ═══ 2. VENDEUR : commande à préparer ═══
  begin
    if boutique and vend_email is not null then
      html := '<p style="margin:0 0 6px;">Bonjour ' || public._gd_html(bout_nom) || ',</p>'
           || '<p style="margin:0 0 6px;"><b>' || public._gd_html(ach_nom) || '</b> a payé sa commande <b>'
           || public._gd_html(num) || '</b>. Vous pouvez la préparer : le livreur arrive pour la récupérer.</p>'
           || public._gd_mail_articles(d->'articles', true)
           || '<table style="width:100%;font-size:13px;">'
           || '<tr><td style="text-align:right;color:#6b7280;padding:3px 8px;">Total des articles</td><td style="text-align:right;width:120px;padding:3px 8px;font-weight:bold;">' || public._gd_fcfa(greatest(total - frais, 0)) || '</td></tr>'
           || '<tr><td style="text-align:right;color:#00A86B;padding:3px 8px;font-weight:bold;">Votre part (97 %)</td><td style="text-align:right;padding:3px 8px;color:#00A86B;font-weight:bold;">' || public._gd_fcfa(round(greatest(total - frais, 0) * 0.97)) || '</td></tr></table>'
           || public._gd_mail_bloc('COMMANDE',
                public._gd_mail_ligne('N° de commande', num)
             || public._gd_mail_ligne('Acheteur', ach_nom)
             || public._gd_mail_ligne('Payée le', date_txt))
           || public._gd_mail_bloc('LIVREUR ASSIGNÉ',
                public._gd_mail_ligne('Nom', liv_nom)
             || public._gd_mail_ligne('Téléphone', liv_tel)
             || public._gd_mail_ligne('Véhicule', vehicule_txt))
           || public._gd_mail_note('📦 Quand le livreur se présente, ouvrez <b>Mes commandes → À remettre</b> dans '
               || 'l''application et saisissez le <b>code de collecte</b> qu''il vous montre avant de lui remettre le colis. '
               || 'Votre part est versée sur votre solde dès que le client a reçu sa commande.', '#ecfdf5', '#a7f3d0');

      perform public._gd_brevo_envoyer(cle, vend_email, bout_nom,
        'Nouvelle commande payée ' || num || ' : à préparer',
        public._gd_mail_cadre('Nouvelle commande payée 🛍️', html));
    end if;
  exception when others then
    raise warning 'E-mail vendeur non envoyé (commande %): %', new.id, sqlerrm;
  end;

  -- ═══ 3. LIVREUR : course confirmée ═══
  begin
    if liv_email is not null then
      gain := case when boutique then frais else coalesce((d->>'frais_livraison')::numeric, total) end;
      html := '<p style="margin:0 0 6px;">Bonjour ' || public._gd_html(liv_nom) || ',</p>'
           || '<p style="margin:0 0 6px;">Le client a payé : la course <b>' || public._gd_html(num)
           || '</b> est confirmée. Vous pouvez y aller.</p>'
           || public._gd_mail_bloc('RÉCUPÉRATION',
                public._gd_mail_ligne('Boutique', bout_nom)
             || public._gd_mail_ligne('Adresse', coalesce(bout_adresse, d->>'adresse_depart')))
           || public._gd_mail_bloc('LIVRAISON',
                public._gd_mail_ligne('Adresse', d->>'adresse_arrivee')
             || public._gd_mail_ligne('Destinataire', dest_nom)
             || public._gd_mail_ligne('Téléphone', dest_tel)
             || public._gd_mail_ligne('Distance', distance_txt)
             || public._gd_mail_ligne('Client', ach_nom));
      if boutique then
        html := html || '<div style="font-size:11px;font-weight:bold;color:#6b7280;margin-top:16px;">COLIS À RÉCUPÉRER</div>'
             || public._gd_mail_articles(d->'articles', false);
      else
        html := html || public._gd_mail_bloc('COLIS', public._gd_mail_ligne('Nature', d->>'nature_colis'));
      end if;
      html := html || public._gd_mail_bloc('VOTRE GAIN', public._gd_mail_ligne('Course', public._gd_fcfa(gain)))
           || public._gd_mail_note(case when boutique
                then '🏪 À la boutique, montrez votre <b>code de collecte</b> (dans l''application). '
                else '' end
               || '🤝 À la remise, demandez au destinataire le <b>code de livraison</b> et saisissez-le dans '
               || 'l''application : votre gain est alors versé sur votre solde.', '#fff7ed', '#fed7aa');

      perform public._gd_brevo_envoyer(cle, liv_email, liv_nom,
        'Course payée ' || num || ' : vous pouvez y aller',
        public._gd_mail_cadre('Course confirmée 🛵', html));
    end if;
  exception when others then
    raise warning 'E-mail livreur non envoyé (commande %): %', new.id, sqlerrm;
  end;

  return new;
exception when others then
  raise warning 'E-mails de paiement non envoyés (commande %): %', new.id, sqlerrm;
  return new;
end $$;

revoke all on function public._gd_mails_paiement() from public, anon, authenticated;
revoke all on function public._gd_brevo_envoyer(text, text, text, text, text, bytea, text) from public, anon, authenticated;
revoke all on function public._gd_pdf_recu(jsonb) from public, anon, authenticated;

drop trigger if exists gd_mails_paiement on public.livraisons;
create trigger gd_mails_paiement
  after update of paiement_statut on public.livraisons
  for each row execute function public._gd_mails_paiement();
