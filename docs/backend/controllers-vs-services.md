# Pourquoi Controller ≠ Service

C'est l'une des règles les plus importantes du backend GoLivra. Ce document explique **pourquoi** la séparation existe et **comment** l'appliquer concrètement.

## La règle d'or

```
✅ TOUJOURS : Route → Controller → Service → Base
❌ JAMAIS  : Controller → Base directement
❌ JAMAIS  : Service → req/res
```

## Pourquoi séparer

### 1. Réutilisabilité
La même logique métier peut être appelée depuis :
- un contrôleur HTTP (`order.controller.js`),
- un job planifié (`payments/jobs/escrow-release.job.js`),
- un autre service (`dispatch.service.js` appelle `order.service`).

Si la logique vivait dans le contrôleur, elle serait **coulée au HTTP** (dépendante de `req`/`res`) et impossible à réutiliser ailleurs.

### 2. Testabilité
Un service qui ne dépend que de `db` (le client Supabase passé en paramètre) se **test en isolation** :
```js
const result = await orderService.create(mockDb, fakeUserId, fakePayload);
```
Un contrôleur demande un mock de `req`/`res`/`next` — plus lourd et plus fragile.

### 3. Séparation des préoccupations
- Le contrôleur se soucie du **transport** : formats HTTP, codes de statut, parsing, sérialisation.
- Le service se soucie des **règles** : ce qu'une commande valide, comment calculer une commission, quand créer un escrow.

Mélanger les deux crée des fonctions de 500 lignes impossibles à relire.

### 4. Stabilité du contrat métier
Le HTTP change (nouvelle route, nouvelle validation d'entrée), mais les **règles métier** (le prix d'une livraison, le cycle de l'escrow) doivent rester stables. Les isoler dans les services les protège des remaniements cosmétiques.

## Anatomie d'un contrôleur (bon exemple)

```js
// controllers/order.controller.js (schématisé)
const orderService = require('../services/order.service');
const { getDb } = require('../config/db');
const { createHttpError } = require('../utils/http');

async function createOrder(req, res, next) {
  try {
    // 1. EXTRACTION (couche HTTP)
    const userId = req.auth.userId;            // posé par authMiddleware
    const payload = req.body;

    // 2. VALIDATION D'ENTRÉE (couche HTTP — garde-fou rapide)
    if (!payload?.items?.length) {
      return next(createHttpError(400, 'Panier vide.'));
    }

    // 3. APPEL MÉTIER (délègue au service)
    const db = getDb();
    const commande = await orderService.create(db, userId, payload);

    // 4. RÉPONSE HTTP
    return res.status(201).json(commande);
  } catch (err) {
    return next(err);   // toute erreur part au gestionnaire central
  }
}
```

**Caractéristiques du contrôleur** :
- Connaît `req.auth`, `req.body`, `res`.
- Ne touche **jamais** `db.from(...)`.
- Ne calcule **aucun** prix, **aucune** commission.
- Attrape tout et passe à `next(err)`.

## Anatomie d'un service (bon exemple)

```js
// services/order.service.js (schématisé)
const { createHttpError } = require('../utils/http');
const { onSousCommandeReady } = require('./dispatch.service');

async function create(db, clientId, payload) {
  // 1. RÈGLES MÉTIER (pas de HTTP)
  const adresse = await resolveDeliveryAddress(db, clientId, payload);
  if (!adresse.snap.texte) {
    throw createHttpError(400, 'Adresse de livraison manquante.');
  }

  // 2. ACCÈS BASE via db (passé en paramètre)
  const { data: panier } = await db.from('paniers')
    .select('*, panier_items(*)')
    .eq('utilisateur_id', clientId)
    .single();

  // 3. CALCULS + ORCHESTRATION
  const segments = regrouperParEtablissement(panier.panier_items);
  const totals = calculerTotaux(segments, adresse);

  // 4. PERSISTANCE
  const { data: commande } = await db.from('commandes').insert({...}).select().single();
  await creerSousCommandes(db, commande.id, segments);

  // 5. EFFETS DE BORD (dispatch, notifications...)
  await onSousCommandeReady(db, commande.id);

  return commande;
}
```

**Caractéristiques du service** :
- Reçoit `db` en **paramètre** (pas de globale, pas d'import Express).
- Ne connaît **pas** `req`/`res`.
- Lève des erreurs via `createHttpError` (qui seront normalisées plus tard).
- Peut appeler d'autres services (`dispatch.service`, `pricing.service`...).

## Anti-patterns à proscrire

### ❌ Anti-pattern 1 : logique métier dans le contrôleur
```js
// MAUVAIS
async function payOrder(req, res) {
  const commande = await db.from('commandes').select()...;   // DB dans le contrôleur !
  const commission = commande.total * 0.05;                  // calcul dans le contrôleur !
  await pawapay.createDeposit({...});                        // externe dans le contrôleur !
  res.json({...});
}
```
**Problème** : impossible à réutiliser depuis un job de réconciliation ; impossible à tester sans moquer toute la requête HTTP.

### ❌ Anti-pattern 2 : service qui connaît le HTTP
```js
// MAUVAIS
async function create(req, res) {       // req/res dans un service !
  const userId = req.auth.userId;
  res.status(201).json(...);            // réponse HTTP dans un service !
}
```
**Problème** : le service devient inutilisable hors d'un cycle HTTP (jobs, autres services).

### ❌ Anti-pattern 3 : tout dans la route
```js
// MAUVAIS
router.post('/orders', authMiddleware, async (req, res) => {
  // 200 lignes de logique inline
});
```
**Problème** : non testable, non réutilisable, illisible.

## Comment signaler une erreur depuis le métier

Les services **ne renvoient pas** de code HTTP. Ils lèvent des erreurs via `createHttpError` :

```js
const { createHttpError } = require('../utils/http');

if (stockInsuffisant) {
  throw createHttpError(400, 'Stock insuffisant.');          // → REQUETE_INVALIDE
}
if (!estProprietaire) {
  throw createHttpError(403, 'Permissions insuffisantes.');  // → INTERDIT
}
```

Le contrôleur **ne gère pas** ces erreurs : il laisse remonter au middleware central (`next(err)`), qui normalise le tout en `{ message, code, requestId }`. Voir [error-handling.md](./error-handling.md).

## Le cas du module `payments/` (encore plus strict)

Dans `payments/`, on va encore plus loin : les services ne touchent pas la base eux-mêmes, ils passent par des **repositories** :

```
payment.controller → payment.service → payment.repository → db
```

Pourquoi ? Parce que le code financier doit être **particulièrement isolé** : on veut pouvoir auditer chaque requête SQL séparément, et éviter qu'un bug dans un service ne corrompt directement la base. Voir [payments/overview.md](../payments/overview.md).

## Résumé en une phrase

> **Le contrôleur parle HTTP au client ; le service parle règles métier à la base. Jamais l'inverse, jamais mélangé.**

---

*Voir aussi : [structure.md](./structure.md), [request-cycle.md](./request-cycle.md), [error-handling.md](./error-handling.md).*
