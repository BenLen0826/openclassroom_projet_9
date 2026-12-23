# Étape 2 : architecture cible

## 1. Vue d'ensemble

Le navigateur charge l'application Angular, qui appelle une API REST. Le back-end applique les règles métier et lui seul accède à la base. Tous les blocs de l'application sont placés dans des conteneurs Docker.

![Architecture cible de l'application LiVrai](schemas/architecture-cible.png)

*Pour rester lisible, le schéma regroupe les quatre modules métier. En réalité, chaque module a sa propre partie API et son propre accès aux données.*

### Technologies retenues

| Bloc | Technologie | Version | Raison |
|---|---|---|---|
| Front-end | Angular | 22 | Imposé par LiVrai ; version en support actif |
| État du front | NgRx SignalStore | 22 | Partage de données entre écrans, plus léger que NgRx Store |
| Langage back-end | Java | 25 | Imposé par LiVrai ; dernière version LTS |
| Framework back-end | Spring Boot | 4.2 | Imposé ; version stable la plus récente |
| Frontières des modules | Spring Modulith | 2.2 | Vérifie automatiquement les dépendances entre modules |
| Base de données | PostgreSQL | 18 | Imposé ; préférée à la 19, sortie en novembre 2026 et pas encore reconnue officiellement par Flyway |
| Évolution du schéma | Flyway | Celle gérée par Spring Boot | Scripts SQL numérotés et rejouables |
| Serveur web | Nginx | Version stable | Sert les fichiers Angular et relaie les appels à l'API |

Versions vérifiées le 23/12/2026. Elles seront à actualiser au démarrage du développement.

## 2. Architecture applicative

### Back-end : quatre modules métier

![Dépendances entre les modules du back-end](schemas/modules-back.png)

| Module | Responsabilité |
|---|---|
| `comptes` | Connexion, mots de passe, rôles, comptes des employés |
| `clients` | Entreprises clientes, inscription, coordonnées |
| `livraisons` | Commandes, acceptation ou refus, suivi, historique |
| `facturation` | Prix, émission et consultation des factures |

Les dépendances vont toujours dans le même sens. Ainsi, modifier la facturation ne peut pas casser les livraisons.

Chaque module contient les mêmes couches :

| Couche | Rôle | Règle |
|---|---|---|
| Interface publique | Ce que les autres modules peuvent utiliser | Seule partie visible de l'extérieur |
| Web | Recevoir les requêtes HTTP et valider les données | Aucune règle métier |
| Application | Enchaîner les étapes d'une action, vérifier les droits, gérer la transaction | Aucun détail HTTP |
| Domaine | Porter les règles métier | Ne dépend ni du web, ni de la base |
| Persistance | Lire et écrire en base | Uniquement les tables du module |

**Exemple de règle dans le domaine :** une livraison ne peut être acceptée que si elle est en attente. Aujourd'hui, le CRM accepte de facturer une livraison qui n'a jamais été acceptée.

**Cycle de vie d'une livraison :**

```
EN_ATTENTE ──> ACCEPTEE ──> EN_LIVRAISON ──> LIVREE
     └───────> REFUSEE
```

Une livraison « livrée » peut ensuite recevoir un prix et une facture. La facturation est suivie dans son propre module, et non dans le statut de la livraison.

### Front-end : une organisation par domaine

```
src/app
├─ core          connexion, appels HTTP, gestion des erreurs
├─ shared        composants réutilisables : tableau paginé, messages, formulaires
└─ features
   ├─ comptes
   ├─ clients
   ├─ livraisons
   └─ facturation
```

| Bloc | Responsabilité |
|---|---|
| `core` | Services uniques : utilisateur connecté, ajout du jeton aux requêtes, traitement commun des erreurs |
| `shared` | Éléments d'interface sans règle métier. Un seul composant de tableau évite les colonnes décalées constatées dans l'audit |
| `features` | Un dossier par domaine, avec ses pages, ses composants, son store et ses appels à l'API |

- **Chargement à la demande :** un client ne télécharge pas les écrans réservés aux employés.
- **Accès aux pages :** des gardes de navigation masquent les pages interdites. C'est un confort pour l'utilisateur : la vraie protection est dans le back-end.
- **NgRx SignalStore :** il garde l'état partagé, comme les filtres de recherche et la page affichée. Un formulaire simple conserve son état dans son composant. NgRx Store classique ajouterait beaucoup de code pour un besoin limité.

### Communication entre le front et le back

Le front appelle une API REST en JSON, sous `/api/v1`.

| Action | Appel | Profils |
|---|---|---|
| S'inscrire | `POST /inscriptions` | Public |
| Se connecter | `POST /auth/connexion` | Public |
| Demander un nouveau mot de passe | `POST /auth/mot-de-passe-oublie` | Public |
| Rechercher des clients | `GET /clients?page=0&taille=20` | Commercial |
| Créer un client | `POST /clients` | Commercial |
| Commander une livraison | `POST /livraisons` | Client |
| Rechercher des livraisons | `GET /livraisons?statut=LIVREE&page=0` | Tous, selon leurs droits |
| Accepter ou refuser | `POST /livraisons/{id}/acceptation` ou `/refus` | Livraisons |
| Émettre une facture | `POST /factures` | Commercial, Livraisons |
| Consulter ses factures | `GET /factures` | Tous, selon leurs droits |

**Règles communes**

- **Contrat partagé :** l'API est décrite avec OpenAPI. Le front peut générer ses types à partir de ce contrat.
- **Listes toujours paginées :** avec une taille maximale imposée par le back-end.
- **Erreurs uniformes :** le format Problem Details (RFC 9457) fournit un message compréhensible et, si besoin, le champ concerné.
- **Modifications simultanées :** si deux employés traitent la même demande, le second est averti au lieu d'écraser le premier.

### Sécurité et connexion

1. L'utilisateur envoie son email et son mot de passe. Le back-end compare le mot de passe à une **empreinte**, jamais à un texte en clair.
2. Il reçoit un **jeton d'accès** (JWT) valable quelques minutes. Le front le garde en mémoire.
3. Un **jeton de renouvellement**, placé dans un cookie inaccessible au JavaScript, permet d'obtenir un nouveau jeton d'accès. La base garde, pour chaque utilisateur, la date à partir de laquelle ses jetons sont valables. Une déconnexion ou un nouveau mot de passe avance cette date, ce qui révoque ses jetons de renouvellement sur tous ses appareils.

Toutes les copies du back-end peuvent vérifier un jeton d'accès. Aucune session n'est donc gardée en mémoire, contrairement au CRM actuel.

Les droits sont contrôlés à deux niveaux : le **rôle** (cette action est-elle permise à ce profil ?) et la **donnée** (cette livraison appartient-elle à ce client ?).

*Hypothèse à confirmer : les deux services internes peuvent consulter et émettre les factures. Les clients consultent uniquement les leurs.*

## 3. Architecture opérationnelle

### Pourquoi Docker ?

L'audit montre qu'installer le CRM actuel est difficile : versions anciennes, configuration dans le code, script SQL en échec. Avec Docker, chaque bloc est livré avec tout ce dont il a besoin. La même image est utilisée en test et en production ; seule la configuration change. Comme l'hébergeur n'est pas choisi, cela évite aussi de dépendre d'un fournisseur.

### Les conteneurs

| Conteneur | Rôle | Copies | Accessible depuis Internet |
|---|---|---|---|
| `front` | Nginx : sert Angular, reçoit le trafic HTTPS et relaie `/api` vers les copies du back-end | 1 ou plus | Oui, le seul |
| `back` | API Spring Boot | 2 ou plus | Non |
| `base` | PostgreSQL, avec un volume pour conserver les données | 1 | Non |
| `collecteur` | OpenTelemetry : reçoit les mesures et les journaux | 1 | Non |
| `prometheus`, `loki` | Conservent les mesures et les journaux | 1 chacun | Non |
| `grafana` | Affiche les tableaux de bord et envoie les alertes | 1 | Non, réservé à l'équipe informatique |

### Les principaux flux

1. Le navigateur contacte `front` en HTTPS et reçoit l'application Angular.
2. Les appels `/api` passent par `front`, qui les répartit entre les copies de `back`. Front et API ont ainsi la même adresse, ce qui simplifie la sécurité.
3. `back` interroge `base` par un **pool de connexions** de taille limitée.
4. `back` envoie les emails (inscription, mot de passe) par un service extérieur.
5. `back` transmet ses mesures et ses journaux au collecteur.

Deux réseaux Docker séparent les échanges : `front` ne peut pas joindre directement `base`.

### Configuration et déploiement

- Les adresses, mots de passe et clés sont fournis au démarrage, jamais écrits dans le code ni dans les images.
- Le back-end se connecte à la base avec un compte aux droits limités, et non `root`.
- Flyway applique les évolutions de la base au démarrage, avec un compte distinct qui seul peut modifier la structure.
- Chaque conteneur expose un contrôle de santé. Une copie qui ne répond plus ne reçoit plus de trafic et peut être redémarrée.
- Les copies sont mises à jour une par une, sans arrêter le service.

### Pool de connexions

Les connexions sont **partagées entre tous les utilisateurs** : chaque requête en emprunte une pendant quelques millisecondes, puis la rend. Chaque copie du back-end dispose d'un nombre maximal de connexions. Exemple : 2 copies avec 20 connexions chacune en utilisent au plus 40, quel que soit le nombre d'utilisateurs, sous la limite par défaut de 100 de PostgreSQL. La saturation constatée dans l'audit devient impossible en fonctionnement normal : une demande en trop attend son tour. Ces valeurs sont un point de départ, à ajuster par des mesures.

### Supervision

| Type | Exemples | Question à laquelle répondre |
|---|---|---|
| Santé | État du back-end et de la base | Le service fonctionne-t-il ? |
| Mesures | Temps de réponse, taux d'erreurs, connexions utilisées | Le service ralentit-il ? |
| Mesures métier | Commandes par heure, demandes en attente | L'activité est-elle normale ? |
| Journaux | Erreurs et actions importantes, avec un identifiant par requête | Que s'est-il passé ? |

Dans le back-end, **Spring Boot Actuator** produit les mesures et le contrôle de santé. Le **collecteur OpenTelemetry** transmet ensuite les mesures à **Prometheus** et les journaux à **Loki**. **Grafana** les affiche et envoie les alertes.

Premières alertes : service indisponible, hausse des erreurs, pool de connexions presque plein, espace disque faible. Les journaux ne doivent contenir ni mot de passe, ni jeton.

### Limites de cette architecture

- **La base reste un point unique de défaillance.** Dans un premier temps, elle est protégée par des sauvegardes automatiques, copiées sur un autre site et dont la restauration est testée. Une base de secours pourra être ajoutée selon le niveau de disponibilité demandé.
- **Plusieurs copies sur une seule machine ne protègent pas d'une panne de cette machine.** Il faudra au moins deux machines et un répartiteur de charge, à prévoir avec l'hébergeur.

## 4. Décisions principales

| Décision | Alternative écartée | Raison | Objectifs |
|---|---|---|---|
| Monolithe modulaire | Microservices, couches simples | Bon équilibre entre simplicité et maintenabilité | O4, O7 |
| API REST | GraphQL | Écrans simples, solution connue et facile à superviser | O4 |
| JWT court et jeton de renouvellement | Session en mémoire, session partagée en base | Permet plusieurs copies du back-end, moins de lectures en base et application mobile facilitée. Contrepartie : plus de code, et un compte bloqué garde son accès quelques minutes | O3, O5, O7 |
| NgRx SignalStore | NgRx Store, aucun store | État partagé sans code superflu | O4, O6 |
| Nginx devant l'API | API exposée directement | Une seule entrée, une seule adresse | O3, O5 |
| Outils de supervision libres | Service d'un fournisseur cloud | L'hébergeur n'est pas choisi | O3 |

Les objectifs O1 à O7 sont décrits dans le [document de l'étape 1](01-objectifs-et-orientations.md).
