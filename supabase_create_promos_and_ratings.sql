-- ==============================================================================
-- SCRIPT DE MIGRATION & CORRECTION DU SCHÉMA
-- À exécuter dans Supabase (SQL Editor) pour résoudre toutes les erreurs de table
-- ==============================================================================

-- -----------------------------------------------------------------------
-- 1. TABLE promos — Créer la table promotions
-- -----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.promos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shop_id UUID REFERENCES public.shops(id) ON DELETE CASCADE,
    titre TEXT NOT NULL,
    description TEXT,
    code TEXT,
    reduction_pourcentage INTEGER,
    active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.promos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public view promos" ON public.promos;
CREATE POLICY "Public view promos" ON public.promos FOR SELECT USING (true);

DROP POLICY IF EXISTS "Auth insert/update promos" ON public.promos;
CREATE POLICY "Auth insert/update promos" ON public.promos FOR ALL TO authenticated USING (true);


-- -----------------------------------------------------------------------
-- 2. TABLE shop_ratings — Corriger la relation avec profiles(id)
-- -----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.shop_ratings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shop_id UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(shop_id, user_id)
);

ALTER TABLE public.shop_ratings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public view ratings" ON public.shop_ratings;
CREATE POLICY "Public view ratings" ON public.shop_ratings FOR SELECT USING (true);

DROP POLICY IF EXISTS "Auth insert/update ratings" ON public.shop_ratings;
CREATE POLICY "Auth insert/update ratings" ON public.shop_ratings FOR ALL TO authenticated USING (true);


-- -----------------------------------------------------------------------
-- 3. Rafraîchir le cache du schéma PostgREST
-- -----------------------------------------------------------------------
NOTIFY pgrst, 'reload schema';
