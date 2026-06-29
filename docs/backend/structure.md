# Structure du code backend

Ce document explique l'organisation du code dans `golivra-backendcd/` et pourquoi elle est ainsi.

## Arborescence

```
golivra-backendcd/
├── server.js              ← Entrée : Express, middlewares globaux, montage routes
├── config/
│   └── db.js              ← Fournit le client Supabase serveur (getDb())
├── routes/                ← Définitions des routes Express (23 fichiers)
│   ├── auth.routes.js
│   ├── order.routes.js
│   └── ...
├── controllers/           ← Couche HTTP (24 fichiers)
│   ├── auth.controller.js
│   ├── order.controller.js
│   └── ...
├── services/              ← Couche métier (30 fichiers)
│   ├── order.service.js
│   ├── session.service.js
│   └── ...
├── middlewares/           ← Auth, rôles, contexte requête, logistique
│   ├── auth.middleware.js
│   ├── role.middleware.js
│   ├── request-context.middleware.js
│   └── logistics.middleware.js
├── payments/              ← Module paiements (DDD-lite, voir plus bas)
├── lib/
│   ├── validators.js      ← Validations réutilisables
│   └── content-policy.js  ← Modération de contenu
├── utils/                 ← Fonctions utilitaires pures
│   ├── token.js           ← Génération/hash jeton de session
│   ├── http.js            ← createHttpError, helpers HTTP
│   ├── images.js
│   ├── phone.js
│   ├── logger.js
│   ├── supabase-errors.js ← Normalisation erreurs Supabase
│   └── ...
├── migrations/            ← Migrations incrémentales versionnées (003-006)
├── sql/                   ← Amendments SQL à appliquer manuellement (30 fichiers)
├── scripts/
│   ├── seed-admin.js      ← Crée un admin de départ
│   └── check-env.js       ← Vérifie les variables d'env requises
├── schema.sql             ← Schéma de référence (legacy)
└── render.yaml            ← Blueprint de déploiement Render
```

## La séparation en couches

GoLivra respecte strictement la séparation des responsabilités en **4 couches** :

```mermaid
flowchart TD
    HTTP["🟦 routes/*.routes.js<br/>Déclare endpoint + middlewares + contrôleur"]
    CTRL["🟩 controllers/*.controller.js<br/>Extrait req, valide entrées, appelle service, forme réponse"]
    SVC["🟨 services/*.service.js<br/>Logique métier pure (pas de req/res)"]
    DB["🟥 Base de données Supabase<br/>via getDb() / repositories"]
    EXT["🟪 Externes: Twilio, PawaPay, Expo Push"]

    HTTP --> CTRL --> SVC --> DB
    SVC --> EXT
```

### Règles strictes

| Couche | A le droit de... | N'a PAS le droit de... |
|--------|------------------|------------------------|
| **Route** | Déclarer un endpoint, enchaîner middlewares | Contenir de la logique métier |
| **Controller** | Lire `req.body/params/query`, appeler un service, renvoyer `res.json()` | Toucher directement la base, connaître des règles métier |
| **Service** | Manipuler la base via `getDb()`, appeler d'autres services | Lire `req`/`res`, importer Express |
| **Middleware** | Vérifier auth/rôle, court-circuiter (401/403) | Exécuter la logique métier de la route |

Pourquoi cette discipline ? Voir [controllers-vs-services.md](./controllers-vs-services.md).

## Pourquoi cette structure

### `config/db.js` centralise la connexion
```js
const { getSupabaseClient } = require('../services/supabase.service');
function getDb() { return getSupabaseClient(); }
```
Un seul point d'entrée vers la base → facile à mocker en test, impossible d'utiliser la mauvaise clé.

### `utils/` pour les fonctions pures
Tout ce qui est **pur** (pas d'effet de bord, pas de DB) va dans `utils/`. Exemple : `utils/token.js` génère et hashe les jetons de session avec `crypto`. Cela permet de les tester unitairement sans infrastructure.

### `services/supabase.service.js` pour le client
Centralise l'initialisation du client Supabase avec la clé secrète serveur (`SUPABASE_SECRET_KEY` ou `SUPABASE_SERVICE_KEY`). C'est le **seul** endroit qui manipule la clé secrète.

### `lib/` vs `utils/`
- `utils/` = utilitaires très génériques (token, dates, formatage).
- `lib/` = utilitaires plus métier (validations de panier, politique de contenu).

## Le module `payments/` (architecture plus fine)

Le module paiements mérite une structure **plus découplée** que le reste, car il manipule de l'argent et nécessite une rigueur comptable. Il suit un découpage DDD-lite :

```
payments/
├── entities/         ← Mappers DB → objets JS typés
├── repositories/     ← Accès SQL Supabase (lecture/écriture brute)
├── services/         ← Logique métier (escrow, commission, wallet...)
├── webhooks/         ← Handlers des webhooks PawaPay
├── controllers/      ← Contrôleurs HTTP
├── routes/           ← Définitions de routes
├── jobs/             ← Tâches automatiques (payout, escrow-release)
└── dto/              ← Validation/normalisation des payloads HTTP + webhooks
```

La différence avec le reste du backend : ici, les services ne touchent pas la base directement, ils passent par des **repositories** dédiés (`payment.repository`, `escrow.repository`, `wallet.repository`...). Cela isole complètement le SQL et facilite la réutilisation.

**Détail complet** : [payments/overview.md](../payments/overview.md).

## Convention de nommage des fichiers

| Suffixe | Rôle |
|---------|------|
| `*.routes.js` | Déclaration de router Express |
| `*.controller.js` | Couche HTTP |
| `*.service.js` | Couche métier |
| `*.middleware.js` | Middleware Express |
| `*.repository.js` | Accès DB (module payments) |
| `*.entity.js` | Mapper objets (module payments) |
| `*.dto.js` | Validation payload (module payments) |
| `*.job.js` | Tâche planifiée (module payments) |

Un domaine métier = un ensemble cohérent : `order.routes.js` + `order.controller.js` + `order.service.js`. **Si vous ajoutez un nouveau domaine, créez les 3 fichiers**.

## CommonJS

Le backend utilise `type: "commonjs"` (voir `package.json`). Toutes les imports/exports se font avec `require()` / `module.exports`. Pas d'ESM.

## Entry point : `server.js`

`server.js` ne contient **aucune logique métier**. Son rôle :
1. Charger `dotenv`.
2. Configurer Express (Helmet, CORS, body parser).
3. Monter les 23 routers sous `/api/*`.
4. Monter les webhooks sous `/webhooks/*`.
5. Définir le middleware d'erreur central.
6. Au démarrage : `ensureBaseRoles()` + `ensureBaseCategories()` (idempotent), lancer les schedulers (observabilité + paiements).
7. `app.listen(PORT)`.

Voir le décorticage ligne par ligne dans [request-cycle.md](./request-cycle.md).

## Pourquoi pas TypeScript ?

Le backend est en **JavaScript pur** (CommonJS). C'est un choix historique. Le typage est assuré par :
- Les **JSDoc** dans les services critiques (ex. `commission.service.js` définit `CommissionInput` et `CommissionBreakdown`).
- Des **validateurs** explicites à l'entrée (`lib/validators.js`, validations dans les controllers).

Si une migration vers TypeScript est envisagée, elle devra être progressive (autoriser TS fichier par fichier). Voir [decisions/](../decisions/) pour enregistrer la décision.

---

*Voir aussi : [request-cycle.md](./request-cycle.md), [controllers-vs-services.md](./controllers-vs-services.md), [authentication.md](./authentication.md).*
