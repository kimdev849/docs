# Campagnes marketing & Merchandising (Offre du jour)

## Vue d'ensemble

Le système de campagnes marketing permet de créer et diffuser des **offres promotionnelles, lancements et campagnes saisonnières** sur l'accueil de l'application mobile GoLivra.

### Concepts clés

| Concept | Description |
|---------|-------------|
| **Campagne** | Entité marketing avec nom, description, type, image, dates, statut actif/inactif |
| **Type** | `offre_jour`, `promo`, `lancement`, `saisonniere`, `standard` |
| **Pertinence locale** | Association optionnelle à des villes pour une diffusion géo-ciblée |
| **Image** | Bannière paysage (1200×600 recommandé) uploadée via Supabase Storage |

### Architecture

```
Admin (golivra-admin)
  └─ routes/admin.campagnes.tsx ← CRUD avec upload image
       │
       ▼ API
  POST/PATCH/GET/DELETE /api/admin/campagnes
       │
       ▼ Base de données
  marketing_campaigns + campagne_villes (relation M:N)
       │
       ▼ API publique
  GET /api/campaigns/active ← utilisé par l'app mobile
       │
       ▼ Mobile (golivra)
  lib/campaigns.ts → components/home-campaign-banner.tsx
       ↓
  Accueil de l'app : section "Offre du jour" en haut
```

## Backend

### Base de données

Table `marketing_campaigns` :

| Champ | Type | Description |
|-------|------|-------------|
| `id` | UUID PK | Généré automatiquement |
| `nom` | VARCHAR(200) NOT NULL | Nom de la campagne |
| `description` | TEXT | Description courte (2 lignes max) |
| `type` | VARCHAR(50) | `offre_jour`, `promo`, `lancement`, `saisonniere`, `standard` |
| `image_url` | TEXT | URL Supabase Storage de l'image |
| `date_debut` | TIMESTAMPTZ | Début de diffusion |
| `date_fin` | TIMESTAMPTZ | Fin de diffusion |
| `est_actif` | BOOLEAN | Activation/désactivation manuelle |

Table `campagne_villes` (liaison M:N) :

| Champ | Type |
|-------|------|
| `campagne_id` | UUID FK → marketing_campaigns |
| `ville_id` | UUID FK → villes |

### Routes API

**Publiques** (accessibles sans auth) :

```
GET /api/campaigns/active
  Query params optionnels :
    - ville_id : filtre par ville (pertinence locale)
  Retourne : campagne[] avec type, image_url, nom, description, villes
```

**Admin** (authentification admin requise) :

```
GET    /api/admin/campagnes          → Liste toutes les campagnes
GET    /api/admin/campagnes/:id      → Détail d'une campagne
POST   /api/admin/campagnes          → Créer une campagne
PATCH  /api/admin/campagnes/:id      → Modifier une campagne
DELETE /api/admin/campagnes/:id      → Supprimer une campagne
```

### Upload d'image

Le dossier `campagnes` a été ajouté aux dossiers autorisés dans `upload.controller.js`.

L'upload se fait via `POST /api/uploads/image` avec body :
```json
{
  "dataUrl": "data:image/jpeg;base64,...",
  "folder": "campagnes"
}
```

## Admin (golivra-admin)

### Page : Campagnes & Merchandising

**Route :** `/admin/campagnes`

**Fonctionnalités :**
- ✅ CRUD complet des campagnes
- ✅ Upload d'image avec preview
- ✅ Types : Offre du jour, Promotion, Lancement, Saisonnière, Standard
- ✅ Statut intelligent (active, inactive, à venir, expirée, bientôt fin)
- ✅ Association aux villes (pertinence locale)
- ✅ Période de diffusion avec dates
- ✅ Grille visuelle avec cards, badges, images
- ✅ Confirmation avant suppression

## Mobile (golivra)

### API Client : `lib/campaigns.ts`

```typescript
fetchActiveCampaigns(villeId?: string | null): Promise<MarketingCampaign[]>
```

### Composant : `components/home-campaign-banner.tsx`

Carousel horizontal affiché en haut de l'accueil :
- Slides avec gradient coloré selon le type
- Image de fond si disponible
- Badge indiquant le type (🔥 Offre du jour, 🏷️ Promotion...)
- CTA "Voir l'offre"
- Auto-play avec dots de pagination

### Intégration

Dans `app/(tabs)/index.tsx` :
```typescript
const { data: activeCampaigns = [] } = useQuery({
  queryKey: ['active-campaigns'],
  queryFn: () => fetchActiveCampaigns(),
  staleTime: 1000 * 60 * 5,
});
```

Affiche automatiquement les campagnes actives en haut de l'accueil quand il y en a.

## Principes Merchandising

1. ✅ **Position** : en haut de l'accueil, pas en popup
2. ✅ **Pertinence locale** : liée aux villes / quartiers
3. ✅ **Ne pas surcharger** : 1 seule section, pas de blocs multiples
4. ✅ **Contenu utile** : catalogue GoLivra uniquement (pas de pub tierce)
5. ✅ **Données réelles** : pas de mockup, les campagnes sont créées dans l'admin

## Déploiement

1. Exécuter le SQL : `golivra-backendcd/sql/amendments-campagnes-villes.sql`
2. Redémarrer le backend
3. Créer des campagnes depuis l'admin → `https://admin.example.com/admin/campagnes`
4. Les campagnes actives apparaîtront automatiquement sur l'accueil mobile

## Exemple : Créer une "Offre du jour"

1. Admin → Nouvelle campagne
2. Nom : "Poulet DG -15% aujourd'hui"
3. Type : 🔥 Offre du jour
4. Image : bannière 1200×600 du plat
5. Dates : aujourd'hui 08:00 → 23:59
6. Villes : Brazzaville (quartiers concernés)
7. Créer → La campagne apparaît immédiatement sur l'accueil mobile
