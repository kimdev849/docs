# Webhooks PawaPay

Les webhooks PawaPay permettent au backend GoLivra de recevoir les confirmations de paiement en temps réel depuis l'opérateur Mobile Money.

## Endpoints

| Route | Événement | Description |
|-------|-----------|-------------|
| `POST /webhooks/pawapay/deposits` | Deposit (paiement client) | Confirmation/refus de paiement |
| `POST /webhooks/pawapay/payouts` | Payout (retrait) | Confirmation de retrait |
| `POST /webhooks/pawapay/refunds` | Refund (remboursement) | Confirmation de remboursement |

> Un 4e endpoint `/webhooks/pawapay-legacy` existe pour rétro-compatibilité.

## Signature HMAC-SHA256

Chaque webhook PawaPay inclut un header de signature. Le backend vérifie cette signature pour s'assurer que le webhook vient **réellement** de PawaPay (pas d'un attaquant).

### Vérification (`pawapay-deposit.webhook.js`)

```js
function verifySignature(rawBody, signatureHeader) {
  if (!WEBHOOK_SECRET) return { ok: true, skipped: true };  // pas de vérification si pas de secret
  if (!signatureHeader) return { ok: false, reason: 'header_manquant' };

  const expected = crypto
    .createHmac('sha256', WEBHOOK_SECRET)
    .update(rawBody || '')
    .digest('hex');

  const provided = String(signatureHeader).replace(/^sha256=/, '').trim();

  // Comparaison timing-safe (anti timing attack)
  return { ok: crypto.timingSafeEqual(Buffer.from(expected, 'hex'), Buffer.from(provided, 'hex')) };
}
```

### Configuration
- `PAWAPAY_WEBHOOK_SECRET` : secret partagé entre GoLivra et PawaPay. Configurer la même valeur sur le dashboard PawaPay.
- Si vide : la vérification est **désactivée** (acceptable en dev, **dangereux en prod**).

## Cycle de vie d'un webhook deposit

```mermaid
sequenceDiagram
    participant PP as PawaPay
    participant API as Backend
    participant DB as Supabase

    PP->>API: POST /webhooks/pawapay/deposits<br/>{ rawBody + signature }
    API->>API: verifySignature(rawBody, signature)
    alt Signature invalide
        API-->>PP: 401
    end
    API->>API: extractMetadata(payload)
    API->>DB: findPaiement(depositId)
    alt Paiement non trouvé
        API-->>PP: 200 (ack) + log warning
    end
    API->>API: logEvent(dump payload brut)
    alt Status COMPLETED
        API->>DB: paiement.statut = 'valide'
        API->>DB: escrow.hold(commandeId)
        API-->>PP: 200
    else Status FAILED
        API->>DB: paiement.statut = 'echoue'
        API-->>PP: 200
    else Autre
        API-->>PP: 200 (ignoré)
    end
```

### Règle importante : **toujours renvoyer 200**
Même en cas d'erreur interne, on renvoie 200 à PawaPay pour éviter les retries. L'erreur est loggée dans l'observabilité.

## Journal des webhooks

Chaque webhook reçu est enregistré en base (table `pawapapay_events` si elle existe) avec :
- `event_type` : deposit, payout, refund
- `pawapay_id` : ID PawaPay
- `status` : statut du paiement
- `paiement_id` : ID GoLivra
- `payload` : payload brut (JSON)

Les doublons (même `pawapay_id`) sont ignorés silencieusement.

## Sécurité

- **Pas de rate limiting** sur les webhooks (skip dans le limiter global).
- **Pas de Bearer token** : l'authentification se fait via **HMAC uniquement**.
- **Timing-safe comparison** : `crypto.timingSafeEqual` pour éviter les timing attacks.
- **Payload brut préservé** : pour audit et réconciliation.

## URLs à configurer sur PawaPay

En production (Render) :
```
https://golivra-api.onrender.com/webhooks/pawapay/deposits
https://golivra-api.onrender.com/webhooks/pawapay/payouts
https://golivra-api.onrender.com/webhooks/pawapay/refunds
```

En développement (via ngrok ou tunnel) : URL locale équivalente.

---

*Voir aussi : [pawapay.md](./pawapay.md), [escrow-flow.md](./escrow-flow.md), [security/payments-security.md](../security/payments-security.md).*
