# Architecture globale

Ce document décrit l'architecture technique de GoLivra dans son ensemble, les flux de données et les principes structurants. Pour le « pourquoi », voir [vision.md](./vision.md).

## Vue d'ensemble

GoLivra suit une architecture **Backend-for-Frontend** stricte : un serveur central détient toute la logique métier et les secrets ; les clients (mobile, admin, vitrine) ne font que du JSON in/out.

```mermaid
flowchart TB
    subgraph clients["👥 Clients (zone non fiable — Internet)"]
        Mobile["📱 App Mobile\nExpo / React Native"]
        Admin["🖥️ Back-office Admin\nTanStack + Vite"]
        Vitrine["🌐 Site Vitrine\nTanStack + Vite"]
    end

    subgraph serveur["🔒 Serveur (zone fiable)"]
        API["golivra-backendcd\nNode + Express 5"]
        Secrets["🔑 Secrets env\nSupabase secret, Twilio,\nPawaPay, HMAC"]
    end

    subgraph saas["☁️ Services externes"]
        SB[(Supabase\nPostgreSQL + Storage\n+ Realtime)]
        TW[Twilio\nSMS OTP]
        PW[PawaPay\nMobile Money]
        EXPO[Expo Push\nNotifications]
    end

    Mobile -->|"REST JSON + Bearer session"| API
    Admin -->|"REST JSON + Bearer session"| API
    Vitrine -.->|"Aucun appel API\n(site statique)"| API

    API --> Secrets
    API -->|"supabase-js (clé serveur)"| SB
    API -->|"API REST"| TW
    API -->|"API REST + webhooks"| PW
    API -->|"Push API"| EXPO
```

## Les 4 modules

| Module | Dossier | Type | Dépôt GitHub |
|--------|---------|------|--------------|
| Mobile | `golivra/` | App client (iOS/Android/Web) | *(pas encore de dépôt dédié)* |
| Backend | `golivra-backendcd/` | API REST Node | `KimJaver/GolivraBack` |
| Admin | `golivra-admin/` | SPA web | `KimJaver/GolivraSiteAdmin` |
| Vitrine | `golivra-site-vitrine/` | Site statique marketing | `KimJaver/golivra` |

Les 4 modules sont des **sous-modules Git** (gitlinks `160000`) versionnés indépendamment, puis « bumpés » dans le dépôt parent. Voir [coding/git.md](../coding/git.md).

> ⚠️ **Note** : le nom du dossier backend (`golivra-backendcd`) est historique (une faute de frappe sur « backend »). Il est conservé pour ne pas casser les références.

## Principes structurants

| Principe | Implémentation GoLivra |
|----------|------------------------|
| **Toute logique sensible côté serveur** | Prix, statuts, rôles, OTP, escrow, sessions → uniquement dans `golivra-backendcd`. |
| **Jamais de secret côté client** | `SUPABASE_SECRET_KEY`, `TWILIO_AUTH_TOKEN`, `PAWAPAY_API_KEY` ne sont chargés que côté serveur. Le mobile connaît au plus la clé Supabase `anon` (pour le Realtime). |
| **Identité par session opaque** | Pas de JWT côté client. Jeton aléatoire 32 octets hex, stocké hashé en table `sessions`. Voir [security/authentication-model.md](../security/authentication-model.md). |
| **Autorisation à 2 niveaux** | (1) Authentification via `auth.middleware.js`, (2) Autorisation via `requireRoles([...])`. |
| **Séparation des couches** | `routes → controllers → services → repositories/db`. Voir [backend/structure.md](../backend/structure.md). |
| **Erreurs normalisées** | Toute réponse d'erreur suit `{ message, code, requestId }`. Voir [backend/error-handling.md](../backend/error-handling.md). |
| **Idempotence financière** | Chaque opération d'escrow/paiement est idempotente via `referenceId`. Voir [payments/escrow-flow.md](../payments/escrow-flow.md). |

## Flux d'une commande (vue d'ensemble)

C'est le flux central de GoLivra — il touche presque tous les modules :

```mermaid
sequenceDiagram
    participant C as Client (mobile)
    participant API as Backend API
    participant M as Marchand (restaurant/boutique)
    participant L as Livreur
    participant PW as PawaPay
    participant SB as Supabase

    C->>API: POST /api/orders (panier mixte)
    API->>SB: crée commande + sous-commandes (par établissement)
    API-->>C: commande créée (statut en_attente)

    C->>API: POST /api/orders/:id/pay
    API->>PW: POST /deposits (Mobile Money)
    PW-->>C: demande validation sur téléphone
    C-->>PW: valide (USSD/notifications opérateur)
    PW->>API: webhook deposit COMPLETED
    API->>SB: paiement valide + escrow.hold() (argent bloqué plateforme)
    API->>M: notif "nouvelle commande"

    M->>API: PATCH .../status (acceptee → en_preparation → prete)
    API->>SB: dispatch automatique → attribution livreur
    API->>L: notif "mission de livraison"

    L->>API: POST .../accept → /advance (collecte, en_route) → /complete
    API->>SB: livraison livrée + escrow.release()
    Note over API,SB: Marchand crédité (vente - commission)<br/>Livreur crédité (frais - commission)<br/>GoLivra conserve la commission
    API->>C: notif "commande livrée"
```

> Détails complets dans [architecture/diagrams.md](./diagrams.md) et [payments/escrow-flow.md](../payments/escrow-flow.md).

## Pourquoi un backend central (et pas Supabase direct)

Une tentation forte avec Supabase est de faire parler le mobile directement à la base via les Row Level Security (RLS). GoLivra **ne le fait pas** pour la logique métier :

1. **Sécurité** : `SUPABASE_SECRET_KEY` (clé service_role) ne doit **jamais** être dans une app mobile — elle contourne toute RLS. Le mobile ne peut donc pas exécuter les opérations sensibles lui-même.
2. **Logique en un seul endroit** : le calcul d'une commission, la création de sous-commandes, l'escrow sont des règles complexes. Les dupliquer côté client créerait des divergences et des failles.
3. **Traçabilité** : tout passe par une API qu'on peut logger, limiter (rate-limit), auditer (`logs_admin`, observabilité).
4. **Agnosticisme du client** : le backend sert le mobile, l'admin et potentiellement d'autres clients avec le même contrat REST.

Le mobile utilise Supabase uniquement pour le **Realtime** (suivi de commande en direct), avec la clé `anon` (sans droits privilégiés).

## Zones de confiance

Voir le détail dans [security/trust-boundaries.md](../security/trust-boundaries.md). En résumé :

- **Zone non fiable** : le mobile, les navigateurs, tout ce qui transite sur Internet. Considéré comme modifiable et hostile.
- **Zone fiable** : le serveur Node et ses variables d'environnement. C'est ici que vivent les secrets et la logique.
- **Frontière** : TLS (HTTPS) + validation systématique des corps JSON + rate limiting + auth session.

Tout ce qui traverse la frontière est **validé, typé et limité** avant d'atteindre la logique métier.

## Découpage par responsabilité (backend)

```mermaid
flowchart LR
    subgraph HTTP["Couche HTTP"]
        R[Routers /api/*]
        MW[Middlewares<br/>Helmet, CORS, RateLimit, Auth, Role]
    end
    subgraph METIER["Couche métier"]
        CTRL[Controllers]
        SVC[Services]
    end
    subgraph DATA["Couche données"]
        DB[(Supabase<br/>via supabase-js)]
        EXT[Twilio · PawaPay · Expo Push]
    end

    R --> MW --> CTRL --> SVC --> DB
    SVC --> EXT
```

Règle : **un controller ne touche jamais la base directement** ; un service ne connaît jamais `req`/`res`. Voir [backend/controllers-vs-services.md](../backend/controllers-vs-services.md).

---

*Voir aussi : [modules.md](./modules.md) pour le détail de chaque dépôt, [request-lifecycle.md](./request-lifecycle.md) pour le cycle d'une requête.*
