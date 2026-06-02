# GoLivra — Écosystème complet

Ce dépôt (workspace) regroupe **trois applications** qui composent la plateforme **GoLivra** : livraison multi-commerces, comptes clients et professionnels, et administration. Ce document décrit l’architecture, les flux de données, la configuration et le déploiement **de A à Z**.

---

## Table des matières

1. [Vue d’ensemble](#1-vue-densemble)
2. [Architecture du système](#2-architecture-du-système) — *développée en profondeur*
3. [Composants du workspace](#3-composants-du-workspace)
4. [Base de données (Supabase / PostgreSQL)](#4-base-de-données-supabase--postgresql)
5. [API backend (`golivra-backendcd`)](#5-api-backend-golivra-backendcd)
6. [Application mobile (`golivra`)](#6-application-mobile-golivra)
7. [Site & back-office web (`golivra-admin`)](#7-site--back-office-web-golivra-admin)
8. [Comment tout fait pour travailler ensemble](#8-comment-tout-fait-pour-travailler-ensemble)
9. [Réseau, CORS et appareils de test](#9-réseau-cors-et-appareils-de-test)
10. [Démarrage rapide (développement local)](#10-démarrage-rapide-développement-local)
11. [Déploiement](#11-déploiement)
12. [Sécurité et bonnes pratiques](#12-sécurité-et-bonnes-pratiques)
13. [Contribution et Git](#13-contribution-et-git)
14. [Annexes](#14-annexes)

---

## 1. Vue d’ensemble

**GoLivra** est une plateforme de type **marketplace / livraison** : des **clients** passent des commandes auprès d’**entreprises** (restaurants, boutiques, etc.), des **livreurs** assurent la logistique, et des **administrateurs** modèrent et pilotent la plateforme.

| Couche | Dossier | Rôle | Technologie principale |
|--------|---------|------|-------------------------|
| Données | Supabase (PostgreSQL) | Persistance, schéma métier | SQL + API gérée par Supabase côté client si besoin |
| API | `golivra-backendcd` | Logique serveur, auth, OTP SMS, règles métier | Node.js 20+, Express 5 |
| Client principal | `golivra` | App utilisateurs (clients + vendeurs) | Expo / React Native, expo-router |
| Web admin | `golivra-admin` | Interface d’administration (UI prête, **pas encore reliée à l’API**) | TanStack Start / Router, Vite, Tailwind, Radix |

**Point important :** l’**application mobile** consomme déjà l’API via `EXPO_PUBLIC_API_BASE_URL`. Le **site admin** est aujourd’hui une **coquille fonctionnelle** (écrans, navigation, composants) **sans** appels réels au backend ni authentification API.

### 🔗 Dépôts GitHub

| Composant | Dépôt | Description |
|-----------|-------|-------------|
| **Backend API** | [KimJaver/GolivraBack](https://github.com/KimJaver/GolivraBack) | API Node.js / Express — logique métier, auth, OTP, commandes, livraisons |
| **Site Admin** | [KimJaver/GolivraSiteAdmin](https://github.com/KimJaver/GolivraSiteAdmin) | Back-office web — TanStack Start, Vite, Tailwind, Radix |
| **Site Vitrine** | [KimJaver/golivra](https://github.com/KimJaver/golivra) | Site statique / vitrine publique de GoLivra |

> **Note :** L'application mobile Expo (`golivra/`) est incluse dans le workspace local mais n'a pas encore de dépôt GitHub dédié.

---

## 2. Architecture du système

Cette section décrit **l’architecture réelle** du workspace : frontières de confiance, modèle d’identité, données, API, clients et flux métier. Elle complète les chapitres 4 à 7 sans les dupliquer inutilement.

### 2.1 Principes structurants

| Principe | Implémentation dans GoLivra |
|----------|------------------------------|
| **Backend for frontend (logique métier)** | Toute règle sensible (prix, statuts, rôles, OTP, création de session) est exécutée dans **`golivra-backendcd`**. Les clients envoient du JSON et reçoivent du JSON. |
| **Pas de clé Supabase secrète côté mobile / navigateur** | Seul le serveur Node charge `SUPABASE_SECRET_KEY` / `SUPABASE_SERVICE_KEY` via `config/db.js` et `@supabase/supabase-js`. |
| **Identité par session opaque** | Ce n’est **pas** un JWT côté client : le jeton est un **opaque token** (32 octets aléatoires hex, voir `utils/token.js`), stocké en table **`sessions`**, validé à chaque requête protégée par `auth.middleware.js`. |
| **Autorisation à deux niveaux** | (1) **Authentification** : Bearer présent, session non expirée, utilisateur existant. (2) **Autorisation** : `requireRoles([...])` compare `req.auth.role` (nom du rôle en base : `client`, `vendeur`, `admin`, `livreur`) aux rôles autorisés pour la route. |
| **Auth optionnelle** | `optionalAuthMiddleware` enrichit `req.auth` ou le laisse à `null` sans renvoyer 401 — utilisé pour les ressources « publiques mais personnalisables » (ex. détail entreprise, liste produits). |

### 2.2 Zones de confiance (trust boundaries)

```mermaid
flowchart TB
  subgraph untrusted["Zone non fiable — réseau Internet / appareils utilisateurs"]
    Mobile["App Expo\ngolivra"]
    Browser["Navigateur\ngolivra-admin + Expo Web"]
  end

  subgraph semi["Zone intermédiaire — CDN / TLS"]
    TLS["Terminaison TLS\nHTTPS"]
  end

  subgraph trusted["Zone fiable — exécution serveur"]
    API["Node.js Express\ngolivra-backendcd"]
    Secrets["Variables d’environnement\nSupabase secret, Twilio"]
  end

  subgraph external["SaaS externes"]
    SB[(Supabase\nPostgreSQL)]
    TW[Twilio SMS]
  end

  Mobile --> TLS
  Browser --> TLS
  TLS --> API
  API --> Secrets
  API --> SB
  API --> TW
```

Tout ce qui traverse la zone « non fiable » est considéré comme **modifiable** : d’où la validation systématique des corps JSON, les limites de taille, le rate limiting et l’absence de secrets dans les bundles clients.

### 2.3 Vue logique multi-applications

```mermaid
flowchart LR
  subgraph clients["Clients applicatifs"]
    App["golivra\nReact Native / Expo"]
    Admin["golivra-admin\nReact + TanStack Start"]
  end

  subgraph api_layer["Couche API unique"]
    EXP["Express 5"]
    MW["Middlewares\nHelmet, CORS, JSON, limiters"]
    RT["Routers /api/*"]
    CTRL["Controllers"]
    SVC["Services\nTwilio, etc."]
  end

  subgraph persistence["Persistance"]
    PG[(PostgreSQL\nvia Supabase client serveur)]
  end

  App -->|"REST + Bearer session"| EXP
  Admin -.->|"À implémenter\nmême contrat REST"| EXP
  EXP --> MW --> RT --> CTRL --> SVC
  CTRL --> PG
  SVC --> TWILIO_EXT[Twilio API]
```

### 2.4 Modèle d’authentification et de session (détail)

1. **Inscription** : après OTP valide, `POST /api/auth/register` crée l’utilisateur, insère une ligne dans **`sessions`** avec `token` aléatoire et `expire_le`, renvoie le token au client.
2. **Connexion** : `POST /api/auth/login` vérifie le hash bcrypt du mot de passe, crée une session, renvoie le même type de payload session + utilisateur.
3. **Stockage côté app mobile** : `golivra/lib/auth.ts` persiste le jeton dans **AsyncStorage** sous la clé `golivra_session_token`.
4. **Requêtes authentifiées** : `apiFetch(..., { token })` ajoute `Authorization: Bearer <token>`.
5. **Côté serveur** : `authMiddleware` lit le Bearer, charge la session dans **`sessions`**, vérifie `expire_le`, charge **`utilisateurs`** puis **`roles`**, attache **`req.auth`** `{ sessionId, userId, telephone, role }` et appelle `next()`.
6. **Déconnexion** : `POST /api/auth/logout` (avec middleware) invalide côté serveur la session correspondante ; le client efface le stockage local.

Ce modèle permet de **révoquer** une session en base sans gérer une liste de JWT invalidés ; en contrepartie, chaque requête authentifiée implique des **lectures SQL** (session + utilisateur + rôle), à surveiller sous forte charge (index, cache, pagination).

### 2.5 Schéma de données (inventaire des tables)

Le fichier canonique est **`golivra-backendcd/schema.sql`**. Tables créées dans ce schéma (ordre logique métier) :

| Table | Rôle dans la plateforme |
|-------|-------------------------|
| `roles` | Référentiel des profils : `client`, `vendeur`, `admin`, `livreur`. |
| `utilisateurs` | Comptes avec téléphone unique (E.164 Congo côté API), mot de passe hashé, lien `role_id`. |
| `otp_codes` | Codes SMS temporaires ; consommation contrôlée dans les contrôleurs auth. |
| `sessions` | Jetons de session opaques et date d’expiration. |
| `adresses_utilisateur` | Adresses des clients (libellé, coordonnées). |
| `entreprises_livraison` | Structure logistique / entreprise de livraison (distinct des commerces). |
| `livreurs` | Livreurs rattachés à une entreprise de livraison, disponibilité, véhicule. |
| `positions_livreurs` | Géolocalisation pour suivi / dispatch. |
| `entreprises` | Commerces (restaurants, boutiques) du marketplace. |
| `horaires_entreprise` | Plages d’ouverture. |
| `categories` / `entreprises_categories` | Taxonomie et liaison N-N entreprises ↔ catégories. |
| `produits` | Articles vendus par entreprise. |
| `menus` | Menus (contexte restauration). |
| `paniers` / `panier_articles` | Panier persistant côté base (si utilisé par les flux panier). |
| `commandes` / `commande_articles` | Commandes et lignes. |
| `livraisons` | Suivi livraison lié aux commandes. |
| `paiements` / `remboursements` | Modèle financier. |
| `portefeuilles` / `transactions` | Portefeuille et mouvements. |
| `notifications` | Notifications utilisateur. |
| `favoris` | Favoris entreprises / produits selon schéma. |
| `avis` | Avis clients. |
| `promotions` / `commandes_promotions` | Promotions appliquées aux commandes. |
| `logs_admin` | Traçabilité actions admin. |
| `parametres` | Paramètres globaux de plateforme. |

Au **démarrage** du serveur, `ensureBaseRoles()` dans `server.js` insère les rôles manquants si la table est vide partielle — ce qui évite un échec silencieux sur une base neuve.

### 2.6 Pipeline HTTP Express (ordre réel des middlewares)

Fichier **`golivra-backendcd/server.js`** — chaîne typique d’une requête :

1. **`trust proxy`** (si `NODE_ENV=production`) pour IP client correcte derrière reverse proxy.
2. **Helmet** : en-têtes de sécurité ; CSP désactivée (API JSON) ; `Cross-Origin-Resource-Policy: cross-origin`.
3. **CORS** : fonction `origin` dynamique — en prod sans `CORS_ORIGINS`, refus des navigateurs avec `Origin` ; sans `Origin` (souvent clients natifs), accepté.
4. **`express.json({ limit: '512kb' })`** : parse le corps ; limite anti-abus.
5. **`generalLimiter`** (rate limit 15 min, sauf `GET /health`).
6. **Route** : sous-routeurs ; **`otpLimiter`** additionnel uniquement sur le préfixe `/api/otp`.
7. **Handler** : controller ; erreurs passées au middleware d’erreur Express.
8. **Gestionnaire d’erreurs** : mappe codes PostgreSQL (`23505`, `23503`, etc.) vers messages et codes API homogènes.

### 2.7 Matrice des routes API (contrat actuel)

Préfixe global des routes métier : **`/api`** (sauf `GET /health` à la racine).

#### OTP — `/api/otp` (+ rate limit OTP)

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| POST | `/request` | Non | — | Demande d’envoi OTP (SMS Twilio selon config). |
| POST | `/verify` | Non | — | Vérification du code ; ne crée pas encore le compte. |

#### Authentification — `/api/auth`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| POST | `/register` | Non | — | Inscription après OTP ; rôle public `client` ou `vendeur` uniquement. |
| POST | `/login` | Non | — | Connexion téléphone + mot de passe. |
| GET | `/me` | Bearer | — | Profil utilisateur courant. |
| PATCH | `/me` | Bearer | — | Mise à jour profil. |
| POST | `/change-password` | Bearer | — | Changement de mot de passe. |
| POST | `/logout` | Bearer | — | Invalidation session. |

#### Commandes — `/api/orders`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| GET | `/` | Bearer | — | Liste des commandes où **`utilisateur_id` = utilisateur connecté** (vue **client** uniquement dans l’implémentation actuelle du controller). |
| GET | `/:orderId` | Bearer | — | Détail d’une commande **si elle appartient au même utilisateur** (`utilisateur_id`). |
| POST | `/` | Bearer | `client`, `admin` | Création de commande. |
| PATCH | `/:orderId/status` | Bearer | `vendeur`, `admin` | Mise à jour du statut (préparation, etc.). |

#### Livraison — `/api/delivery`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| GET | `/status/:orderId` | Bearer | — | Statut livraison pour une commande. |
| PATCH | `/courier/availability` | Bearer | `livreur`, `admin` | Disponibilité livreur. |
| POST | `/courier/position` | Bearer | `livreur`, `admin` | Position GPS. |
| POST | `/courier/accept/:deliveryId` | Bearer | `livreur`, `admin` | Acceptation d’une course. |
| POST | `/courier/complete/:deliveryId` | Bearer | `livreur`, `admin` | Fin de livraison. |

#### Entreprises (commerces) — `/api/enterprises`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| GET | `/` | Non | — | Liste / filtre public (ex. `?type=` côté client). |
| GET | `/mine` | Bearer | `vendeur`, `admin` | Entreprises dont l’utilisateur est propriétaire / gestion. |
| GET | `/:enterpriseId` | Optionnel | — | Détail public ; `req.auth` optionnel pour personnalisation. |
| POST | `/` | Bearer | `vendeur`, `admin` | Création d’entreprise (modération selon env). |

#### Produits — `/api/products`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| GET | `/enterprise/:enterpriseId` | Optionnel | — | Catalogue d’une entreprise. |
| POST | `/enterprise/:enterpriseId` | Bearer | `vendeur`, `admin` | Création de produit. |

#### Uploads — `/api/uploads`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| POST | `/image` | Bearer | `client`, `vendeur`, `admin` | Image base64 (profil / logo). |
| POST | `/public-image` | Non | — | Upload public (ex. image à l’inscription) ; **surface d’abus** à surveiller (taille, type MIME côté controller). |

#### Administration — `/api/admin`

| Méthode | Chemin | Auth | Rôle | Action |
|---------|--------|------|------|--------|
| POST | `/couriers` | Bearer | `admin` | Création d’un livreur. |
| GET | `/enterprises/pending` | Bearer | `admin` | Liste des entreprises en attente de validation. |
| PATCH | `/enterprises/:enterpriseId/activate` | Bearer | `admin` | Activation. |
| PATCH | `/enterprises/:enterpriseId/suspend` | Bearer | `admin` | Suspension. |

> **Écart actuel avec `golivra-admin` :** le back-office web prévoit des écrans (dashboard analytique, toutes les commandes, commissions, etc.) qui **dépassent** les endpoints admin listés ci-dessus. L’architecture cible impliquera d’**étendre** cette matrice (nouvelles routes sous `/api/admin` ou lecture étendue sous `/api/orders` pour rôle admin) tout en conservant le même modèle auth + `requireRoles(['admin'])`.

### 2.8 Application `golivra` (Expo) — organisation du code

- **Navigation fichier** : répertoire **`app/`** (expo-router). Racine **`app/_layout.tsx`** : `Stack` avec écrans onboarding, auth, signup (client / restaurant / boutique), onglets client **`(tabs)`**, espace vendeur **`vendor/`**, modales et écrans compte (`account-settings`, `payment-methods`, `notifications`, etc.).
- **Couche accès API** :
  - **`lib/api.ts`** : origine `EXPO_PUBLIC_API_BASE_URL`, construction d’URL, `apiFetch` (JSON, erreurs, Bearer).
  - **`lib/auth.ts`**, **`lib/otp.ts`**, **`lib/catalog.ts`**, **`lib/enterprise.ts`**, **`lib/uploads.ts`** : modules métier fins qui appellent `apiFetch` avec les bons chemins `/api/...`.
- **État local / UX** : panier (`lib/cart-local.ts`), favoris (`lib/favorites.ts`), thème vendeur (`lib/vendor-theme.ts`), données mock vendeur (`lib/vendor-mock-data.ts`) pour écrans encore partiellement hors API.
- **Rôles côté UI** : `lib/roles.ts` pour basculer entre parcours client et vendeur selon `role_id` / `me`.

### 2.9 Application `golivra-admin` (web)

- **Framework** : TanStack **Start** + **Router** (SSR / handlers), **Vite 7**, **Tailwind 4**, **Radix**, **React Query** (prêt pour données serveur).
- **Point d’entrée serveur** : `src/server.ts` (enveloppe autour du handler TanStack pour Cloudflare / déploiement).
- **Routing** : fichiers sous `src/routes/` (`/login`, `/admin`, sous-routes commandes, marchands, transporteurs, analytics, etc.).
- **État d’intégration** : pas de client API partagé ni de garde d’auth réelle ; la navigation admin est **découplée** du backend jusqu’à implémentation d’un module type `lib/api.ts` + stockage session (cookie httpOnly recommandé en web, ou équivalent sécurisé).

### 2.10 Flux métier séquentiels (diagrammes)

#### Inscription client ou vendeur (vue système)

```mermaid
sequenceDiagram
  participant U as Utilisateur
  participant A as App golivra
  participant API as API Express
  participant DB as PostgreSQL
  participant SMS as Twilio

  U->>A: Saisit téléphone
  A->>API: POST /api/otp/request
  API->>DB: INSERT otp_codes
  API->>SMS: Envoi SMS
  SMS-->>U: Code OTP
  U->>A: Saisit code
  A->>API: POST /api/otp/verify
  API->>DB: Vérifie otp_codes
  API-->>A: verified
  U->>A: Mot de passe, nom, rôle
  A->>API: POST /api/auth/register
  API->>DB: Vérifie OTP, INSERT utilisateurs, INSERT sessions
  API-->>A: token + user
  A->>A: AsyncStorage session
```

#### Commande et mise à jour statut vendeur

```mermaid
sequenceDiagram
  participant C as Client (app)
  participant API as API Express
  participant DB as PostgreSQL
  participant V as Vendeur (app)

  C->>API: POST /api/orders + Bearer
  API->>DB: INSERT commandes / articles
  API-->>C: commande créée
  V->>API: PATCH /api/orders/:id/status + Bearer
  API->>DB: UPDATE statut (règles métier controller)
  API-->>V: OK
```

#### Cycle livreur (extrait)

```mermaid
sequenceDiagram
  participant L as Livreur
  participant API as API Express
  participant DB as PostgreSQL

  L->>API: PATCH /api/delivery/courier/availability
  API->>DB: MAJ livreur
  L->>API: POST /api/delivery/courier/position
  API->>DB: INSERT/UPDATE positions_livreurs
  L->>API: POST /api/delivery/courier/accept/:deliveryId
  API->>DB: MAJ livraisons
  L->>API: POST /api/delivery/courier/complete/:deliveryId
  API->>DB: Clôture livraison
```

### 2.11 Intégrations externes et responsabilités

| Système | Responsabilité | Config |
|---------|------------------|--------|
| **Supabase** | Hébergement PostgreSQL, exécution SQL, dashboard. | `SUPABASE_URL`, clé secrète côté **serveur uniquement**. |
| **Twilio** | Envoi SMS OTP ; Messaging Service ou numéro expéditeur. | `TWILIO_*` dans `.env` du backend. |
| **Hébergeur API** (Render, Docker, VPS) | Process Node, TLS, `PORT`, `CORS_ORIGINS`. | Variables d’environnement du provider. |
| **Expo / stores** | Distribution binaire, OTA si configuré. | `EXPO_PUBLIC_API_BASE_URL` au build. |
| **Cloudflare (admin)** | Option de déploiement Workers (`wrangler.jsonc`, `nodejs_compat`). | Compte Cloudflare, secrets Workers si besoin d’appeler l’API sans exposer de clés. |

### 2.12 Dette architecturale et extensions naturelles

- **`golivra-admin`** : UI riche sans couche **données** ; priorité : client HTTP + auth + alignement CORS.
- **Couverture admin API** : incomplet par rapport aux maquettes admin (KPI, toutes commandes, commissions) — à concevoir comme **nouvelles ressources REST** ou agrégations SQL dédiées admin.
- **`lib/vendor-mock-data.ts`** : indique des écrans vendeur encore **partiellement simulés** ; convergence attendue vers l’API pour une seule source de vérité. À noter : les endpoints **`GET /api/orders`** et **`GET /api/orders/:id`** actuels sont centrés sur l’**acheteur** ; une **vue vendeur** (commandes entrantes par `entreprise_id`) nécessiterait de nouveaux chemins ou filtres côté API si ce n’est pas déjà couvert ailleurs.
- **Upload public** `/api/uploads/public-image` : utile pour l’UX mais sensible ; renforcer validation, quotas, antivirus éventuel en production.
- **Tests automatisés** : absents côté backend (`npm test` placeholder) — risque de régression sur les flux OTP et commandes lors de refactorings.

---


## 3. Composants du workspace

Ce workspace **n’est pas** un monorepo npm unique : il contient **trois projets Node distincts**, chacun avec son propre `package.json`.

| Dossier | Commandes typiques |
|---------|-------------------|
| `golivra-backendcd/` | `npm ci`, `npm run dev`, `npm start` |
| `golivra/` | `npm ci`, `npx expo start` |
| `golivra-admin/` | `npm ci`, `npm run dev`, `npm run build` |

Installe les dépendances **dans chaque dossier** lorsque tu travailles sur ce projet.

---

## 4. Base de données (Supabase / PostgreSQL)

### 4.1 Rôle de Supabase

Supabase héberge **PostgreSQL** et fournit le tableau de bord (SQL, auth optionnelle côté Supabase, stockage, etc.). Dans cette architecture, **l’API Express** utilise le client **`@supabase/supabase-js` en mode serveur** avec la **clé secrète** pour lire/écrire les tables définies dans le schéma.

### 4.2 Schéma SQL

Le fichier **`golivra-backendcd/schema.sql`** décrit le modèle : rôles (`client`, `vendeur`, `admin`, `livreur`), utilisateurs, OTP, adresses, entreprises, livreurs, commandes, produits, livraisons, etc.

**Mise en place :**

1. Crée un projet sur [supabase.com](https://supabase.com/).
2. Exécute le contenu de `schema.sql` dans l’éditeur SQL (ou via migrations si tu en ajoutes plus tard).
3. Récupère l’URL du projet et la **clé secrète** (anciennement *service role*) — **jamais** dans le code client mobile ou le front admin exposé au navigateur sans passer par une API sécurisée.

Le backend démarre aussi une routine **`ensureBaseRoles`** qui garantit l’existence des rôles de base en base si besoin.

### 4.3 Cohérence avec l’app

Un fichier `golivra/schema.sql` peut exister pour référence ou copie locale ; la référence opérationnelle pour l’API est **`golivra-backendcd/schema.sql`**. En cas de divergence, fais confiance au schéma du backend et aligne les autres copies.

---

## 5. API backend (`golivra-backendcd`)

### 5.1 Rôle

Serveur **REST JSON** qui centralise :

- **OTP** : demande et vérification de code SMS (**Twilio**).
- **Auth** : inscription (après OTP), connexion, déconnexion, session (**JWT** ou mécanisme défini dans les contrôleurs), profil (`/api/auth/me`), changement de mot de passe.
- **Entreprises** : création, liste, détail public, modération (`en_attente`, activation admin, etc.).
- **Produits** : par entreprise, règles vendeur.
- **Commandes** : création et suivi côté client / vendeur.
- **Livraisons** : endpoints dédiés (`/api/delivery`).
- **Uploads** : images (avatars, visuels entreprise/produit selon implémentation).
- **Admin** : actions réservées au rôle `admin` (ex. entreprises en attente, activation/suspension, création de livreur).

Documentation détaillée des variables et du déploiement : **`golivra-backendcd/README.md`**.

### 5.2 Structure du code (bonnes pratiques du projet)

- **`server.js`** : montage Express, middlewares globaux (Helmet, CORS, JSON limité, rate limiting), enregistrement des routes, gestionnaire d’erreurs.
- **`routes/`** : définition des chemins HTTP.
- **`controllers/`** : logique de requête/réponse.
- **`services/`** : intégrations (Twilio, etc.).
- **`middlewares/`** : authentification JWT, contrôle des rôles.
- **`config/`**, **`utils/`** : base de données, téléphone (normalisation Congo +242), erreurs HTTP.

### 5.3 Endpoints racine (préfixe `/api`)

| Préfixe | Usage |
|---------|--------|
| `GET /health` | Santé du service (hors rate limit agressif) |
| `/api/otp` | Demande / vérification OTP |
| `/api/auth` | Register, login, logout, me, changement mot de passe |
| `/api/orders` | Commandes |
| `/api/delivery` | Livraison |
| `/api/enterprises` | Commerces |
| `/api/products` | Catalogue |
| `/api/admin` | Actions administrateur |
| `/api/uploads` | Fichiers / images |

### 5.4 Variables d’environnement (backend)

Copie **`golivra-backendcd/.env.example`** vers **`.env`** et renseigne au minimum :

- **`SUPABASE_URL`**, **`SUPABASE_SECRET_KEY`** (ou alias `SUPABASE_SERVICE_KEY` selon hébergeur).
- **Twilio** : `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, et soit **`TWILIO_MESSAGING_SERVICE_SID`**, soit **`TWILIO_FROM_NUMBER`**.
- **`CORS_ORIGINS`** en production : origines exactes des fronts **navigateur** (Expo Web, site Vercel/Cloudflare, etc.), séparées par des virgules. Si vide en `NODE_ENV=production`, les requêtes **avec** en-tête `Origin` sont **refusées** (les apps natives sans `Origin` restent en général acceptées).
- **`PORT`**, **`NODE_ENV`**, limites de rate limit, **`ENTERPRISE_AUTO_APPROVE`** (voir `.env.example`).

---

## 6. Application mobile (`golivra`)

### 6.1 Rôle

Application **Expo (React Native)** pour :

- Parcours **onboarding** puis **authentification** (téléphone, OTP, mot de passe).
- Inscription **client** ou **vendeur** (parcours dédiés).
- **Marketplace** : liste d’entreprises, fiche commerce, produits.
- **Panier / commandes**, favoris, profil, notifications, réglages.
- Espace **vendeur** : commandes, préparation, catalogue, paramètres boutique, etc.

### 6.2 Communication avec l’API

- Fichier central **`golivra/lib/api.ts`** : `getApiOrigin()`, `apiUrl()`, **`apiFetch()`** (JSON, gestion d’erreur, header `Authorization: Bearer …`).
- Toutes les URLs sont relatives au **domaine racine** de l’API : le code ajoute le préfixe `/api/...` dans les chemins passés à `apiFetch`.

**Obligatoire :** fichier **`.env.local`** à la racine de `golivra/` avec :

```env
EXPO_PUBLIC_API_BASE_URL=http://localhost:3000
```

(adapte pour prod, émulateur Android `10.0.2.2`, ou IP LAN pour un téléphone physique). Voir aussi **`golivra/.env.example`**.

### 6.3 Scripts utiles

| Script | Action |
|--------|--------|
| `npm start` / `npx expo start` | Dev server Expo |
| `npm run android` | Cible Android |
| `npm run ios` | Cible iOS (macOS) |
| `npm run web` | Version web Expo (attention CORS) |
| `npm run lint` | Lint |

### 6.4 Particularités techniques

- **expo-router** (navigation fichier).
- **Nouvelle architecture** React Native activée dans `app.json`.
- Expérimentations possibles (ex. React Compiler) selon `app.json`.

---

## 7. Site & back-office web (`golivra-admin`)

### 7.1 Rôle prévu

Interface **web** pour les **administrateurs** : tableau de bord, commandes, marchands, transporteurs, livraisons, commissions, paramètres, etc.

Stack : **TanStack Start**, **TanStack Router**, **Vite**, **Tailwind CSS 4**, **Radix UI**, **React Query** (présent pour usage futur), formulaires **react-hook-form** + **zod**.

### 7.2 État actuel (important)

- La page **`/login`** affiche un formulaire mais **ne vérifie pas** les identifiants auprès de l’API : un lien mène directement vers **`/admin`**.
- Les tableaux et KPI sont en grande partie des **placeholders** (données vides, graphiques fictifs).
- **Aucun** appel HTTP vers `golivra-backendcd` n’est encore câblé pour ce site.

**Prochaines étapes typiques** pour “connecter le site au back” :

1. Ajouter une **URL d’API** (ex. `VITE_PUBLIC_API_BASE_URL` ou variable prévue par la config Lovable/TanStack) et un petit client `fetch` analogue à `golivra/lib/api.ts`.
2. Implémenter le **login admin** (selon ton modèle : compte `utilisateurs` avec rôle `admin` + `POST /api/auth/login`, stockage token sécurisé, redirection).
3. Protéger les routes `/admin/*` (guard TanStack).
4. Brancher chaque écran sur les routes existantes (`/api/admin/...`, `/api/orders`, etc.) et **étendre l’API** si les listes globales (toutes commandes, stats) ne sont pas encore exposées.

### 7.3 Fichiers de configuration

- **`vite.config.ts`** : config via `@lovable.dev/vite-tanstack-config` (ne pas dupliquer certains plugins manuellement — voir commentaires dans le fichier).
- **`wrangler.jsonc`** : compatibilité **Cloudflare Workers** (`nodejs_compat`) si tu déploies sur Cloudflare ; adapte le nom du service et la date de compatibilité selon la doc Wrangler.

---

## 8. Comment tout fait pour travailler ensemble

### 8.1 Flux d’inscription client / vendeur (résumé)

1. L’app appelle **`POST /api/otp/request`** avec le numéro.
2. L’API enregistre un code et envoie le SMS via Twilio (selon config).
3. L’utilisateur saisit le code → **`POST /api/otp/verify`**.
4. Inscription **`POST /api/auth/register`** avec nom, téléphone, mot de passe, `otpCode`, rôle (`client` ou `vendeur`).
5. Les requêtes suivantes envoient **`Authorization: Bearer <token>`** retourné par l’API.

### 8.2 Entreprises et modération

Les entreprises peuvent être créées avec un statut de **modération** (ex. `en_attente`). Les **admins** peuvent activer ou suspendre via **`PATCH /api/admin/enterprises/:id/activate`** ou suspend (voir routes admin). Une variable **`ENTERPRISE_AUTO_APPROVE`** peut assouplir le comportement en pré-prod (voir `.env.example` du backend).

### 8.3 Rôles

Les rôles en base (`roles.nom`) : **`client`**, **`vendeur`**, **`admin`**, **`livreur`**. Les middlewares Express vérifient ces noms pour les routes sensibles.

---

## 9. Réseau, CORS et appareils de test

| Contexte | URL API typique |
|----------|-----------------|
| Backend sur la même machine, simulateur iOS | `http://localhost:3000` |
| Émulateur Android | `http://10.0.2.2:3000` |
| Téléphone physique sur le même Wi-Fi | `http://<IP-LAN-du-PC>:3000` |
| Production | `https://ton-api.example.com` (sans `/api` à la fin de `EXPO_PUBLIC_API_BASE_URL`) |

**CORS :** dès qu’un **navigateur** appelle l’API (Expo Web, `golivra-admin` déployé), l’**origine** exacte (`https://…`) doit figurer dans **`CORS_ORIGINS`** côté backend en production.

---

## 10. Démarrage rapide (développement local)

Ordre recommandé :

1. **Supabase** : appliquer `golivra-backendcd/schema.sql`, noter URL + clé secrète.
2. **Backend**  
   ```bash
   cd golivra-backendcd
   npm ci
   cp .env.example .env
   # Éditer .env
   npm run dev
   ```  
   Vérifier : `GET http://localhost:3000/health` → JSON `{ ok: true, ... }`.
3. **App**  
   ```bash
   cd golivra
   npm ci
   # Créer .env.local avec EXPO_PUBLIC_API_BASE_URL=http://localhost:3000 (ou IP/10.0.2.2)
   npx expo start
   ```
4. **Admin web** (optionnel, UI seule)  
   ```bash
   cd golivra-admin
   npm ci
   npm run dev
   ```

---

## 11. Déploiement

### 11.1 API

Options documentées dans **`golivra-backendcd/README.md`** : **Render** (Blueprint / `render.yaml` si présent), **Docker**, ou Node derrière **nginx/Caddy** + TLS. Définir les **mêmes variables** qu’en local, avec `NODE_ENV=production` et **`CORS_ORIGINS`** renseigné pour chaque front web.

### 11.2 App Expo

Build avec **EAS** (compte Expo) ou builds locaux ; configurer **`EXPO_PUBLIC_API_BASE_URL`** vers l’URL **HTTPS** publique de l’API.

### 11.3 Site admin

Build Vite / TanStack Start selon ta cible (**Cloudflare**, **Vercel**, etc.). Après branchement API, ajouter l’URL du site dans **`CORS_ORIGINS`**.

---

## 12. Sécurité et bonnes pratiques

- **Ne jamais committer** `.env`, `.env.local`, clés Twilio ou Supabase.
- La **clé secrète Supabase** reste **uniquement** sur le serveur Node (`golivra-backendcd`).
- **Rate limiting** sur l’API (global + renforcé sur OTP) limite abus et coûts SMS.
- **Helmet** et limite de taille du corps JSON réduisent la surface d’attaque.
- Mots de passe : hash côté serveur (**bcrypt** dans les contrôleurs auth).

---

## 13. Contribution et Git

### 13.1 Identité Git

Tous les commits doivent utiliser l'identité suivante :

```bash
git config user.email "kimjaver7@gmail.com"
git config user.name "GoLivra Dev"
```

### 13.2 Dépôts et remotes

Chaque composant a **son propre dépôt Git**. Les modifications doivent être committées et poussées **dans le dépôt correspondant** :

| Dossier local | Dépôt GitHub | Remote |
|---|---|---|
| `golivra-backendcd/` | [KimJaver/GolivraBack](https://github.com/KimJaver/GolivraBack) | `origin → main` |
| `golivra-admin/` | [KimJaver/GolivraSiteAdmin](https://github.com/KimJaver/GolivraSiteAdmin) | `origin → main` |
| `golivra/` *(site vitrine)* | [KimJaver/golivra](https://github.com/KimJaver/golivra) | `origin → main` |

### 13.3 Règle de commit automatique

> **⚠️ RÈGLE OBLIGATOIRE** : Après chaque modification, un commit et un push doivent être effectués **automatiquement** dans le dépôt du composant modifié.

**Procédure par composant :**

```bash
# 1. Se positionner dans le dossier du composant modifié
# 2. Vérifier les fichiers modifiés
git status

# 3. Ajouter les fichiers modifiés
git add <fichiers modifiés>

# 4. Committer avec un message descriptif et préfixé
git commit -m "<type>: <description courte>"

# 5. Pousser vers le dépôt distant
git push origin main
```

**Conventions de messages de commit :**

| Préfixe | Usage |
|---------|-------|
| `feat:` | Nouvelle fonctionnalité |
| `fix:` | Correction de bug |
| `security:` | Correction de sécurité |
| `ui:` | Modification d'interface |
| `refactor:` | Refactoring sans changement fonctionnel |
| `docs:` | Documentation |
| `chore:` | Maintenance, dépendances, config |

**Exemples :**

```bash
# Modification backend
cd golivra-backendcd
git add server.js
git commit -m "fix: disable rate limiting in dev mode"
git push origin main

# Modification admin
cd golivra-admin
git add src/components/Dashboard.tsx
git commit -m "feat: add real-time KPI cards to dashboard"
git push origin main

# Modification site vitrine
cd golivra
git add index.html
git commit -m "ui: update hero section with new branding"
git push origin main
```

### 13.4 Fichiers à ne jamais versionner

- `node_modules/`
- `.env`, `.env.local` (contiennent des secrets)
- Artefacts de build (`dist/`, `.expo/`, etc.)
- Fichiers temporaires et logs

### 13.5 Bonnes pratiques de code

Respecter la séparation **routes → controllers → services** côté backend (pas de logique métier lourde directement dans les fichiers de routes).

---

## 14. Annexes

### 14.1 Récapitulatif des variables côté app

| Variable | Où | Description |
|----------|-----|-------------|
| `EXPO_PUBLIC_API_BASE_URL` | `golivra/.env.local` | Origine de l’API, **sans** `/api` final |

### 14.2 Documentation interne supplémentaire

- **`golivra-backendcd/README.md`** : détail Twilio, Render, Docker, tableau complet des variables.

### 14.3 Glossaire rapide

| Terme | Signification |
|-------|----------------|
| OTP | Code à usage unique (SMS) |
| JWT / Bearer | Jeton d’authentification envoyé dans l’en-tête HTTP |
| RLS | Row Level Security (Supabase) — ici la logique métier sensible passe surtout par l’API avec clé service |
| Expo | Framework et toolchain pour React Native + web |

---

**GoLivra** — workspace applicatif : API Node + app Expo + interface admin web. Pour toute évolution majeure du schéma ou de l’API, mets à jour ce README et le `README.md` du backend pour garder une seule source de vérité opérationnelle.
