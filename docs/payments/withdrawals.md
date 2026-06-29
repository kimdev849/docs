# Retraits (withdrawals)

Les marchands et livreurs peuvent retirer leurs gains du portefeuille GoLivra vers leur compte Mobile Money (Airtel Money / MTN Money) via PawaPay.

## Flow de retrait

```mermaid
sequenceDiagram
    participant M as Marchand/Livreur
    participant API as Backend
    participant DB as Portefeuilles
    participant PP as PawaPay
    participant Job as payout.job

    M->>API: POST /api/wallet/retraits<br/>{ montant, telephone, methode }
    API->>DB: Vérifie solde suffisant
    API->>DB: Crée retrait (statut: en_attente)
    API->>DB: Débite le portefeuille (solde_en_attente)
    API-->>M: { retrait }

    Note over Job: Toutes les 30 secondes
    Job->>DB: Cherche retraits en_attente + soumis
    Job->>PP: POST /payouts
    PP-->>Job: Webhook COMPLETED
    Job->>DB: retrait.statut = complete

    M->>API: GET /api/wallet/me
    API-->>M: { solde, solde_en_attente }
```

## Endpoints

| Méthode | Route | Auth | Rôles | Description |
|---------|-------|------|-------|-------------|
| GET | `/api/wallet/me` | Bearer | marchand, livreur, gestionnaire_logistique, admin | Solde et historique |
| POST | `/api/wallet/retraits` | Bearer | mêmes | Demande un retrait |
| GET | `/api/wallet/info-retrait` | Bearer | mêmes | Infos de retrait (frais, méthodes) |
| GET | `/api/wallet/admin/plateforme` | Bearer | admin | Wallet plateforme |
| GET | `/api/wallet/admin/retraits` | Bearer | admin | Liste tous les retraits |
| PATCH | `/api/wallet/admin/retraits/:id` | Bearer | admin | Traite/annule un retrait |

## Règles métier

- Le montant retiré doit être **≤ solde disponible** (pas `solde_en_attente`).
- `solde_en_attente` est débité immédiatement à la demande (pas quand le payout PawaPay réussit).
- Si le payout PawaPay échoue, le montant est **recrédité** sur le portefeuille.
- `PAYOUT_AUTO_ENABLED=1` : le `payout.job` soumet automatiquement les retraits en attente.
- `PAYOUT_AUTO_ENABLED=0` : les retraits doivent être traités manuellement par un admin (`PATCH /api/admin/retraits/:id`).

## Solde vs Solde en attente

| | `solde` | `solde_en_attente` |
|--|---------|---------------------|
| Crédité quand | escrow.release() réussit | retrait demandé |
| Débité quand | retrait demandé | retrait complété ou échoué |
| Visible par | Le propriétaire | Le propriétaire |
| Utilisable pour | Retraits | Non |

---

*Voir aussi : [overview.md](./overview.md), [pawapay.md](./pawapay.md), [escrow-flow.md](./escrow-flow.md).*
