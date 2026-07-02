# API REST — Vue d'ensemble

Ce document décrit les conventions générales de l'API GoLivra. Tous les endpoints sont préfixés par `/api` (sauf healthcheck et webhooks).

## Base URL

| Environnement | URL |
|--------------|-----|
| **Production** | `https://golivra-api.onrender.com` |
| **Dev local** | `http://localhost:3000` |
| **Émulateur Android** | `http://10.0.2.2:3000` |

## Conventions

### Format des requêtes

- Content-Type : `application/json`
- Authentification : `Authorization: Bearer <token>` (pour les routes protégées)
- Headers optionnels : `X-Request-Id` (traceability), `X-Client-Source` (`mobile`, `admin`)

### Format des réponses

**Succès** : Le corps contient directement les données demandées.

**Erreur** :
```json
{
  "message": "Description de l'erreur",
  "code": "CODE_ERREUR",
  "requestId": "uuid"
}
```

Voir les codes d'erreur dans [backend/error-handling.md](../backend/error-handling.md).

### Pagination

Les endpoints de liste supportent la pagination via les paramètres query `page` et `limit` (défaut : page=1, limit=20). La réponse inclut :
```json
{
  "data": [...],
  "total": 150,
  "page": 1,
  "limit": 20
}
```

## Index des endpoints

| Domaine | Préfixe | Documentation |
|---------|---------|---------------|
| Authentification | `/api/auth` | [authentication.md](./authentication.md) |
| OTP | `/api/otp` | [authentication.md](./authentication.md) |
| Catalogue | `/api/enterprises`, `/api/products` | [catalog.md](./catalog.md) |
| Commandes | `/api/orders` | [orders.md](./orders.md) |
| Paiements | `/api/orders/:id/pay`, `/api/wallet` | [payments.md](./payments.md) |
| Livraison | `/api/delivery` | [delivery.md](./delivery.md) |
| Admin | `/api/admin` | [admin.md](./admin.md) |
| Compte | `/api/addresses`, `/api/favorites`, `/api/reviews` | [account.md](./account.md) |

## Routes spéciales

| Méthode | Chemin | Auth | Description |
|---------|--------|------|-------------|
| GET | `/health` | Non | Healthcheck du service |
| POST | `/webhooks/pawapay/*` | HMAC | Webhooks PawaPay (signés) |

---

*Voir aussi : [backend/request-cycle.md](../backend/request-cycle.md), [backend/error-handling.md](../backend/error-handling.md).*
