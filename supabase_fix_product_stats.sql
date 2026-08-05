-- ==============================================================================
-- SCRIPT : Colonnes statistiques produit (likes_count, views_count, initial_stock)
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ==============================================================================

-- 1. S'assurer que la colonne likes_count existe sur products
ALTER TABLE products ADD COLUMN IF NOT EXISTS likes_count INTEGER DEFAULT 0;
UPDATE products SET likes_count = 0 WHERE likes_count IS NULL;

-- 2. S'assurer que la colonne views_count existe sur products
ALTER TABLE products ADD COLUMN IF NOT EXISTS views_count INTEGER DEFAULT 0;
UPDATE products SET views_count = 0 WHERE views_count IS NULL;

-- 3. S'assurer que initial_stock existe et est bien initialisé
ALTER TABLE products ADD COLUMN IF NOT EXISTS initial_stock INTEGER;

-- ⚠️ IMPORTANT : Pour tous les produits existants dont initial_stock est NULL,
-- on fixe initial_stock = stock actuel (aucune vente comptabilisée)
-- Cela reset le compteur de ventes, mais c'est nécessaire pour partir sur une base saine.
UPDATE products 
SET initial_stock = stock 
WHERE initial_stock IS NULL;

-- Pour les produits dont initial_stock = 0 ET stock > 0 (cas de mauvaise init)
UPDATE products 
SET initial_stock = stock 
WHERE initial_stock = 0 AND stock > 0;

-- 4. Trigger pour auto-remplir initial_stock lors d'un INSERT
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

-- 5. Politique RLS : autoriser la mise à jour des stats produit
DROP POLICY IF EXISTS "Authenticated can update product stats" ON products;
CREATE POLICY "Authenticated can update product stats"
ON products FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

-- 6. Rafraîchir le cache du schéma Supabase
NOTIFY pgrst, 'reload schema';

-- Vérification
SELECT id, name, stock, initial_stock, likes_count, views_count
FROM products
ORDER BY created_at DESC
LIMIT 10;
