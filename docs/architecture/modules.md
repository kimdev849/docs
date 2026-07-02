# Les modules de GoLivra

GoLivra est un **monorepo** composé de 4 sous-modules Git. Chacun a un rôle précis et peut (en grande partie) être développé et déployé indépendamment.

## Carte des modules

```mermaid
flowchart LR
    subgraph mobile["golivra/ — Mobile"]
        MUI["UI Expo Router<br/>(tabs / vendor / courier)"]
        MLib["lib/ (api, auth, cart...)"]
    end
    subgraph backend["golivra-backendcd/ — Backend"]
        BAPI["API Express 5<br/>23 routers"]
        BSvc["Services métier"]
        Pay["payments/<br/>(escrow, PawaPay)"]
        Obs["Observabilité"]
    end
    subgraph admin["golivra-admin/ — Admin"]
        AUI["TanStack Router<br/>(admin.* / entreprise.*)"]
        ALib["lib/ (admin-api...)"]
    end
    subgraph vitrine["golivra-site-vitrine/"]
        VUI["Pages marketing<br/>(clients, commerçants...)"]
    end

    MLib -->|"REST + Bearer"| BAPI
    ALib -->|"REST + Bearer"| BAPI
    BAPI --> Pay
    BAPI --> BSvc
    BAPI --> Obs
    Vitrine -.->|"aucun appel"| BAPI
```

---

## 1. `golivra/` — Application mobile

> **Stack** : Expo 54 · React Native 0.81 · React 19 · expo-router 6 · TanStack Query 5 · Zustand 5 · Zod 4

**Rôle** : l'application utilisée par 3 profils sur le même binaire :
- **Clients** : navigation marketplace, panier, commande, paiement, suivi.
- **Vendeurs** (restaurateurs / commerçants) : gestion des produits, commandes, stock, wallet.
- **Livreurs** : missions, statut de livraison, gains.

### Structure clé
| Dossier | Contenu |
|---------|---------|
| `app/` | Routes expo-router organisées en espaces `(tabs)`, `vendor/`, `courier/` |
| `components/` | Composants UI réutilisables (cartes, wizards, bannières) |
| `lib/` | ~70 modules : `api.ts`, `auth.ts`, `cart-api.ts`, `pawapay.ts`, `pricing.ts`, `vendor-*`... |
| `contexts/` | 4 contextes : cart, courier, vendor, theme |
| `hooks/` | realtime, network status, biométrie, validations, debounce... |
| `constants/` | palette, layout, quartiers Brazzaville, styles par écran |
| `__tests__/` | Tests Jest + Testing Library RN |

**Détail** : [mobile/structure.md](../mobile/structure.md), [mobile/routing.md](../mobile/routing.md).

---

## 2. `golivra-backendcd/` — Backend API

> **Stack** : Node 20+ · Express 5 · Supabase JS · bcryptjs · Twilio · PawaPay

**Rôle** : le cerveau de la plateforme. Détient toute la logique métier, les secrets, l'authentification, les paiements et l'observabilité.

### Structure clé
| Dossier | Contenu |
|---------|---------|
| `server.js` | Entrée : config Express, middlewares globaux, montage des routes |
| `routes/` | 23 routers Express (`auth.routes.js`, `order.routes.js`...) |
| `controllers/` | 24 contrôleurs (couche HTTP) |
| `services/` | 30 services (couche métier) |
| `middlewares/` | `auth`, `role`, `logistics`, `request-context` |
| `payments/` | Module paiements DDD-lite (escrow, PawaPay, webhooks, jobs) |
| `lib/` | `validators.js`, `content-policy.js` |
| `utils/` | `token.js`, `http.js`, `images.js`, `phone.js`, `logger.js`, `supabase-errors.js`... |
| `config/db.js` | Fournit le client Supabase serveur |
| `sql/` | 30 fichiers d'amendments de schéma |
| `migrations/` | Migrations incrémentales (003 → 006) |
| `scripts/` | `seed-admin.js`, `check-env.js` |

**Détail** : [backend/structure.md](../backend/structure.md), et tout le dossier `payments/` de cette doc.

---

## 3. `golivra-admin/` — Back-office web

> **Stack** : TanStack Router/Start · Vite · React 19 · Tailwind 4 · Radix UI (shadcn)

**Rôle** : interface d'administration et de gestion. Deux espaces distincts dans la même SPA :

| Espace | Routes | Utilisateurs |
|--------|--------|--------------|
| Admin GoLivra | `admin.*` | Administrateurs plateforme |
| Entreprise logistique | `entreprise.*` | Gestionnaires d'entreprise logistique |

### Écrans admin
`admin.commandes`, `admin.marchands`, `admin.transporteurs`, `admin.commissions`, `admin.retraits`, `admin.portefeuille`, `admin.zones`, `admin.alertes`, `admin.observabilite`, `admin.analytics`, `admin.comptes`, `admin.parametres`, `admin.transporteurs.nouveau`...

### Écrans entreprise logistique
`entreprise.livreurs`, `entreprise.operations`, `entreprise.livraisons`, `entreprise.portefeuille`, `entreprise.retards`, `entreprise.profil`, `entreprise.mot-de-passe`...

### Structure clé
| Dossier | Contenu |
|---------|---------|
| `src/routes/` | Routes TanStack (file-based) |
| `src/components/admin/` | Composants admin (DataTable, KpiCard, Sidebar...) |
| `src/components/entreprise/` | Composants entreprise logistique |
| `src/components/ui/` | shadcn/Radix primitifs (button, dialog, table...) |
| `src/lib/` | `admin-api.ts`, `logistics-api.ts`, `auth-api.ts`, `auth-session.ts` |

> ⚠️ **Statut** : le `README.md` racine mentionne que l'admin était historiquement une « coquille sans appels API ». Les fichiers `src/lib/*-api.ts` indiquent que l'intégration a depuis été ajoutée. **Vérifiez la cohérence avant de modifier.**

**Détail** : [admin/structure.md](../admin/structure.md).

---

## 4. `golivra-site-vitrine/` — Site vitrine

> **Stack** : TanStack Start · Vite · React 19 · Tailwind 4 · Radix UI

**Rôle** : site marketing **statique**, pure présentation. **Aucune logique métier, aucun appel à l'API.**

### Pages
`index` (accueil), `clients`, `commercants`, `logistique`, `partenaire`, `solution`, `conditions-generales`.

C'est le site public qui présente GoLivra aux visiteurs et oriente vers le téléchargement de l'app ou le partenariat.

---

## Comment les modules communiquent

### Contrat unique : REST + Bearer
Le mobile et l'admin consomment **exactement le même contrat API** (`/api/*`). La différence est dans les **rôles** :
- Le mobile appelle en tant que `client`, `restaurateur`, `commercant`, `livreur`.
- L'admin appelle en tant que `admin` ou `gestionnaire_logistique`.

### Authentification partagée
Même mécanisme de session opaque des deux côtés (voir [backend/authentication.md](../backend/authentication.md)). Le token est juste stocké différemment :
- Mobile : `AsyncStorage` (+ option biométrie via SecureStore).
- Admin : `localStorage`.

### Configuration de l'URL API
- Mobile : `EXPO_PUBLIC_API_BASE_URL` (build-time).
- Admin : `VITE_PUBLIC_API_BASE_URL` (build-time).
- Production : `https://golivra-api.onrender.com`.

### Ce que la vitrine ne fait pas
La vitrine ne consomme **jamais** l'API. Tout son contenu est codé en dur. Si vous voulez y afficher des données dynamiques (ex. nombre de restaurants), il faudra brancher un appel `fetch` — non implémenté aujourd'hui.

## Dépendances entre modules

| Si je modifie... | Je risque d'impacter... |
|------------------|------------------------|
| Le schéma Supabase | Le backend (services) + le mobile (Realtime) |
| Une route API / un contrat JSON | Le mobile (`lib/*-api.ts`) **et** l'admin (`src/lib/*-api.ts`) |
| Une règle de rôle | Les deux clients |
| Le module payments | Le backend seul (les clients voient juste les statuts) |

→ C'est pourquoi **toute modification de contrat API doit être documentée** dans [api/](../api/) et idéalement synchronisée entre les clients.

---

*Voir aussi : [overview.md](./overview.md), [deployment/overview.md](../deployment/overview.md).*
