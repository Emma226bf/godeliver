-- =====================================================
-- GoDeliver — Migration: Niveaux Admin
-- Exécuter dans l'éditeur SQL Supabase Dashboard
-- =====================================================

-- 1. Ajouter la colonne admin_level à la table profiles
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS admin_level TEXT DEFAULT NULL;

-- Valeurs possibles: 'admin1', 'admin2', 'admin3', 'super_admin'

-- 2. Ajouter une colonne last_seen pour le suivi de trafic
ALTER TABLE profiles
ADD COLUMN IF NOT EXISTS last_seen TIMESTAMPTZ DEFAULT NULL;

-- 3. Exemple : définir le Super Admin (remplacer l'email)
-- UPDATE profiles SET admin_level = 'super_admin', role = 'admin'
-- WHERE email = 'superadmin@godeliver.com';

-- 4. Exemple : Admin 1
-- UPDATE profiles SET admin_level = 'admin1', role = 'admin'
-- WHERE email = 'ad1@min.com';

-- 5. Exemple : Admin 2
-- UPDATE profiles SET admin_level = 'admin2', role = 'admin'
-- WHERE email = 'admin2@godeliver.com';

-- 6. Exemple : Admin 3
-- UPDATE profiles SET admin_level = 'admin3', role = 'admin'
-- WHERE email = 'admin3@godeliver.com';

-- 7. RLS : permettre aux admins de lire tous les profils
-- (déjà géré si RLS existante est ouverte pour role=admin)

-- 8. Index pour performance sur admin_level
CREATE INDEX IF NOT EXISTS idx_profiles_admin_level 
ON profiles(admin_level) 
WHERE admin_level IS NOT NULL;

-- 9. Index pour last_seen (trafic monitoring)
CREATE INDEX IF NOT EXISTS idx_profiles_last_seen 
ON profiles(last_seen DESC) 
WHERE last_seen IS NOT NULL;
