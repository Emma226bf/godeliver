-- ═══════════════════════════════════════════════════════════════════
-- SCRIPT DE CORRECTION DU SCHÉMA GODELIVER
-- À exécuter dans : Supabase Dashboard → SQL Editor
-- ═══════════════════════════════════════════════════════════════════

-- ───────────────────────────────────────────────────────────────────
-- 1. TABLE "orders" — Commandes / Demandes de livraison
--    Ajouter les colonnes manquantes si elles n'existent pas
-- ───────────────────────────────────────────────────────────────────

-- Créer la table si elle n'existe pas
CREATE TABLE IF NOT EXISTS public.orders (
    id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    acheteur_nom     TEXT NOT NULL DEFAULT 'Acheteur',
    livreur_id       UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    livreur_nom      TEXT,
    articles         JSONB NOT NULL DEFAULT '[]'::jsonb,
    montant_total    INTEGER NOT NULL DEFAULT 0,
    frais_livraison  INTEGER NOT NULL DEFAULT 0,
    adresse_livraison TEXT NOT NULL DEFAULT '',
    statut           TEXT NOT NULL DEFAULT 'enAttente',
    message_refus    TEXT,
    created_at       TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Ajouter colonnes manquantes si la table existe déjà avec un autre schéma
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS acheteur_nom     TEXT NOT NULL DEFAULT 'Acheteur';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS livreur_nom      TEXT;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS articles         JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS montant_total    INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS frais_livraison  INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS adresse_livraison TEXT NOT NULL DEFAULT '';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS statut           TEXT NOT NULL DEFAULT 'enAttente';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS message_refus    TEXT;

-- ───────────────────────────────────────────────────────────────────
-- 2. TABLE "notifications" — Notifications in-app
-- ───────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.notifications (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    titre        TEXT NOT NULL,
    corps        TEXT NOT NULL,
    type         TEXT NOT NULL DEFAULT 'nouveauMessage',
    reference_id UUID,
    lue          BOOLEAN NOT NULL DEFAULT false,
    created_at   TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index pour accélérer les requêtes par utilisateur
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON public.notifications(created_at DESC);

-- ───────────────────────────────────────────────────────────────────
-- 3. Activer Realtime sur les deux tables
-- ───────────────────────────────────────────────────────────────────

ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;

-- ───────────────────────────────────────────────────────────────────
-- 4. Row Level Security (RLS) — orders
-- ───────────────────────────────────────────────────────────────────

ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow authenticated read orders" ON public.orders;
DROP POLICY IF EXISTS "Allow authenticated insert orders" ON public.orders;
DROP POLICY IF EXISTS "Allow authenticated update orders" ON public.orders;

CREATE POLICY "Allow authenticated read orders"
    ON public.orders FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow authenticated insert orders"
    ON public.orders FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Allow authenticated update orders"
    ON public.orders FOR UPDATE TO authenticated USING (true) WITH CHECK (true);

-- ───────────────────────────────────────────────────────────────────
-- 5. Row Level Security (RLS) — notifications
-- ───────────────────────────────────────────────────────────────────

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Livreur lit ses notifs" ON public.notifications;
DROP POLICY IF EXISTS "Utilisateur insère notifs" ON public.notifications;
DROP POLICY IF EXISTS "Utilisateur met à jour ses notifs" ON public.notifications;
DROP POLICY IF EXISTS "Utilisateur supprime ses notifs" ON public.notifications;

-- Chaque utilisateur voit uniquement ses notifications
CREATE POLICY "Livreur lit ses notifs"
    ON public.notifications FOR SELECT TO authenticated
    USING (user_id = auth.uid());

-- Tout utilisateur authentifié peut insérer (pour envoyer des notifs)
CREATE POLICY "Utilisateur insère notifs"
    ON public.notifications FOR INSERT TO authenticated
    WITH CHECK (true);

-- Chaque utilisateur peut marquer ses notifs comme lues
CREATE POLICY "Utilisateur met à jour ses notifs"
    ON public.notifications FOR UPDATE TO authenticated
    USING (user_id = auth.uid());

-- Chaque utilisateur peut supprimer ses propres notifs
CREATE POLICY "Utilisateur supprime ses notifs"
    ON public.notifications FOR DELETE TO authenticated
    USING (user_id = auth.uid());
