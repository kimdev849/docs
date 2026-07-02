# Observabilité (backend)

GoLivra inclut un **mini-système d'observabilité** maison : suivi d'incidents, santé des endpoints, alerting et statistiques d'usage. Ce document le décrit.

## Architecture

```mermaid
flowchart LR
    subgraph Sources["Sources d'événements"]
        EH["Erreurs HTTP (4xx/5xx)"]
        WC["Webhooks"]
        RP["Report client (POST /observability/report)"]
        UT["Usage tracking (POST /track/interaction)"]
    end
    subgraph Backend["Backend"]
        OS["observability.service"]
        OBS["observability-scheduler.service"]
        UTS["usage-stats.service"]
    end
    subgraph Stockage["Supabase"]
        INC["Tables incidents / incidents_groups"]
        LOG["Tables endpoint_health / alert_history"]
        USG["Tables usage_stats"]
    end
    subgraph Admin["Dashboard"]
        A1["admin.observabilite (incidents)"]
        A2["admin.sante-endpoints (health)"]
        A3["admin.analytics (usage)"]
    end
    EH --> OS
    RP --> OS
    OS --> INC
    OBS --> LOG
    UT --> UTS
    UTS --> USG
    INC --> A1
    LOG --> A2
    USG --> A3
```

## Les 3 piliers

### 1. Incidents (erreurs et rapports)
Chaque erreur HTTP (4xx/5xx, sauf 401) est automatiquement enregistrée comme **incident** via `recordIncidentAsync`. Les incidents sont :

- **Groupés** automatiquement par signature (même code + même route = même groupe).
- **Consultables** dans l'admin (`admin.observabilite`).
- **Gérables** via transitions d'état : `new → acknowledged → investigating → resolved → reopened`.
- **Notables** : on peut ajouter des notes d'investigation.

Endpoints admin :
| Route | Description |
|-------|-------------|
| `GET /api/admin/observability/dashboard` | Vue d'ensemble (KPI incidents) |
| `GET /api/admin/observability/incidents` | Liste des incidents |
| `GET /api/admin/observability/incidents/:id` | Détail d'un incident |
| `PATCH /api/admin/observability/incidents/:id/state` | Transition d'état |
| `POST /api/admin/observability/incidents/:id/notes` | Ajouter une note |
| `POST /api/admin/observability/incidents/:id/reanalyze-stack` | Ré-analyser un stack trace |

### 2. Santé des endpoints (`endpoint-health.service.js`)
Le scheduler (`observability-scheduler.service`) peut collecter des métriques de santé sur les endpoints (temps de réponse, taux d'erreur). Les snapshots sont persistés en base et visualisés dans `admin.sante-endpoints`.

### 3. Usage tracking (`usage-stats.service.js`)
Les interactions utilisateurs sont trackées via `POST /api/track/interaction`. Les statistiques agrégées sont visibles dans `admin.analytics`.

## Reporting client
Les clients (mobile, admin) peuvent **rapporter** des erreurs côté serveur :
```js
POST /api/observability/report  (auth optionnelle, rate-limited)
```
Le payload inclut typiquement un stack trace ou des métadonnées client-side.

## Alerting
Le module inclut un système de **règles d'alerte** configurables :
- Canaux d'alerte : email, webhook externe...
- Règles : déclenchement automatique si un seuil est dépassé (ex. > 10 incidents en 5 min).
- Historique des alertes consultable dans l'admin.

| Route admin | Description |
|-------------|-------------|
| `GET/POST /api/admin/observability/alert-rules` | Gérer les règles |
| `GET/POST /api/admin/observability/alert-channels` | Gérer les canaux |
| `POST /api/admin/observability/alert-rules/:id/test` | Tester une règle |
| `POST /api/admin/observability/alert-rules/evaluate` | Évaluer manuellement |

## Scheduler
`observability-scheduler.service` démarre automatiquement avec le serveur (`startServer()` dans `server.js`). Il gère les jobs périodiques de collecte de métriques.

---

*Voir aussi : [error-handling.md](./error-handling.md), [api/admin.md](../api/admin.md).*
