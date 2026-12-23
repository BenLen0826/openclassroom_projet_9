# Étape 4 : justification des choix

## 1. Réponse aux contraintes non fonctionnelles

| Contrainte | Choix d'architecture | Effet attendu | Limite |
|---|---|---|---|
| Volumétrie | Listes paginées, index sur les recherches fréquentes, pool de connexions | Le temps d'affichage dépend de la page demandée, pas du nombre total de livraisons | Seuils à vérifier par des tests de charge |
| Disponibilité | Au moins deux copies du back-end sans session en mémoire, contrôles de santé, mise à jour copie par copie | La perte d'une copie n'arrête pas le service | La base est unique ; il faut plusieurs machines pour résister à une panne matérielle |
| Maintenabilité | Modules par métier, frontières vérifiées par des tests, versions maintenues, Flyway | Une évolution reste limitée à son module, une régression est détectée tôt | Demande de respecter les règles de découpage |
| Évolutivité | API versionnée, modules extractibles, base modifiée par scripts numérotés | Ajout d'une application mobile ou d'une grille tarifaire sans tout refaire | L'application monte en charge en entier |
| Sécurité | Empreintes de mots de passe, droits vérifiés par le back-end, comptes de base limités, secrets hors du code | Chaque profil n'accède qu'à ses données | Un test d'intrusion reste à prévoir avant la mise en production |

## 2. Des constats de l'audit aux solutions

| Constat de l'audit | Objectif | Solution proposée | Où dans l'architecture |
|---|---|---|---|
| Connexions à la base jamais fermées | O2 | Pool limité et partagé entre les utilisateurs | Back-end, configuration |
| Application et base prévues sur une seule machine | O3 | Conteneurs séparés, adresses fournies au démarrage, plusieurs copies du back-end | Docker |
| Sessions en mémoire | O3 | Jeton d'accès vérifiable par toutes les copies | Module comptes |
| Java 6 et Tomcat 8.5 non maintenus | O4 | Java 25 et Spring Boot 4.2, serveur web intégré | Back-end |
| Aucun test | O4 | Tests des règles métier et des frontières entre modules à chaque modification | Back-end, front-end |
| Script de base en échec | O4 | Scripts testés, puis appliqués par Flyway | `db/postgresql` |
| Règles métier mêlées au HTTP | O4 | Couche domaine indépendante du web et de la base | Chaque module |
| Listes chargées en entier, sans recherche | O2 | API paginée et filtrée, index | API, base |
| Mots de passe en clair | O5 | Empreinte uniquement | `utilisateur` |
| Page des clients ouverte à tous | O5 | Contrôle du rôle et de la propriété des données | Back-end |
| Compte `root` écrit dans le code | O5 | Deux comptes limités, secrets fournis au démarrage | Base, Docker |
| Refus en panne | O6 | Action dédiée dans l'API, couverte par un test | Module livraisons |
| Colonnes décalées | O6 | Composant de tableau unique et réutilisé | Front-end, `shared` |
| Valeurs incohérentes acceptées | O6 | Contrôles dans le formulaire, l'API et la base | Les trois niveaux |
| Pages d'erreur techniques, aucune confirmation | O6 | Format d'erreur commun et messages après chaque action | API, front-end |
| Ni date, ni adresse, ni unité | O7 | Adresses, date souhaitée, étapes datées, unités dans le nom des colonnes | `livraison`, `livraison_etape` |
| Aucun journal ni suivi du service | O3 | Mesures, journaux et alertes | Supervision |

## 3. Démarrer un prototype

Ordre conseillé pour vérifier les choix les plus risqués en premier :

1. Installer la base avec les scripts fournis et lancer deux copies du back-end derrière Nginx.
2. Réaliser la connexion, puis vérifier qu'un utilisateur reste connecté si une copie s'arrête.
3. Réaliser la commande et la liste paginée des livraisons, du front-end à la base.
4. Charger un grand nombre de livraisons fictives et mesurer les temps de réponse.
