# Guide : Ajouter une fonctionnalité

Ce guide décrit le processus pour ajouter une nouvelle fonctionnalité à GoLivra, du concept au déploiement.

## Étapes

### 1. Définir le besoin

- [ ] Quel acteur est concerné ? (client, vendeur, livreur, admin)
- [ ] Quel est le flux métier ?
- [ ] Y a-t-il un impact financier ?

### 2. Modèle de données (si nécessaire)

- [ ] Créer la migration SQL dans `golivra-backendcd/sql/`.
- [ ] Appliquer la migration sur Supabase.
- [ ] Mettre à jour `docs/database/tables.md` si nouvelle table.

### 3. API Backend

1. **Route** : `routes/ma-route.routes.js` — Déclarer l'endpoint avec middlewares.
2. **Controller** : `controllers/ma-route.controller.js` — Valider les entrées, appeler le service.
3. **Service** : `services/ma-route.service.js` — Logique métier.
4. **Documenter** dans `docs/api/`.

### 4. Mobile

1. **Écran** : `app/ma-route/[id].tsx` — Page utilisateur.
2. **Lib** : `lib/ma-route-api.ts` — Appels API.
3. **Composant** : `components/ma-route-card.tsx` — UI réutilisable.

### 5. Admin web (si applicable)

1. **Route** : `src/routes/admin.ma-route.tsx`.
2. **Appel API** dans `src/lib/ma-route-api.ts`.

### 6. Tests

- [ ] Tests unitaires du service (backend).
- [ ] Test de l'écran (mobile) si applicable.
- [ ] Test manuel du flux complet.

### 7. Documenter

- [ ] Mettre à jour cette documentation si nécessaire.
- [ ] Ajouter des entrées dans le README si fonctionnalité majeure.

### 8. Déploiement

1. **Backend** : `git push origin main` (Render déploie automatiquement).
2. **Mobile** : `eas update` ou build store.
3. **Admin** : `git push origin main`.

---

*Voir aussi : [coding/style.md](../coding/style.md), [coding/git.md](../coding/git.md), [coding/review-checklist.md](../coding/review-checklist.md).*
