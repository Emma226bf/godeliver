-- ═══════════════════════════════════════════════════════════════════
-- SCRIPT : Ajout colonnes selfie & CNIB recto/verso dans profiles
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ═══════════════════════════════════════════════════════════════════

-- Ajouter la colonne selfie_url si elle n'existe pas encore
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS selfie_url TEXT;

-- Ajouter la colonne cnib_verso_url (photo verso du CNIB/passeport)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS cnib_verso_url TEXT;

-- Vérification : lister les colonnes de la table profiles
-- (optionnel, pour confirmer les ajouts)
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name   = 'profiles'
ORDER BY ordinal_position;
