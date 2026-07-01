-- ==============================================================================
-- SCRIPT DE MISE À JOUR : Ventes et Notes des boutiques
-- À exécuter dans l'éditeur SQL de Supabase (SQL Editor)
-- ==============================================================================

-- -----------------------------------------------------------------------
-- PARTIE 1 : Automatiser l'incrémentation des ventes (total_sales)
-- -----------------------------------------------------------------------

-- 1. S'assurer que la colonne total_sales existe sur shops et vaut au moins 0
ALTER TABLE shops ADD COLUMN IF NOT EXISTS total_sales INTEGER DEFAULT 0;
UPDATE shops SET total_sales = 0 WHERE total_sales IS NULL;

-- 2. Créer une fonction qui sera appelée à chaque nouvelle commande
CREATE OR REPLACE FUNCTION increment_shop_sales()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Si la commande est insérée avec un shop_id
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
-- PARTIE 2 : Initialiser la Note (rating) pour qu'elle ne soit pas à 0
-- -----------------------------------------------------------------------

-- S'assurer que la colonne rating existe
ALTER TABLE shops ADD COLUMN IF NOT EXISTS rating NUMERIC(3, 1) DEFAULT 4.5;

-- Donner une note par défaut de 4.5 ou 5.0 aux boutiques qui ont 0 ou NULL
-- (Pour l'instant, comme il n'y a pas encore d'écran "Noter la boutique" dans l'application,
-- on attribue une note par défaut pour que ce soit plus joli dans l'interface)
UPDATE shops 
SET rating = 4.8 
WHERE rating IS NULL OR rating = 0;
