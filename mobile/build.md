# Application Mobile — Build et déploiement

Ce document décrit comment builder et déployer l'application mobile GoLivra.

## Environnements

| Environnement | Expo profile | Usage |
|--------------|-------------|-------|
| Development | `development` | Expo Go / dev client |
| Preview | `preview` | Test interne (TestFlight / Internal Testing) |
| Production | `production` | App Store / Play Store |

## EAS Build

Le build utilise **EAS (Expo Application Services)**.

### Configuration (`eas.json`)

```json
{
  "build": {
    "development": {
      "developmentClient": true,
      "distribution": "internal"
    },
    "preview": {
      "android": {
        "buildType": "apk"
      },
      "ios": {
        "simulator": true
      }
    },
    "production": {}
  }
}
```

### Commandes

```bash
# Build Android (APK pour test)
npm run build:android:preview

# Build Android (AAB pour Play Store)
npm run build:android

# Build iOS (pour App Store)
npm run build:ios
```

## Variables d'environnement

Les variables sont définies dans `app.config.ts` via Expo Config.

| Variable | Rôle |
|----------|------|
| `EXPO_PUBLIC_API_BASE_URL` | URL de l'API backend |
| `EXPO_PUBLIC_SUPABASE_ANON_KEY` | Clé anon Supabase (Realtime) |
| `EXPO_PUBLIC_SUPABASE_URL` | URL Supabase (Realtime) |

### Fichier `.env.local`

```env
EXPO_PUBLIC_API_BASE_URL=http://localhost:3000
```

## OTA Updates

Expo Updates permet de pousser des mises à jour JavaScript sans passer par les stores :

```bash
eas update --branch production --message "Fix: correction prix"
```

## Stores

### Google Play Store
1. Builder l'AAB : `npm run build:android`
2. Uploader sur la Play Console
3. Suivre le processus de review Google

### Apple App Store
1. Builder l'IPA : `npm run build:ios`
2. Uploader via Transporter ou Xcode
3. Suivre le processus de review Apple

## CI/CD

Voir [deployment/mobile.md](../deployment/mobile.md) pour les pipelines d'intégration continue.

---

*Voir aussi : [structure.md](./structure.md), [deployment/mobile.md](../deployment/mobile.md), [secure-storage.md](./secure-storage.md).*
