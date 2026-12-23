-- =====================================================================
-- V2 : index pour les recherches fréquentes, puis droits de l'application
-- À lancer avec le compte livrai_migration, après V1.
-- =====================================================================

-- Un email est unique, sans tenir compte des majuscules
CREATE UNIQUE INDEX uq_utilisateur_email ON utilisateur (lower(email));

-- Un client affiche ses livraisons, de la plus récente à la plus ancienne
CREATE INDEX ix_livraison_client ON livraison (client_id, cree_le DESC);

-- Le service Livraisons filtre par statut, par exemple les demandes en attente
CREATE INDEX ix_livraison_statut ON livraison (statut, cree_le DESC);

-- Un client affiche ses factures
CREATE INDEX ix_facture_client ON facture (client_id, emise_le DESC);

-- L'application lit et écrit les données, sans pouvoir modifier la structure
GRANT USAGE ON SCHEMA public TO livrai_app;
GRANT SELECT, INSERT, UPDATE ON utilisateur, client, livraison TO livrai_app;
-- L'historique et les factures ne peuvent être ni modifiés ni supprimés
GRANT SELECT, INSERT ON livraison_etape, facture TO livrai_app;
