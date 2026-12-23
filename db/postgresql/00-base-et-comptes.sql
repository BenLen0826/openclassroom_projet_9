-- =====================================================================
-- Crée la base et les deux comptes techniques.
-- À lancer une seule fois avec psql, avec un compte administrateur.
-- Les mots de passe sont fournis au lancement, jamais écrits ici.
-- Ils sont provisoires : les remplacer aussitôt (voir README.md).
-- =====================================================================

-- Compte qui crée et modifie la structure (utilisé par Flyway)
CREATE ROLE livrai_migration LOGIN PASSWORD :'mdp_migration';

-- Compte utilisé par l'application : lit et écrit, sans modifier la structure
CREATE ROLE livrai_app LOGIN PASSWORD :'mdp_app';

CREATE DATABASE livrai OWNER livrai_migration ENCODING 'UTF8' TEMPLATE template0;
REVOKE ALL ON DATABASE livrai FROM PUBLIC;
GRANT CONNECT ON DATABASE livrai TO livrai_app;
