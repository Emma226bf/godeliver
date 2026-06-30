-- ==============================================================================
-- SCRIPT DE MISE À JOUR POUR LES COMMENTAIRES ET LES VUES (GODELIVER)
-- ==============================================================================

-- 1. Ajout de la colonne parent_id à la table comments pour gérer les réponses
ALTER TABLE comments
ADD COLUMN IF NOT EXISTS parent_id UUID REFERENCES comments(id) ON DELETE CASCADE;


-- 2. Création de la table product_views pour empêcher l'incrémentation infinie des vues
CREATE TABLE IF NOT EXISTS product_views (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    product_id UUID REFERENCES products(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    -- Cette contrainte UNIQUE garantit qu'un utilisateur ne peut avoir qu'une seule vue par produit
    UNIQUE(product_id, user_id)
);


-- 3. (Optionnel mais recommandé) Configurer la sécurité RLS pour product_views
ALTER TABLE product_views ENABLE ROW LEVEL SECURITY;

-- Autoriser les utilisateurs connectés à insérer une vue
CREATE POLICY "Authenticated users can insert views"
ON product_views FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

-- Autoriser tout le monde à lire les vues (si nécessaire)
CREATE POLICY "Users can read views"
ON product_views FOR SELECT
TO public
USING (true);

-- 4. CORRECTION DE LA RELATION POSTGREST
-- Pour que Supabase puisse faire la jointure entre comments et profiles,
-- il faut déclarer explicitement la clé étrangère entre eux.
ALTER TABLE comments
ADD CONSTRAINT comments_user_id_profiles_fk 
FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

-- Optionnel : Forcer le rechargement du cache du schéma de Supabase
NOTIFY pgrst, 'reload schema';
