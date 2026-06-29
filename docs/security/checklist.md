# Checklist de revue sécurité

Cette checklist est à appliquer avant chaque déploiement majeur et pour toute PR touchant aux domaines sensibles.

## Authentification & Sessions

- [ ] Les mots de passe sont hashés avec bcrypt (pas SHA, pas MD5)
- [ ] Les tokens de session sont générés avec `crypto.randomBytes(32)` (pas `Math.random()`)
- [ ] Les tokens sont hashés (SHA-256) en base — jamais stockés en clair
- [ ] Les sessions expirées sont ignorées (pas bloquantes)
- [ ] `logout` et `change-password` révoquent les sessions explicitement

## API

- [ ] Toutes les routes sensibles ont `authMiddleware` + `requireRoles`
- [ ] Aucune route admin n'est accessible sans rôle `admin`
- [ ] `optionalAuthMiddleware` ne renvoie jamais 401
- [ ] Les bodies JSON sont limités (15 MB)
- [ ] Rate limiting actif en production (global + OTP)
- [ ] CORS vérifié : pas de wildcard `*` en production

## Paiements

- [ ] Toute opération financière est idempotente
- [ ] Les webhooks PawaPay sont vérifiés HMAC
- [ ] Les montants sont en DECIMAL(12,2), pas en float
- [ ] `CHECK(solde >= 0)` sur la table portefeuilles
- [ ] Les retraits nécessitent approbation admin
- [ ] `PAYMENT_MODE=test` en développement uniquement

## Données

- [ ] Aucun secret dans les bundles clients (mobile, web)
- [ ] Les clés Supabase service_role ne sont que côté serveur
- [ ] Les logs ne contiennent pas de données sensibles (tokens, mots de passe)
- [ ] Les uploads sont validés (type MIME, taille)

## Déploiement

- [ ] `.env` et `.env.local` ne sont pas commités
- [ ] `NODE_ENV=production` en prod
- [ ] Helmet actif (headers de sécurité)
- [ ] TLS/HTTPS en production

## Revue de code

- [ ] Pas de `console.log` de données sensibles
- [ ] Pas de `try/catch` silencieux (sans `next(err)`)
- [ ] Les fonctions asynchrones ont `async/await` ou `.catch()` géré
- [ ] Pas de `any` en TypeScript (sauf exception documentée)
- [ ] Pas de commentaire de code mort (sauf TODO planifié)

---

*Voir aussi : [authentication-model.md](./authentication-model.md), [secrets.md](./secrets.md), [payments-security.md](./payments-security.md).*
