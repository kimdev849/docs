# Authentification (backend)

Ce document décrit le mécanisme d'authentification de GoLivra : sessions opaques, OTP, login/logout. Pour le « pourquoi » (sessions plutôt que JWT), voir [security/authentication-model.md](../security/authentication-model.md).

## Modèle en résumé

GoLivra **n'utilise pas de JWT**. L'authentification repose sur des **sessions opaques** :

- Le client reçoit un **token aléatoire** (32 octets hex) après login/inscription.
- Ce token est **hashé** (SHA-256) et stocké en base (table `sessions`).
- À chaque requête protégée, le serveur **re-valide** le token en base.

Cela signifie : **pas d'état côté client** (contrairement à un JWT auto-suffisant), et **révocabilité immédiate** (il suffit de marquer la session `revoque = true`).

## Le cycle complet

```mermaid
sequenceDiagram
    participant U as Client
    participant API as Backend
    participant SB as Supabase

    Note over U,API: 1. OTP (vérification du téléphone)
    U->>API: POST /api/otp/request {telephone}
    API->>SB: insert otp (code, expire_at = +10 min)
    API->>U: (SMS via Twilio, ou code en clair si OTP_TEST_MODE=1)

    U->>API: POST /api/otp/verify {telephone, code}
    API->>SB: update otp.statut = verifie
    API->>U: { verified: true }

    Note over U,API: 2. Inscription (crée user + session)
    U->>API: POST /api/auth/register {telephone, code, password, role...}
    API->>SB: insert utilisateurs (mot_de_passe_hash = bcrypt)
    API->>SB: insert sessions (token_hash, expire_at = +30 jours)
    API->>U: { token, user }

    Note over U,API: 3. Requêtes authentifiées
    U->>API: GET /api/auth/me  (Header: Authorization: Bearer <token>)
    API->>SB: select sessions where token_hash = hash(token)
    API->>SB: select utilisateurs + roles
    API->>U: { user }

    Note over U,API: 4. Logout
    U->>API: POST /api/auth/logout (Bearer)
    API->>SB: update sessions.revoque = true
    API->>U: { ok: true }
```

## Le token de session

### Génération (`utils/token.js`)
```js
function generateToken() {
  return crypto.randomBytes(32).toString('hex');   // 64 caractères hex
}
function hashSessionToken(token) {
  return crypto.createHash('sha256').update(String(token), 'utf8').digest('hex');
}
```

- **Token clair** : 32 octets aléatoires → 64 caractères hex. Donné au client.
- **Hash stocké** : SHA-256 du token. C'est ce qui est en base (`sessions.token_hash`).

> Pourquoi hasher le token en base ? Si la base fuit, l'attaquant a des hashes mais **pas** les tokens valides (il faudrait casser SHA-256 pour chaque session). C'est la même logique que pour les mots de passe.

### Schéma de la table `sessions`
```sql
CREATE TABLE sessions (
  id             UUID PRIMARY KEY,
  utilisateur_id UUID NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  token_hash     TEXT NOT NULL UNIQUE,   -- hash SHA-256 (jamais le token clair)
  appareil       VARCHAR(255),
  ip_address     INET,
  user_agent     TEXT,
  expire_at      TIMESTAMPTZ NOT NULL,   -- ex. NOW() + 30 jours
  revoque        BOOLEAN NOT NULL DEFAULT FALSE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

## Validation à chaque requête (`middlewares/auth.middleware.js`)

```js
async function authMiddleware(req, res, next) {
  // 1. En-tête Authorization: Bearer <token>
  const token = req.headers.authorization?.replace('Bearer ', '').trim();
  const tokenHash = hashSessionToken(token);
  const db = getDb();

  // 2. Cherche la session par hash
  const { data: session } = await db.from('sessions')
    .select('id, utilisateur_id, expire_at, revoque')
    .eq('token_hash', tokenHash)
    .maybeSingle();

  // 3. Vérifie existence + révocabilité + expiration
  if (!session) return res.status(401).json({ message: 'Jeton de session invalide' });
  if (session.revoque) return res.status(401).json({ message: 'Session révoquée' });
  if (new Date(session.expire_at) <= new Date()) {
    return res.status(401).json({ message: 'Session expirée' });
  }

  // 4. Charge l'utilisateur + son rôle
  const { data: user } = await db.from('utilisateurs')
    .select('id, telephone, role_id').eq('id', session.utilisateur_id).single();
  const { data: role } = await db.from('roles').select('nom').eq('id', user.role_id).maybeSingle();

  // 5. Remplit req.auth (utilisé par les contrôleurs et requireRoles)
  req.auth = { sessionId: session.id, userId: user.id, telephone: user.telephone, role: role?.nom };
  return next();
}
```

**Important** : la session est **re-validée à chaque requête** (lookup en base). C'est plus lent qu'un JWT décodé localement, mais c'est ce qui permet la **révocation instantanée**.

## Auth optionnelle (`optionalAuthMiddleware`)

Certaines ressources sont **publiques mais personnalisables** (ex. : liste des produits, détail d'un établissement — visible par tous, mais enrichi si l'utilisateur est connecté, p. ex. pour les favoris).

`optionalAuthMiddleware` fait exactement la même validation, mais :
- Si pas de Bearer → `req.auth = null`, on continue sans erreur.
- Si Bearer invalide → `req.auth = null`, on continue (pas de 401).

Le contrôleur teste alors `req.auth` pour savoir s'il faut personnaliser la réponse.

## OTP (One-Time Password)

L'OTP confirme qu'un téléphone appartient bien à l'utilisateur (anti-fraude, obligatoire au Congo où le téléphone est l'identifiant principal).

### Tables et compatibilité
Le service `services/otp.store.js` est **rétro-compatible** avec deux schémas :
- `otp` (schéma v3, courant)
- `otp_codes` (legacy)

Il détecte automatiquement la bonne table (`OTP_TABLE` force la valeur sinon).

### Flux
1. `POST /api/otp/request { telephone }` → génère un code à 6 chiffres, l'insère avec `expire_at = NOW() + 10 min` (paramétrable via `otp_expiration_minutes`).
2. **Envoi SMS** :
   - Si `OTP_TEST_MODE=0` et Twilio configuré → **SMS réel** via `services/twilio.service.js`.
   - Si `OTP_TEST_MODE=1` (mode test) → le code est **renvoyé dans la réponse API** (pour le dev/démo, à ne jamais faire en prod réelle).
3. `POST /api/otp/verify { telephone, code }` → vérifie code + expiration + nombre de tentatives (`max_tentatives_otp`, défaut 3) → marque `statut = verifie`.

### Rate limiting OTP
Le router `/api/otp` a son propre limiter : `RATE_LIMIT_OTP_MAX` (défaut 50 req/15 min/IP). C'est la protection principale contre le bruteforce des codes OTP.

## Mots de passe

- **Hash** : `bcryptjs` (voir `controllers/auth.controller.js`).
- Jamais stockés en clair (`utilisateurs.mot_de_passe_hash`).
- `POST /api/auth/change-password` vérifie l'ancien, hash le nouveau, et **révoque les autres sessions** de l'utilisateur (force re-login ailleurs).
- `POST /api/auth/reset-password` : flux de réinitialisation (OTP-based).

## Endpoints d'authentification

| Méthode | Route | Auth | Rôle | Description |
|---------|-------|------|------|-------------|
| POST | `/api/otp/request` | — | — | Demande un code OTP |
| POST | `/api/otp/verify` | — | — | Vérifie un code OTP |
| POST | `/api/auth/register` | — | — | Inscription client |
| POST | `/api/auth/register-vendor` | — | — | Inscription restaurateur/commerçant |
| POST | `/api/auth/login` | — | — | Connexion (mot de passe) |
| POST | `/api/auth/staff/login` | — | — | Connexion staff (admin/gestionnaire) |
| POST | `/api/auth/reset-password` | — | — | Réinitialisation mot de passe |
| GET | `/api/auth/me` | Bearer | tous | Profil courant |
| PATCH | `/api/auth/me` | Bearer | tous | Modifie le profil |
| GET | `/api/auth/preferences` | Bearer | tous | Préférences utilisateur |
| PATCH | `/api/auth/preferences` | Bearer | tous | Modifie les préférences |
| POST | `/api/auth/change-password` | Bearer | tous | Change le mot de passe |
| POST | `/api/auth/logout` | Bearer | tous | Déconnexion (révoque session) |
| DELETE | `/api/auth/account` | Bearer | tous | Suppression de compte |

## Login staff vs login normal

- `/api/auth/login` : pour les **clients/vendeurs/livreurs** (mobile).
- `/api/auth/staff/login` : pour les **admin** et **gestionnaires logistiques** (admin web). Peut imposer des contraintes supplémentaires (ex. vérification que le compte est bien approuvé).

## Durée de vie des sessions

- `expire_at` : ~30 jours par défaut (défini à la création).
- Le client mobile peut prolonger en gardant l'app active ; il n'y a pas de refresh token explicite — à l'expiration, l'utilisateur doit se reconnecter.
- `logout` et `change-password` révoquent explicitement (`revoque = true`).
- `revokeUserSessions(db, userId)` (`services/session.service.js`) révoque **toutes** les sessions d'un utilisateur (utilisé après changement de mot de passe ou suppression de compte).

## Suppression de compte

`DELETE /api/auth/account` (et son alias `POST /api/delete-account`) :
- Révoque la session courante.
- Supprime/désactive le compte selon les règles de rétention (voir `auth.controller.js:deleteAccount`).

---

*Voir aussi : [authorization.md](./authorization.md), [security/authentication-model.md](../security/authentication-model.md), [api/authentication.md](../api/authentication.md).*
