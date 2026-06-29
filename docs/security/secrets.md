# Gestion des secrets

Ce document répertorie tous les secrets de GoLivra, où ils sont utilisés et comment ils sont protégés.

## Carte des secrets

| Secret | Utilisé par | Stocké dans | Niveau de sensibilité |
|--------|-------------|-------------|-----------------------|
| `SUPABASE_SECRET_KEY` | Backend (config/db.js) | `.env` du serveur | 🔴 Critique |
| `SUPABASE_URL` | Backend + Mobile (Realtime) | `.env` (serveur) / app.config.ts (mobile) | 🟡 Moyen |
| `TWILIO_ACCOUNT_SID` | Backend (twilio.service.js) | `.env` du serveur | 🔴 Critique |
| `TWILIO_AUTH_TOKEN` | Backend (twilio.service.js) | `.env` du serveur | 🔴 Critique |
| `PAWAPAY_API_KEY` | Backend (payments/services/pawapay.service.js) | `.env` du serveur | 🔴 Critique |
| `PAWAPAY_WEBHOOK_SECRET` | Backend (payments/webhooks/) | `.env` du serveur | 🔴 Critique |
| `HMAC_SECRET` | Backend (webhooks) | `.env` du serveur | 🟡 Moyen |
| `GOLIVRA_PLATFORM_USER_ID` | Backend (payments/) | `.env` du serveur | 🟢 Faible |

## Règles absolues

### ✅ Faire
- Stocker les secrets dans les **variables d'environnement** (`.env`).
- Utiliser des `.env.example` sans valeurs réelles.
- En production : passer les secrets via l'interface du provider (Render dashboard, Cloudflare secrets).

### ❌ Ne jamais faire
- Commiter un `.env` ou `.env.local`.
- Mettre un secret en dur dans le code source.
- Logger un secret (même en dev).
- Transmettre un secret au client (mobile ou navigateur).

## Configuration recommandée par environnement

### Développement local
```bash
# golivra-backendcd/.env
SUPABASE_URL=https://xxx.supabase.co
SUPABASE_SECRET_KEY=service_role_key
TWILIO_ACCOUNT_SID=xxx
TWILIO_AUTH_TOKEN=xxx
OTP_TEST_MODE=1  # ← SANS Twilio, utile en dev
PAYMENT_MODE=test
```

### Production (Render)
Les secrets sont définis dans le dashboard Render comme **Environment Variables** (masquées).

### Production (Cloudflare Workers)
Les secrets sont définis via `wrangler secret put <NOM>` ou le dashboard Cloudflare.

## Rotation des secrets

| Secret | Fréquence de rotation recommandée |
|--------|-----------------------------------|
| `SUPABASE_SECRET_KEY` | Après tout incident de sécurité |
| `TWILIO_AUTH_TOKEN` | Tous les 6 mois |
| `PAWAPAY_API_KEY` | Tous les 6 mois |
| `PAWAPAY_WEBHOOK_SECRET` | Tous les 6 mois |

## Que faire si un secret fuit

1. **Révoquer immédiatement** le secret côté fournisseur (Supabase dashboard, Twilio console, PawaPay dashboard).
2. **Générer un nouveau secret**.
3. **Mettre à jour** le `.env` de production.
4. **Redémarrer** le serveur.
5. **Enregistrer un incident** dans l'observabilité (si applicable).
6. Vérifier les logs pour toute utilisation non autorisée.

---

*Voir aussi : [trust-boundaries.md](./trust-boundaries.md), [payments-security.md](./payments-security.md), [deployment/environment.md](../deployment/environment.md).*
