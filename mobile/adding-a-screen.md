# Application Mobile — Ajouter un écran

Guide pas à pas pour ajouter un écran à l'application mobile GoLivra.

## 1. Créer le fichier

expo-router utilise la structure fichier comme routes. Dans `app/`, créez votre fichier :

```bash
# Exemple : écran de détails d'une commande client
touch app/order/[id].tsx
```

La route sera accessible à `/order/123`.

## 2. Structure de base

```typescript
import { View, Text, StyleSheet } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { Screen } from '@/components/screen';

export default function OrderDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  
  return (
    <Screen>
      <Text>Commande {id}</Text>
    </Screen>
  );
}
```

## 3. Connexion à l'API

```typescript
import { useQuery } from '@tanstack/react-query';
import { apiFetch } from '@/lib/api';

export default function OrderDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  
  const { data, isLoading } = useQuery({
    queryKey: ['order', id],
    queryFn: () => apiFetch(`/orders/${id}`),
  });
  
  if (isLoading) return <ScreenLoadState />;
  // ...
}
```

## 4. Où placer le fichier

| Route | Dossier |
|-------|---------|
| Écran client | `app/(tabs)/` ou `app/` |
| Écran vendeur | `app/vendor/` |
| Écran livreur | `app/courier/` |
| Modale | `app/` avec `_layout.tsx` en Stack |

## 5. Ajouter la navigation

```typescript
import { router } from 'expo-router';

// Redirection vers le nouvel écran
router.push(`/order/${orderId}`);
```

## 6. Mettre à jour la documentation

Si l'écran expose une nouvelle fonctionnalité métier, référencer dans le README et ajouter des notes dans `docs/mobile/routing.md`.

## Structure d'un écran typique

```typescript
import { View, Text, ScrollView } from 'react-native';
import { useLocalSearchParams, Stack } from 'expo-router';
import { Screen } from '@/components/screen';
import { ThemedText } from '@/components/themed-text';
import { useAppColors } from '@/hooks/use-app-colors';
import { useQuery } from '@tanstack/react-query';
import { apiFetch } from '@/lib/api';

export default function MyScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const colors = useAppColors();
  
  const { data, isLoading, error } = useQuery({
    queryKey: ['resource', id],
    queryFn: () => apiFetch(`/resource/${id}`),
  });
  
  return (
    <>
      <Stack.Screen options={{ title: 'Mon écran' }} />
      <Screen>
        <ScrollView>
          {isLoading ? (
            <ActivityIndicator />
          ) : error ? (
            <ThemedText>Erreur</ThemedText>
          ) : (
            <ThemedText>{data}</ThemedText>
          )}
        </ScrollView>
      </Screen>
    </>
  );
}
```

---

*Voir aussi : [structure.md](./structure.md), [routing.md](./routing.md), [state-management.md](./state-management.md).*
