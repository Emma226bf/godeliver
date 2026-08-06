-- ==============================================================================
-- SCRIPT DE MISE À JOUR : initial_stock + décrémentation du stock
-- À exécuter dans l'éditeur SQL de Supabase (SQL Editor)
-- ==============================================================================

-- -----------------------------------------------------------------------
-- PARTIE 1 : Ajouter la colonne initial_stock
-- -----------------------------------------------------------------------

-- Ajouter initial_stock si elle n'existe pas encore
ALTER TABLE products
ADD COLUMN IF NOT EXISTS initial_stock INTEGER;

-- Initialiser initial_stock avec la valeur actuelle de stock (produits existants)
UPDATE products
SET initial_stock = stock
WHERE initial_stock IS NULL;

-- Trigger : auto-remplir initial_stock lors d'un INSERT si non fourni
CREATE OR REPLACE FUNCTION set_initial_stock()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.initial_stock IS NULL THEN
    NEW.initial_stock = NEW.stock;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_set_initial_stock ON products;

CREATE TRIGGER trg_set_initial_stock
BEFORE INSERT ON products
FOR EACH ROW
EXECUTE FUNCTION set_initial_stock();

-- -----------------------------------------------------------------------
-- PARTIE 2 : Fonction RPC pour décrémenter le stock (contourne la RLS)
-- -----------------------------------------------------------------------

DROP FUNCTION IF EXISTS decrement_product_stock(UUID, INTEGER);

-- SECURITY DEFINER : exécute avec les droits du propriétaire => bypasse la RLS
CREATE OR REPLACE FUNCTION decrement_product_stock(
  p_product_id UUID,
  p_quantity INTEGER
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_stock INTEGER;
BEGIN
  SELECT stock INTO current_stock
  FROM products
  WHERE id = p_product_id;

  IF current_stock IS NOT NULL THEN
    UPDATE products
    SET stock = GREATEST(0, current_stock - p_quantity)
    WHERE id = p_product_id;
  END IF;
END;
$$;

-- Accorder l'exécution à tous les utilisateurs
GRANT EXECUTE ON FUNCTION decrement_product_stock(UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION decrement_product_stock(UUID, INTEGER) TO anon;

-- -----------------------------------------------------------------------
-- PARTIE 3 : Politique RLS pour les mises à jour directes (fallback)
-- -----------------------------------------------------------------------

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Permettre à tout utilisateur authentifié de mettre à jour le stock
DROP POLICY IF EXISTS "Authenticated can decrement stock" ON products;

CREATE POLICY "Authenticated can decrement stock"
ON products FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

-- -----------------------------------------------------------------------
-- VÉRIFICATION
-- -----------------------------------------------------------------------
SELECT id, name, stock, initial_stock
FROM products
ORDER BY created_at DESC
LIMIT 10;

-- -----------------------------------------------------------------------
-- PARTIE 4 : Fonction RPC pour incrémenter total_sales dans shops
-- -----------------------------------------------------------------------

DROP FUNCTION IF EXISTS increment_shop_sales(UUID, INTEGER);

-- SECURITY DEFINER : exécute avec les droits du propriétaire => bypasse la RLS
CREATE OR REPLACE FUNCTION increment_shop_sales(
  p_shop_id UUID,
  p_quantity INTEGER
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE shops
  SET total_sales = COALESCE(total_sales, 0) + p_quantity
  WHERE id = p_shop_id;
END;
$$;

-- Accorder l'exécution aux utilisateurs authentifiés
GRANT EXECUTE ON FUNCTION increment_shop_sales(UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION increment_shop_sales(UUID, INTEGER) TO anon;

-- S'assurer que la colonne total_sales existe dans shops
ALTER TABLE shops
ADD COLUMN IF NOT EXISTS total_sales INTEGER DEFAULT 0;

-- Vérification
SELECT id, name, total_sales
FROM shops
ORDER BY created_at DESC
LIMIT 10;
