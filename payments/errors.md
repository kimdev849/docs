# Gestion des erreurs dans le module paiements

Ce document décrit les erreurs spécifiques au module paiements, les stratégies de retry et de réconciliation, et comment l'idempotence est assurée.

## Idempotence

La règle fondamentale du module : **toute opération financière est idempotente**.

| Opération | Identifiant d'idempotence | Comportement si doublon |
|-----------|---------------------------|-------------------------|
| `escrow.hold()` | `paiementId` | Retourne l'existant, pas de doublon |
| `escrow.release()` | `escrowId` | Vérifie le statut, ignore si déjà libéré |
| `escrow.refund()` | `escrowId` | Vérifie le statut, ignore si déjà remboursé |
| `payout` | `referenceId` du retrait | Vérifie avant de soumettre à PawaPay |

```js
// extrait de escrow.service.js
async function hold(db, commandeId, paiementId) {
  // Vérifie si un escrow existe déjà pour ce paiement
  const { data: existing } = await db.from('escrows')
    .select('id, statut')
    .eq('paiement_id', paiementId)
    .maybeSingle();
  if (existing) return existing; // idempotent
  // ... création
}
```

## Erreurs possibles par opération

### `escrow.hold()`

| Condition | Erreur | Code HTTP |
|-----------|--------|-----------|
| Paiement déjà utilisé | L'escrow existe déjà (retourné tel quel) | 200 |
| Commande introuvable | `createHttpError(404, 'Commande introuvable.')` | 404 |
| Montant invalide | `createHttpError(400, 'Montant escrow invalide.')` | 400 |

### `escrow.release()`

| Condition | Erreur | Code HTTP |
|-----------|--------|-----------|
| Escrow déjà libéré | Retourne OK (idempotent) | 200 |
| Escrow déjà remboursé | `createHttpError(409, 'Escrow déjà remboursé.')` | 409 |
| Commande pas encore livrée | `createHttpError(409, 'Commande non livrée.')` | 409 |

### `escrow.refund()`

| Condition | Erreur | Code HTTP |
|-----------|--------|-----------|
| Escrow déjà remboursé | Retourne OK (idempotent) | 200 |
| Escrow déjà libéré | `createHttpError(409, 'Escrow déjà libéré.')` | 409 |

### Paiement PawaPay

| Condition | Erreur | Action |
|-----------|--------|--------|
| `PAYMENT_MODE=test` | Pas d'erreur | Simulé, validation immédiate |
| Clé API manquante | Bascule en sandbox | Log warning, pas de blocage |
| Timeout PawaPay | Erreur réseau | Retry automatique via webhook |
| Webhook FAILED | Paiement échoué | `escrow.cancel()`, notification client |

## Erreurs webhook PawaPay

| Signature HMAC invalide | 401 | Rejeter le webhook |
| Deposit déjà traité | 200 (idempotent) | Ignorer |
| Statut inattendu | Log + alert | Investiguer manuellement |

## Stratégie de retry

### Paiements
- Le client peut réessayer `POST /api/orders/:id/pay` si le premier appel échoue.
- Idempotent : si le paiement existe déjà (même `referenceId`), le service retourne l'existant.

### Webhooks
- PawaPay renvoie les webhooks en cas d'échec de réception (jusqu'à 72h).
- Le handler vérifie la signature HMAC et l'idempotence avant toute action.

### Payouts (retraits)
- `payout.job` (toutes les 30s) :
  1. Cherche les retraits `en_attente`.
  2. Les soumet à PawaPay `POST /payouts`.
  3. Si échec PawaPay → retry au prochain cycle.
  4. Si succès PawaPay → refresh statut au cycle suivant.

## Réconciliation

En cas d'incohérence entre PawaPay et la base GoLivra :

1. Consulter le dashboard d'observabilité (`/api/admin/observability/incidents`).
2. Vérifier le statut côté PawaPay (via `pawapay.service.getDepositStatus()`).
3. Mettre à jour manuellement si besoin via les endpoints admin.

## Erreurs non récupérables

| Cas | Action |
|-----|--------|
| Portefeuille client avec solde insuffisant | Le retrait reste en statut `echoue`, notification client |
| Compte PawaPay suspendu | Tous les paiements échouent → alerte admin immédiate |
| Base de données inaccessible | `recordIncidentAsync` avec sévérité `critical` |

---

*Voir aussi : [overview.md](./overview.md), [escrow-flow.md](./escrow-flow.md), [backend/error-handling.md](../backend/error-handling.md).*
