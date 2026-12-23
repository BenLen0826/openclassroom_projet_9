# Étape 1 : objectifs de la refonte et grandes orientations

## 1. Contexte et besoins de LiVrai

LiVrai est une société de 150 employés qui livre des marchandises en grande quantité pour des professionnels. Aujourd'hui, chaque client passe par le service commercial, qui signe un contrat puis crée son compte dans le CRM. Avec la forte croissance de l'activité, ce passage obligé ralentit l'arrivée de nouveaux clients.

LiVrai veut donc rendre ses clients autonomes. Seuls certains clients resteront suivis par le service commercial. L'audit montre que le CRM actuel ne peut pas porter ce changement : il peut saturer avec un trafic modeste, protège mal les données et repose sur des technologies qui ne sont plus maintenues.

La refonte répond à quatre besoins :

- **Autonomie :** un client crée son compte, commande et suit ses livraisons seul.
- **Organisation :** chaque service de LiVrai dispose des droits adaptés à son travail.
- **Facturation :** passer d'un simple prix enregistré à de vraies factures consultables.
- **Fiabilité :** absorber la croissance sans ralentissement ni interruption.

## 2. Objectifs de la refonte

Chaque objectif part d'une limite constatée dans l'audit ou d'un besoin exprimé par LiVrai.

| N° | Constat | Objectif | Comment vérifier qu'il est atteint |
|---|---|---|---|
| O1 | Seul un administrateur peut créer un compte client | **Autonomie :** permettre au client de s'inscrire et de gérer ses informations | Un client passe sa première commande sans intervention de LiVrai |
| O2 | Les connexions à la base ne sont jamais fermées ; les listes sont chargées en entier | **Performance :** maîtriser les ressources utilisées, même avec beaucoup de données | Le nombre de connexions est plafonné et toutes les listes sont paginées |
| O3 | L'application et la base dépendent d'une seule machine ; les sessions sont gardées en mémoire | **Disponibilité :** pouvoir lancer plusieurs copies de l'application | L'arrêt d'une copie n'interrompt pas le service |
| O4 | Java 6 et Tomcat 8.5 ne sont plus maintenus ; il n'y a aucun test ; les règles métier sont mêlées à la gestion HTTP | **Maintenabilité :** utiliser un socle maintenu, un code organisé par métier et des tests automatiques | Les tests sont lancés à chaque modification et bloquent une régression |
| O5 | Mots de passe en clair ; page des clients ouverte à tous les clients connectés ; compte `root` dans le code | **Sécurité :** protéger les comptes et vérifier les droits à chaque action | Chaque profil n'accède qu'à ses données ; aucun secret n'est dans le code |
| O6 | Refus en panne, tableaux décalés, erreurs techniques affichées, aucune confirmation | **Expérience utilisateur :** guider l'utilisateur et l'informer du résultat de ses actions | Chaque action affiche une confirmation ou une erreur compréhensible |
| O7 | Une livraison n'a ni date ni adresse ; un seul rôle interne | **Évolutivité :** adopter un modèle de données complet et un découpage qui accepte de nouveaux besoins | Une nouvelle fonction s'ajoute dans un module sans modifier les autres |

Les seuils chiffrés (temps de réponse, taux de disponibilité, nombre d'utilisateurs simultanés) restent à fixer avec LiVrai, car aucune donnée d'activité n'a été fournie.

## 3. Périmètre fonctionnel cible

### Les utilisateurs

| Profil | Rôle | Dans le CRM actuel |
|---|---|---|
| Client | Gérer son compte, commander, suivre ses livraisons, consulter ses factures | Existe, avec moins de possibilités |
| Service commercial | Créer des comptes clients, gérer les clients suivis par le service, accéder à la facturation | Confondu avec l'administrateur |
| Service Livraisons | Traiter et suivre les livraisons, accéder à la facturation | Confondu avec l'administrateur |

### Les fonctionnalités

| Domaine | Fonctionnalité | Évolution |
|---|---|---|
| Comptes | Se connecter, se déconnecter | Conservée et sécurisée |
| Comptes | S'inscrire seul en tant que client | Nouvelle |
| Comptes | Réinitialiser son mot de passe | Nouvelle |
| Comptes | Créer et désactiver les comptes des employés | Nouvelle |
| Clients | Créer un compte client par le service commercial | Conservée |
| Clients | Consulter et modifier les informations d'un client | Adaptée : la modification n'existait pas |
| Livraisons | Commander une livraison | Adaptée : ajout des adresses et de la date souhaitée |
| Livraisons | Accepter ou refuser une demande | Conservée, avec le refus réparé |
| Livraisons | Suivre l'avancement d'une livraison | Adaptée : étapes plus précises et datées |
| Livraisons | Consulter et rechercher dans l'historique | Adaptée : ajout de la recherche, des filtres et de la pagination |
| Facturation | Fixer le prix une fois la livraison effectuée | Conservée |
| Facturation | Émettre et consulter une facture | Nouvelle |

### Hors périmètre

| Élément exclu | Raison |
|---|---|
| Paiement en ligne et suivi du règlement des factures | Non demandés ; cette version émet et affiche les factures |
| Attribution de chaque client à un commercial précis | La fiche demande que le service gère certains clients, pas une répartition par personne |
| Calcul automatique du prix | LiVrai fixe le prix, comme aujourd'hui ; aucune grille tarifaire n'a été fournie |
| Suivi des camions en temps réel, calcul des tournées | Non demandé ; demande des outils spécialisés |
| Application mobile | La future API permettra de l'ajouter plus tard |
| Choix de l'hébergeur | Encore ouvert ; l'architecture ne doit dépendre d'aucun fournisseur |
| Développement de l'application | Prévu après la validation de ce document |

**Améliorations possibles ensuite :** grille tarifaire et estimation du prix à la commande, suivi du règlement, paiement en ligne, portefeuille de clients par commercial, notifications par SMS, tableaux de bord pour les services internes.

### Hypothèses à confirmer par LiVrai

1. Quelques employés reçoivent un **droit d'administration** pour gérer les comptes internes. Ce n'est pas un quatrième profil métier.
2. Un client qui s'inscrit seul accepte des **conditions générales**, à la place du contrat signé avec un commercial.
3. Le **paiement en ligne** n'est pas attendu dans cette version.
4. Le **prix** est fixé par LiVrai après la livraison, comme aujourd'hui. Le client ne le connaît pas dans l'application au moment de commander.

### Questions ouvertes

1. Une grille de prix par volume et par poids est-elle remise au client avec son contrat ? Si oui, comment un client inscrit seul, donc sans contrat, connaîtra-t-il les tarifs ?
2. « Avoir accès à la facturation » signifie-t-il consulter les factures ou aussi les émettre et les modifier ?
3. Quels clients restent suivis par un commercial, et un client autonome peut-il demander à l'être ?

## 4. Grandes orientations d'architecture

### Vue d'ensemble

L'application est séparée en trois blocs :

- un **front-end Angular**, qui affiche les écrans dans le navigateur ;
- un **back-end Java avec Spring Boot**, qui porte les règles métier et expose une API REST ;
- une **base de données PostgreSQL**, accessible uniquement par le back-end.

Java 25 est retenu, car il s'agit de la dernière version LTS. Chaque bloc pourra être placé dans un conteneur Docker.

### Organisation du back-end : comparaison

| Critère | A. Monolithe en couches | B. Monolithe modulaire | C. Microservices |
|---|---|---|---|
| Principe | Une application rangée par type technique | Une application rangée par métier | Une application par métier |
| Déploiement | Simple | Simple | Complexe |
| Dépendances entre métiers | Libres, difficiles à maîtriser | Contrôlées par des interfaces | Contrôlées par le réseau |
| Montée en charge | L'application entière | L'application entière | Service par service |
| Cohérence des données | Simple, une seule base | Simple, une seule base | Difficile, plusieurs bases |
| Exploitation | Légère | Légère | Lourde : réseau, supervision, versions |

### Choix retenu : le monolithe modulaire

Le back-end est découpé en quatre modules : **comptes, clients, livraisons et facturation**. Chaque module contient ses propres couches et ne communique avec les autres que par une interface définie.

- **Pourquoi pas le monolithe en couches ?** Il conviendrait à une petite application. Avec trois profils et quatre domaines, les dépendances libres rendraient chaque évolution plus risquée, alors que LiVrai insiste sur la maintenabilité.
- **Pourquoi pas les microservices ?** Les lenteurs constatées viennent des connexions et des listes complètes, pas du déploiement en un seul bloc. Rien ne justifie aujourd'hui leur coût d'exploitation.
- **Contrepartie acceptée :** l'application monte en charge en entier, et les frontières entre modules doivent être respectées. Elles seront vérifiées par des tests automatiques.
- **Porte ouverte :** si un domaine grandit beaucoup, son module pourra être extrait en service séparé.

### Principes de conception

| Principe | Application | Objectifs |
|---|---|---|
| Programmation orientée objet, organisée par domaine métier | Le code reprend les mots de LiVrai : client, livraison, facture | O4, O7 |
| Règles métier séparées de la technique | Les règles se testent sans serveur ni base | O4 |
| API sans état | Aucune session en mémoire, donc plusieurs copies possibles | O3 |
| Style impératif plutôt que réactif côté back-end | Plus simple à lire et à tester ; suffisant pour une application de gestion | O4 |
| Configuration hors du code | Adresses et secrets fournis à l'exécution | O3, O5 |
| Droits vérifiés par le back-end | Masquer un menu dans le front ne suffit pas | O5 |
