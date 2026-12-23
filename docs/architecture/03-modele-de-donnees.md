# Étape 3 : modèle de données

## 1. Du CRM actuel au nouveau modèle

La base actuelle contient deux tables. Elles ne suffisent pas aux nouveaux besoins.

| Limite actuelle | Réponse dans le nouveau modèle |
|---|---|
| Une table `user` mélange employés et clients | `utilisateur` sert à la connexion, `client` décrit l'entreprise |
| Un simple indicateur `admin` | Trois rôles, plus un droit d'administration réservé aux employés |
| Mot de passe en clair | Seule une empreinte est enregistrée |
| Aucune date ni adresse de livraison | Adresses de départ et d'arrivée, date souhaitée, étapes datées |
| Volumes, poids et prix négatifs acceptés | Refusés par la base |
| Statut en texte libre | Seules les valeurs prévues sont acceptées |
| Un prix dans la livraison | Une vraie facture, numérotée et non modifiable par l'application |

## 2. Schéma des tables

![Modèle de données de l'application LiVrai](schemas/modele-donnees.png)

| Module | Table | Contenu |
|---|---|---|
| Comptes | `utilisateur` | Toute personne qui se connecte : client ou employé |
| Clients | `client` | Entreprise cliente et ses coordonnées |
| Livraisons | `livraison` | Commande et son statut actuel |
| Livraisons | `livraison_etape` | Historique daté des changements de statut |
| Facturation | `facture` | Facture émise après une livraison |

Les relations principales :

- Un client se connecte avec un seul compte utilisateur.
- Un client passe zéro ou plusieurs livraisons.
- Une livraison possède une ou plusieurs étapes.
- Une livraison donne lieu à zéro ou une facture.

## 3. Choix de conception

| Choix | Raison |
|---|---|
| Adresses enregistrées dans la livraison | L'historique reste exact, même si le client déménage |
| Informations du client copiées dans la facture | Une facture émise ne doit plus changer |
| Prix dans la facture, pas dans la livraison | LiVrai fixe le prix après la livraison ; la facturation reste indépendante |
| Statut gardé dans la livraison et dans l'historique | Le premier rend les recherches rapides, le second garde les dates et les auteurs |
| Colonne `version` dans la livraison | Empêche deux employés de se remplacer mutuellement leurs modifications |
| Une date `jetons_valides_depuis` plutôt qu'une table de jetons | Une seule colonne suffit pour déconnecter un utilisateur et rendre un lien de réinitialisation inutilisable après usage |
| Mot de passe facultatif | Un compte créé par le service commercial reste bloqué tant que le client n'a pas choisi son mot de passe |
| Montants en `NUMERIC` | Calculs exacts au centime |

## 4. Règles garanties par la base

- Un email ne peut servir qu'une fois, sans tenir compte des majuscules.
- Un volume, un poids ou un montant est toujours positif.
- Un client ne peut pas recevoir le droit d'administration.
- Une livraison ne peut pas être facturée deux fois, ni au mauvais client.
- L'application peut ajouter des factures et des étapes, mais pas les modifier ni les supprimer.

**Règles laissées au back-end :** l'ordre des statuts, la création de chaque étape et le fait qu'une livraison doit être « livrée » avant d'être facturée. Il vérifie aussi que le client qui s'inscrit seul a accepté les conditions générales, et qu'une fiche client est liée à un compte de rôle client. Le numéro de facture suit le dernier numéro de l'année ; la base refuse les doublons. Ces règles relèvent du domaine métier et seront couvertes par des tests automatiques.

## 5. Volumétrie

Des index accompagnent les recherches les plus fréquentes : les livraisons d'un client, les livraisons par statut et les factures d'un client. Avec la pagination, la base évite de parcourir toutes les lignes pour afficher une page.

Si l'historique devient très volumineux, les anciennes livraisons pourront être archivées ou la table divisée par année. Ce n'est pas nécessaire au départ.

## 6. Scripts SQL

Les scripts sont dans [`db/postgresql`](../../db/postgresql/README.md), avec leur mode d'emploi. Ils ont été testés sur une base PostgreSQL 18 vide : installation complète, puis 10 opérations interdites, toutes refusées.

Deux comptes sont utilisés : `livrai_migration` crée la structure, `livrai_app` lit et écrit les données. L'application n'utilise donc plus un compte qui a tous les droits.

## 7. Hypothèses et reprise des données

**À confirmer par LiVrai**

- Le volume est en mètres cubes et le poids en kilogrammes. Le CRM actuel n'indique aucune unité.
- Chaque entreprise cliente utilise un seul compte de connexion.
- Les livraisons se font en France, avec une TVA de 20 % par défaut.
- Une facture concerne une seule livraison.
- La correction d'une facture erronée est hors périmètre : ses règles sont à définir avec LiVrai.

**Reprise de l'existant**

- **Clients :** l'email est repris et l'ancien nom devient la raison sociale. Le contact et l'adresse, obligatoires, devront être complétés avant l'import. Ces clients ont signé un contrat : leur mode initial est « suivi ».
- **Mots de passe :** ils ne sont pas repris. Chaque client en choisira un nouveau grâce à un lien reçu par email.
- **Anciennes livraisons :** elles n'ont ni adresse ni date. Elles seront conservées dans une archive consultable plutôt que complétées par des valeurs inventées.
