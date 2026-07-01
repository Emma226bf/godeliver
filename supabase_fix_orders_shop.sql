-- 1. Ajouter la colonne shop_id à la table orders (si elle n'existe pas)
ALTER TABLE orders ADD COLUMN IF NOT EXISTS shop_id UUID REFERENCES shops(id) ON DELETE SET NULL;

-- 2. Rafraîchir le cache du schéma Supabase
NOTIFY pgrst, 'reload schema';
