# Modèle d'authentification — Pourquoi des sessions opaques (pas de JWT)

Ce document explique le choix architectural de l'authentification par sessions opaques plutôt que par JWT.

## Pourquoi pas de JWT

Le JWT (JSON Web Token) est le standard le plus répandu pour les API modernes. GoLivra a choisi de **ne pas l'utiliser** pour les raisons suivantes :

### 1. Révocabilité immédiate

Avec un JWT, une fois le token émis, il est valide jusqu'à son expiration (souvent 15 min à 1h). Pour révoquer un JWT avant son expiration, il faut :
- Tenir une **blacklist côté serveur** (ce qui tue l'intérêt du JWT « sans état »).
- Ou accepter un délai avant que le token n'expire.

Avec les sessions opaques de GoLivra :
```sql
UPDATE sessions SET revoque = TRUE WHERE utilisateur_id = '...';
```
→ La révocation est **instantanée et définitive**.

### 2. Pas de secret partagé

Un JWT nécessite une clé secrète de signature. Si elle fuit (log, déploiement, repo), tous les tokens peuvent être forgés. Le token opaque de GoLivra est :
- Généré par `crypto.randomBytes(32)` (aléatoire cryptographique).
- Hashé en base (SHA-256).
- Le hash seul ne permet pas de reconstituer le token.

### 3. Contrôle côté serveur

Les sessions opaques permettent de :
- Savoir **combien de sessions** un utilisateur a actives.
- Les **lister** et les **révoquer sélectivement**.
- Associer des métadonnées à chaque session (IP, appareil, user-agent).
- Imposer une **rotation** après changement de mot de passe.

## Contreparties

| Critère | JWT | Session opaque |
|---------|-----|----------------|
| Requête DB par appel | 0 (décodage local) | 3 (session + user + rôle) |
| Révocabilité | Blacklist ou délai | Immédiate |
| Scalabilité horizontal | Excellente (sans état) | Session store partagé (DB) |
| Poids du token | 1-2 KB | 64 caractères |
| Expiration | Dans le token | En base |

## Ce que GoLivra fait pour mitiger le coût DB

1. **Index** sur `sessions.token_hash` (UNIQUE) + `sessions.utilisateur_id`.
2. **Expiration automatique** (30 jours) : les sessions expirées sont ignorées sans pénalité.
3. **Cache** potentiel (Redis) si la charge le justifie — mais pas encore implémenté.

## Conclusion

Le JWT est excellent pour des API à très haute volumétrie où la révocation n'est pas critique. Pour GoLivra — marketplace avec argent, rôles multiples, et besoin de contrôle fin — les **sessions opaques** sont le bon choix.

---

*Voir aussi : [backend/authentication.md](../backend/authentication.md), [trust-boundaries.md](./trust-boundaries.md), [secrets.md](./secrets.md).*
