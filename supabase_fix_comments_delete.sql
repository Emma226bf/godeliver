-- ==============================================================================
-- SCRIPT POUR PERMETTRE LA SUPPRESSION DE SES PROPRES COMMENTAIRES
-- À exécuter dans l'éditeur SQL de Supabase (SQL Editor)
-- ==============================================================================

-- 1. S'assurer que le RLS est activé sur la table comments
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;

-- 2. Supprimer la politique de suppression si elle existe déjà pour éviter les doublons
DROP POLICY IF EXISTS "Users can delete own comments" ON comments;
DROP POLICY IF EXISTS "Authenticated users can delete their own comments" ON comments;

-- 3. Créer la politique autorisant un utilisateur à supprimer SEULEMENT SES PROPRES commentaires
CREATE POLICY "Users can delete own comments"
ON comments FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

-- 4. Pour rappel, voici les politiques pour SELECT, INSERT et UPDATE s'ils manquent :
-- (S'ils existent déjà, cela donnera une erreur ignorée ou on peut utiliser DROP avant, mais on garde simple)

-- (Optionnel) Lecture publique
-- DROP POLICY IF EXISTS "Public can read comments" ON comments;
-- CREATE POLICY "Public can read comments" ON comments FOR SELECT TO public USING (true);

-- (Optionnel) Insertion
-- DROP POLICY IF EXISTS "Users can insert comments" ON comments;
-- CREATE POLICY "Users can insert comments" ON comments FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);

-- (Optionnel) Mise à jour de ses propres commentaires
-- DROP POLICY IF EXISTS "Users can update own comments" ON comments;
-- CREATE POLICY "Users can update own comments" ON comments FOR UPDATE TO authenticated USING (auth.uid() = user_id);
