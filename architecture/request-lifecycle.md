# Cycle de vie d'une requête HTTP

Ce document décrit le chemin exact que parcourt une requête dans le backend GoLivra, depuis le réseau jusqu'à la réponse. Comprendre ce cycle est indispensable pour développer sur le backend.

## Le pipeline en une image

```mermaid
flowchart TB
    Client["📱 Client (Bearer token)"]
    TLS["🔒 TLS / HTTPS"]
    Helmet["Helmet (sécurité headers)"]
    CORS["CORS (origines autorisées)"]
    BodyP["Body parser JSON (15 MB)"]
    RC["requestContextMiddleware<br/>(requestId, IP, timing)"]
    Health{GET /health?}
    RateLimit["Rate limiter (prod)"]
    Router["Router /api/..."]
    Auth["authMiddleware<br/>(vérifie session)"]
    Role["requireRoles([...])<br/>(vérifie rôle)"]
    Ctrl["Controller"]
    Svc["Service"]
    DB[(Supabase / PostgreSQL)]
    ErrH["Gestionnaire d'erreurs central"]
    Resp["Réponse JSON<br/>{ message, code, requestId }"]

    Client --> TLS --> Helmet --> CORS --> BodyP --> RC
    RC --> Health
    Health -->|oui| Resp
    Health -->|non| RateLimit --> Router --> Auth --> Role --> Ctrl --> Svc --> DB
    Svc -.->|"erreur"| ErrH
    Auth -.->|"401"| ErrH
    Role -.->|"403"| ErrH
    ErrH --> Resp
    DB --> Resp
```

## Étape par étape

### 1. Réception et sécurité de base
Déclarés dans `golivra-backendcd/server.js` :

| Étape | Code | Rôle |
|-------|------|------|
| Trust proxy | `app.set('trust proxy', 1)` (prod) | Récupérer la vraie IP derrière Render |
| Helmet | `helmet(...)` | Headers de sécurité (CSP désactivé pour les apps) |
| CORS | `cors(corsOptions)` | Autorise localhost, `*.onrender.com`, et `CORS_ORIGINS` |
| Body parser | `express.json({ limit: '15mb' })` | Parsing JSON + limite anti-surcharge |
| Contexte requête | `requestContextMiddleware` | Génère `req.requestId`, capture IP/user-agent |

### 2. Cas particuliers (avant rate limiting)
```js
app.get('/health', ...);                        // healthcheck, toujours OK
app.use('/webhooks/pawapay', ...);              // webhooks PawaPay (signés)
```
Ces routes **contournent** le rate limiter global (les webhooks viennent de PawaPay, pas d'un client).

### 3. Rate limiting (production uniquement)
En dev : **désactivé**. En prod :
- Global : `1000 req / 15 min / IP` (via `RATE_LIMIT_MAX`)
- OTP : `50 req / 15 min / IP` (via `RATE_LIMIT_OTP_MAX`)
- Skip : `/health` et `/webhooks/*`

### 4. Routage vers le bon contrôleur
Chaque domaine a son router sous `/api/*` :
```js
app.use('/api/auth', authRoutes);
app.use('/api/orders', orderRoutes);
// ... 23 routeurs au total
```

### 5. Authentification (`auth.middleware.js`)
Pour les routes protégées :
1. Lit l'en-tête `Authorization: Bearer <token>`.
2. Hash le token (`hashSessionToken` = SHA-256).
3. Cherche la `sessions` correspondante (non révoquée, non expirée).
4. Charge l'`utilisateurs` + son `role`.
5. Remplit `req.auth = { sessionId, userId, telephone, role }`.

Si échec → **401**. Pour les routes « publiques mais personnalisables », `optionalAuthMiddleware` fait pareil mais ne renvoie jamais 401 (`req.auth = null` à la place).

### 6. Autorisation (`role.middleware.js`)
```js
router.post('/', authMiddleware, requireRoles(['client', 'admin']), createOrder);
```
`requireRoles([...])` compare `req.auth.role` aux rôles autorisés. Si absent → **403**.

Il existe aussi des middlewares composés réutilisables :
```js
const clientOnly = [authMiddleware, requireRoles(['client', 'admin'])];
const adminOnly = [authMiddleware, requireRoles(['admin'])];
```

### 7. Le contrôleur
Responsabilités **uniquement HTTP** :
- Extraire et valider les entrées (`req.body`, `req.params`, `req.query`).
- Appeler le(s) service(s).
- Former la réponse JSON + le bon code HTTP.

```js
// exemple schématique
async function createOrder(req, res, next) {
  try {
    const commande = await orderService.create(req.db, req.auth.userId, req.body);
    res.status(201).json(commande);          // ← succès
  } catch (err) {
    next(err);                                // ← toute erreur part au gestionnaire central
  }
}
```

### 8. Le service
Responsabilités **uniquement métier** : ne connaît ni `req` ni `res`. Manipule la base via `getDb()` (client Supabase) et d'autres services.

```js
async function create(db, clientId, payload) {
  // validations métier, calculs, appels DB, orchestration
  // lève des erreurs HTTP via createHttpError(400, '...')
}
```

### 9. Base de données
Les services utilisent le client Supabase serveur (`@supabase/supabase-js` avec la clé secrète). Aucun SQL brut n'est écrit à la main dans les services : on passe par l'API fluide `.from('table').select()/.insert()/.update()/.delete()` et les `.rpc()` pour les fonctions PostgreSQL.

> Le module `payments/` utilise un découpage plus fin : `services → repositories → db`, où les repositories encapsulent le SQL.

### 10. Réponse de succès
Format libre côté contrôleur, mais typiquement l'entité créée/mise à jour avec le bon statut (200, 201, 204).

### 11. Gestion d'erreur (si une erreur est levée)
Le middleware final dans `server.js` normalise **toutes** les erreurs :

```mermaid
flowchart LR
    Err[Erreur levée n'importe où] --> Norm[normalizeSupabaseError]
    Norm --> Statut{status HTTP}
    Statut -->|4xx| Code4[code type CONFLIT, NON_AUTORISE...]
    Statut -->|5xx| Code5[ERREUR_SERVEUR]
    Norm --> Resp["res.status().json({<br/>  message,<br/>  code,<br/>  requestId<br/>})"]
    Norm --> Obs["recordIncidentAsync (si 4xx/5xx)<br/>→ observabilité"]
```

Codes normalisés générés (voir [backend/error-handling.md](../backend/error-handling.md)) :
- 400 → `REQUETE_INVALIDE`
- 401 → `NON_AUTORISE`
- 403 → `INTERDIT`
- 404 → `INTROUVABLE`
- 409 → `CONFLIT`
- 429 → `RATE_LIMIT`
- 5xx → `ERREUR_SERVEUR`

De plus, toute erreur 4xx/5xx (hors 401) est **enregistrée comme incident** dans le système d'observabilité.

## Exemple concret : `POST /api/orders`

1. Client envoie `{ items, adresseLivraison, methodePaiement }` + Bearer.
2. `authMiddleware` valide la session → `req.auth.userId`.
3. `requireRoles(['client','admin'])` vérifie le rôle.
4. `order.controller.createOrder` appelle `orderService.create(db, userId, body)`.
5. Le service :
   - résout l'adresse de livraison (snapshot versionné),
   - regroupe les items par établissement,
   - construit les lignes (vérifie stock/dispo/prix),
   - calcule frais + commission,
   - insère `commandes` + N `sous_commandes` + `sous_commande_items` (transaction atomique),
   - déclenche `dispatch.service.onSousCommandeReady`.
6. Controller renvoie `201` + la commande.
7. S'il manque un champ → `createHttpError(400, ...)` → middleware → `{ message, code: 'REQUETE_INVALIDE', requestId }`.

## `req.db` ? Non — `getDb()`

À noter : les services reçoivent le client DB **en paramètre** (`db`) plutôt que via une globale, ce qui facilite les tests. Les contrôleurs l'obtiennent via `getDb()` de `config/db.js` avant de le passer aux services.

---

*Voir aussi : [backend/request-cycle.md](../backend/request-cycle.md), [backend/controllers-vs-services.md](../backend/controllers-vs-services.md).*
