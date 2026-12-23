# Étape 3 : description technique, points forts et risques

## 1. Description technique

### Vue d'ensemble

Le CRM est une application web Java EE classique, livrée en un seul bloc (`app.war`) et exécutée par un serveur Tomcat. Le serveur fabrique les pages HTML et lit les données dans une base MySQL. Il n'y a ni API, ni application front séparée.

![Diagramme de composants du CRM LiVrai](schemas/composants.png)

### Les couches

| Couche | Éléments | Rôle |
|---|---|---|
| Présentation | 8 fichiers JSP, JSTL, une feuille CSS | Afficher les écrans |
| Contrôle et logique métier | 1 filtre, 7 servlets | Vérifier la connexion, traiter les requêtes, appliquer les règles |
| Accès aux données | `UserDao`, `DeliveryDao`, `AbstractDao` | Exécuter le SQL et gérer la connexion |
| Base de données | MySQL, 2 tables | Conserver les données |

Il n'existe pas de couche dédiée aux règles métier : elles sont écrites dans les servlets, avec la gestion des requêtes HTTP.

### Technologies et versions

| Élément | Version | Situation |
|---|---|---|
| Java (version cible de compilation) | 1.6 | Mises à jour publiques arrêtées en février 2013 |
| Tomcat | 8.5 | Fin de support le 31 mars 2024 |
| MySQL | 8 | Branche 8.0 : fin du support étendu en avril 2026 |
| API Servlet | 3.0.1 | Ancienne génération (`javax`), remplacée par `jakarta` |
| JSTL / Taglibs Standard | 1.2 / 1.1.2 | Ancienne génération |
| Pilote MySQL (Connector/J) | 8.0.32 | Version ancienne |
| JUnit | 4.11 | Déclaré, mais aucun test n'est écrit |
| Maven | Non précisée | Construit l'application |

Aucun framework applicatif, comme Spring ou Hibernate, n'est utilisé.

### Base de données

| Table | Contenu | Colonnes principales |
|---|---|---|
| `user` | Clients et administrateurs | `email` (unique), `name`, `password`, `admin` |
| `delivery` | Commandes et livraisons | `userId`, `volume`, `weight`, `price`, `status` |

Un utilisateur possède zéro ou plusieurs livraisons, reliées par `delivery.userId`. Le statut est un texte libre : la base n'impose pas les quatre valeurs prévues. La table `delivery` ne contient ni date ni adresse, ce qui empêche tout historique daté.

## 2. Points forts

1. **Un découpage en couches lisible.** Les écrans, les traitements et l'accès aux données sont séparés. Le code est court, donc le comportement actuel est facile à comprendre et à reprendre.
2. **Un modèle de données simple et relié.** Les deux tables ont une clé étrangère et des index sur l'email et le client. Les données existantes seront faciles à extraire.
3. **De bons réflexes de protection.** Un texte malveillant saisi dans un formulaire ne peut pas modifier les requêtes envoyées à la base (injection SQL). Dans les tableaux, il est affiché comme du simple texte et n'est pas exécuté par le navigateur (faille XSS).

## 3. Limites et risques majeurs

### Risque 1 : saturation de la base (disponibilité, volumétrie), gravité critique

- **Constat :** chaque DAO ouvre sa propre connexion et ne la ferme jamais. Il n'y a pas de réserve de connexions partagées (« pool »). En local, 10 affichages de la page des livraisons par un administrateur ont laissé **40 connexions ouvertes**, pour une limite MySQL par défaut de 151.
- **Conséquence pour LiVrai :** moins de 40 affichages rapprochés peuvent suffire à atteindre la limite. Le CRM ne pourrait alors plus servir personne, ni clients ni équipes. Les connexions abandonnées finissent par être libérées, mais à un moment que l'application ne maîtrise pas.

### Risque 2 : une architecture sans secours (disponibilité, croissance), gravité forte

- **Constat :** l'adresse de la base (`localhost`) et ses identifiants sont écrits dans le code. L'application et la base sont donc prévues sur la même machine. Les sessions sont gardées dans la mémoire de Tomcat.
- **Conséquence pour LiVrai :** si cette machine tombe, tout le service s'arrête. Ajouter un second serveur pour absorber un pic demande de modifier le code et la configuration. Un redémarrage peut déconnecter les utilisateurs.

### Risque 3 : un socle obsolète et sans tests (maintenabilité), gravité forte

- **Constat :** Java 6 et Tomcat 8.5 ne sont plus maintenus. Le projet ne se compile pas avec un JDK récent. Il n'y a aucun test, et le script de création de la base échoue tel quel.
- **Conséquence pour LiVrai :** les nouvelles failles de Tomcat 8.5 ne sont plus corrigées, chaque évolution peut casser l'existant sans alerte, et l'installation d'un nouveau poste ou serveur prend du temps.

## 4. Autres limites

| Enjeu | Constat | Conséquence pour LiVrai | Gravité |
|---|---|---|---|
| Volumétrie | Les listes de livraisons et de clients sont chargées en entier, sans pagination | Pages de plus en plus lentes à mesure que l'activité augmente | Forte |
| Sécurité | Les mots de passe sont enregistrés en clair | Une fuite de la base expose tous les comptes | Critique |
| Sécurité | La page des clients ne vérifie pas le rôle administrateur | Un client peut voir les coordonnées des autres clients | Critique |
| Sécurité | Les identifiants de la base sont dans le code, avec le compte `root` | Toute personne ayant accès au code peut obtenir un accès complet à la base | Forte |
| Maintenabilité | Les règles métier sont mélangées à la gestion HTTP | Règles difficiles à tester et à réutiliser, par exemple pour une application mobile | Moyenne |
| Exploitation | Pas de journal applicatif ni de suivi de l'état du service | Les incidents sont découverts par les utilisateurs | Moyenne |

## 5. Synthèse

L'application est simple et bien découpée, ce qui facilitera la reprise de ses fonctions et de ses données. En revanche, sa gestion des connexions, sa dépendance à une seule machine et son socle obsolète ne sont pas compatibles avec la croissance de LiVrai. Le risque le plus urgent est la saturation de la base : il peut survenir avec un trafic modeste, sans attendre une forte hausse d'activité.

## Sources

- [Fin de support de Tomcat 8.5](https://tomcat.apache.org/tomcat-85-eol.html)
- [Fin de support des versions de MySQL](https://www.mysql.com/support/eol-notice.html)
- [Feuille de route du support Java SE](https://www.oracle.com/java/technologies/java-se-support-roadmap.html)
