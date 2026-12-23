-- =====================================================================
-- Données fictives pour le développement. NE PAS lancer en production.
-- Mot de passe de tous les comptes : Demo-LiVrai-2026
-- À lancer avec le compte livrai_migration, sur une base vide, après V2.
-- =====================================================================
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgcrypto; -- sert ici à créer les empreintes BCrypt

INSERT INTO utilisateur (email, mot_de_passe_empreinte, nom, prenom, role, administrateur)
SELECT v.email, crypt('Demo-LiVrai-2026', gen_salt('bf', 10)), v.nom, v.prenom, v.role, v.administrateur
FROM (VALUES
    ('commercial@livrai.test', 'Petit',  'Camille', 'COMMERCIAL', TRUE),
    ('livraisons@livrai.test', 'Moreau', 'Sacha',   'LIVRAISONS', FALSE),
    ('contact@durand.test',    'Durand', 'Alix',    'CLIENT',     FALSE),
    ('contact@martin.test',    'Martin', 'Lou',     'CLIENT',     FALSE)
) AS v (email, nom, prenom, role, administrateur);

INSERT INTO client (utilisateur_id, raison_sociale, siret, adresse_rue, adresse_code_postal, adresse_ville, mode_gestion, conditions_acceptees_le)
SELECT u.id, v.raison_sociale, v.siret, v.rue, v.code_postal, v.ville, v.mode_gestion, v.conditions
FROM (VALUES
    ('contact@durand.test', 'Durand Meubles', '00000000000001', '1 rue des Ateliers', '37000', 'Tours',   'AUTONOME', now()),
    ('contact@martin.test', 'Boulons Martin', '00000000000002', '2 rue des Forges',   '45000', 'Orléans', 'SUIVI',    NULL)
) AS v (email, raison_sociale, siret, rue, code_postal, ville, mode_gestion, conditions)
JOIN utilisateur u ON u.email = v.email;

INSERT INTO livraison (client_id, volume_m3, poids_kg, depart_rue, depart_code_postal, depart_ville, arrivee_rue, arrivee_code_postal, arrivee_ville, date_souhaitee, statut, motif_refus, cree_le)
SELECT c.id, v.volume, v.poids, c.adresse_rue, c.adresse_code_postal, c.adresse_ville, '10 avenue du Port', '44000', 'Nantes', current_date + 7, v.statut, v.motif, now() - INTERVAL '2 days'
FROM (VALUES
    ('Durand Meubles', 12.50, 340.00, 'EN_ATTENTE', NULL),
    ('Durand Meubles',  7.00, 150.00, 'LIVREE',     NULL),
    ('Boulons Martin',  2.00, 900.00, 'REFUSEE',    'Aucun véhicule adapté à cette date')
) AS v (raison_sociale, volume, poids, statut, motif)
JOIN client c ON c.raison_sociale = v.raison_sociale;

-- Historique : la création est faite par le client, la suite par le service Livraisons
INSERT INTO livraison_etape (livraison_id, statut, survenue_le, utilisateur_id)
SELECT l.id, e.statut, l.cree_le + e.ordre * INTERVAL '1 hour',
       CASE WHEN e.statut = 'EN_ATTENTE' THEN c.utilisateur_id
            ELSE (SELECT id FROM utilisateur WHERE email = 'livraisons@livrai.test') END
FROM livraison l
JOIN client c ON c.id = l.client_id
JOIN (VALUES
    ('EN_ATTENTE', 'EN_ATTENTE', 0),
    ('REFUSEE', 'EN_ATTENTE', 0), ('REFUSEE', 'REFUSEE', 1),
    ('LIVREE', 'EN_ATTENTE', 0), ('LIVREE', 'ACCEPTEE', 1), ('LIVREE', 'EN_LIVRAISON', 2), ('LIVREE', 'LIVREE', 3)
) AS e (statut_final, statut, ordre) ON e.statut_final = l.statut;

-- Facture de la livraison terminée
INSERT INTO facture (numero, livraison_id, client_id, montant_ht, client_raison_sociale, client_siret, client_adresse, emise_par)
SELECT 'F-' || extract(year FROM now()) || '-00001', l.id, c.id, 210.50, c.raison_sociale, c.siret,
       c.adresse_rue || ', ' || c.adresse_code_postal || ' ' || c.adresse_ville,
       (SELECT id FROM utilisateur WHERE email = 'livraisons@livrai.test')
FROM livraison l JOIN client c ON c.id = l.client_id
WHERE l.statut = 'LIVREE';
COMMIT;
