# Cycle d'une requête dans le backend (détail)

Complément de [architecture/request-lifecycle.md](../architecture/request-lifecycle.md). Ce document montre le **code réel** du pipeline.

## Entrée : `server.js`

### Middleware globaux (dans l'ordre)
```js
// 1. Sécurité headers
app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' }, contentSecurityPolicy: false }));

// 2. CORS dynamique
app.use(cors(corsOptions));  // autorise localhost + *.onrender.com + CORS_ORIGINS

// 3. Body parsing (15 MB)
app.use(express.json({ limit: '15mb' }));
app.use(express.urlencoded({ limit: '15mb', extended: true }));

// 4. Contexte requête (requestId, IP, timing)
app.use(requestContextMiddleware);
```

### Routes exemptées de rate limiting
```js
app.get('/health', ...);                          // healthcheck (toujours OK)
app.use('/webhooks/pawapay', ...);                // webhooks (signés HMAC)
```

### Rate limiting (prod uniquement)
```js
if (!isDev) {
  app.use(generalLimiter);   // 1000/15min/IP
}
app.use('/api/otp', otpLimiter, otpRoutes);   // 50/15min/IP pour OTP
```

### Montage des routers
```js
app.use('/api/auth', authRoutes);
app.use('/api/orders', orderRoutes);
// ... 23 routers au total
```

### Middleware d'erreur (toujours en dernier)
```js
app.use((err, req, res, _next) => {
  // normalizeSupabaseError → res.status(code).json({ message, code, requestId })
  // + recordIncidentAsync pour observabilité
});
```

## Détail d'une route typique

Prenons `POST /api/orders/:orderId/pay` (paiement d'une commande) :

### Déclaration dans `routes/order.routes.js`
```js
router.post('/:orderId/pay',
  authMiddleware,                          // 1. Vérifie session
  requireRoles(['client', 'admin']),       // 2. Vérifie rôle
  payOrder                                 // 3. Contrôleur
);
```

### Le contrôleur `order.controller.js`
```js
async function payOrder(req, res, next) {
  try {
    const db = getDb();
    const orderId = req.params.orderId;
    const userId = req.auth.userId;
    const payload = req.body;
    const result = await paymentService.initiate(db, orderId, userId, payload);
    return res.json(result);
  } catch (err) {
    return next(err);
  }
}
```

### Le service `payments/services/payment.service.js`
```js
async function initiate(db, commandeId, clientId, payload) {
  // 1. Vérifie que la commande appartient au client
  await assertOrderOwnedByClient(db, commandeId, clientId);
  // 2. Récupère la commande
  const commande = await findCommande(db, commandeId);
  // 3. Vérifie le mode paiement (test vs PawaPay)
  if (isTestPaymentMode()) {
    // Simulation : valide immédiatement
    await markTestPayment(db, commande, payload);
    await escrowService.hold(db, commandeId, paiementId);
    return { status: 'valide', simulated: true };
  }
  // 4. Paiement réel PawaPay
  const deposit = await pawapayService.createDeposit({...});
  await updatePaiement(db, paiementId, { reference_externe: deposit.id });
  return { status: 'en_attente', depositId: deposit.id };
}
```

## `requestContextMiddleware`
Ce middleware (défini dans `middlewares/request-context.middleware.js`) enrichit chaque requête avec :
- `req.requestId` : identifiant unique pour corrélation.
- Méta-données d'IP, user-agent, timing.

Il est **monté avant** les routes mais **après** les parsers, donc disponible partout.

## Ordre des middlewares — pourquoi ça compte

```mermaid
flowchart TD
    A["1. Helmet"] --> B["2. CORS"]
    B --> C["3. Body parser"]
    C --> D["4. requestContext"]
    D --> E["5. Rate limiter"]
    E --> F["6. Router (ex: /api/orders)"]
    F --> G["7. authMiddleware"]
    G --> H["8. requireRoles"]
    H --> I["9. Controller"]
    I --> J["10. Service"]
    J --> K["11. Database"]
    K --> L["12. Response"]
```

Chaque étape ne dépend que de la précédente. Exemple : le rate limiter ne peut pas fonctionner avant CORS (sinon il manquerait l'IP réelle). L'auth ne peut pas fonctionner avant le body parser (sinon il ne pourrait pas lire le header Bearer dans le cas où il dépendrait du body).

## Résumé : 12 étapes pour chaque requête

| # | Couche | Fichier |
|---|-------|---------|
| 1 | Sécurité headers | `server.js` (helmet) |
| 2 | CORS | `server.js` |
| 3 | Parsing JSON | `server.js` |
| 4 | Contexte (requestId) | `request-context.middleware.js` |
| 5 | Rate limiting | `server.js` |
| 6 | Routage | `routes/*.routes.js` |
| 7 | Authentification | `auth.middleware.js` |
| 8 | Autorisation | `role.middleware.js` |
| 9 | Contrôleur HTTP | `controllers/*.controller.js` |
| 10 | Logique métier | `services/*.service.js` |
| 11 | Base de données | via `getDb()` → Supabase |
| 12 | Erreur (si besoin) | `server.js` (middleware final) |

---

*Voir aussi : [structure.md](./structure.md), [architecture/request-lifecycle.md](../architecture/request-lifecycle.md).*
