# Gestion des migrations (base de données)

## État actuel

⚠️ **GoLivra n'a pas de runner de migrations automatisé.** Les modifications de schéma sont gérées manuellement via deux mécanismes :

### 1. Fichier de référence
- `golivra-postgresql-schema-v3.sql` (racine du workspace) — schéma complet, à exécuter sur une base vide.

### 2. Amendments (modifications incrémentales)
- `golivra-backendcd/sql/*.sql` — **~30 fichiers SQL** à appliquer manuellement dans l'ordre dans le Supabase SQL Editor.

### 3. Migrations versionnées (récents)
- `golivra-backendcd/migrations/003_plats_stock_optional.sql`
- `golivra-backendcd/migrations/004_plats_images_urls.sql`
- `005_articles_images_urls.sql`
- `006_favoris_produits.sql`

## Comment appliquer un amendment

1. Ouvrir le **Supabase SQL Editor**.
2. Copier le contenu du fichier `.sql`.
3. Exécuter.
4. Vérifier qu'il n'y a pas d'erreur.

## Ordre d'exécution des amendments

Les amendments dans `sql/` ne sont pas strictement numérotés (certains portent des noms descriptifs). Voici un ordre de priorité logique (du plus ancien au plus récent, basé sur les dates de création) :

```
1. fix-otp-and-storage.sql
2. fix-supabase-permissions.sql
3. seed-admin-golivra.sql
4. amendment-frais-livraison-min-1000.sql
5. amendments-livraison-simple-v1.sql
6. amendments-livraison-directe-client.sql
7. amendments-livraison-externe.sql
8. amendments-livraisons-courier-flow.sql
9. amendments-pricing-percent.sql
10. amendments-articles-catalog.sql
11. amendments-delivery-zones.sql
12. amendments-golivra-only-delivery.sql
13. amendments-features-v5.sql
14. amendments-image-urls.sql
15. amendments-product-gallery.sql
16. amendments-order-flow-v5.sql
17. amendments-escrow-settlement.sql
18. amendments-account-deletion-and-engagement.sql
19. amendments-adresses-point-reperes.sql
20. amendments-payments-refactor.sql
21. amendments-pawapay-webhooks.sql
22. amendments-v3-auth-staff-web.sql
23. amendments-v4-logistics-tenant.sql
24. amendments-v4-logistics-tenant-step2.sql
25. amendments-observability.sql
26. amendments-observability-v2.sql
27. amendments-wallet-retraits.sql
28. amendments-personalization-schema.sql
29. push-tokens-migration.sql
30. dedupe-livraisons-sous-commande.sql
```

## Problèmes connus

### Détection au démarrage du serveur
`server.js` inclut des garde-fous qui **détectent** les migrations manquantes et affichent des warnings dans la console au démarrage. Exemple :
```
[golivra] Rôle gestionnaire_logistique manquant — création d'entreprise impossible
tant que la migration v4 n'est pas appliquée.
```

Cela signifie que le serveur **détecte** l'écart, mais ne corrige pas automatiquement. Vous devez appliquer le SQL manuellement.

### Risques
- **Dérive schéma/code** : si un amendment n'est pas appliqué, le code peut planter (erreurs de colonne manquante, enum inconnu).
- **Ordre non garanti** : les fichiers ne portent pas de numéro de version cohérent.
- **Pas de rollback** : il n'y a pas de SQL de désinstallation pour les amendments.

## Recommandations

### Court terme
1. **Toujours vérifier les warnings au démarrage** du backend.
2. **Maintenir un journal** des amendments appliqués (en note dans ce document).
3. **Tester sur un clone Supabase** (environnement staging) avant la prod.

### Moyen terme
1. **Introduire un numbering** strict (ex. `001-`, `002-`...) sur les fichiers SQL.
2. **Migrer vers Supabase CLI migrations** (`supabase migration new`) ou un outil comme `node-pg-migrate`.
3. **Ajouter des SQL de rollback** (ou utiliser `down` dans le runner).
4. **Exécuter les migrations dans le CI/CD** plutôt qu'à la main.

### Pour les nouveaux amendments
- Créer le fichier dans `golivra-backendcd/sql/` avec un nom descriptif.
- Documenter ici quand il est appliqué.
- Mettre à jour `golivra-postgresql-schema-v3.sql` si la modification est majeure.

---

*Voir aussi : [overview.md](./overview.md), [deployment/backend.md](../deployment/backend.md).*
