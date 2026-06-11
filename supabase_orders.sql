-- Create the orders table
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    acheteur_nom TEXT NOT NULL,
    livreur_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    livreur_nom TEXT,
    articles JSONB NOT NULL DEFAULT '[]'::jsonb,
    montant_total INTEGER NOT NULL,
    frais_livraison INTEGER NOT NULL,
    adresse_livraison TEXT NOT NULL,
    statut TEXT NOT NULL DEFAULT 'enAttente',
    message_refus TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;

-- Row Level Security (RLS)
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Allow read access to authenticated users
CREATE POLICY "Allow authenticated read" ON public.orders
FOR SELECT TO authenticated USING (true);

-- Allow insert access to authenticated users
CREATE POLICY "Allow authenticated insert" ON public.orders
FOR INSERT TO authenticated WITH CHECK (true);

-- Allow update access to authenticated users
CREATE POLICY "Allow authenticated update" ON public.orders
FOR UPDATE TO authenticated USING (true) WITH CHECK (true);
