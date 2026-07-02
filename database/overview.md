# Base de données — Vue d'ensemble

GoLivra utilise **PostgreSQL hébergé sur Supabase**. Le schéma de référence est version **v3.0** (fichier `golivra-postgresql-schema-v3.sql` à la racine du workspace, 1550 lignes).

## Chiffres clés

| | |
|---|---|
| Tables | **42** (dont 5 vues) |
| Types ENUM personnalisés | **14** |
| Triggers automatiques | **7** (updated_at, statut commande, ventes, notes, commissions, stats livreur) |
| Index | ~80 |
| Extensions | `uuid-ossp`, `pgcrypto` (+ `postgis` optionnel) |

## Conventions de nommage

| Convention | Exemple | Notes |
|------------|---------|-------|
| Tables singuliers, français | `utilisateurs`, `commandes`, `paniers` | Pas de snake_case anglais |
| FK suffixe `_id` | `utilisateur_id`, `restaurant_id` | UUID sauf mention contraire |
| FK vers utilisateurs = `utilisateur_id` | Pas de `client_id` dans les tables métier (sauf `commandes.client_id`) | |
| Prefix `est_` pour booleens | `est_actif`, `est_disponible`, `est_approuve` | |
| Timestamps | `created_at`, `updated_at` | `TIMESTAMPTZ`, auto-gérés par trigger |
| JSONB pour structures flexibles | `horaires`, `options`, `metadata` | |
| Table prefix pour domaines | `avis_restaurants`, `favoris_plats` | Nom composite |

## Restaurants ≠ Boutiques (règle fondamentale)

Le schéma **sépare radicalement** restaurants et boutiques. Chaque domaine a ses propres tables :

| Restaurants | Boutiques | Partagé |
|-------------|-----------|---------|
| `restaurants` | `boutiques` | `utilisateurs`, `roles` |
| `categories_restaurants` | `categories_boutiques` | `adresses` |
| `categories_plats` | `categories_articles` | `commandes`, `sous_commandes` |
| `plats` | `articles` | `paniers`, `panier_items` |
| `avis_restaurants`, `avis_plats` | `avis_boutiques`, `avis_articles` | `paiements`, `portefeuilles` |

Les sous-commandes (`sous_commandes`) et livraisons (`livraisons`) référencent soit un restaurant_id, soit un boutique_id (jamais les deux — contrainte CHECK).

## Accès à la base

### Backend (serveur)
- Client Supabase avec **clé secrète** (service_role) → contourne RLS.
- `config/db.js` → `getDb()` → singleton partagé par tous les services.
- Aucun SQL brut dans les services : on utilise l'API fluide `.from().select().insert().update().delete()`.

### Mobile (client)
- Clé **anon** uniquement (lue dans `EXPO_PUBLIC_SUPABASE_ANON_KEY`).
- Utilisée uniquement pour le **Realtime** (suivi de commandes en direct).
- **Jamais** pour des opérations de mutation (création, modification, suppression) — tout passe par l'API REST backend.

### Admin
- Aucun accès direct à Supabase. Tout via l'API REST.

## Où trouver le schéma

| Fichier | Rôle |
|---------|------|
| `golivra-postgresql-schema-v3.sql` | Schéma de référence complet (42 tables) |
| `golivra-backendcd/schema.sql` | Schéma dans le dépôt backend (legacy) |
| `golivra/schema.sql` | Schéma dans le dépôt mobile (legacy) |
| `golivra-backendcd/sql/*.sql` | 30+ fichiers d'amendments (modifications incrémentales) |
| `golivra-backendcd/migrations/*.sql` | Migrations versionnées (003-006) |

## Modèle physique du stockage

### Images
Les images (logo, bannière, avatar) sont stockées en **BYTEA** (binaire PostgreSQL) ou via **URLs** dans des colonnes dédiées :
- Ancien modèle : `logo BYTEA`, `image BYTEA`
- Nouveau modèle : `image_url TEXT`, `images_urls TEXT[]`

Les uploads passent par `POST /api/uploads/image` (base64 → Supabase Storage bucket `public`).

### Horizon temporel
Toutes les colonnes timestamp sont en `TIMESTAMPTZ` (timezone-aware). GoLivra fonctionne en heure du Congo (GMT+1). Pas de `TIMESTAMP WITHOUT TIME ZONE`.

---

*Voir aussi : [schema-diagram.md](./schema-diagram.md), [tables.md](./tables.md), [enums.md](./enums.md), [triggers.md](./triggers.md), [migrations.md](./migrations.md).*
