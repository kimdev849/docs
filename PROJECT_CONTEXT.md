# GoLivra

Marketplace de livraison et commerce local au Congo Brazzaville.

## Écosystème

GoLivra connecte plusieurs acteurs dans une seule plateforme :

- clients
- restaurateurs
- commerçants
- livreurs
- administrateurs
- entreprises 

---

## Applications

### Mobile Expo
Application principale utilisée par :
- clients
- restaurants
- boutiques
- livrereurs

### Backend Express
API centrale qui gère :
- authentification
- commandes
- paiements
- livraisons
- rôles
- logique métier

### Admin React
Interface de gestion et modération GoLivra.

---

## Architecture

- backend centralisé
- PostgreSQL Supabase
- authentification par sessions
- OTP téléphone
- API REST JSON
- architecture scalable multi-acteurs

---

## Fonctionnement logistique

GoLivra permet plusieurs modes de livraison :

### Livraison GoLivra
Des livreurs indépendants ou partenaires livrent les commandes via la plateforme.

### Livraison propre
Les restaurants et boutiques peuvent gérer leurs propres livraisons sans passer par GoLivra.

### Entreprises logistiques autonomes
Les entreprises logistiques sont totalement indépendantes.

Elles gèrent elles-mêmes :
- leurs livreurs
- leurs véhicules
- leurs disponibilités
- leurs zones de livraison
- leurs opérations internes

GoLivra sert uniquement de plateforme de mise en relation et d’attribution des livraisons.

Chaque entreprise logistique peut :
- avoir plusieurs livreurs
- suivre ses livraisons
- gérer ses performances
- accepter ou refuser des missions
- fonctionner indépendamment des restaurants et boutiques

---

## Distinctions métier

### Restaurant ≠ Boutique

Les restaurants et boutiques sont séparés dans toute l’architecture :
- catégories différentes
- catalogues différents
- logique métier différente
- interfaces adaptées

### Restaurants
- plats
- menus
- préparation
- commandes rapides

### Boutiques
- produits physiques
- stock
- variantes
- e-commerce local

---

## Fonctionnalités clés

- panier mixte autorisé
- commandes multi-établissements
- sous-commandes automatiques
- système de livraison flexible
- gestion multi-rôles
- modération admin
- portefeuille interne
- OTP SMS
- marketplace scalable

---

## Objectif UX

Créer une expérience moderne inspirée de :

- Uber Eats
- Glovo
- Jumia Food
- Shopify

