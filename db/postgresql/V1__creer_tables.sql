-- =====================================================================
-- V1 : tables, relations et contraintes
-- À lancer avec le compte livrai_migration, sur la base livrai.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Module comptes
-- ---------------------------------------------------------------------
CREATE TABLE utilisateur (
    id                     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email                  VARCHAR(254) NOT NULL,
    mot_de_passe_empreinte VARCHAR(255),
    nom                    VARCHAR(100) NOT NULL,
    prenom                 VARCHAR(100) NOT NULL,
    role                   VARCHAR(20)  NOT NULL,
    administrateur         BOOLEAN      NOT NULL DEFAULT FALSE,
    actif                  BOOLEAN      NOT NULL DEFAULT TRUE,
    jetons_valides_depuis  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    cree_le                TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_utilisateur_email CHECK (email LIKE '%_@_%'),
    CONSTRAINT ck_utilisateur_role  CHECK (role IN ('CLIENT', 'COMMERCIAL', 'LIVRAISONS')),
    -- Le droit d'administration est réservé aux employés
    CONSTRAINT ck_utilisateur_admin CHECK (NOT administrateur OR role <> 'CLIENT')
);
COMMENT ON COLUMN utilisateur.mot_de_passe_empreinte IS 'Empreinte, jamais le mot de passe. Vide tant que l''utilisateur ne l''a pas choisi : connexion impossible';
COMMENT ON COLUMN utilisateur.jetons_valides_depuis IS 'Tout jeton émis avant cette date est refusé au renouvellement : déconnexion, nouveau mot de passe';

-- ---------------------------------------------------------------------
-- Module clients
-- ---------------------------------------------------------------------
CREATE TABLE client (
    id                       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id           BIGINT       NOT NULL UNIQUE REFERENCES utilisateur (id),
    raison_sociale           VARCHAR(150) NOT NULL,
    siret                    CHAR(14)     UNIQUE,
    telephone                VARCHAR(20),
    adresse_rue              VARCHAR(200) NOT NULL,
    adresse_code_postal      VARCHAR(10)  NOT NULL,
    adresse_ville            VARCHAR(100) NOT NULL,
    mode_gestion             VARCHAR(20)  NOT NULL,
    conditions_acceptees_le  TIMESTAMPTZ,
    cree_le                  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_client_siret        CHECK (siret ~ '^[0-9]{14}$'),
    CONSTRAINT ck_client_mode_gestion CHECK (mode_gestion IN ('AUTONOME', 'SUIVI'))
);
COMMENT ON COLUMN client.mode_gestion IS 'AUTONOME : gère seul son compte. SUIVI : accompagné par le service commercial';

-- ---------------------------------------------------------------------
-- Module livraisons
-- ---------------------------------------------------------------------
CREATE TABLE livraison (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id           BIGINT        NOT NULL REFERENCES client (id),
    volume_m3           NUMERIC(8, 2) NOT NULL,
    poids_kg            NUMERIC(10, 2) NOT NULL,
    depart_rue          VARCHAR(200)  NOT NULL,
    depart_code_postal  VARCHAR(10)   NOT NULL,
    depart_ville        VARCHAR(100)  NOT NULL,
    arrivee_rue         VARCHAR(200)  NOT NULL,
    arrivee_code_postal VARCHAR(10)   NOT NULL,
    arrivee_ville       VARCHAR(100)  NOT NULL,
    date_souhaitee      DATE          NOT NULL,
    statut              VARCHAR(20)   NOT NULL DEFAULT 'EN_ATTENTE',
    motif_refus         VARCHAR(500),
    cree_le             TIMESTAMPTZ   NOT NULL DEFAULT now(),
    version             INTEGER       NOT NULL DEFAULT 0,
    CONSTRAINT ck_livraison_volume CHECK (volume_m3 > 0),
    CONSTRAINT ck_livraison_poids  CHECK (poids_kg > 0),
    CONSTRAINT ck_livraison_statut CHECK (statut IN ('EN_ATTENTE', 'ACCEPTEE', 'REFUSEE', 'EN_LIVRAISON', 'LIVREE')),
    CONSTRAINT ck_livraison_motif  CHECK (motif_refus IS NULL OR statut = 'REFUSEE'),
    -- Permet à une facture de vérifier qu'elle vise le bon client
    CONSTRAINT uq_livraison_client UNIQUE (id, client_id)
);
COMMENT ON COLUMN livraison.version IS 'Évite que deux employés modifient la même livraison en même temps';

CREATE TABLE livraison_etape (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    livraison_id   BIGINT      NOT NULL REFERENCES livraison (id) ON DELETE CASCADE,
    statut         VARCHAR(20) NOT NULL,
    survenue_le    TIMESTAMPTZ NOT NULL DEFAULT now(),
    utilisateur_id BIGINT      NOT NULL REFERENCES utilisateur (id),
    CONSTRAINT uq_livraison_etape UNIQUE (livraison_id, statut),
    CONSTRAINT ck_livraison_etape_statut CHECK (statut IN ('EN_ATTENTE', 'ACCEPTEE', 'REFUSEE', 'EN_LIVRAISON', 'LIVREE'))
);
COMMENT ON TABLE livraison_etape IS 'Historique : une ligne datée à chaque changement de statut, avec son auteur';

-- ---------------------------------------------------------------------
-- Module facturation
-- ---------------------------------------------------------------------
CREATE TABLE facture (
    id                    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    numero                VARCHAR(20)    NOT NULL UNIQUE,
    livraison_id          BIGINT         NOT NULL UNIQUE,
    client_id             BIGINT         NOT NULL,
    montant_ht            NUMERIC(10, 2) NOT NULL,
    taux_tva              NUMERIC(4, 2)  NOT NULL DEFAULT 20.00,
    montant_ttc           NUMERIC(12, 2) GENERATED ALWAYS AS (round(montant_ht * (1 + taux_tva / 100), 2)) STORED,
    -- Copie des informations du client le jour de l'émission
    client_raison_sociale VARCHAR(150)   NOT NULL,
    client_siret          CHAR(14),
    client_adresse        VARCHAR(320)   NOT NULL,
    emise_le              TIMESTAMPTZ    NOT NULL DEFAULT now(),
    emise_par             BIGINT         NOT NULL REFERENCES utilisateur (id),
    CONSTRAINT ck_facture_montant CHECK (montant_ht > 0),
    CONSTRAINT ck_facture_tva     CHECK (taux_tva >= 0),
    CONSTRAINT fk_facture_livraison FOREIGN KEY (livraison_id, client_id) REFERENCES livraison (id, client_id)
);
COMMENT ON TABLE facture IS 'Une facture par livraison. Le prix est fixé ici, après la livraison';
