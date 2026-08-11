-- ==============================================================================
-- SCRIPT DE MISE À JOUR : Colonne code_pin dans la table livraisons
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ==============================================================================

-- 1. Ajouter la colonne code_pin à la table livraisons si elle n'existe pas encore
ALTER TABLE public.livraisons
ADD COLUMN IF NOT EXISTS code_pin TEXT;

-- 2. Ajouter la colonne code_confirmation (alias si utilisé ailleurs)
ALTER TABLE public.livraisons
ADD COLUMN IF NOT EXISTS code_confirmation TEXT;

-- 3. Mettre un code par défaut à 5 chiffres pour les livraisons existantes sans code
UPDATE public.livraisons
SET code_pin = floor(10000 + random() * 90000)::text,
    code_confirmation = floor(10000 + random() * 90000)::text
WHERE code_pin IS NULL OR code_pin = '';

-- 4. Rafraîchir le cache du schéma Supabase
NOTIFY pgrst, 'reload schema';

-- Vérification : Voir les 10 dernières livraisons avec leur code PIN
SELECT id, acheteur_id, livreur_id, statut, code_pin, code_confirmation, created_at
FROM public.livraisons
ORDER BY created_at DESC
LIMIT 10;
