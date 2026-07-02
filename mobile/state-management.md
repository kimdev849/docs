# Application Mobile — Gestion d'état

Ce document décrit comment l'état est géré dans l'application mobile GoLivra.

## Stratégie globale

GoLivra utilise une combinaison de plusieurs outils, chacun à sa place :

| Outil | Usage | Exemple |
|-------|-------|---------|
| **Zustand 5** | État global persistant | Panier, session, préférences |
| **Contexts React** | État partagé par sous-arbre | Thème, contexte vendeur, contexte livreur |
| **TanStack Query 5** | État serveur (cache + sync) | Données API, mutations |
| **AsyncStorage** | Persistance locale | Token session, cache offline |

## Zustand — État global

### Stores principaux

| Store | Fichier | Données |
|-------|---------|---------|
| Cart store | `lib/cart-local.ts` | Panier local (hors-ligne) |
| Session store | `lib/session-store.ts` | Token, profil utilisateur |
| Safe store | `lib/safe-store.ts` | Stockage sécurisé (SecureStore) |
| Favorites | `lib/favorites.ts` | Favoris (cache local) |

### Exemple : session store
```typescript
// lib/session-store.ts
import { create } from 'zustand';

interface SessionState {
  token: string | null;
  user: User | null;
  setSession: (token: string, user: User) => void;
  clearSession: () => void;
}

export const useSessionStore = create<SessionState>((set) => ({
  token: null,
  user: null,
  setSession: (token, user) => set({ token, user }),
  clearSession: () => set({ token: null, user: null }),
}));
```

## Contexts React — État contextuel

| Context | Fichier | Usage |
|---------|---------|-------|
| `AppThemeContext` | `contexts/app-theme-context.tsx` | Thème clair/sombre |
| `CartContext` | `contexts/cart-context.tsx` | Panier (API) |
| `VendorContext` | `contexts/vendor-context.tsx` | Espace vendeur |
| `CourierContext` | `contexts/courier-context.tsx` | Espace livreur |

## TanStack Query — État serveur

TanStack Query est utilisé pour :
- **Requêtes** : liste des produits, détails entreprise, commandes.
- **Mutations** : création commande, mise à jour panier, checkout.
- **Cache** : invalidation après mutation.
- **Re-fetch** automatique au focus.

```typescript
import { useQuery, useMutation } from '@tanstack/react-query';

// Lecture avec cache
const { data, isLoading } = useQuery({
  queryKey: ['enterprises', filters],
  queryFn: () => apiFetch('/enterprises?' + queryString(filters)),
});

// Mutation avec invalidation
const mutation = useMutation({
  mutationFn: (data) => apiFetch('/orders', { method: 'POST', jsonBody: data }),
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['orders'] }),
});
```

## Persistance

### AsyncStorage
- Token session (clé : `golivra_session_token`)
- Cache offline
- Préférences utilisateur

### SecureStore (expo-secure-store)
- Données biométriques
- Optionnel : token session (si biométrie activée)

## Cycle de vie de l'état

```mermaid
flowchart LR
    API["API Backend"] -->|"TanStack Query"| Cache["Cache mémoire"]
    Cache --> UI["Composants UI"]
    UI -->|"Mutation"| API
    Zustand["Zustand"] -->|"Persist"| Async["AsyncStorage"]
    Async -->|"Hydrate"| Zustand
```

---

*Voir aussi : [structure.md](./structure.md), [secure-storage.md](./secure-storage.md).*
