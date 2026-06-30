-- ==============================================================================
-- SCRIPT DE MISE À JOUR POUR LES ABONNEMENTS (SUIVRE UN VENDEUR)
-- ==============================================================================

-- 1. Création de la table abonnements
CREATE TABLE IF NOT EXISTS abonnements (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    follower_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    followed_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    -- Cette contrainte UNIQUE garantit qu'un utilisateur ne peut s'abonner qu'une seule fois à un même vendeur
    UNIQUE(follower_id, followed_id)
);

-- 2. Configurer la sécurité RLS pour abonnements
ALTER TABLE abonnements ENABLE ROW LEVEL SECURITY;

-- Autoriser tout le monde à lire les abonnements
CREATE POLICY "Users can read abonnements"
ON abonnements FOR SELECT
TO public
USING (true);

-- Autoriser les utilisateurs connectés à insérer (s'abonner) pour eux-mêmes
CREATE POLICY "Authenticated users can insert abonnements"
ON abonnements FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = follower_id);

-- Autoriser les utilisateurs connectés à supprimer (se désabonner) pour eux-mêmes
CREATE POLICY "Authenticated users can delete abonnements"
ON abonnements FOR DELETE
TO authenticated
USING (auth.uid() = follower_id);

-- 3. CORRECTION DE LA RELATION POSTGREST
-- Pour que Supabase puisse faire la jointure avec la table profiles
ALTER TABLE abonnements
ADD CONSTRAINT abonnements_follower_id_profiles_fk 
FOREIGN KEY (follower_id) REFERENCES profiles(id) ON DELETE CASCADE;

ALTER TABLE abonnements
ADD CONSTRAINT abonnements_followed_id_profiles_fk 
FOREIGN KEY (followed_id) REFERENCES profiles(id) ON DELETE CASCADE;

-- Optionnel : Forcer le rechargement du cache du schéma de Supabase
NOTIFY pgrst, 'reload schema';
