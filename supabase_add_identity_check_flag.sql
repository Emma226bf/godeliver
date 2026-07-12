-- =====================================================================
-- SCRIPT : Ajout de la colonne requires_identity_verification
-- Description : Permet à l'admin de forcer un livreur à prendre un selfie
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- =====================================================================

-- 1. Ajouter la colonne si elle n'existe pas
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS requires_identity_verification BOOLEAN DEFAULT false;

-- 2. (Optionnel) Commentaire sur la colonne
COMMENT ON COLUMN public.profiles.requires_identity_verification IS 'Si vrai, le livreur doit prendre un selfie pour se mettre en ligne';

-- 3. Vérification
SELECT column_name, data_type, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name   = 'profiles'
  AND column_name  = 'requires_identity_verification';
