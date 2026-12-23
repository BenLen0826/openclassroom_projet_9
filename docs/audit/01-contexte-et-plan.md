# Étape 1 : contexte et plan d'audit

## 1. Contexte

LiVrai est une entreprise de livraison B2B : elle transporte des marchandises pour des clients professionnels. Son CRM est au centre de cette activité. Les clients y passent leurs commandes de livraison et en suivent l'état. LiVrai y gère les comptes clients, accepte ou refuse les demandes, puis facture les livraisons.

Le nombre de clients et le volume de commandes augmentent fortement, et cette application historique montre ses limites. Les équipes constatent des lenteurs et des difficultés de maintenance. Elles craignent aussi que le service ne tienne pas lors d'un pic d'activité. Or, si le CRM s'arrête, les clients ne peuvent plus commander et LiVrai ne peut plus traiter les demandes.

Avant d'engager une refonte, LiVrai veut disposer d'un état des lieux fiable. L'audit décrit ce que fait l'application, pour qui et comment elle est construite. Il évalue ensuite ses points forts et ses limites face à la croissance attendue. Il servira de base à la conception de la nouvelle architecture, mais ne la définit pas.

## 2. Enjeux

| Enjeu | Ce que cela signifie pour LiVrai | Ce que l'audit doit vérifier |
|---|---|---|
| Croissance et volumétrie | Plus de clients, de commandes et d'utilisateurs simultanés | Le comportement des écrans, des requêtes et de la base quand les données augmentent |
| Disponibilité | Le service doit rester accessible, y compris lors des pics | Les points de défaillance uniques, la gestion des connexions et des erreurs |
| Maintenabilité | Corriger et faire évoluer l'application vite et sans régression | L'organisation du code, l'âge des technologies, la présence de tests |
| Sécurité | Protéger les comptes et les données des clients | L'authentification, les droits d'accès, le stockage des mots de passe |

La sécurité n'est pas citée dans la demande. Elle est ajoutée car l'application contient des données clients et des informations de facturation.

## 3. Périmètre

**Inclus**

- L'application web : écrans, parcours et règles métier
- Le code et son organisation (`app/`)
- La base de données (`db/`)
- La configuration et les prérequis d'exécution décrits dans le dépôt

**Exclus**

- La conception de la nouvelle architecture et le choix des technologies cibles
- La correction des anomalies constatées
- Les tests de charge : ils demandent un environnement proche de la production et des chiffres de trafic réels. La volumétrie est évaluée par l'analyse du code et de la base.
- Les tests d'intrusion : ils relèvent d'une mission de sécurité dédiée. Les failles visibles dans le code sont tout de même signalées.
- L'infrastructure de production, qui n'est pas décrite dans les éléments fournis

**Limites de l'analyse :** l'audit s'appuie sur le dépôt et sur l'utilisation de l'application dans un environnement de test. Aucun chiffre de production n'a été fourni. Les risques liés à la volumétrie sont donc déduits de la conception de l'application, et non mesurés.

**Informations pertinentes à demander à LiVrai :** nombre de clients, nombre de commandes par jour, croissance prévue, périodes de pic, incidents connus et niveau de disponibilité souhaité.

## 4. Questions auxquelles le rapport doit répondre

**Fonctionnel**

1. Qui utilise le CRM et avec quels droits ?
2. Que peut faire chaque type d'utilisateur ?
3. Quel est le parcours d'une livraison, de la commande à la facturation ?

**Expérience utilisateur**

4. Qu'est-ce qui est simple et efficace aujourd'hui ?
5. Où les utilisateurs sont-ils bloqués, ralentis ou mal informés ?

**Technique**

6. Quelles technologies sont utilisées, et sont-elles encore maintenues ?
7. Comment l'application est-elle découpée, et comment les données sont-elles structurées ?

**Risques**

8. Que se passe-t-il si le nombre de clients et de commandes est multiplié par 10 ?
9. Quels éléments peuvent rendre tout le service indisponible ?
10. Qu'est-ce qui freine la maintenance ou expose les données ?
11. Que peut-on conserver ou réutiliser pour la refonte ?

## 5. Plan du rapport

Les six parties du modèle sont conservées et précisées.

| Partie | Contenu | Questions |
|---|---|---|
| 1. Contexte et périmètre | Activité, rôle du CRM, enjeux, périmètre et limites de l'analyse | - |
| 2. Fonctionnalités | Types d'utilisateurs, fonctionnalités par profil, cycle de vie d'une livraison, **diagramme UML de cas d'utilisation** | 1 à 3 |
| 3. Expérience utilisateur | Parcours client et administrateur, points positifs, points de friction | 4 et 5 |
| 4. Description technique | Technologies et versions, couches, base de données et tables clés, **diagramme de composants UML** | 6 et 7 |
| 5. Points forts et déficiences | Points forts à conserver ; limites et risques classés par enjeu (volumétrie, disponibilité, maintenabilité, sécurité), avec leur impact pour LiVrai | 8 à 11 |
| 6. Conclusion | Synthèse des constats et points d'attention pour la refonte | Toutes |

Chaque risque sera présenté de la même façon : **constat, conséquence pour LiVrai, gravité**.

## 6. Démarche

1. Utiliser l'application avec chaque profil et relever les constats.
2. Analyser le code et la base pour expliquer ces constats.
3. Relier chaque constat à un enjeu de LiVrai.
4. Assembler le rapport, le relire et l'exporter en PDF.
