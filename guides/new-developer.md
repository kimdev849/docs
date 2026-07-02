# Guide du nouveau développeur

Bienvenue dans l'équipe GoLivra ! Ce guide vous aide à prendre vos marques.

## Jours 1-2 : Découverte

### Lire
1. **[README.md](../../README.md)** — Vue d'ensemble du projet.
2. **[docs/architecture/vision.md](../architecture/vision.md)** — Pourquoi GoLivra existe.
3. **[docs/architecture/overview.md](../architecture/overview.md)** — Architecture technique.
4. **[docs/architecture/modules.md](../architecture/modules.md)** — Les 4 composants.

### Configurer l'environnement
Suivre le **[guide de démarrage rapide](./quickstart.md)** pour lancer le backend et l'app mobile en local.

### Explorer le code

```bash
# Backend
cd golivra-backendcd
ls server.js routes/ controllers/ services/

# Mobile
cd ../golivra
ls app/ lib/ components/
```

## Jours 3-5 : Premiers pas

### Lire la documentation métier
- **[docs/backend/controllers-vs-services.md](../backend/controllers-vs-services.md)** — La règle la plus importante.
- **[docs/backend/authentication.md](../backend/authentication.md)** — Comprendre les sessions.
- **[docs/backend/authorization.md](../backend/authorization.md)** — Les 6 rôles.
- **[docs/database/overview.md](../database/overview.md)** — Le schéma.

### Première contribution
1. Choisir un petit bug ou une tâche documentée.
2. Créer une branche (`feat/ma-premiere-contribution`).
3. Coder, tester, commit, push.
4. Ouvrir une Pull Request.

## Ressources

| Sujet | Où |
|-------|-----|
| Architecture globale | `docs/architecture/` |
| Backend Express | `docs/backend/` |
| Base de données | `docs/database/` |
| Paiements | `docs/payments/` |
| API REST | `docs/api/` |
| Mobile Expo | `docs/mobile/` |
| Admin web | `docs/admin/` |
| Déploiement | `docs/deployment/` |
| Sécurité | `docs/security/` |
| Conventions de code | `docs/coding/` |

---

*Voir aussi : [quickstart.md](./quickstart.md), [add-feature.md](./add-feature.md), [coding/style.md](../coding/style.md).*
