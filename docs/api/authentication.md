# API d'authentification

## OTP — `/api/otp`

### `POST /api/otp/request`

Demande un code OTP pour un numéro de téléphone.

**Corps :**
```json
{
  "telephone": "+242XXXXXXXXX"
}
```

**Réponse (200) :**
```json
{
  "message": "Code envoyé"
}
```

**Note** : En mode test (`OTP_TEST_MODE=1`), le code est renvoyé dans la réponse :
```json
{
  "message": "Code envoyé",
  "code": "123456"
}
```

### `POST /api/otp/verify`

Vérifie un code OTP.

**Corps :**
```json
{
  "telephone": "+242XXXXXXXXX",
  "code": "123456"
}
```

**Réponse (200) :**
```json
{
  "verified": true
}
```

## Compte — `/api/auth`

### `POST /api/auth/register`

Inscription d'un client après OTP vérifié.

**Corps :**
```json
{
  "telephone": "+242XXXXXXXXX",
  "code": "123456",
  "nom": "Dupont",
  "prenom": "Jean",
  "mot_de_passe": "monMotDePasse123",
  "role": "client"
}
```

**Réponse (201) :**
```json
{
  "token": "abc123...",
  "user": {
    "id": "uuid",
    "telephone": "+242XXXXXXXXX",
    "nom": "Dupont",
    "role": "client"
  }
}
```

### `POST /api/auth/register-vendor`

Inscription vendeur (restaurateur ou commerçant). Même format, avec `role: "restaurateur"` ou `"commercant"`.

### `POST /api/auth/login`

Connexion par téléphone + mot de passe.

**Corps :**
```json
{
  "telephone": "+242XXXXXXXXX",
  "mot_de_passe": "monMotDePasse123"
}
```

**Réponse :** `{ "token": "...", "user": {...} }`

### `POST /api/auth/staff/login`

Connexion pour le staff (admin, gestionnaire logistique). Endpoint distinct pour l'admin web.

### `GET /api/auth/me`

Profil de l'utilisateur connecté. **Auth requise.**

### `PATCH /api/auth/me`

Modification du profil. **Auth requise.**

### `POST /api/auth/change-password`

Changement de mot de passe. **Auth requise.**

**Corps :**
```json
{
  "ancien_mot_de_passe": "...",
  "nouveau_mot_de_passe": "..."
}
```

Révoque toutes les autres sessions.

### `POST /api/auth/logout`

Déconnexion — révoque la session courante. **Auth requise.**

### `DELETE /api/auth/account`

Suppression de compte. **Auth requise.**

---

*Voir aussi : [backend/authentication.md](../backend/authentication.md), [security/authentication-model.md](../security/authentication-model.md).*
