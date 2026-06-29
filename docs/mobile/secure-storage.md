# Application Mobile — Stockage sécurisé

Ce document décrit comment GoLivra gère le stockage sécurisé côté mobile.

## SecureStore vs AsyncStorage

| Critère | AsyncStorage | SecureStore (expo-secure-store) |
|---------|-------------|-------------------------------|
| Chiffrement | Non (base64) | Oui (Keychain iOS / EncryptedSharedPreferences Android) |
| Persistance | Oui | Oui |
| Performance | Rapide | Lent (lecture/écriture chiffrée) |
| Utilisation dans GoLivra | Token session, cache, préférences | Données biométriques |

## Ce qui est stocké

### AsyncStorage
```typescript
// Clés utilisées
'golivra_session_token'   // Token de session (Bearer)
'golivra_cart'            // Panier hors-ligne
'golivra_preferences'     // Préférences utilisateur
'golivra_favorites'       // Cache favoris
```

### SecureStore (optionnel)
```typescript
// Si la biométrie est activée
'golivra_session_token'   // Copie chiffrée du token
'golivra_biometric_lock_enabled' // Flag verrouillage biométrique
```

## Module SafeStore

`lib/safe-store.ts` est une couche d'abstraction qui détecte automatiquement si SecureStore est disponible :

```typescript
import { safeGetItem, safeSetItem } from '@/lib/safe-store';

// Lecture avec fallback AsyncStorage
const token = await safeGetItem('golivra_session_token');
await safeSetItem('golivra_session_token', token);
```

Si SecureStore n'est pas disponible (simulateur iOS, web), le module utilise AsyncStorage.

## Verrouillage biométrique

L'application propose un verrouillage biométrique optionnel (`lib/biometric-lock.ts`) :

| Fonction | Description |
|----------|-------------|
| `isBiometricAvailable()` | Vérifie si l'appareil supporte la biométrie |
| `biometricLockLabel()` | Récupère le type (Face ID, Touch ID, Empreinte) |
| `enableBiometricLock()` | Active et stocke le flag |
| `disableBiometricLock()` | Désactive |
| `authenticate()` | Déclenche l'authentification biométrique |

L'écran de verrouillage biométrique est implémenté dans `components/biometric-app-gate.tsx`.

## Gestion de session

`lib/session-store.ts` (basé sur Zustand + AsyncStorage) gère :

```typescript
// Hydratation au démarrage
await sessionStore.persist.rehydrate();

// Connexion
sessionStore.getState().setSession(token, user);

// Déconnexion
sessionStore.getState().clearSession();
await AsyncStorage.removeItem('golivra_session_token');
```

## Recommandations

- Ne pas stocker de données sensibles (mots de passe, codes PIN) dans AsyncStorage.
- Activer SecureStore pour le token si disponible.
- La biométrie est optionnelle : l'utilisateur choisit dans les paramètres.

---

*Voir aussi : [state-management.md](./state-management.md), [build.md](./build.md).*
