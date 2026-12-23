# Scripts de la base PostgreSQL

Structure de données de la nouvelle application LiVrai. Scripts testés avec PostgreSQL 18.

| Ordre | Script | Rôle | Compte |
|---|---|---|---|
| 1 | `00-base-et-comptes.sql` | Crée la base et les deux comptes techniques | Administrateur PostgreSQL |
| 2 | `V1__creer_tables.sql` | Crée les tables, relations et contraintes | `livrai_migration` |
| 3 | `V2__creer_index_et_droits.sql` | Ajoute les index et les droits de l'application | `livrai_migration` |
| 4 | `donnees-demo.sql` | Ajoute des données fictives, en développement seulement | `livrai_migration` |

## Installation

Remplacer les deux mots de passe, puis lancer depuis ce dossier :

```
psql -U postgres -v ON_ERROR_STOP=1 -v mdp_migration=MOT_DE_PASSE_1 -v mdp_app=MOT_DE_PASSE_2 -f 00-base-et-comptes.sql
psql -U livrai_migration -d livrai -v ON_ERROR_STOP=1 -f V1__creer_tables.sql
psql -U livrai_migration -d livrai -v ON_ERROR_STOP=1 -f V2__creer_index_et_droits.sql
psql -U livrai_migration -d livrai -v ON_ERROR_STOP=1 -f donnees-demo.sql
```

Cette installation manuelle sert à tester les scripts. Pour l'application, seul le script `00` est lancé à la main : Flyway applique ensuite `V1` et `V2` sur la base vide.

## Faire évoluer la structure

Les noms `V1__`, `V2__` suivent la convention de Flyway, qui lancera ces scripts dans l'ordre. Une fois un script appliqué, il ne faut plus le modifier : chaque évolution passe par un nouveau fichier, par exemple `V3__ajouter_tarifs.sql`.

L'ancien script MySQL, `db/init-script.sql`, est conservé comme référence de l'existant.
