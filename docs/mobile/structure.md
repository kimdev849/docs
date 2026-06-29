# Application Mobile — Structure du code

Ce document décrit l'organisation du code de l'application mobile (`golivra/`).

## Architecture

```
golivra/
├── app/                  ← Routes expo-router
│   ├── (tabs)/           ← Onglets client (marketplace, panier, favoris, profil)
│   ├── vendor/           ← Espace vendeur
│   ├── courier/          ← Espace livreur
│   ├── auth.tsx          ← Connexion
│   ├── signup/           ← Inscription (client, restaurant, boutique)
│   ├── delivery/         ← Suivi livraison
│   └── _layout.tsx       ← Layout racine (Stack)
├── components/           ← Composants réutilisables
│   ├── ui/               ← Primitifs (collapsible, icon-symbol, skeleton)
│   ├── courier/          ← Composants livreur
│   ├── vendor-*.tsx      ← Composants vendeur (wizards, formulaires)
│   ├── home-*.tsx        ← Composants accueil
│   └── *.tsx             ← Composants génériques
├── lib/                  ← ~70 modules métier
│   ├── api.ts            ← Client HTTP central (apiFetch)
│   ├── auth.ts           ← Authentification locale
│   ├── cart-*.ts         ← Panier (API + local)
│   ├── vendor-*.ts       ← Modules vendeur
│   └── *.ts              ← Autres modules
├── hooks/                ← Hooks React personnalisés
├── contexts/             ← 4 contextes (cart, courier, vendor, theme)
├── constants/            ← Constantes (palette, layout, quartiers)
├── __tests__/            ← Tests unitaires Jest
└── app.config.ts         ← Configuration Expo
```

## Couche API

Le fichier central est `lib/api.ts` qui expose :

```typescript
export function apiUrl(path: string): string
export async function apiFetch<T>(path: string, options?: ApiFetchOptions<T>): Promise<T>
```

Tous les modules métier (`auth.ts`, `catalog.ts`, `enterprise.ts`...) utilisent `apiFetch`.

## Dossier `app/` — Navigation fichier

expo-router utilise la structure de dossiers comme routes :

| Fichier | Route | Rôle |
|---------|-------|------|
| `app/(tabs)/index.tsx` | `/` | Accueil marketplace |
| `app/(tabs)/explore.tsx` | `/explore` | Explorer |
| `app/(tabs)/cart.tsx` | `/cart` | Panier |
| `app/(tabs)/favorites.tsx` | `/favorites` | Favoris |
| `app/(tabs)/profile.tsx` | `/profile` | Profil |
| `app/auth.tsx` | `/auth` | Connexion |
| `app/vendor/(tabs)/index.tsx` | `/vendor` | Dashboard vendeur |
| `app/vendor/orders.tsx` | `/vendor/orders` | Commandes vendeur |
| `app/courier/(tabs)/index.tsx` | `/courier` | Dashboard livreur |

## Librairies notables

| Fichier | Rôle |
|---------|------|
| `lib/api.ts` | Client HTTP central |
| `lib/auth.ts` | Gestion du token session |
| `lib/session-store.ts` | Persistance session (AsyncStorage) |
| `lib/cart-local.ts` | Panier local (hors-ligne) |
| `lib/pawapay.ts` | Intégration PawaPay côté mobile |
| `lib/vendor-*.ts` | Modules de l'espace vendeur |
| `lib/courier-*.ts` | Modules de l'espace livreur |

---

*Voir aussi : [routing.md](./routing.md), [state-management.md](./state-management.md), [architecture/modules.md](../architecture/modules.md).*
