# Étape 2 : fonctionnalités et expérience utilisateur

## 1. Fonctionnalités

### Types d'utilisateurs

Le CRM connaît deux profils. Il n'y a pas de rôle intermédiaire, par exemple pour un commercial ou un livreur.

| Profil | Qui est-ce ? | Son objectif |
|---|---|---|
| Client | Une entreprise cliente de LiVrai | Commander des livraisons et suivre leur état |
| Administrateur | Un membre de LiVrai | Gérer les clients et traiter les demandes de livraison |

Seul un administrateur peut créer un compte client. Aucun écran ne permet de créer un administrateur : il faut l'ajouter directement dans la base.

### Fonctionnalités par domaine métier

| Domaine | Fonctionnalité | Client | Administrateur | État |
|---|---|---|---|---|
| Accès | Se connecter, se déconnecter | Oui | Oui | Fonctionne |
| Commande | Passer une commande (volume et poids) | Oui | Non | Fonctionne |
| Livraisons | Consulter ses propres livraisons | Oui | - | Fonctionne |
| Livraisons | Consulter les livraisons de tous les clients | Non | Oui | Fonctionne |
| Livraisons | Accepter une demande | Non | Oui | Fonctionne |
| Livraisons | Refuser une demande | Non | Oui | **En panne** |
| Facturation | Saisir le prix et clôturer la livraison | Non | Oui | Fonctionne |
| Clients | Consulter la liste des clients | Non prévu | Oui | Fonctionne, mais accès mal protégé |
| Clients | Ajouter un client | Non prévu | Oui | Fonctionne, mais accès mal protégé |

Le menu ne propose pas l'écran « Clients » aux clients. Un client connecté peut pourtant l'ouvrir en saisissant son adresse, et voir le nom et l'email des autres clients.

### Diagramme de cas d'utilisation

![Diagramme de cas d'utilisation du CRM LiVrai](schemas/cas-utilisation.png)

Le client commande et suit. L'administrateur traite les demandes et gère les comptes.

### Parcours d'une livraison

1. Le client passe une commande : la livraison est **En attente**.
2. L'administrateur l'accepte : elle devient **Acceptée**. S'il la refuse, elle devrait devenir **Refusée**, mais cette action est en panne.
3. L'administrateur saisit un prix : la livraison devient **Terminée**.

La facturation se limite à enregistrer un prix. Aucune facture n'est produite.

### Ce que le CRM ne permet pas

- Indiquer une adresse de départ, une adresse d'arrivée ou une date de livraison
- Modifier ou annuler une commande
- Modifier ou désactiver un compte, changer ou réinitialiser un mot de passe
- Rechercher, trier ou filtrer les livraisons et les clients
- Être prévenu d'un changement de statut

## 2. Expérience utilisateur

### Points positifs

- **Prise en main rapide :** le menu compte deux entrées par profil, plus la déconnexion.
- **Commande courte :** deux champs suffisent.
- **Suivi lisible dans son principe :** les livraisons à venir et passées sont séparées, avec un statut en français.
- **Traitement direct :** l'administrateur accepte ou facture depuis la liste, sans changer d'écran.

### Points de friction

| Profil | Constat | Conséquence pour LiVrai | Gravité |
|---|---|---|---|
| Administrateur | Le bouton « Refuser » affiche une erreur 405 | Les demandes non souhaitées restent « En attente » et encombrent la liste | Forte |
| Les deux | Les colonnes des tableaux sont décalées : le nom du client apparaît sous « Volume », et le poids et le prix partagent une case | Risque d'erreur de lecture, donc de traitement ou de facturation | Forte |
| Les deux | Un formulaire incomplet peut afficher une page d'erreur technique 500 (commande vide, prix vide, email déjà utilisé) | L'utilisateur ne sait pas quoi corriger et contacte LiVrai | Forte |
| Les deux | Des valeurs incohérentes sont acceptées : volume ou poids négatif, prix négatif, client sans nom ni email | Données fausses à corriger à la main | Forte |
| Client | Aucune confirmation après une commande : le formulaire vide se réaffiche | Le client peut commander deux fois | Moyenne |
| Les deux | Aucun message après une erreur de connexion | L'utilisateur ne sait pas si son mot de passe est faux | Moyenne |
| Client | Aucune unité pour le volume et le poids | Commandes mal renseignées | Moyenne |
| Administrateur | Ni recherche, ni filtre, ni pagination | Avec la croissance, retrouver une livraison devient long | Forte à terme |
| Les deux | Bouton « Submit » en anglais, titre « Mes livraisons » aussi pour l'administrateur | Image peu professionnelle | Faible |

![Écran des livraisons de l'administrateur : les colonnes sont décalées](captures/livraisons-administrateur.png)

*Écran « Livraisons » de l'administrateur, avec des données fictives.*

### Synthèse

Le CRM couvre l'essentiel du parcours, de la commande au prix final, avec des écrans simples. Mais une action clé est en panne, les tableaux prêtent à confusion et l'application guide peu l'utilisateur en cas d'erreur. Avec plus de clients et de commandes, ces défauts coûteront davantage de temps aux équipes et généreront plus de demandes d'assistance.
