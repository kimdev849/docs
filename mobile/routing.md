# Application Mobile — Routage et navigation

Ce document décrit comment la navigation est organisée dans l'application mobile GoLivra avec expo-router.

## Principe général

L'application utilise **expo-router** (navigation fichier). Chaque fichier dans `app/` correspond à une route.

## Structure de navigation

```mermaid
flowchart TB
    Root["_layout.tsx (Stack)"]
    Root --> Auth["auth.tsx"]
    Root --> Signup["signup.tsx"]
    Root --> Tabs["(tabs)/_layout.tsx"]
    Root --> Vendor["vendor/_layout.tsx"]
    Root --> Courier["courier/_layout.tsx"]
    Root --> Other["Autres: settings, notifications, etc."]

    subgraph Client["👤 Espace client"]
        Tabs --> Home["(tabs)/index.tsx (🏠 Accueil)"]
        Tabs --> Explore["(tabs)/explore.tsx"]
        Tabs --> Cart["(tabs)/cart.tsx (🛒)"]
        Tabs --> Favorites["(tabs)/favorites.tsx (❤️)"]
        Tabs --> Profile["(tabs)/profile.tsx"]
        Home --> Enterprise["marketplace/[enterpriseId].tsx"]
        Enterprise --> Product["product/[id].tsx"]
    end

    subgraph Vendor["🏪 Espace vendeur"]
        Vendor --> VD["vendor/(tabs)/index.tsx (Dashboard)"]
        Vendor --> VO["vendor/(tabs)/orders.tsx"]
        Vendor --> VP["vendor/(tabs)/products.tsx"]
        Vendor --> VDlv["vendor/(tabs)/deliveries.tsx"]
        Vendor --> VM["vendor/(tabs)/more.tsx"]
        VO --> VOD["vendor/order/[id].tsx"]
        VP --> VAP["vendor/add-product.tsx"]
        VDlv --> VED["vendor/create-external-delivery.tsx"]
    end

    subgraph Courier["📦 Espace livreur"]
        Courier --> CD["courier/(tabs)/index.tsx (Dashboard)"]
        Courier --> CM["courier/(tabs)/missions.tsx"]
        Courier --> CP["courier/(tabs)/profile.tsx"]
        CM --> CMD["courier/mission/[id].tsx"]
    end
```

## Layouts

| Fichier | Type | Rôle |
|---------|------|------|
| `app/_layout.tsx` | Stack | Layout racine (auth, tabs, vendor, courier) |
| `app/(tabs)/_layout.tsx` | Bottom Tabs | Barre d'onglets client |
| `app/vendor/_layout.tsx` | Stack | Layout espace vendeur |
| `app/vendor/(tabs)/_layout.tsx` | Bottom Tabs | Barre d'onglets vendeur |
| `app/courier/_layout.tsx` | Stack | Layout espace livreur |
| `app/courier/(tabs)/_layout.tsx` | Bottom Tabs | Barre d'onglets livreur |

## Composants de barre d'onglets

Les barres d'onglets sont des composants personnalisés :

| Composant | Utilisé pour |
|-----------|-------------|
| `components/golivra-tab-bar.tsx` | Barre onglet client |
| `components/vendor-tab-bar.tsx` | Barre onglet vendeur |
| `components/courier-tab-bar.tsx` | Barre onglet livreur |

## Navigation programmatique

```typescript
import { router } from 'expo-router';

// Redirection
router.push('/auth');
router.replace('/(tabs)');
router.back();

// Avec paramètres
router.push(`/vendor/order/${orderId}`);
router.push(`/marketplace/${enterpriseId}`);
```

## Guards de navigation

- L'écran `auth.tsx` redirige vers `/signup/choose` si l'utilisateur n'est pas enregistré.
- Les pages connectées vérifient la présence du token dans `session-store.ts`.
- `app/_layout.tsx` peut afficher un écran de verrouillage biométrique (`biometric-app-gate.tsx`).

---

*Voir aussi : [structure.md](./structure.md), [state-management.md](./state-management.md).*
