# API Compte utilisateur

## Adresses — `/api/addresses`

### `GET /api/addresses`

Liste des adresses de l'utilisateur. **Auth requise.**

### `POST /api/addresses`

Créer une adresse. **Auth requise.**

**Corps :**
```json
{
  "libelle": "Maison",
  "type": "domicile",
  "ligne1": "Avenue de la Liberté",
  "quartier": "Mpila",
  "ville": "Brazzaville",
  "latitude": -4.269,
  "longitude": 15.271,
  "instructions": "Portail rouge",
  "point_reperes": "En face du supermarché",
  "est_principale": true
}
```

### `PATCH /api/addresses/:id`

Modifier une adresse. **Auth requise.**

### `DELETE /api/addresses/:id`

Supprimer une adresse. **Auth requise.**

## Favoris — `/api/favorites`

### `GET /api/favorites`

Liste des favoris (entreprises). **Auth requise (client, admin).**

### `POST /api/favorites`

Ajouter un favori entreprise (body: `{ enterpriseId }`). **Auth requise.**

### `POST /api/favorites/toggle`

Basculer un favori entreprise. **Auth requise.**

### `POST /api/favorites/sync`

Sync favoris (multi). **Auth requise.**

### `DELETE /api/favorites/:enterpriseId`

Retirer une entreprise des favoris. **Auth requise.**

### `GET /api/favorites/products`

Liste des favoris produits. **Auth requise.**

### `POST /api/favorites/products/toggle`

Basculer un favori produit. **Auth requise.**

### `DELETE /api/favorites/products/:productId`

Retirer un produit des favoris. **Auth requise.**

## Avis — `/api/reviews`

### `GET /api/reviews/enterprise/:enterpriseId`

Avis d'un établissement. Public.

### `POST /api/reviews`

Créer un avis. **Auth requise** (client).

**Corps :**
```json
{
  "sous_commande_id": "uuid",
  "note": 4,
  "commentaire": "Très bon service"
}
```

Un seul avis par client par sous-commande.

## Notifications — `/api/notifications`

### `GET /api/notifications`

Liste des notifications de l'utilisateur. **Auth requise.**

### `PATCH /api/notifications/:id/read`

Marquer comme lue. **Auth requise.**

### `POST /api/notifications/read-all`

Tout marquer comme lu. **Auth requise.**

## Préférences — `/api/auth/preferences`

### `GET /api/auth/preferences`

Préférences utilisateur. **Auth requise.**

### `PATCH /api/auth/preferences`

Modifier les préférences. **Auth requise.**

---

*Voir aussi : [authentication.md](./authentication.md), [backend/authentication.md](../backend/authentication.md).*
