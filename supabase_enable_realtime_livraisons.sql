-- ============================================================
-- GoDeliver — Activation Realtime + RLS pour table `livraisons`
-- À exécuter dans l'éditeur SQL de votre dashboard Supabase
-- ============================================================

-- 1. Activer Supabase Realtime sur la table `livraisons`
--    (nécessaire pour que le stream Flutter reçoive les événements INSERT/UPDATE)
ALTER PUBLICATION supabase_realtime ADD TABLE livraisons;

-- 2. S'assurer que Row Level Security (RLS) est activé
ALTER TABLE livraisons ENABLE ROW LEVEL SECURITY;

-- 3. Politique : un livreur peut voir ses propres commandes + les commandes ouvertes
DROP POLICY IF EXISTS "livreur_voir_ses_demandes" ON livraisons;
CREATE POLICY "livreur_voir_ses_demandes" ON livraisons
  FOR SELECT
  USING (
    -- La commande est assignée à ce livreur
    livreur_id = auth.uid()
    OR
    -- OU c'est une commande ouverte (pas encore assignée) en attente
    (livreur_id IS NULL AND statut = 'en_attente')
    OR
    -- OU l'utilisateur est l'acheteur de la commande
    acheteur_id = auth.uid()
  );

-- 4. Politique : l'acheteur peut créer une nouvelle livraison
DROP POLICY IF EXISTS "acheteur_creer_livraison" ON livraisons;
CREATE POLICY "acheteur_creer_livraison" ON livraisons
  FOR INSERT
  WITH CHECK (acheteur_id = auth.uid());

-- 5. Politique : le livreur peut mettre à jour le statut de ses commandes
DROP POLICY IF EXISTS "livreur_mettre_a_jour_statut" ON livraisons;
CREATE POLICY "livreur_mettre_a_jour_statut" ON livraisons
  FOR UPDATE
  USING (
    livreur_id = auth.uid()
    OR livreur_id IS NULL  -- Permet au livreur d'assigner une commande ouverte
  );

-- 6. Vérifier que les colonnes nécessaires existent
--    (si ce n'est pas le cas, les ajouter)
DO $$
BEGIN
  -- adresse_depart : adresse du point de collecte (boutique / restaurant)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='livraisons' AND column_name='adresse_depart'
  ) THEN
    ALTER TABLE livraisons ADD COLUMN adresse_depart TEXT;
  END IF;

  -- nom_boutique : nom lisible du point d'origine
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='livraisons' AND column_name='nom_boutique'
  ) THEN
    ALTER TABLE livraisons ADD COLUMN nom_boutique TEXT;
  END IF;

  -- note_refus : raison du refus par le livreur
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='livraisons' AND column_name='note_refus'
  ) THEN
    ALTER TABLE livraisons ADD COLUMN note_refus TEXT;
  END IF;
END $$;

-- ============================================================
-- RÉSUMÉ DES COLONNES ATTENDUES DANS LA TABLE `livraisons`
-- ============================================================
-- id              UUID PRIMARY KEY DEFAULT gen_random_uuid()
-- acheteur_id     UUID REFERENCES profiles(id)
-- livreur_id      UUID REFERENCES profiles(id) NULLABLE
-- statut          TEXT DEFAULT 'en_attente'  (en_attente | en_cours | livre | refuse | annule)
-- nature_colis    TEXT  (description des articles)
-- montant         NUMERIC
-- frais_livraison NUMERIC DEFAULT 1500
-- adresse_arrivee TEXT  (adresse de livraison finale)
-- adresse_depart  TEXT  (adresse du point de collecte)
-- nom_boutique    TEXT  (nom du point d'origine)
-- note_refus      TEXT  (raison du refus par le livreur)
-- created_at      TIMESTAMPTZ DEFAULT now()
-- updated_at      TIMESTAMPTZ DEFAULT now()
