# API Commandes

## Panier — `/api/cart`

### `GET /api/cart`

Panier de l'utilisateur connecté. **Auth requise.**

### `PUT /api/cart`

Ajout/modification d'articles dans le panier. **Auth requise.**

### `DELETE /api/cart`

Vider le panier. **Auth requise.**

## Commandes — `/api/orders`

### `POST /api/orders`

Création d'une commande depuis le panier. **Auth requise** (client, admin).

Le panier est automatiquement éclaté en **sous-commandes** par établissement.

**Corps :**
```json
{
  "adresse_livraison_id": "uuid",
  "methode_paiement": "mobile_money",
  "code_promo": "PROMO10" (optionnel),
  "instructions": "Sonner 2 fois" (optionnel)
}
```

**Réponse (201) :**
```json
{
  "id": "uuid",
  "numero": "CMD-XXXXXXXX",
  "statut": "en_attente",
  "sous_total": 10000,
  "frais_livraison_total": 1500,
  "total": 11500,
  "sous_commandes": [...]
}
```

### `GET /api/orders`

Liste des commandes de l'utilisateur. **Auth requise.**

### `GET /api/orders/:orderId`

Détail d'une commande. **Auth requise** (propriétaire ou admin).

### `PATCH /api/orders/:orderId/status`

Mise à jour du statut. **Auth requise** (vendeur, admin).

**Corps :**
```json
{
  "statut": "acceptee"|"en_preparation"|"prete"|"livree"|"annulee"
}
```

### `POST /api/orders/:orderId/pay`

Initier le paiement. **Auth requise** (client, admin).

**Corps :**
```json
{
  "methode_paiement": "mobile_money"
}
```

**Réponse :**
```json
{
  "statut": "en_attente",
  "depositId": "pawapay-deposit-id"
}
```

## Vue vendeur

### `GET /api/orders/vendor/mine`

Commandes destinées aux établissements du vendeur. **Auth requise** (vendeur).

## Vue livreur

### `GET /api/delivery/orders/available`

Commandes disponibles pour livraison. **Auth requise** (livreur).

---

*Voir aussi : [payments.md](./payments.md), [delivery.md](./delivery.md), [backend/authorization.md](../backend/authorization.md).*
