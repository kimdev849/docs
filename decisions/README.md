# Décisions d'architecture (ADR)

Ce dossier contient les **Architecture Decision Records** (ADR) de GoLivra.

Les ADR documentent les décisions architecturales importantes, leur contexte, les alternatives considérées, et la décision retenue.

## Règles

- Les ADR sont **immuables** : on ne modifie pas une décision passée.
- Pour changer une décision, on rédige un **nouvel ADR** qui explique pourquoi la précédente n'est plus adaptée.
- Les ADR sont numérotés : `0001-titre-court.md`.

## ADR proposés

Les ADR suivants doivent être rédigés (historique) :

| # | Titre | Statut |
|---|-------|--------|
| 001 | Pourquoi Expo (et pas React Native CLI) | 📝 À rédiger |
| 002 | Pourquoi un backend centralisé (pas Supabase direct) | 📝 À rédiger |
| 003 | Sessions opaques vs JWT | 📝 À rédiger |
| 004 | Séparation Restaurants vs Boutiques | 📝 À rédiger |
| 005 | Architecture du module paiements (escrow, ledger, PawaPay) | 📝 À rédiger |
| 006 | Sous-modules Git vs monorepo npm | 📝 À rédiger |

## Format d'un ADR

```markdown
# ADR-XXX: Titre de la décision

## Date
YYYY-MM-DD

## Contexte
Quel problème devons-nous résoudre ?

## Décision
Qu'avons-nous décidé ?

## Conséquences
Quels sont les impacts positifs et négatifs ?

## Alternatives considérées
- Alternative A : pourquoi pas retenue
- Alternative B : pourquoi pas retenue
```

---

*La documentation complète de GoLivra est dans [docs/](../README.md).*
