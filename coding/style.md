# Conventions de code GoLivra

Ce document définit les règles de style et de codage pour tous les projets GoLivra.

## Les « Toujours »

### Backend (JavaScript)

| Règle | Détail |
|-------|--------|
| `require()` / `module.exports` | CommonJS (pas ESM) |
| `async/await` | Pas de `.then()`/`.catch()` |
| `createHttpError()` | Pour toute erreur métier |
| `next(err)` | Toute erreur non gérée → middleware central |
| `try/catch` dans les contrôleurs | Toujours avec `next(err)` |
| Validation des entrées | Faire dans le contrôleur, avant le service |
| `const` > `let` | Jamais de `var` |
| JSDoc | Pour les fonctions métier critiques |

### Mobile (TypeScript)

| Règle | Détail |
|-------|--------|
| `import` / `export` | ES Modules |
| Types explicites | Pas de `any` (sauf exception documentée) |
| `zod` | Validation des réponses API |
| `useQuery` / `useMutation` | TanStack Query pour l'état serveur |
| Pas de `console.log` en prod | Utiliser `error-reporting.ts` |

### Admin (TypeScript/React)

| Règle | Détail |
|-------|--------|
| Composants en `export default` | Sauf exports multiples |
| Props typées avec `interface` | `interface ButtonProps { ... }` |
| shadcn/Radix | Utiliser les composants existants avant d'en créer |
| Tailwind CSS | Classes utilitaires, pas de CSS custom |

## Les « Jamais »

- ❌ **Jamais de logique métier dans les routes** (dans un controller ou service).
- ❌ **Jamais de logique métier dans les contrôleurs** (appeler un service).
- ❌ **Jamais de secret en dur** dans le code (toujours dans `.env`).
- ❌ **Jamais de `console.log` de données sensibles** (tokens, mots de passe).
- ❌ **Jamais de clé Supabase service_role dans le client** (mobile ou web).
- ❌ **Jamais d'erreur silencieuse** — toujours `throw` ou `next(err)`.

## Conventions de nommage

| Contexte | Convention | Exemple |
|----------|------------|---------|
| Fichiers JS | `kebab-case.js` | `order.service.js` |
| Fichiers TS | `kebab-case.ts` | `cart-local.ts` |
| Composants React | `PascalCase.tsx` | `KpiCard.tsx` |
| Fonctions | `camelCase()` | `createOrder()` |
| Variables | `camelCase` | `userId` |
| Constantes globales | `UPPER_SNAKE_CASE` | `MERCHANT_ROLES` |
| Types/interfaces | `PascalCase` | `OrderPayload` |
| Tables DB | français, singulier | `utilisateurs`, `commandes` |

## Structure des fichiers

### Backend : Route → Controller → Service

```javascript
// routes/order.routes.js     → déclare la route et enchaîne les middlewares
// controllers/order.controller.js → extrait req, appelle service, forme réponse
// services/order.service.js      → logique métier pure
```

### Mobile : Écran → Component → Lib

```typescript
// app/order/[id].tsx          → écran (page)
// components/order-card.tsx   → composant réutilisable
// lib/order-api.ts            → appel API
```

---

*Voir aussi : [git.md](./git.md), [review-checklist.md](./review-checklist.md).*
