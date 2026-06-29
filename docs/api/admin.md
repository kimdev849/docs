# API Administration

Tous les endpoints admin nécessitent le rôle `admin`.

## Statistiques

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/stats` | KPIs généraux |
| GET | `/api/admin/stats/charts` | Données pour graphiques |

## Entreprises

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/enterprises` | Toutes les entreprises |
| GET | `/api/admin/enterprises/pending` | En attente de validation |
| GET | `/api/admin/enterprises/:id` | Détail entreprise |
| PATCH | `/api/admin/enterprises/:id/activate` | Activer |
| PATCH | `/api/admin/enterprises/:id/reject` | Rejeter |
| PATCH | `/api/admin/enterprises/:id/suspend` | Suspendre |

## Utilisateurs

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/users/pending` | Utilisateurs en attente d'approbation |
| PATCH | `/api/admin/users/:userId/approve` | Approuver un utilisateur |
| PATCH | `/api/admin/users/:userId/reject` | Rejeter un utilisateur |

## Livreurs

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/couriers` | Liste des livreurs |
| POST | `/api/admin/couriers` | Créer un livreur |

## Commandes

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/orders` | Toutes les commandes |
| GET | `/api/admin/orders/:orderId` | Détail d'une commande |

## Livraisons

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/deliveries` | Toutes les livraisons |
| GET | `/api/admin/deliveries/:deliveryId` | Détail livraison |

## Entreprises logistiques

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/logistics` | Liste |
| POST | `/api/admin/logistics` | Créer |
| GET | `/api/admin/logistics/:companyId` | Détail |
| PATCH | `/api/admin/logistics/:companyId/status` | Changer statut |
| PATCH | `/api/admin/logistics/:companyId/commission` | Modifier commission |

## Commissions & Finances

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/commissions` | Commissions |
| GET | `/api/admin/portefeuille` | Portefeuille plateforme |
| GET | `/api/admin/retraits` | Retraits en attente |
| PATCH | `/api/admin/retraits/:retraitId` | Traiter un retrait |

## Observabilité

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/admin/observability/incidents` | Liste des incidents |
| GET | `/api/admin/observability/incidents/summary` | Résumé incidents |
| GET | `/api/admin/observability/incidents/:incidentId` | Détail incident |
| PATCH | `/api/admin/observability/incidents/:incidentId/resolve` | Résoudre incident |

## Paramètres

| Méthode | Chemin | Description |
|---------|--------|-------------|
| PATCH | `/api/settings/admin` | Modifier paramètres système |

## Zones

| Méthode | Chemin | Description |
|---------|--------|-------------|
| GET | `/api/zones/public` | Zones publiques |
| PATCH | `/api/zones/admin` | Gérer les zones (admin) |

## Usage

| Méthode | Chemin | Description |
|---------|--------|-------------|
| POST | `/api/track/interaction` | Tracker une interaction |

---

*Voir aussi : [backend/observability.md](../backend/observability.md), [payments/overview.md](../payments/overview.md).*
