-- =====================================================================
-- SCRIPT : Fonction sécurisée pour forcer le selfie
-- Description : Permet à l'admin de contourner les règles de sécurité (RLS)
-- pour mettre à jour tous les livreurs d'un coup.
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- =====================================================================

CREATE OR REPLACE FUNCTION require_identity_for_all_drivers()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER -- Très important : permet d'exécuter la requête avec les droits admin
AS $$
BEGIN
  UPDATE public.profiles
  SET requires_identity_verification = true
  WHERE role = 'livreur';
END;
$$;
