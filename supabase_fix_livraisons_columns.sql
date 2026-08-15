-- ==============================================================================
-- CORRECTION DES COLONNES MANQUANTES DE LA TABLE livraisons
-- ==============================================================================

ALTER TABLE public.livraisons
ADD COLUMN IF NOT EXISTS acheteur_nom TEXT,
ADD COLUMN IF NOT EXISTS livreur_nom TEXT,
ADD COLUMN IF NOT EXISTS nature_colis TEXT,
ADD COLUMN IF NOT EXISTS articles JSONB,
ADD COLUMN IF NOT EXISTS montant INTEGER,
ADD COLUMN IF NOT EXISTS montant_total INTEGER,
ADD COLUMN IF NOT EXISTS frais_livraison INTEGER,
ADD COLUMN IF NOT EXISTS adresse_depart TEXT,
ADD COLUMN IF NOT EXISTS adresse_arrivee TEXT,
ADD COLUMN IF NOT EXISTS code_pin TEXT,
ADD COLUMN IF NOT EXISTS code_confirmation TEXT,
ADD COLUMN IF NOT EXISTS nom_boutique TEXT;

-- Pour 'statut', s'il n'existe pas, on l'ajoute. S'il existe, ça ignore.
ALTER TABLE public.livraisons
ADD COLUMN IF NOT EXISTS statut TEXT DEFAULT 'en_attente';

-- Rafraîchir le cache du schéma PostgREST pour appliquer les modifs
NOTIFY pgrst, 'reload schema';
