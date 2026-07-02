# Déploiement du Backend

Ce document décrit comment déployer `golivra-backendcd` sur Render.

## Prérequis

- Compte [Render](https://render.com)
- Dépôt GitHub : [KimJaver/GolivraBack](https://github.com/KimJaver/GolivraBack)
- Base Supabase déployée avec le schéma appliqué

## Render Web Service

### Via Blueprint (recommandé)

Le fichier `render.yaml` définit le service :

```yaml
services:
  - type: web
    name: golivra-api
    runtime: node
    plan: free
    buildCommand: npm ci
    startCommand: npm start
    envVars:
      - key: NODE_ENV
        value: production
      # ... autres variables d'env
```

Poussez le dépôt → Render détecte automatiquement le blueprint et déploie.

### Via Dashboard

1. **New Web Service** → Connecter le dépôt GitHub.
2. **Runtime** : Node.
3. **Build Command** : `npm ci`.
4. **Start Command** : `npm start`.
5. **Ajouter les variables d'environnement** (voir [environment.md](./environment.md)).
6. **Déployer**.

### Docker

Un `Dockerfile` est fourni si vous préférez Docker :

```dockerfile
FROM node:20-alpine
WORKDIR /app
COPY . .
RUN npm ci
EXPOSE 3000
CMD ["node", "server.js"]
```

Puis déployez l'image sur n'importe quel registre.

## Healthcheck

Une fois déployé, vérifiez :
```
GET https://votre-api.onrender.com/health
→ { ok: true, service: "golivra-backend" }
```

## Mise à jour

1. Pousser les modifications sur `main` du dépôt GitHub.
2. Render détecte automatiquement le push et redéploie (ou configurer un webhook).

---

*Voir aussi : [overview.md](./overview.md), [environment.md](./environment.md), [backend/structure.md](../backend/structure.md).*
