-- GoDeliver — Destinataire et distance enregistrés dans la commande (rejouable)
alter table public.livraisons add column if not exists distance_km      numeric;
alter table public.livraisons add column if not exists nom_destinataire text;
alter table public.livraisons add column if not exists tel_destinataire text;
