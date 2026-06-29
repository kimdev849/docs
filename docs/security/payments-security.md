# Sécurité des paiements

Ce document détaille les mesures de sécurité spécifiques au module paiements de GoLivra.

## Idempotence

Toute opération financière est **idempotente** : un même appel répéé ne crée pas de doublon. Voir [payments/errors.md](../payments/errors.md).

## Webhooks PawaPay — Signature HMAC

Les webhooks PawaPay sont signés avec HMAC-SHA256. Chaque webhook reçu est vérifié avant traitement :

```js
// Vérification de la signature HMAC
const expected = crypto
  .createHmac('sha256', PAWAPAY_WEBHOOK_SECRET)
  .update(JSON.stringify(body))
  .digest('hex');
if (signature !== expected) {
  return res.status(401).json({ message: 'Signature invalide' });
}
```

**Ne jamais accepter un webhook sans signature valide.**

## Protection des montants

- Les montants sont **stockés en centimes/FCFA** (pas de décimales flottantes).
- `postgres` type `DECIMAL(12,2)` — pas de `FLOAT` ou `REAL`.
- Validation côté serveur : `montant > 0` et `montant <= total_commande`.

## Contrôle d'accès financier

| Opération | Qui peut le faire |
|-----------|------------------|
| Payer une commande | Propriétaire de la commande |
| Voir son portefeuille | Propriétaire du portefeuille |
| Demander un retrait | Marchand/livreur propriétaire |
| Approuver un retrait | Admin uniquement |
| Libérer un escrow | Job automatique (ou admin) |

## Audit trail

Chaque opération financière est tracée :
- `transactions_portefeuille` : toutes les entrées/sorties.
- `paiements` : chaque paiement avec sa référence externe.
- `escrows` : cycle de vie complet (hold → release/refund).
- `logs_admin` : actions manuelles des admins.

## Rate limiting

Les endpoints de paiement sont protégés par le rate limiter global (1000 req/15 min). Il n'y a pas de limiter spécifique pour éviter de bloquer un client en cours de paiement.

## Tests et sandbox

En mode `PAYMENT_MODE=test` :
- Les paiements sont **simulés** : validation immédiate.
- `pawapay-sandbox.service.js` remplace `pawapay.service.js`.
- Montant randomisé si `PAYMENT_TEST_RANDOMIZE=1`.
- **Aucun argent réel** n'est échangé.

## Checklist de sécurité paiements

- [ ] HMAC des webhooks vérifié avant traitement
- [ ] Montants en DECIMAL(12,2), pas de float
- [ ] Idempotence sur toutes les opérations d'escrow
- [ ] Solde portefeuille jamais négatif (CHECK en base)
- [ ] Seul le backend a accès aux clés PawaPay
- [ ] Les retraits nécessitent approbation admin
- [ ] Audit trail complet des transactions

---

*Voir aussi : [secrets.md](./secrets.md), [checklist.md](./checklist.md), [payments/overview.md](../payments/overview.md).*
