# Moteur de commissions

Le moteur de commission calcule la répartition financière entre marchand, livreur et plateforme GoLivra.

## Entrées

Le moteur prend en entrée un `CommissionInput` :
- `sousTotal` : sous-total produits (FCFA)
- `fraisLivraison` : frais de livraison (FCFA)
- `etablissement` : row restaurant ou boutique (pour `commission_pct` override)
- `entrepriseLogistique` : row entreprise logistique (pour commission livraison override)
- `config` : pricing config (de `parametres_systeme`)

## Sortie : `CommissionBreakdown`

```json
{
  "produitBrutFcfa": 10000,
  "commissionVenteFcfa": 500,
  "produitNetFcfa": 9500,
  "fraisLivraisonFcfa": 500,
  "commissionLivraisonFcfa": 100,
  "fraisLivraisonNetFcfa": 400,
  "commissionTotaleFcfa": 600,
  "taux": { "ventePct": 5, "livraisonPct": 20 },
  "repartition": {
    "produitNetPar": "marchand",
    "fraisNetPar": "livreur_ou_logistique"
  }
}
```

## Formules

### Commission sur ventes (produits)
```
ventePct = etablissement.commission_pct || config.default_sale_commission_percent
commissionVente = arrondi(produitBrut * ventePct / 100)
produitNet = produitBrut - commissionVente
```

### Commission sur livraison
```
livraisonPct = entrepriseLogistique.commission_pct || config.default_delivery_commission_percent
commissionLivraison = arrondi(fraisLivraison * livraisonPct / 100)
fraisNet = fraisLivraison - commissionLivraison
```

## Priorité des taux

| Niveau | Source | Priorité |
|--------|--------|----------|
| 1 (forte) | `etablissement.commission_pct` | Override par établissement |
| 2 (faible) | `parametres_systeme.default_sale_commission_percent` | Config globale |
| 3 (défaut) | `0` | Pas de commission |

## Paramètres système configurables

| Clé | Défaut | Description |
|-----|--------|-------------|
| `commission_marketplace_defaut_pct` | `5` | Commission sur ventes (%) |
| `commission_livraison_min_fcfa` | `200` | Commission min par livraison |
| `commission_livraison_max_fcfa` | `500` | Commission max par livraison |
| `frais_livraison_base_fcfa` | `500` | Frais de livraison de base |
| `frais_livraison_par_km_fcfa` | `150` | Frais additionnels par km |

Ces paramètres sont modifiables par un admin via `PATCH /api/settings/admin`.

## Exemples concrets

### Restaurant avec commission par défaut (5%)
| | FCFA |
|-|------|
| Produit brut | 10 000 |
| Commission vente (5%) | 500 |
| **Marchand reçoit** | **9 500** |

### Boutique avec commission personnalisée (8%)
| | FCFA |
|-|------|
| Produit brut | 25 000 |
| Commission vente (8%) | 2 000 |
| **Boutique reçoit** | **23 000** |

### Livraison avec entreprise logistique (15% commission)
| | FCFA |
|-|------|
| Frais livraison | 1 000 |
| Commission logistique (15%) | 150 |
| **Entreprise logistique reçoit** | **850** |

---

*Voir aussi : [escrow-flow.md](./escrow-flow.md), [overview.md](./overview.md).*
