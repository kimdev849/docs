# Déploiement de l'Application Mobile

Ce document décrit le déploiement de `golivra` sur les stores via EAS Build.

## Prérequis

- Compte [Expo](https://expo.dev)
- Compte développeur Apple ($99/an)
- Compte développeur Google ($25 unique)
- Expo CLI : `npx expo`

## EAS Build

### Configuration

`eas.json` définit les profils de build :

| Profil | Usage |
|--------|-------|
| `development` | Expo Go / développement |
| `preview` | TestFlight / Internal Testing |
| `production` | Production store |

### Commandes

```bash
# Build Android (AAB pour Play Store)
npm run build:android

# Build iOS (IPA pour App Store)
npm run build:ios

# Build preview (APK)
npm run build:android:preview
```

## Soumission aux stores

### Google Play Store

```bash
eas submit --platform android
```

1. Créer une fiche sur la **Google Play Console**.
2. Configurer les prix et la distribution.
3. Uploader l'AAB via EAS Submit ou manuellement.
4. Compléter le questionnaire de classification des données.
5. Soumettre pour review (quelques heures à quelques jours).

### Apple App Store

```bash
eas submit --platform ios
```

1. Créer une fiche sur **App Store Connect**.
2. Configurer les prix et disponibilités.
3. Uploader l'IPA via EAS Submit.
4. Soumettre pour review (24-48h en moyenne).

## OTA Updates (Mise à jour sans store)

Les mises à jour JavaScript (pas de changements natifs) peuvent être poussées via **Expo Updates** :

```bash
eas update --branch production --message "Fix: correction bug panier"
```

Les utilisateurs recevront la mise à jour au prochain lancement de l'app (si `expo-updates` est configuré).

---

*Voir aussi : [overview.md](./overview.md), [mobile/build.md](../mobile/build.md).*
