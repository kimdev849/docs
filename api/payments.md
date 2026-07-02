# API Paiements

## Paiement de commande

Le paiement est initié via `POST /api/orders/:orderId/pay` (voir [orders.md](./orders.md)).

## Portefeuille — `/api/wallet`

### `GET /api/wallet/me`

Solde et informations du portefeuille de l'utilisateur connecté. **Auth requise** (tous rôles).

**Réponse :**
```json
{
  "solde": 25000,
  "devise": "FCFA"
}
```

### `GET /api/wallet/info-retrait`

Informations sur le retrait (minimum, frais). **Auth requise.**

### `POST /api/wallet/retraits`

Demande de retrait (pour marchands, livreurs, gestionnaires). **Auth requise.**

**Corps :**
```json
{
  "montant": 15000,
  "telephone": "+242XXXXXXXXX"
}
```

**Réponse :** `{ "statut": "en_attente", "id": "uuid" }`

## Portefeuille (admin) — `/api/wallet/admin`

### `GET /api/wallet/admin/plateforme`

Portefeuille de la plateforme. **Auth requise** (admin).

### `GET /api/wallet/admin/retraits`

Liste des retraits. **Auth requise** (admin).

### `PATCH /api/wallet/admin/retraits/:retraitId`

Traiter un retrait. **Auth requise** (admin).

## Escrow (séquestre)

Les opérations d'escrow sont automatiques (pas d'endpoint direct). Voir [payments/escrow-flow.md](../payments/escrow-flow.md).

## Administration des paiements

Voir [admin.md](./admin.md) pour :
- Paiements des retraits
- Dashboard financier
- Commissions

---

*Voir aussi : [payments/overview.md](../payments/overview.md), [orders.md](./orders.md).*
