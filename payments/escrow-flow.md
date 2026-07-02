# Cycle Escrow (séquestre financier)

L'escrow est le mécanisme central qui protège l'argent dans GoLivra. L'argent d'un paiement ne va **jamais** directement au marchand : il est bloqué sur le portefeuille plateforme jusqu'à ce que la commande soit livrée.

## Les 4 opérations

```mermaid
stateDiagram-v2
    [*] --> bloque: hold()
    bloque --> libere: release()
    bloque --> rembourse: refund()
    bloque --> annule: cancel()
    bloque --> bloque: retry idempotent
    libere --> [*]
    rembourse --> [*]
    annule --> [*]
```

### `hold(db, commandeId, paiementId)`
- **Déclenché quand** : un paiement est validé (webhook deposit COMPLETED).
- **Effet** :
  1. Crée un escrow `bloque` pour chaque sous-commande.
  2. Crédite le **portefeuille plateforme** du montant total.
  3. Enregistre dans le **ledger** comptable.
- **Idempotent** : un même `paiementId` ne crée pas de doublon.

### `release(db, escrowId, { livraison })`
- **Déclenché quand** : la livraison est confirmée (`livree`).
- **Effet** :
  1. Débite le portefeuille plateforme.
  2. Crédite le **portefeuille marchand** (sous-total - commission vente).
  3. Crédite le **portefeuille livreur** (frais livraison - commission livraison).
  4. La **commission GoLivra** reste sur le portefeuille plateforme.
  5. Met à jour le statut escrow → `libere`.
- **Automatique** : `escrow-release.job` (toutes les 60s) cherche les escrow bloqués dont la commande est livrée et les release.

### `refund(db, escrowId, { motif, payoutClient })`
- **Déclenché quand** : commande annulée/remboursée, ou échec livraison.
- **Effet** :
  1. Débite le portefeuille plateforme.
  2. Si `payoutClient = true` : rembourse le client via PawaPay (mobile money).
  3. Sinon : crédite le portefeuille client sur la plateforme.
  4. Met à jour le statut → `rembourse`.

### `cancel(db, escrowId)`
- **Déclenché quand** : commande annulée **avant** paiement (pas d'argent bloqué).
- **Effet** : met le statut → `annule`. Pas de mouvement financier.

### `releaseAllForCommande(db, commandeId)` / `refundAllForCommande(db, commandeId)`
Raccourcis qui itèrent sur tous les escrow d'une commande.

## Flux complet avec chiffres

Exemple : commande de 10 000 FCFA chez un restaurant (commission 5%), frais livraison 500 FCFA.

```mermaid
flowchart TB
    subgraph Hold["escrow.hold()"]
        A["Client paie 10 500 FCFA"]
        B["Portefeuille plateforme\n+10 500 FCFA"]
        A --> B
    end
    subgraph Release["escrow.release()"]
        C["Portefeuille plateforme\n−10 500 FCFA"]
        D["Portefeuille marchand\n+9 500 FCFA\n(10 000 − 500 commission 5%)"]
        E["Portefeuille livreur\n+500 FCFA\n(100% des frais, pas de commission livreur dans cet exemple)"]
        C --> D
        C --> E
    end
    subgraph Platform["GoLivra conserve"]
        F["+500 FCFA commission vente\nsur wallet plateforme"]
    end
```

## Répartition détaillée (avec commission livraison)

La répartition est calculée par `commission.service.js` :

| Composant | Montant | Vers qui |
|-----------|---------|----------|
| Produit brut | 10 000 FCFA | — |
| Commission vente (5%) | 500 FCFA | **Plateforme** (conservée) |
| Produit net | 9 500 FCFA | **Marchand** |
| Frais livraison | 500 FCFA | — |
| Commission livraison (20%) | 100 FCFA | **Plateforme** (conservée) |
| Frais net livraison | 400 FCFA | **Livreur** (ou entreprise logistique) |
| **Total commission plateforme** | **600 FCFA** | Plateforme |

Les taux sont configurables via `parametres_systeme` et peuvent être override par établissement (`commission_pct`).

## Comment les escrow sont identifiés

Chaque escrow a un `referenceId` composé typiquement du `paiementId` ou `commandeId`. Cela garantit l'**idempotence** : un double appel avec le même `referenceId` ne crée pas de second escrow.

## Jobs automatiques

### `escrow-release.job` (toutes les 60s)
```js
async function runOnce() {
  // 1. Cherche les escrow 'bloque' dont la commande est 'livree'
  // 2. Pour chaque : escrow.release(db, escrow.id)
}
```
Si `ESCROW_AUTO_RELEASE=0`, le job est désactivé et la release doit se faire manuellement.

## Tables concernées

Le module paiements utilise les tables standards (`paiements`, `portefeuilles`, `transactions_portefeuille`) et potentiellement des tables supplémentaires créées par les amendments (escrows, ledger entries).

---

*Voir aussi : [overview.md](./overview.md), [commissions.md](./commissions.md), [withdrawals.md](./withdrawals.md).*
