-- ==============================================================================
-- CORRECTION : Trigger increment_shop_sales sur la bonne table (livraisons)
-- 
-- PROBLÈME : Le trigger existant est sur la table "orders" mais l'application
--            insère toujours dans la table "livraisons". De plus, le shop_id
--            est stocké dans la colonne "nom_boutique" (pas "shop_id").
--
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ==============================================================================

-- -----------------------------------------------------------------------
-- PARTIE 1 : Supprimer l'ancien trigger (mauvaise table)
-- -----------------------------------------------------------------------

DROP TRIGGER IF EXISTS on_order_created_increment_sales ON orders;
DROP TRIGGER IF EXISTS on_livraison_created_increment_sales ON livraisons;

-- -----------------------------------------------------------------------
-- PARTIE 2 : Recréer la fonction trigger pour la table "livraisons"
--            (nom_boutique contient le shop_id sous forme de texte)
-- -----------------------------------------------------------------------

CREATE OR REPLACE FUNCTION increment_shop_sales_on_livraison()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_shop_id UUID;
BEGIN
  -- nom_boutique stocke le shop_id (UUID en TEXT) dans livraisons
  IF NEW.nom_boutique IS NOT NULL AND NEW.nom_boutique != '' THEN
    BEGIN
      v_shop_id := NEW.nom_boutique::UUID;
      UPDATE shops
      SET total_sales = COALESCE(total_sales, 0) + 1
      WHERE id = v_shop_id;
    EXCEPTION WHEN invalid_text_representation THEN
      -- nom_boutique contient un nom (pas un UUID) → ignorer
      NULL;
    END;
  END IF;
  RETURN NEW;
END;
$$;

-- -----------------------------------------------------------------------
-- PARTIE 3 : Créer le trigger sur la bonne table : "livraisons"
-- -----------------------------------------------------------------------

CREATE TRIGGER on_livraison_created_increment_sales
AFTER INSERT ON livraisons
FOR EACH ROW
EXECUTE FUNCTION increment_shop_sales_on_livraison();

-- -----------------------------------------------------------------------
-- PARTIE 4 : S'assurer que total_sales existe et a une valeur par défaut
-- -----------------------------------------------------------------------

ALTER TABLE shops ADD COLUMN IF NOT EXISTS total_sales INTEGER DEFAULT 0;
UPDATE shops SET total_sales = 0 WHERE total_sales IS NULL;

-- -----------------------------------------------------------------------
-- VÉRIFICATION : Voir les boutiques et leur compteur de ventes
-- -----------------------------------------------------------------------
SELECT id, name, total_sales
FROM shops
ORDER BY total_sales DESC
LIMIT 10;
