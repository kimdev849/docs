# Autorisation et rôles (backend)

Ce document décrit le système de rôles de GoLivra et comment l'autorisation est appliquée sur les routes.

## Les 6 rôles

Les rôles sont définis par le type ENUM `role_nom` et stockés dans la table `roles` :

| Rôle | Qui | Périmètre |
|------|-----|-----------|
| `client` | Utilisateur final | Commander, payer, évaluer, gérer favoris/adresses/panier |
| `restaurateur` | Propriétaire de restaurant | Gérer son restaurant + ses plats, recevoir commandes |
| `commercant` | Propriétaire de boutique | Gérer sa boutique + ses articles, stock, commandes |
| `livreur` | Agent de livraison | Accepter missions, collecter, livrer, percevoir gains |
| `gestionnaire_logistique` | Gestionnaire entreprise logistique | Gérer sa flotte, ses zones, ses opérations |
| `admin` | Administrateur GoLivra | Tout : modération, finances, observabilité, config |

> Historique : le rôle générique `vendeur` existait en v2 du schéma. Il a été **supprimé** et remplacé par `restaurateur` + `commercant` (cf. en-tête du `golivra-postgresql-schema-v3.sql`).

## Comment l'autorisation est appliquée

L'autorisation est **toujours** une chaîne de 2 middlewares sur chaque route protégée :

```js
const { authMiddleware } = require('../middlewares/auth.middleware');
const { requireRoles } = require('../middlewares/role.middleware');

router.post('/', authMiddleware, requireRoles(['client', 'admin']), createOrder);
//                 ^^^^^^^^^^^^^^^^  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
//                 (1) Authentifie    (2) Autorise selon le rôle
```

### Étape 1 : `authMiddleware`
Vérifie le Bearer token, charge la session et l'utilisateur, et remplit :
```js
req.auth = { sessionId, userId, telephone, role };
// role = nom du rôle (ex. 'client', 'admin')
```
Si échec → **401 NON_AUTORISE**.

### Étape 2 : `requireRoles([...])`
```js
function requireRoles(allowedRoles) {
  return function roleMiddleware(req, res, next) {
    const currentRole = req.auth && req.auth.role;
    if (!currentRole || !allowedRoles.includes(currentRole)) {
      return res.status(403).json({ message: 'Permissions insuffisantes' });
    }
    return next();
  };
}
```
Si le rôle n'est pas dans la liste → **403 INTERDIT**.

## Conventions réutilisables

Pour éviter de répéter la chaîne `authMiddleware + requireRoles([...])`, chaque routeur définit des alias :

```js
// pattern qu'on retrouve dans tous les *.routes.js
const clientOnly = [authMiddleware, requireRoles(['client', 'admin'])];
const adminOnly = [authMiddleware, requireRoles(['admin'])];
const MERCHANT_ROLES = ['restaurateur', 'commercant', 'admin'];
```

Exemple d'usage :
```js
router.get('/', ...clientOnly, getMine);          // client + admin
router.get('/admin/plateforme', authMiddleware, requireRoles(['admin']), ...);
```

## Qui peut appeler quoi (matrice)

| Domaine | Endpoints clés | Rôles autorisés |
|---------|----------------|-----------------|
| **Commandes (création/paiement)** | `POST /api/orders`, `POST /api/orders/:id/pay` | client, admin |
| **Commandes (statut marchand)** | `PATCH /api/orders/:id/status` | restaurateur, commercant, admin |
| **Commandes (lecture marchand)** | `GET /api/orders/vendor/mine` | restaurateur, commercant, admin |
| **Produits** | `POST /api/products/enterprise/:id` | restaurateur, commercant, admin |
| **Panier** | `GET/PUT/DELETE /api/cart` | client (+ admin) |
| **Favoris** | `/api/favorites` | client (+ admin) |
| **Adresses** | `/api/addresses` | tous (auth requis) |
| **Notifications** | `/api/notifications` | tous (auth requis) |
| **Wallet (le sien)** | `GET /api/wallet/me`, retraits | restaurateur, commercant, livreur, gestionnaire_logistique, admin |
| **Livraison (côté livreur)** | `/api/delivery/courier/*` | livreur, admin |
| **Logistique (entreprise)** | `/api/logistics/*` | gestionnaire_logistique, admin |
| **Admin** | `/api/admin/*` | admin uniquement |
| **Observabilité admin** | `/api/admin/observability/*` | admin uniquement |
| **Settings admin** | `PATCH /api/settings/admin` | admin uniquement |
| **Zones admin** | `PATCH /api/zones/admin` | admin uniquement |

## Le middleware logistique

Les routes `/api/logistics/*` ont un middleware spécifique `logistics.middleware.js` qui vérifie non seulement le rôle `gestionnaire_logistique`, mais aussi que l'utilisateur est bien **liée à une entreprise logistique active** (`...gestionnaireActive`). Cela évite qu'un gestionnaire suspendu puisse agir.

```js
const gestionnaireBase = [authMiddleware, requireRoles(['gestionnaire_logistique', 'admin'])];
const gestionnaireActive = [...gestionnaireBase, requireActiveLogisticsCompany];
```

## Validation de propriété (au-delà du rôle)

Le rôle seul ne suffit pas. Un `restaurateur` ne doit modifier que **ses** restaurants. Cette vérification de **propriété** est faite dans les **services** (pas dans les middlewares), car elle dépend du métier :

```js
// dans un service
async function updateRestaurant(db, userId, restaurantId, data) {
  const { data: resto } = await db.from('restaurants')
    .select('proprietaire_id').eq('id', restaurantId).maybeSingle();
  if (!resto || resto.proprietaire_id !== userId) {
    throw createHttpError(403, 'Ce commerce ne vous appartient pas.');
  }
  // ...
}
```

> **Règle** : `requireRoles` gère le *« quel type d'utilisateur ? »*. Le service gère le *« est-ce bien le tien ? »*.

## Auth optionnelle (ressources publiques)

Certaines routes sont publiques mais s'enrichissent si l'utilisateur est connecté :
```js
router.get('/feed', optionalAuthMiddleware, listProductFeed);
router.get('/:enterpriseId', optionalAuthMiddleware, getEnterpriseById);
```
- Pas de Bearer → `req.auth = null` → réponse publique.
- Bearer valide → `req.auth` rempli → réponse personnalisée (favoris, prix selon profil...).

## Routes 100 % publiques

| Route | Rôle |
|-------|------|
| `GET /health` | healthcheck |
| `GET /api/settings/public` | paramètres publics (frais livraison...) |
| `GET /api/zones/public` | zones publiques |
| `POST /webhooks/pawapay/*` | webhooks PawaPay (signés HMAC, pas Bearer) |

## Statut d'approbation (validation admin)

Pour les `restaurateur` / `commercant`, le rôle ne suffit pas : le compte doit aussi être **approuvé** par un admin.

| Champ | Table | Rôle |
|-------|-------|------|
| `utilisateurs.est_approuve` | utilisateurs | Le compte vendeur est validé |
| `restaurants.statut` / `boutiques.statut` | établissements | L'établissement est `active` (vs `en_attente`) |
| `livreurs.est_approuve` | livreurs | Le livreur est validé |

Cela implique une **double barrière** : un restaurateur peut avoir le bon rôle mais être `est_approuve = false` → il ne peut pas encore vendre. La logique est gérée dans les services (et par le paramètre système `validation_manuelle_obligatoire`).

> En dev/pré-prod, `ENTERPRISE_AUTO_APPROVE=1` outrepasse cette validation (`auto_approve_etablissements`).

## Comment ajouter un nouveau rôle

Si un nouveau rôle est nécessaire (rare) :
1. Ajouter la valeur au type ENUM `role_nom` (migration SQL).
2. L'insérer dans `roles` (et dans la fonction `ensure_base_roles()`).
3. L'ajouter aux `requireRoles([...])` concernés.
4. Mettre à jour cette doc + [api/overview.md](../api/overview.md).

---

*Voir aussi : [authentication.md](./authentication.md), [security/trust-boundaries.md](../security/trust-boundaries.md), [database/enums.md](../database/enums.md).*
