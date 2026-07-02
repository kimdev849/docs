# Gestion des erreurs (backend)

Ce document décrit comment les erreurs sont gérées dans GoLivra : codes normalisés, middleware central, et conventions de levée.

## Le middleware central d'erreur

C'est le **dernier middleware** de la chaîne Express (`server.js`, en bas du fichier). Il intercepte **toute** erreur non gérée (passée via `next(err)`) :

```js
app.use((err, req, res, _next) => {
  const { normalizeSupabaseError } = require('./utils/supabase-errors');
  const { recordIncidentAsync, incidentFromHttpError } = require('./services/observability.service');

  // 1. NORMALISER
  const normalized = normalizeSupabaseError(err);
  const status = normalized.status;
  const message = normalized.message;
  const code = normalized.code || httpErrorCode(status, err);

  // 2. LOG (dev only)
  if (process.env.NODE_ENV !== 'production' && err?.code) {
    console.error('[API]', err.code, err.message, err.details || '');
  }

  // 3. OBSERVABILITÉ (4xx/5xx sauf 401 et /observability/report)
  if (status >= 500 || (status >= 400 && status !== 401 && !String(req.originalUrl).includes('/observability/report'))) {
    recordIncidentAsync(incidentFromHttpError(...));
  }

  // 4. RÉPONSE
  res.status(status).json({
    message,
    code,
    requestId: req.requestId || null,
  });
});
```

## Format de réponse d'erreur

**Toute** réponse d'erreur suit ce format :

```json
{
  "message": "Jeton de session invalide",
  "code": "NON_AUTORISE",
  "requestId": "abc123"
}
```

| Champ | Type | Description |
|-------|------|-------------|
| `message` | string | Message lisible (en français) |
| `code` | string | Code normalisé (majuscules, SNAKE_CASE) |
| `requestId` | string/null | ID de la requête (pour corrélation) |

## Codes normalisés

Le mapping statut HTTP → code est fait par `httpErrorCode()` et par le code personnalisé de l'erreur :

| HTTP | Code normalisé | Quand |
|------|---------------|-------|
| 400 | `REQUETE_INVALIDE` | Erreur de validation / champ manquant |
| 401 | `NON_AUTORISE` | Bearer absent, invalide, expiré, révoqué |
| 403 | `INTERDIT` | Rôle insuffisant, pas propriétaire |
| 404 | `INTROUVABLE` | Ressource inexistante |
| 409 | `CONFLIT` | Conflit (ex. doublon, état incompatible) |
| 429 | `RATE_LIMIT` | Trop de requêtes |
| 5xx | `ERREUR_SERVEUR` | Erreur interne / Supabase |

Si l'erreur a un champ `code` qui n'est pas un numéro (ex. `STOCK_INSUFFISANT`), il est utilisé tel quel comme code de réponse. Sinon, le mapping par défaut s'applique.

## `normalizeSupabaseError` (`utils/supabase-errors.js`)

Supabase renvoie des erreurs avec des codes Postgres (`22023`, `23505`, `42P01`...) et des messages anglais. Ce helper les traduit en codes GoLivra :

| Code Supabase/PG | Mapping typique |
|------------------|-----------------|
| `23505` (unique violation) | 409 CONFLIT |
| `PGRST116` (row not found) | 404 INTROUVABLE |
| `42P01` (relation missing) | 500 ERREUR_SERVEUR |
| `42501` (insufficient privilege) | 403 INTERDIT |

## Comment lever une erreur (dans un service ou contrôleur)

Utilisez `createHttpError` (`utils/http.js`) :

```js
const { createHttpError } = require('../utils/http');

// 400 — validation
throw createHttpError(400, 'Panier vide.');
throw createHttpError(400, 'Stock insuffisant.');

// 403 — autorisation
throw createHttpError(403, 'Ce restaurant ne vous appartient pas.');

// 404 — introuvable
throw createHttpError(404, 'Commande introuvable.');

// 409 — conflit
throw createHttpError(409, 'Un OTP est déjà en attente pour ce numéro.');

// 429 — rate limit
throw createHttpError(429, 'Trop de demandes OTP.');

// Code personnalisé
throw createHttpError(400, 'Plat indisponible', { code: 'PLAT_INDISPONIBLE' });
```

**Règle** : tout `throw` non attrapé par un try/catch local remonte au middleware central. **C'est le comportement voulu** — ne silencez jamais les erreurs silencieusement.

## Ce qui n'est PAS une erreur (2xx/3xx)

Certains cas sont des **réponses normales**, pas des erreurs :
- `204 No Content` : réussite sans corps (ex. suppression, logout).
- `201 Created` : ressource créée.
- Succès avec avertissement : retournez `200` + des données, pas une erreur.

## Observabilité automatique

Toute erreur **4xx (sauf 401)** et **5xx** est automatiquement enregistrée comme incident dans le système d'observabilité (`recordIncidentAsync`). Cela inclut :

- Le code erreur, message, statut.
- La route, méthode HTTP, IP, user-agent.
- Un `requestId` pour corrélation.

Le dashboard admin (`/api/admin/observability`) permet de consulter et résoudre ces incidents.

## Erreurs Supabase en dev vs prod

- **Dev** : les erreurs Supabase sont loggées en clair dans la console (`[API] <code> <message> <details>`).
- **Prod** : le message est normalisé, les détails sont supprimés de la réponse client (pas de fuite de code SQL).

## Conventions pour les contrôleurs

```js
async function doSomething(req, res, next) {
  try {
    // ... logique
    return res.json({ data });
  } catch (err) {
    return next(err);   // ← TOUJOURS passer au middleware central
  }
}
```

**Ne faites JAMAIS ceci** :
```js
// ❌ MAUVAIS — l'erreur est silencieuse
} catch (err) {
  console.error(err);
  return res.status(500).json({ error: 'Erreur' });
}

// ❌ MAUVAIS — message en anglais non normalisé
} catch (err) {
  return res.status(400).json({ error: err.message });
}
```

---

*Voir aussi : [controllers-vs-services.md](./controllers-vs-services.md), [observability.md](./observability.md), [security/checklist.md](../security/checklist.md).*
