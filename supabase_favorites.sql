-- Table des favoris utilisateur
CREATE TABLE IF NOT EXISTS favorites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, product_id)
);

-- Activer RLS
ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

-- Un utilisateur ne voit que ses propres favoris
CREATE POLICY "favorites_select" ON favorites
  FOR SELECT USING (auth.uid() = user_id);

-- Un utilisateur peut ajouter ses propres favoris
CREATE POLICY "favorites_insert" ON favorites
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Un utilisateur peut supprimer ses propres favoris
CREATE POLICY "favorites_delete" ON favorites
  FOR DELETE USING (auth.uid() = user_id);

-- Rafraîchir le cache
NOTIFY pgrst, 'reload schema';
