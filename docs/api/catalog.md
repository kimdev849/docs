# API Catalogue

## Entreprises — `/api/enterprises`

### `GET /api/enterprises`

Liste publique des établissements avec filtres.

**Paramètres query :**
| Paramètre | Type | Description |
|-----------|------|-------------|
| `type` | string | `restaurant` ou `boutique` |
| `categorie_id` | UUID | Filtre par catégorie |
| `quartier` | string | Filtre par quartier |
| `ouvert` | boolean | Uniquement les établissements ouverts |
| `lat`, `lng` | float | Filtre par proximité |
| `page`, `limit` | int | Pagination |

### `GET /api/enterprises/mine`

Liste des établissements de l'utilisateur connecté. **Auth requise** (rôle vendeur).

### `GET /api/enterprises/:enterpriseId`

Détail public d'un établissement. Avec `optionalAuth`, personnalisé si connecté.

### `POST /api/enterprises`

Création d'un établissement. **Auth requise** (rôle vendeur).

## Produits — `/api/products`

### `GET /api/products/enterprise/:enterpriseId`

Catalogue des produits d'un établissement.

**Paramètres query :**
| Paramètre | Type | Description |
|-----------|------|-------------|
| `categorie_id` | UUID | Filtre par catégorie |
| `disponible` | boolean | Uniquement les produits disponibles |
| `vedette` | boolean | Uniquement les produits en vedette |
| `q` | string | Recherche textuelle |

### `POST /api/products/enterprise/:enterpriseId`

Création d'un produit. **Auth requise** (vendeur, admin).

### `PATCH /api/products/:productId`

Modification d'un produit. **Auth requise** (propriétaire ou admin).

### `DELETE /api/products/:productId`

Suppression d'un produit. **Auth requise** (propriétaire ou admin).

## Catégories

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/products/categories/restaurants` | Catégories de restaurants |
| GET | `/api/products/categories/boutiques` | Catégories de boutiques |

---

*Voir aussi : [backend/authorization.md](../backend/authorization.md).*
