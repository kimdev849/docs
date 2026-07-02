# Déploiement de l'Admin Web

Ce document décrit comment déployer `golivra-admin` sur Render ou Cloudflare.

## Prérequis

- Dépôt GitHub : [KimJaver/GolivraSiteAdmin](https://github.com/KimJaver/GolivraSiteAdmin)
- Node.js 20+

## Render Static Site

### Via Blueprint

Le fichier `render.yaml` définit le service :

```yaml
services:
  - type: web
    name: golivra-admin
    runtime: static
    buildCommand: npm ci && npm run build
    staticPublishPath: dist
    envVars:
      - key: VITE_PUBLIC_API_BASE_URL
        value: https://golivraback.onrender.com
```

### Via Dashboard

1. **New Static Site** → Connecter le dépôt GitHub.
2. **Build Command** : `npm ci && npm run build`.
3. **Publish Directory** : `dist`.
4. **Ajouter** `VITE_PUBLIC_API_BASE_URL`.
5. **Déployer**.

## Cloudflare Workers

Le fichier `wrangler.jsonc` configure le déploiement Workers :

```json
{
  "name": "golivra-admin",
  "compatibility_date": "2024-12-01",
  "compatibility_flags": ["nodejs_compat"]
}
```

### Commandes

```bash
cd golivra-admin
npx wrangler deploy
```

## Variables d'environnement

| Variable | Description |
|----------|-------------|
| `VITE_PUBLIC_API_BASE_URL` | URL de l'API backend |

## Notes importantes

- L'application admin est une SPA. Le **rendering côté serveur** (TanStack Start) nécessite une configuration particulière selon le provider.
- En production, l'URL de l'admin doit être ajoutée au `CORS_ORIGINS` du backend.
- Les `_redirects` (Cloudflare) ou `_headers` doivent être configurés pour le SPA routing.

---

*Voir aussi : [overview.md](./overview.md), [environment.md](./environment.md), [admin/structure.md](../admin/structure.md).*
