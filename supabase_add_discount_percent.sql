-- ==============================================================================
-- AJOUT DE LA COLONNE discount_percent DANS LA TABLE products
-- À exécuter dans Supabase SQL Editor pour activer les promotions sur les produits
-- ==============================================================================

-- 1. Ajouter la colonne discount_percent (% de réduction, ex: 10 = 10%)
ALTER TABLE public.products
ADD COLUMN IF NOT EXISTS discount_percent INTEGER DEFAULT NULL CHECK (discount_percent IS NULL OR (discount_percent >= 0 AND discount_percent <= 100));

-- 2. Commentaire
COMMENT ON COLUMN public.products.discount_percent IS 'Pourcentage de réduction promotionnelle (0-100). NULL = pas de promo active.';

-- 3. Exemple : appliquer une promo de 15% sur un produit spécifique
-- UPDATE public.products SET discount_percent = 15 WHERE id = 'VOTRE_PRODUIT_ID';

-- 4. Exemple : retirer une promo
-- UPDATE public.products SET discount_percent = NULL WHERE id = 'VOTRE_PRODUIT_ID';

-- 5. Rafraîchir le cache du schéma PostgREST
NOTIFY pgrst, 'reload schema';
