-- =====================================================
-- CORRECTION URGENTE DES POLITIQUES RLS (admins)
-- Exécuter MAINTENANT dans l'éditeur SQL Supabase
-- =====================================================

-- 1. Supprimer TOUTES les anciennes politiques (y compris celles qui causent la boucle infinie)
DROP POLICY IF EXISTS "Les administrateurs peuvent lire la table admins" ON public.admins;
DROP POLICY IF EXISTS "Seuls les super_admin peuvent modifier" ON public.admins;
DROP POLICY IF EXISTS "Lecture pour tous les utilisateurs authentifiés" ON public.admins;
DROP POLICY IF EXISTS "Seuls les super_admin peuvent inserer" ON public.admins;
DROP POLICY IF EXISTS "Seuls les super_admin peuvent mettre a jour" ON public.admins;
DROP POLICY IF EXISTS "Seuls les super_admin peuvent supprimer" ON public.admins;

-- 2. DÉSACTIVER temporairement la RLS pour que la connexion fonctionne
ALTER TABLE public.admins DISABLE ROW LEVEL SECURITY;

-- =====================================================
-- VÉRIFICATION : Lancer cette requête pour voir les admins
-- SELECT id, email, admin_level FROM public.admins;
-- =====================================================
