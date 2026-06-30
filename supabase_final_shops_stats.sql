-- ==============================================================================
-- SCRIPT COMPLET : Ventes automatiques et Système de notation
-- ==============================================================================

-- -----------------------------------------------------------------------
-- PARTIE 1 : Automatiser l'incrémentation des ventes (total_sales)
-- -----------------------------------------------------------------------

-- 1. S'assurer que la colonne total_sales existe sur shops
ALTER TABLE shops ADD COLUMN IF NOT EXISTS total_sales INTEGER DEFAULT 0;
UPDATE shops SET total_sales = 0 WHERE total_sales IS NULL;

-- 2. Créer une fonction pour incrémenter les ventes
CREATE OR REPLACE FUNCTION increment_shop_sales()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  IF NEW.shop_id IS NOT NULL THEN
    UPDATE shops
    SET total_sales = COALESCE(total_sales, 0) + 1
    WHERE id = NEW.shop_id;
  END IF;
  RETURN NEW;
END;
$$;

-- 3. Créer le trigger sur la table orders
DROP TRIGGER IF EXISTS on_order_created_increment_sales ON orders;
CREATE TRIGGER on_order_created_increment_sales
AFTER INSERT ON orders
FOR EACH ROW
EXECUTE FUNCTION increment_shop_sales();

-- -----------------------------------------------------------------------
-- PARTIE 2 : Système de notation réel (rating)
-- -----------------------------------------------------------------------

-- 1. S'assurer que la colonne rating existe dans shops
ALTER TABLE shops ADD COLUMN IF NOT EXISTS rating NUMERIC(3, 1) DEFAULT 0;

-- 2. Création de la table shop_ratings pour stocker les avis des clients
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

-- 3. Activer RLS sur la table
ALTER TABLE shop_ratings ENABLE ROW LEVEL SECURITY;

-- 4. Politiques de sécurité (RLS)
DROP POLICY IF EXISTS "Public can read shop ratings" ON shop_ratings;
CREATE POLICY "Public can read shop ratings" ON shop_ratings FOR SELECT TO public USING (true);

DROP POLICY IF EXISTS "Users can insert their own ratings" ON shop_ratings;
CREATE POLICY "Users can insert their own ratings" ON shop_ratings FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own ratings" ON shop_ratings;
CREATE POLICY "Users can update their own ratings" ON shop_ratings FOR UPDATE TO authenticated USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own ratings" ON shop_ratings;
CREATE POLICY "Users can delete their own ratings" ON shop_ratings FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- 5. Fonction pour calculer et mettre à jour la note moyenne de la boutique
CREATE OR REPLACE FUNCTION update_shop_average_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_shop_id UUID;
    v_avg_rating NUMERIC;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_shop_id := OLD.shop_id;
    ELSE
        v_shop_id := NEW.shop_id;
    END IF;

    SELECT ROUND(AVG(rating)::NUMERIC, 1) INTO v_avg_rating
    FROM shop_ratings
    WHERE shop_id = v_shop_id;

    IF v_avg_rating IS NULL THEN
        v_avg_rating := 0;
    END IF;

    UPDATE shops SET rating = v_avg_rating WHERE id = v_shop_id;
    RETURN NULL;
END;
$$;

-- 6. Créer le trigger sur shop_ratings
DROP TRIGGER IF EXISTS trigger_update_shop_rating ON shop_ratings;
CREATE TRIGGER trigger_update_shop_rating
AFTER INSERT OR UPDATE OR DELETE ON shop_ratings
FOR EACH ROW
EXECUTE FUNCTION update_shop_average_rating();
