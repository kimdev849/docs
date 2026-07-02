# Guide de démarrage rapide

Ce guide vous permet de démarrer GoLivra en local en 5 minutes.

## Prérequis

- Node.js ≥ 22.13
- npm ≥ 10
- Compte [Supabase](https://supabase.com) (gratuit)
- (Optionnel) Compte [Twilio](https://twilio.com) pour les SMS

## 1. Cloner le projet

```bash
git clone <url-du-depot>
cd "M:\Go Livra App"
```

## 2. Base de données

1. Créer un projet sur [supabase.com](https://supabase.com).
2. Exécuter `golivra-backendcd/schema.sql` dans l'éditeur SQL Supabase.
3. Noter l'URL et la **clé secrète** (service_role).

## 3. Backend

```bash
cd golivra-backendcd
npm ci
cp .env.example .env
```

Éditer `.env` avec les identifiants Supabase.

```bash
npm run dev
```

Vérifier : `curl http://localhost:3000/health` → `{ ok: true }`

## 4. Application mobile

```bash
cd golivra
npm ci
```

Créer `.env.local` :
```env
EXPO_PUBLIC_API_BASE_URL=http://localhost:3000
```

```bash
npx expo start
```

Scanner le QR code avec Expo Go, ou appuyer sur `a` pour l'émulateur Android.

## 5. Admin web (optionnel)

```bash
cd golivra-admin
npm ci
npm run dev
```

Ouvrir `http://localhost:5173`.

---

*Voir aussi : [new-developer.md](./new-developer.md), [deployment/overview.md](../deployment/overview.md).*
