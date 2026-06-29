# Admin Web — Structure du code

Ce document décrit l'organisation du code de l'application admin (`golivra-admin/`).

## Architecture

```
golivra-admin/
├── src/
│   ├── main.tsx                    ← Point d'entrée React
│   ├── router.tsx                  ← Configuration TanStack Router
│   ├── routeTree.gen.ts            ← Arbre de routes généré
│   ├── server.ts                   ← Handler serveur (TanStack Start)
│   ├── start.ts                    ← Point de démarrage
│   ├── styles.css                  ← Styles Tailwind 4 + animations
│   ├── routes/                     ← Routes fichier
│   │   ├── __root.tsx              ← Layout racine
│   │   ├── index.tsx               ← Page d'accueil
│   │   ├── login.tsx               ← Page de connexion
│   │   ├── admin.tsx               ← Layout espace admin
│   │   ├── admin.index.tsx         ← Dashboard admin
│   │   ├── admin.commandes.*.tsx   ← Commandes (liste + détail)
│   │   ├── admin.marchands.*.tsx   ← Marchands
│   │   ├── admin.transporteurs.*.tsx ← Transporteurs
│   │   ├── admin.commissions.tsx   ← Commissions
│   │   ├── admin.portefeuille.tsx  ← Portefeuille
│   │   ├── admin.analytics.tsx     ← Analytics
│   │   ├── admin.observabilite.*.tsx ← Incidents
│   │   ├── admin.parametres.tsx    ← Paramètres
│   │   ├── entreprise.tsx          ← Layout entreprise logistique
│   │   └── entreprise.*.tsx        ← Pages entreprise logistique
│   ├── components/
│   │   ├── admin/                  ← Composants admin
│   │   │   ├── Sidebar.tsx         ← Barre latérale
│   │   │   ├── Topbar.tsx          ← Barre supérieure
│   │   │   ├── KpiCard.tsx         ← Carte KPI
│   │   │   ├── DataTable.tsx       ← Tableau de données
│   │   │   ├── DashboardCharts.tsx ← Graphiques
│   │   │   └── ...
│   │   ├── entreprise/             ← Composants entreprise logistique
│   │   ├── ui/                     ← Composants shadcn/Radix
│   │   └── ...
│   ├── lib/
│   │   ├── utils.ts                ← Utilitaires (cn, formatage)
│   │   ├── api.ts                  ← Client API
│   │   ├── auth-api.ts             ← API d'authentification
│   │   ├── auth-session.ts         ← Gestion session admin
│   │   ├── admin-api.ts            ← API admin
│   │   ├── admin-nav.ts            ← Navigation admin
│   │   ├── logistics-api.ts        ← API logistique
│   │   └── ...
│   └── hooks/
│       └── use-mobile.tsx          ← Hook responsive
├── components.json                 ← Configuration shadcn
├── vite.config.ts                  ← Configuration Vite + TanStack
└── wrangler.jsonc                  ← Configuration Cloudflare
```

## Les deux espaces

L'application a deux espaces distincts dans la même SPA :

### Espace Admin GoLivra (routes `admin.*`)
Pour les administrateurs de la plateforme : dashboard, commandes, marchands, transporteurs, finances, observabilité, paramètres.

### Espace Entreprise Logistique (routes `entreprise.*`)
Pour les gestionnaires d'entreprise de livraison : livreurs, opérations, livraisons, portefeuille, profil.

## Librairies clés

| Librairie | Usage |
|-----------|-------|
| TanStack Router | Routage fichier avec guards |
| TanStack Start | SSR/Hydration |
| TanStack Query | Cache serveur |
| Tailwind CSS 4 | Styles utilitaires |
| Radix UI / shadcn | Composants primitifs (accessible) |
| react-hook-form + zod | Formulaires + validation |
| recharts | Graphiques |
| sonner | Toasts de notification |

## Client API

`src/lib/api.ts` expose un client fetch pour communiquer avec le backend GoLivra, calqué sur `golivra/lib/api.ts` (même contrat REST).

---

*Voir aussi : [routing.md](./routing.md), [components.md](./components.md), [architecture/modules.md](../architecture/modules.md).*
