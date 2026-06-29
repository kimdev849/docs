# Module Paiements — Vue d'ensemble

Le module paiements est la partie la plus critique et la mieux structurée de GoLivra. Il gère les flux financiers : paiement client, escrow (séquestre), commissions, portefeuille, retraits, et l'intégration PawaPay (Mobile Money Congo).

## Architecture du module

```
payments/
├── entities/         ← Mappers DB → objets JS typés
│   ├── escrow.entity.js
│   ├── payment.entity.js
│   ├── transaction.entity.js
│   ├── wallet.entity.js
│   └── withdrawal.entity.js
├── repositories/     ← Accès SQL Supabase (lecture/écriture brute)
│   ├── escrow.repository.js
│   ├── ledger.repository.js
│   ├── payment.repository.js
│   ├── transaction.repository.js
│   ├── wallet.repository.js
│   └── withdrawal.repository.js
├── services/         ← Logique métier
│   ├── commission.service.js    ← Moteur de commission
│   ├── escrow.service.js        ← Cycle de vie escrow
│   ├── wallet.service.js        ← Portefeuille (crédit/débit/solde)
│   ├── withdrawal.service.js    ← Retraits + workflow PawaPay
│   ├── payment.service.js       ← Initiation paiement client
│   ├── ledger.service.js        ← Écriture registre comptable
│   ├── pawapay.service.js       ← Client HTTP PawaPay
│   └── pawapay-sandbox.service.js  ← Mode simulation
├── webhooks/         ← Handlers webhooks PawaPay
│   ├── pawapay-deposit.webhook.js
│   ├── pawapay-payout.webhook.js
│   └── pawapay-refund.webhook.js
├── controllers/      ← Contrôleurs HTTP
│   ├── payment.controller.js
│   ├── payout.controller.js
│   ├── admin-payout.controller.js
│   └── sandbox.controller.js
├── routes/           ← Définitions de routes
├── jobs/             ← Tâches automatiques (cron-like)
│   ├── payout.job.js           ← Soumet retraits en attente
│   ├── escrow-release.job.js   ← Libère escrow post-livraison
│   └── scheduler.js            ← Démarrage/arrêt
├── dto/              ← Validation payloads HTTP + webhooks
│   ├── payment.dto.js
│   ├── payout.dto.js
│   └── webhook.dto.js
└── README.md
```

## Pourquoi ce module est spécial

Contrairement au reste du backend, le module paiements suit un **découpage DDD-lite** plus strict :

```
controller → service → repository → db
```

Au lieu de :
```
controller → service → db  (reste du backend)
```

Pourquoi ? Parce que le code financier nécessite :
- **Isolation SQL** : chaque requête doit être auditable séparément.
- **Réutilisabilité** : les mêmes opérations sont appelées depuis le contrôleur HTTP, les webhooks et les jobs.
- **Testabilité** : on peut mocker les repositories indépendamment.
- **Idempotence** : chaque opération est idempotente via `referenceId`.

## Flux principal

```mermaid
flowchart TB
    Client["📱 Client paie\nPOST /api/orders/:id/pay"]
    Init["payment.service.initiate()"]
    PP["PawaPay /deposits"]
    WH["Webhook deposit COMPLETED"]
    Hold["escrow.service.hold()\nargent bloqué plateforme"]
    Livree{"Commande livrée ?"}
    Rel["escrow.service.release()\n→ marchand + livreur"]
    Ref["escrow.service.refund()\n→ client"]
    Ret["withdrawal.service.create()\n→ PawaPay /payouts"]

    Client --> Init --> PP
    PP --> WH --> Hold
    Hold --> Livree
    Livree -->|oui| Rel
    Livree -->|non/annulée| Ref
    Rel --> Ret
```

## Composants clés

### Commission (`commission.service.js`)
Moteur paramétrique qui calcule la répartition : marchand / livreur / plateforme. Voir [commissions.md](./commissions.md).

### Escrow (`escrow.service.js`)
Gère le cycle de vie : `hold()` → `release()` → `refund()` → `cancel()`. Voir [escrow-flow.md](./escrow-flow.md).

### Wallet (`wallet.service.js`)
Opérations portefeuille : crédit, débit, solde, ledger. Règle : solde **jamais négatif** (CHECK en base).

### PawaPay (`pawapay.service.js`)
Client HTTP qui communique avec l'API PawaPay (Mobile Money Congo). Gère deposits, payouts, refunds, status polling. Voir [pawapay.md](./pawapay.md).

### Webhooks (`webhooks/pawapay-*.webhook.js`)
Reçoivent les callbacks PawaPay (deposit, payout, refund) signés HMAC-SHA256. Voir [webhooks.md](./webhooks.md).

### Jobs (`jobs/`)
- `payout.job` (toutes les 30s) : soumet les retraits en attente + refresh statut PawaPay.
- `escrow-release.job` (toutes les 60s) : libère les escrow dont la commande est livrée.
- Démarrés par `scheduler.start()` au boot serveur.

## Modes de paiement

| Mode | Quand | Comportement |
|------|-------|-------------|
| `PAYMENT_MODE=test` | Dev/démo | Simulation : validation immédiate, montant aléatoire (si `PAYMENT_TEST_RANDOMIZE=1`) |
| `PAYMENT_MODE=live` | Production | Appels réels PawaPay + attente webhook |
| Aucune clé PawaPay | Clé vide | Bascule automatiquement en sandbox interne |

## Variables d'environnement

| Variable | Description | Défaut |
|----------|-------------|--------|
| `PAWAPAY_API_KEY` | Clé API PawaPay | — (sandbox si vide) |
| `PAWAPAY_API_BASE` | URL base PawaPay | `https://api.sandbox.pawapay.io` |
| `PAWAPAY_WEBHOOK_SECRET` | Secret HMAC webhooks | — (pas de vérification si vide) |
| `PAYMENT_MODE` | `test` ou `live` | `test` |
| `PAYMENTS_SCHEDULER` | Activer jobs planifiés | `1` |
| `PAYOUT_AUTO_ENABLED` | Auto-soumettre retraits | `1` |
| `ESCROW_AUTO_RELEASE` | Auto-libérer escrow | `1` |
| `GOLIVRA_PLATFORM_USER_ID` | UUID du compte plateforme | résolu auto si vide |
| `GOLIVRA_PLATFORM_EMAIL` | Email du compte plateforme | `golivra@gmail.com` |
| `PAYMENT_TEST_RANDOMIZE` | Montant aléatoire en mode test | `1` |
| `PAYMENT_TEST_MIN_FCFA` | Min test random | `1000` |
| `PAYMENT_TEST_MAX_FCFA` | Max test random | `2000` |

---

*Voir aussi : [escrow-flow.md](./escrow-flow.md), [commissions.md](./commissions.md), [pawapay.md](./pawapay.md), [webhooks.md](./webhooks.md), [withdrawals.md](./withdrawals.md), [errors.md](./errors.md).*
