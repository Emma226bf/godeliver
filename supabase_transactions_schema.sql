-- ═══════════════════════════════════════════════════════════════════
-- SCRIPT DE CRÉATION DE LA TABLE "transactions"
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ═══════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    type TEXT NOT NULL, -- Exemples: 'Dépôt', 'Retrait', 'Paiement'
    amount INTEGER NOT NULL DEFAULT 0,
    payment_method TEXT NOT NULL DEFAULT 'Mobile Money',
    status TEXT NOT NULL DEFAULT 'Pending',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ───────────────────────────────────────────────────────────────────
-- Activer Realtime pour pouvoir écouter les changements
-- ───────────────────────────────────────────────────────────────────
ALTER PUBLICATION supabase_realtime ADD TABLE public.transactions;

-- ───────────────────────────────────────────────────────────────────
-- Row Level Security (RLS)
-- ───────────────────────────────────────────────────────────────────
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow authenticated read on transactions" ON public.transactions;
DROP POLICY IF EXISTS "Allow authenticated insert on transactions" ON public.transactions;
DROP POLICY IF EXISTS "Allow authenticated update on transactions" ON public.transactions;

-- Lecture : tous les utilisateurs authentifiés peuvent lire les transactions (ou adapter selon le besoin)
CREATE POLICY "Allow authenticated read on transactions"
    ON public.transactions FOR SELECT TO authenticated USING (true);

-- Insertion : un utilisateur authentifié peut créer une transaction
CREATE POLICY "Allow authenticated insert on transactions"
    ON public.transactions FOR INSERT TO authenticated WITH CHECK (true);

-- Mise à jour : autoriser la mise à jour (ex: par l'admin pour changer le statut)
CREATE POLICY "Allow authenticated update on transactions"
    ON public.transactions FOR UPDATE TO authenticated USING (true) WITH CHECK (true);
