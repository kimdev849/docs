# Intégration PawaPay (Mobile Money Congo)

PawaPay est le prestataire de paiement Mobile Money utilisé par GoLivra. Il permet de collecter des paiements via **Airtel Money** et **MTN Money** au Congo.

## Qu'est-ce que PawaPay

- **API REST** de paiement mobile money pour l'Afrique.
- Modes : **deposits** (collecte), **payouts** (envoi), **refunds** (remboursement).
- Environnements : **sandbox** (test) et **live** (production).
- Webhooks signés **HMAC-SHA256**.

## Architecture d'intégration

```mermaid
flowchart LR
    Client["Client mobile"] -->|"POST /orders/:id/pay"| API[Backend]
    API -->|"POST /deposits"| PP[PawaPay API]
    PP -->|"USSD/push notification"| Operateur["Opérateur mobile\nAirtel/MTN"]
    Operateur -->|"confirmation"| PP
    PP -->|"Webhook COMPLETED"| API
    API -->|"escrow.hold()"| DB[(Portefeuilles)]
```

## Client HTTP (`pawapay.service.js`)

Le service encapsule tous les appels à l'API PawaPay :

| Méthode | Endpoint PawaPay | Description |
|---------|----------------|-------------|
| `createDeposit(data)` | `POST /deposits` | Initie un paiement client |
| `createPayout(data)` | `POST /payouts` | Envoie un retrait |
| `createRefund(data)` | `POST /refunds` | Rembourse |
| `getDepositStatus(id)` | `GET /deposits/:id` | Vérifie le statut |
| `getPayoutStatus(id)` | `GET /payouts/:id` | Vérifie le statut |

### Configuration
```js
const API_BASE = process.env.PAWAPAY_API_BASE;  // https://api.sandbox.pawapay.io
const API_KEY = process.env.PAWAPAY_API_KEY;    // Clé API Bearer
```

Les headers de chaque requête :
```
Authorization: Bearer <PAWAPAY_API_KEY>
Content-Type: application/json
X-Api-Key: <PAWAPAY_API_KEY>
```

## Flow Deposit (paiement client)

```
1. Client appuie "Payer" → POST /api/orders/:id/pay
2. payment.service.initiate() → PawaPay POST /deposits
3. PawaPay renvoie un depositId
4. Le client reçoit une notification USSD/push de son opérateur
5. Client valide sur son téléphone
6. PawaPay envoie un webhook POST /webhooks/pawapay/deposits
7. Backend vérifie la signature HMAC
8. Si COMPLETED → paiement validé + escrow.hold()
9. Si FAILED → paiement échoué
```

## Flow Payout (retrait marchand/livreur)

```
1. Marchand demande retrait → POST /api/wallet/retraits
2. withdrawal.service.createRequest() → crée un retrait en attente
3. payout.job (toutes les 30s) → soumet le retrait à PawaPay POST /payouts
4. PawaPay webhook POST /webhooks/pawapay/payouts
5. Si COMPLETED → retrait marqué réussi
```

## Flow Refund (remboursement client)

```
1. escrow.refund({ payoutClient: true })
2. → PawaPay POST /refunds
3. PawaPay webhook POST /webhooks/pawapay/refunds
4. Si COMPLETED → remboursement confirmé
```

## Sandbox vs Live

| Paramètre | Sandbox | Live |
|-----------|---------|------|
| `PAWAPAY_API_BASE` | `https://api.sandbox.pawapay.io` | URL live PawaPay |
| `PAWAPAY_API_KEY` | Clé sandbox | Clé production |
| `PAYMENT_MODE` | `test` | `live` |

### Mode sandbox interne
Si `PAWAPAY_API_KEY` est vide (ou `PAYMENT_MODE=test`) : `pawapay-sandbox.service.js` simule les appels PawaPay en local. Le paiement est validé immédiatement sans appeler PawaPay. Utile pour le dev et la démo.

## Variables d'environnement

| Variable | Requise | Description |
|----------|---------|-------------|
| `PAWAPAY_API_KEY` | Non (sandbox si vide) | Clé API PawaPay |
| `PAWAPAY_API_BASE` | Non | URL base (défaut: sandbox) |
| `PAWAPAY_WEBHOOK_SECRET` | Non | Secret HMAC (pas de vérification si vide) |
| `PAYMENT_MODE` | Non | `test` ou `live` |

---

*Voir aussi : [overview.md](./overview.md), [webhooks.md](./webhooks.md), [escrow-flow.md](./escrow-flow.md), [withdrawals.md](./withdrawals.md).*
