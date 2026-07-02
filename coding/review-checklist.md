# Checklist de revue de code

Checklist à appliquer pour toute Pull Request dans les dépôts GoLivra.

## Structure

- [ ] Le code suit la séparation Route → Controller → Service (backend)
- [ ] Le code suit la séparation Écran → Component → Lib (mobile)
- [ ] Pas de duplication de code (extraction dans un module partagé si > 3 occurrences)
- [ ] Les fichiers sont nommés selon les conventions (kebab-case.js, PascalCase.tsx)

## Logique métier

- [ ] Les règles métier sont dans les services, pas dans les contrôleurs
- [ ] Les services ne connaissent pas `req`/`res`
- [ ] Les validations d'entrée sont faites dans le contrôleur
- [ ] Les erreurs sont levées avec `createHttpError()`
- [ ] Les opérations financières sont idempotentes

## API

- [ ] Nouvelles routes documentées dans `docs/api/`
- [ ] Auth middleware présent sur les routes protégées
- [ ] `requireRoles()` vérifie les rôles appropriés
- [ ] Format de réponse d'erreur respecté : `{ message, code, requestId }`

## Mobile

- [ ] `apiFetch()` utilisé pour les appels API (pas de `fetch` brut)
- [ ] `zod` schema présent si validation de réponse nécessaire
- [ ] Gestion des états : loading, error, empty, data
- [ ] `useQuery` / `useMutation` de TanStack Query pour l'état serveur
- [ ] Pas de texte en dur (passer par `ux-copy.ts` si applicable)

## Base de données

- [ ] Pas de `SELECT *` (sauf exception justifiée)
- [ ] Les migrations sont dans `sql/` avec un nom descriptif
- [ ] Les index sont présents pour les colonnes fréquemment filtrées

## Tests

- [ ] Les nouvelles fonctions métier ont des tests unitaires
- [ ] Les tests passent avant merge
- [ ] Pas de test commenté ou vide

## Sécurité

- [ ] Aucun secret dans le code
- [ ] Aucun `console.log` de données sensibles
- [ ] Aucune route accessible sans auth si elle devrait l'être
- [ ] Voir la [checklist sécurité](../security/checklist.md)

---

*Voir aussi : [style.md](./style.md), [git.md](./git.md), [security/checklist.md](../security/checklist.md).*
