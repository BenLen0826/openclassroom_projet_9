# Scripts de la base PostgreSQL

Structure de données de la nouvelle application LiVrai. Scripts testés avec PostgreSQL 18.

| Ordre | Script | Rôle | Compte |
|---|---|---|---|
| 1 | `00-base-et-comptes.sql` | Crée la base et les deux comptes techniques | Administrateur PostgreSQL |
| 2 | `V1__creer_tables.sql` | Crée les tables, relations et contraintes | `livrai_migration` |
| 3 | `V2__creer_index_et_droits.sql` | Ajoute les index et les droits de l'application | `livrai_migration` |

Le fichier `scripts-sql-livrai.txt` réunit ces trois scripts pour la lecture. En cas de modification d'un script, le mettre à jour aussi.

## Installation

Remplacer les deux mots de passe, puis lancer depuis ce dossier :

```
psql -U postgres -v ON_ERROR_STOP=1 -v mdp_migration=MOT_DE_PASSE_1 -v mdp_app=MOT_DE_PASSE_2 -f 00-base-et-comptes.sql
psql -U livrai_migration -d livrai -v ON_ERROR_STOP=1 -f V1__creer_tables.sql
psql -U livrai_migration -d livrai -v ON_ERROR_STOP=1 -f V2__creer_index_et_droits.sql
```

Cette installation manuelle sert à tester les scripts. Pour l'application, seul le script `00` est lancé à la main : Flyway applique ensuite `V1` et `V2` sur la base vide.

## Précautions sur les mots de passe

Les deux comptes créés par le script `00` donnent accès à toutes les données. Leurs mots de passe ne sont écrits dans aucun fichier du dépôt.

- **Choisir deux mots de passe longs, aléatoires et différents**, propres à chaque environnement (développement, test, production).
- **Ne jamais les enregistrer dans Git**, ni dans un script, ni dans une image Docker.
- **Considérer ceux tapés à l'installation comme provisoires :** ils peuvent rester dans l'historique du terminal ou les journaux du serveur. Les remplacer aussitôt depuis `psql`, avec un compte administrateur. La saisie est masquée :

  ```
  \password livrai_migration
  \password livrai_app
  ```

- **En production, les conserver dans un gestionnaire de secrets**, qui les fournit au démarrage de l'application.
- **Ne donner à l'application que le compte `livrai_app`.** Le compte `livrai_migration` est réservé à Flyway.
- **Les changer immédiatement** en cas de doute sur une fuite.

## Premier administrateur de l'application

La base est livrée sans aucun utilisateur. Le premier administrateur est créé **sans mot de passe**, donc sans pouvoir se connecter :

```sql
INSERT INTO utilisateur (email, nom, prenom, role, administrateur)
VALUES ('EMAIL', 'NOM', 'PRENOM', 'COMMERCIAL', TRUE);
```

Il choisit ensuite son mot de passe avec la fonction « mot de passe oublié ». Personne d'autre ne le connaît. Il crée alors les comptes des autres employés depuis l'application.

## Faire évoluer la structure

Les noms `V1__`, `V2__` suivent la convention de Flyway, qui lancera ces scripts dans l'ordre. Une fois un script appliqué, il ne faut plus le modifier : chaque évolution passe par un nouveau fichier, par exemple `V3__ajouter_tarifs.sql`.

L'ancien script MySQL, `db/init-script.sql`, est conservé comme référence de l'existant.
