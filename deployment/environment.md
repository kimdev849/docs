# Variables d'environnement — Référence complète

Ce document liste toutes les variables d'environnement utilisées par les différents composants de GoLivra.

## Backend (`golivra-backendcd`)

### Requises

| Variable | Description | Exemple |
|----------|-------------|---------|
| `SUPABASE_URL` | URL du projet Supabase | `https://xxx.supabase.co` |
| `SUPABASE_SECRET_KEY` | Clé service_role Supabase | `eyJ...` |
| `CORS_ORIGINS` | Origines CORS autorisées (prod) | `https://admin.example.com` |

### Twilio (SMS OTP)

| Variable | Requise | Description |
|----------|---------|-------------|
| `TWILIO_ACCOUNT_SID` | Oui (si OTP) | SID du compte Twilio |
| `TWILIO_AUTH_TOKEN` | Oui (si OTP) | Token d'authentification Twilio |
| `TWILIO_MESSAGING_SERVICE_SID` | Non | Messaging Service SID (prioritaire) |
| `TWILIO_FROM_NUMBER` | Non | Numéro expéditeur (fallback) |

### Paiements PawaPay

| Variable | Requise | Description | Défaut |
|----------|---------|-------------|--------|
| `PAWAPAY_API_KEY` | Non | Clé API PawaPay | Sandbox si vide |
| `PAWAPAY_API_BASE` | Non | URL base PawaPay | `https://api.sandbox.pawapay.io` |
| `PAWAPAY_WEBHOOK_SECRET` | Non | Secret HMAC webhooks | Pas de vérification si vide |
| `PAYMENT_MODE` | Non | `test` ou `live` | `test` |
| `PAYMENTS_SCHEDULER` | Non | Activer jobs planifiés | `1` |
| `PAYOUT_AUTO_ENABLED` | Non | Auto-soumettre retraits | `1` |
| `ESCROW_AUTO_RELEASE` | Non | Auto-libérer escrow | `1` |

### Configuration

| Variable | Description | Défaut |
|----------|-------------|--------|
| `PORT` | Port du serveur | `3000` |
| `NODE_ENV` | Environnement | `development` |
| `RATE_LIMIT_MAX` | Max requêtes/15min | `1000` |
| `RATE_LIMIT_OTP_MAX` | Max OTP/15min | `50` |
| `OTP_TEST_MODE` | Mode test (code en clair) | `0` |
| `ENTERPRISE_AUTO_APPROVE` | Auto-approbation vendeurs | `0` |

## Mobile (`golivra`)

| Variable | Description |
|----------|-------------|
| `EXPO_PUBLIC_API_BASE_URL` | URL de l'API backend |
| `EXPO_PUBLIC_SUPABASE_URL` | URL Supabase (Realtime) |
| `EXPO_PUBLIC_SUPABASE_ANON_KEY` | Clé anon Supabase (Realtime) |

## Admin web (`golivra-admin`)

| Variable | Description |
|----------|-------------|
| `VITE_PUBLIC_API_BASE_URL` | URL de l'API backend |

## Site vitrine (`golivra-site-vitrine`)

Pas de variables d'environnement requises (site statique).

## Variables dépréciées / héritées

| Ancien nom | Nouveau nom | Date |
|------------|-------------|------|
| `SUPABASE_SERVICE_KEY` | `SUPABASE_SECRET_KEY` | v3 |

---

*Voir aussi : [backend.md](./backend.md), [admin.md](./admin.md), [mobile.md](../mobile/build.md).*
