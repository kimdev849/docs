# Admin Web — Routage

Ce document décrit comment la navigation est organisée dans l'admin web GoLivra avec TanStack Router.

## Principe général

L'application utilise **TanStack Router** avec des routes définies par fichier dans `src/routes/`.

## Arbre de navigation

```mermaid
flowchart TB
    Root["__root.tsx (Layout racine)"]
    Root --> Login["login.tsx"]
    Root --> Index["index.tsx (Accueil)"]
    Root --> Admin["admin.tsx (Layout admin)"]
    Root --> Ent["entreprise.tsx (Layout entreprise)"]

    subgraph AD["🔐 Espace Admin"]
        Admin --> AD1["admin.index.tsx (Dashboard)"]
        Admin --> AD2["admin.commandes.index.tsx"]
        Admin --> AD3["admin.commandes.$id.tsx"]
        Admin --> AD4["admin.marchands.index.tsx"]
        Admin --> AD5["admin.marchands.$id.tsx"]
        Admin --> AD6["admin.transporteurs.index.tsx"]
        Admin --> AD7["admin.transporteurs.$id.tsx"]
        Admin --> AD8["admin.transporteurs.nouveau.tsx"]
        Admin --> AD9["admin.commissions.tsx"]
        Admin --> AD10["admin.portefeuille.tsx"]
        Admin --> AD11["admin.retraits.tsx"]
        Admin --> AD12["admin.analytics.tsx"]
        Admin --> AD13["admin.observabilite.tsx"]
        Admin --> AD14["admin.observabilite.$id.tsx"]
        Admin --> AD15["admin.sante-endpoints.tsx"]
        Admin --> AD16["admin.alertes.tsx"]
        Admin --> AD17["admin.zones.tsx"]
        Admin --> AD18["admin.comptes.index.tsx"]
        Admin --> AD19["admin.livraisons.tsx"]
        Admin --> AD20["admin.livraisons.$id.tsx"]
        Admin --> AD21["admin.parametres.tsx"]
    end

    subgraph ENT["🏢 Espace Entreprise Logistique"]
        Ent --> E1["entreprise.index.tsx"]
        Ent --> E2["entreprise.livreurs.index.tsx"]
        Ent --> E3["entreprise.livreurs.$id.tsx"]
        Ent --> E4["entreprise.livreurs.nouveau.tsx"]
        Ent --> E5["entreprise.operations.tsx"]
        Ent --> E6["entreprise.livraisons.index.tsx"]
        Ent --> E7["entreprise.portefeuille.tsx"]
        Ent --> E8["entreprise.retards.tsx"]
        Ent --> E9["entreprise.profil.tsx"]
        Ent --> E10["entreprise.statistiques.tsx"]
        Ent --> E11["entreprise.mot-de-passe.tsx"]
    end
```

## Layouts

| Fichier | Rôle |
|---------|------|
| `src/routes/__root.tsx` | Layout racine : header, footer, providers |
| `src/routes/admin.tsx` | Layout admin : Sidebar + Topbar |
| `src/routes/entreprise.tsx` | Layout entreprise : Sidebar + Topbar |

## Guards d'authentification

Les routes admin et entreprise sont protégées par des guards :

```typescript
// Dans le routeur
router.addRoute({
  path: '/admin',
  component: AdminLayout,
  beforeLoad: ({ location }) => {
    if (!isAuthenticated()) {
      throw redirect({ to: '/login' });
    }
    if (user.role !== 'admin') {
      throw redirect({ to: '/' });
    }
  },
});
```

## Navigation latérale

- `components/admin/Sidebar.tsx` : navigation admin (dashboard, commandes, marchands...).
- `components/entreprise/EntrepriseSidebar.tsx` : navigation entreprise logistique.

Les données de navigation sont définies dans `lib/admin-nav.ts` et `lib/entreprise-nav.ts`.

---

*Voir aussi : [structure.md](./structure.md), [components.md](./components.md).*
