# Zones de confiance (Trust Boundaries)

Ce document décrit les frontières de confiance de l'architecture GoLivra : ce qui est fiable, ce qui ne l'est pas, et comment la frontière est sécurisée.

## La frontière

```mermaid
flowchart LR
    subgraph UN["❌ Zone non fiable"]
        direction TB
        U1["📱 Appareils utilisateurs"]
        U2["🌐 Réseau Internet"]
        U3["🌍 Navigateurs / Apps"]
    end
    subgraph FR["🔒 Frontière de confiance"]
        T["TLS / HTTPS"]
        V["Validation entrées"]
        RL["Rate limiting"]
        A["Auth session"]
    end
    subgraph TR["✅ Zone fiable"]
        direction TB
        S["🖥️ Serveur Node Express"]
        SEC["🔑 Variables d'environnement"]
        DB["🗄️ Supabase (PostgreSQL)"]
    end
    U1 --> U2 --> T --> V --> RL --> A --> S
    S --> SEC
    S --> DB
```

## Zone non fiable (tout client)

Tout ce qui est en dehors du serveur est considéré comme **potentiellement compromis** :

| Élément | Risque |
|---------|--------|
| App mobile (Expo) | Bundle décompilable, clés exposables |
| Admin web (navigateur) | XSS, inspecteur, extensions |
| Réseau Internet | MITM, sniffing |
| Requêtes HTTP | Corps modifié, headers falsifiés |

## Ce que la zone non fiable **ne doit jamais** contenir

- `SUPABASE_SECRET_KEY` / `SUPABASE_SERVICE_KEY` (clé service_role Supabase)
- `TWILIO_AUTH_TOKEN`
- `PAWAPAY_API_KEY`
- `PAWAPAY_WEBHOOK_SECRET`
- Algorithme de hash des tokens
- Logique de calcul des prix, commissions, escrow

## Zone fiable (serveur)

| Élément | Pourquoi c'est fiable |
|---------|----------------------|
| Process Node.js | Exécution isolée, pas d'accès direct utilisateur |
| Variables d'environnement | Configurées au déploiement, jamais dans le code |
| Base de données Supabase | Accès par clé secrète uniquement depuis le serveur |

## La frontière de confiance en détail

### TLS (HTTPS)
Tout le trafic entre les clients et l'API passe par HTTPS en production. Le certificat TLS assure la confidentialité et l'intégrité des échanges.

### Validation des entrées
Toute donnée entrante est **validée et typée** avant d'atteindre la logique métier :
- `express.json({ limit: '15mb' })` → limite la taille du corps.
- Validations dans les contrôleurs (`req.body`, `req.params`, `req.query`).
- Validations métier dans les services (via `createHttpError`).
- Webhooks PawaPay signés HMAC → l'identité de PawaPay est vérifiée.

### Rate limiting
- **Global** : 1000 requêtes / 15 min / IP.
- **OTP** : 50 requêtes / 15 min / IP (protection anti-bruteforce).
- **Webhooks** : exemptés (PawaPay).

### Authentification
- Chaque requête protégée vérifie la session en base.
- Le token est hashé en SHA-256 en base (pas stocké en clair).

## Principe du moindre privilège

Tout processus n'a accès qu'à ce dont il a besoin :

| Acteur | A accès à... |
|--------|-------------|
| Serveur Node | Tout (via clé service Supabase) |
| Mobile (clé anon Supabase) | Realtime uniquement, pas d'écriture directe |
| Admin web (via API) | Ce que son rôle `admin` lui permet |
| Client (via API) | Ses propres données uniquement |

---

*Voir aussi : [authentication-model.md](./authentication-model.md), [secrets.md](./secrets.md), [architecture/overview.md](../architecture/overview.md).*
