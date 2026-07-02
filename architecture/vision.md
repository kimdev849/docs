# Vision — Pourquoi GoLivra existe

## Le problème

À Brazzaville (Congo), le commerce local et la livraison fonctionnaient encore largement **au téléphone et au hasard** :

- Un client qui veut manger ou faire ses courses doit appeler plusieurs commerces, sans savoir s'ils sont ouverts, ni combien coûte la livraison.
- Les restaurateurs et commerçants n'ont pas de vitrine numérique pour toucher les clients au-delà de leur quartier.
- Les livreurs indépendants n'ont pas de source stable de missions.
- Les entreprises logistiques locales n'ont pas d'outil pour orchestrer leurs flottes.
- Les paiements se font en **espèces**, ce qui pose des problèmes de sécurité, de traçabilité et de confiance.

Il n'existait pas de plateforme **locale, en français, adaptée au contexte congolais** (Mobile Money Airtel/MTN, quartiers, FCFA) réunissant tous ces acteurs.

## La solution

**GoLivra** est une **marketplace de livraison multi-commerces** qui réunit, dans une seule plateforme :

| Acteur | Ce qu'il fait sur GoLivra |
|--------|---------------------------|
| **Client** | Parcourt restaurants + boutiques, commande, paie en Mobile Money, suit sa livraison |
| **Restaurateur** | Gère son menu et ses plats, reçoit et prépare les commandes |
| **Commerçant** | Gère son catalogue d'articles, son stock, reçoit les commandes |
| **Livreur** | Accepte des missions, collecte, livre, perçoit ses gains sur son portefeuille |
| **Entreprise logistique** | Gère sa propre flotte de livreurs, ses zones, ses opérations (autonome) |
| **Administrateur** | Modère, valide, supervise, contrôle les finances de la plateforme |

GoLivra s'inspire des standards internationaux (**Uber Eats, Glovo, Jumia Food, Shopify**) mais est **construite pour Brazzaville** : devise FCFA, Mobile Money, quartiers de la ville, français.

## Pourquoi cette architecture

Plusieurs choix structurels découlent directement du problème :

### 1. Un backend centralisé (et non Supabase direct)
Le mobile **ne parle jamais directement à Supabase** pour la logique métier. Pourquoi ?
- **Sécurité** : la clé secrète Supabase ne doit jamais être dans le bundle mobile.
- **Règles métier** : calcul des prix, commissions, escrow, statuts de commande — autant de règles qui doivent s'exécuter à un seul endroit de confiance (le serveur), pas dupliquées sur chaque client.
- **Évolutivité** : on peut changer la base de données, ajouter un cache, brancher d'autres clients (admin, vitrine) sans toucher au mobile.

→ Détail dans [ADR-003](../decisions/0003-sessions-vs-jwt.md) et [security/trust-boundaries.md](../security/trust-boundaries.md).

### 2. Restaurants ≠ Boutiques
Contrairement à un catalogue unique, GoLivra **sépare radicalement** les restaurants et les boutiques :
- Tables différentes (`restaurants` / `boutiques`, `plats` / `articles`)
- Catégories différentes
- Logique métier différente (préparation vs stock, délais différents)
- Interfaces adaptées

Pourquoi ? Parce qu'un restaurant et une épicerie **ne se gèrent pas pareil**. Mélanger les deux aurait créé des champs vides partout et des bugs subtils.

### 3. Panier mixte multi-établissements
Un client peut commander chez **plusieurs restaurants et boutiques en une fois**. Le panier est automatiquement éclaté en **sous-commandes** par établissement, chacune avec son propre cycle de vie (acceptation, préparation, livraison).

### 4. Logistique flexible à 3 niveaux
GoLivra ne force pas un seul modèle de livraison :
- **GoLivra** : des livreurs indépendants ou partenaires livrent via la plateforme.
- **Propre** : un commerce peut livrer lui-même (hors réseau GoLivra).
- **Entreprises logistiques autonomes** : des partenaires indépendants gèrent leurs propres livreurs, véhicules et zones — GoLivra n'est que la plateforme de mise en relation.

### 5. Escrow financier (sécurité de l'argent)
L'argent d'un paiement n'arrive **jamais directement** au marchand. Il transite par un **escrow** (séquestre) :
- Le client paie → l'argent est **bloqué** sur le portefeuille plateforme.
- La commande est livrée → l'argent est **libéré** au marchand + au livreur, la commission GoLivra est conservée.

Cela protège tout le monde : le client (il n'est débité que si la commande aboutit), le marchand (il est sûr d'être payé), et GoLivra (la commission est garantie).

→ Détail dans [payments/escrow-flow.md](../payments/escrow-flow.md).

### 6. Paiement Mobile Money natif
L'intégration **PawaPay** permet d'accepter Airtel Money et MTN Money — les moyens de paiement réellement utilisés au Congo — plutôt que d'imposer une carte bancaire que peu de gens possèdent.

## Ce que GoLivra n'est pas

Pour éviter les malentendus :

- **Pas une plateforme d'abonnements** : aucun système de souscription mensuelle. Les revenus viennent des commissions sur transactions.
- **Pas un système de messagerie/chat** entre utilisateurs (seulement des notifications).
- **Pas un moteur de recommandation complexe** (mais un système de favoris et de personalisation léger existe).
- **Pas multi-ville** pour l'instant : Brazzaville est la ville par défaut dans tout le schéma (`ville VARCHAR NOT NULL DEFAULT 'Brazzaville'`).

## Objectif UX

Offrir une expérience moderne, fluide et fiable — comparable à ce qu'un utilisateur attend d'Uber Eats ou Glovo — mais **locale** et **en français**, avec les moyens de paiement et le maillage géographique de Brazzaville.

---

*Voir aussi : [overview.md](./overview.md) pour l'architecture technique, [ADR-001](../decisions/0001-pourquoi-expo.md) et suivants pour les décisions.*
