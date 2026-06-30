-- ==============================================================================
-- SCRIPT DE MISE À JOUR : Système de notation des boutiques
-- À exécuter dans l'éditeur SQL de Supabase (SQL Editor)
-- ==============================================================================

-- 1. Création de la table shop_ratings
CREATE TABLE IF NOT EXISTS shop_ratings (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    -- Un utilisateur ne peut donner qu'une seule note par boutique
    UNIQUE(shop_id, user_id)
);

-- 2. Activer RLS sur la nouvelle table
ALTER TABLE shop_ratings ENABLE ROW LEVEL SECURITY;

-- Autoriser la lecture publique
DROP POLICY IF EXISTS "Public can read shop ratings" ON shop_ratings;
CREATE POLICY "Public can read shop ratings" 
ON shop_ratings FOR SELECT TO public 
USING (true);

-- Autoriser l'insertion pour les utilisateurs authentifiés
DROP POLICY IF EXISTS "Users can insert their own ratings" ON shop_ratings;
CREATE POLICY "Users can insert their own ratings" 
ON shop_ratings FOR INSERT TO authenticated 
WITH CHECK (auth.uid() = user_id);

-- Autoriser la mise à jour de leurs propres notes
DROP POLICY IF EXISTS "Users can update their own ratings" ON shop_ratings;
CREATE POLICY "Users can update their own ratings" 
ON shop_ratings FOR UPDATE TO authenticated 
USING (auth.uid() = user_id);

-- Autoriser la suppression de leurs propres notes
DROP POLICY IF EXISTS "Users can delete their own ratings" ON shop_ratings;
CREATE POLICY "Users can delete their own ratings" 
ON shop_ratings FOR DELETE TO authenticated 
USING (auth.uid() = user_id);

-- 3. Fonction pour calculer et mettre à jour la note moyenne de la boutique
CREATE OR REPLACE FUNCTION update_shop_average_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_shop_id UUID;
    v_avg_rating NUMERIC;
BEGIN
    -- Récupérer le shop_id selon l'opération
    IF TG_OP = 'DELETE' THEN
        v_shop_id := OLD.shop_id;
    ELSE
        v_shop_id := NEW.shop_id;
    END IF;

    -- Calculer la nouvelle moyenne
    SELECT ROUND(AVG(rating)::NUMERIC, 1) INTO v_avg_rating
    FROM shop_ratings
    WHERE shop_id = v_shop_id;

    -- S'il n'y a plus de notes, remettre à 0 (ou NULL selon la préférence)
    IF v_avg_rating IS NULL THEN
        v_avg_rating := 0;
    END IF;

    -- Mettre à jour la table shops
    UPDATE shops
    SET rating = v_avg_rating
    WHERE id = v_shop_id;

    RETURN NULL; -- AFTER trigger
END;
$$;

-- 4. Créer le trigger sur shop_ratings
DROP TRIGGER IF EXISTS trigger_update_shop_rating ON shop_ratings;
CREATE TRIGGER trigger_update_shop_rating
AFTER INSERT OR UPDATE OR DELETE ON shop_ratings
FOR EACH ROW
EXECUTE FUNCTION update_shop_average_rating();
