# Déploiement — Vue d'ensemble

Ce document décrit les environnements de déploiement de GoLivra et comment chaque composant est déployé.

## Environnements

| Environnement | Backend | Admin | Mobile | Vitrine |
|--------------|---------|-------|--------|---------|
| **Dev local** | `localhost:3000` | `localhost:5173` | Expo Go | `localhost:5173` |
| **Production** | Render Web Service | Render Static Site | Play/App Store | Render/Vercel |

## Architecture de déploiement

```mermaid
flowchart LR
    subgraph Prod["🚀 Production"]
        API["API: golivraback.onrender.com"]
        ADM["Admin: golivra-admin.onrender.com"]
        VIT["Vitrine: golivra.onrender.com"]
        APP["App: stores"]
    end
    subgraph Sources["📦 Sources"]
        BG["GitHub: GolivraBack"]
        BA["GitHub: GolivraSiteAdmin"]
        BV["GitHub: golivra"]
    end
    BG -->|"Deploy hook"| API
    BA -->|"Deploy hook"| ADM
    BV -->|"Deploy hook"| VIT
    APP -->|"EAS Build"| API
```

## Ordre de déploiement recommandé

1. **Backend** (API) — toujours en premier.
2. **Admin web** — après validation que l'API fonctionne.
3. **Mobile** — via EAS Build ou store.
4. **Site vitrine** — pas de dépendance avec le backend.

## Variables d'environnement par environnement

Voir le détail complet dans [environment.md](./environment.md).

## Providers

| Composant | Provider | Type |
|-----------|----------|------|
| Backend | Render | Web Service (Node) |
| Admin | Render | Static Site |
| Vitrine | Render / Cloudflare | Static / Workers |
| Mobile | Expo EAS | Build & Submit |

---

*Voir aussi : [backend.md](./backend.md), [admin.md](./admin.md), [mobile.md](./mobile.md), [environment.md](./environment.md).*
