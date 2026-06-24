/* 
* +==== BEGIN AsperHeader =================+
* LOGO:
* ..........####...####..........
* ......###.....#.#########......
* ....##........#.###########....
* ...#..........#.############...
* ...#..........#.#####.######...
* ..#.....##....#.###..#...####..
* .#.....#.##...#.##..##########.
* #.....##########....##...######
* #.....#...##..#.##..####.######
* .#...##....##.#.##..###..#####.
* ..#.##......#.#.####...######..
* ..#...........#.#############..
* ..#...........#.#############..
* ...##.........#.############...
* ......#.......#.#########......
* .......#......#.########.......
* .........#####...#####.........
* /STOP
* PROJECT: AsperHeader
* FILE: supabase_admins_table.sql
* CREATION DATE: 24-06-2026
* LAST Modified: 12:49:34 24-06-2026
* DESCRIPTION:
* 
* /STOP
* COPYRIGHT: (c) Asperguide
* PURPOSE:  
* // AR
* +==== END AsperHeader =================+
*/ 
-- =====================================================
-- GoDeliver — Création de la table `admins` (TOTALEMENT SÉPARÉE)
-- Exécuter dans l'éditeur SQL Supabase Dashboard
-- =====================================================

-- 1. Nettoyage si la table existait déjà (ATTENTION: supprime les anciennes données admin)
DROP TABLE IF EXISTS public.admins CASCADE;

-- 2. Création de la table admins avec ses propres infos
CREATE TABLE public.admins (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    admin_level TEXT NOT NULL CHECK (admin_level IN ('admin1', 'admin2', 'admin3', 'super_admin')),
    last_seen TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Activer la RLS
ALTER TABLE public.admins ENABLE ROW LEVEL SECURITY;

-- 4. Politiques de sécurité
-- Seuls les administrateurs peuvent lire la table
CREATE POLICY "Les administrateurs peuvent lire la table admins"
ON public.admins
FOR SELECT
USING (
    auth.uid() IN (SELECT id FROM public.admins)
);

-- Seuls les Super Admins peuvent modifier (INSERT/UPDATE/DELETE)
-- Remarque : Pour le premier Super Admin, vous devrez utiliser une commande avec "postgres" (voir ci-dessous)
CREATE POLICY "Seuls les super_admin peuvent modifier"
ON public.admins
FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM public.admins 
        WHERE id = auth.uid() AND admin_level = 'super_admin'
    )
);

-- 5. Index pour optimiser les recherches
CREATE INDEX IF NOT EXISTS idx_admins_email ON public.admins(email);
CREATE INDEX IF NOT EXISTS idx_admins_level ON public.admins(admin_level);

-- =====================================================
-- COMMENT INITIALISER LE PREMIER SUPER ADMIN ?
-- =====================================================
-- 1. Allez dans Authentication > Users et créez un utilisateur
--    avec l'email et le mot de passe de votre choix.
-- 2. Copiez son User UID.
-- 3. Remplacez les valeurs ci-dessous et exécutez cette requête :
--
-- INSERT INTO public.admins (id, email, first_name, last_name, admin_level)
-- VALUES ('VOTRE_UID_ICI', 'votre@email.com', 'Mon', 'Nom', 'super_admin');
-- =====================================================
