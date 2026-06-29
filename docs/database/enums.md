# Types ENUM (base de données)

Le schéma GoLivra v3 définit **14 types ENUM personnalisés** qui régissent les statuts et classifications de toute la plateforme.

---

## `role_nom` — Rôles utilisateurs

```sql
CREATE TYPE role_nom AS ENUM (
  'client',                  -- Utilisateur final
  'restaurateur',            -- Propriétaire de restaurant
  'commercant',              -- Propriétaire de boutique
  'admin',                   -- Administrateur GoLivra
  'livreur',                 -- Agent de livraison
  'gestionnaire_logistique'  -- Gestionnaire entreprise logistique
);
```

> Le rôle `vendeur` existait en v2 et a été supprimé.

---

## `etablissement_type` — Types d'établissements

```sql
CREATE TYPE etablissement_type AS ENUM (
  'restaurant',   -- Vend des plats / boissons
  'boutique',     -- Vend des articles physiques
  'logistique'    -- Entreprise partenaire livreurs
);
```

---

## `etablissement_statut` — Statuts de modération

```sql
CREATE TYPE etablissement_statut AS ENUM (
  'en_attente',    -- En attente de validation admin
  'en_examen',     -- En cours d'examen par un admin
  'active',        -- Validé et actif
  'suspendue',     -- Suspendu (par admin)
  'rejetee'        -- Rejeté (avec raison_rejet)
);
```

Cycle : `en_attente → en_examen → active` ou `rejetee`. `active → suspendue`.

---

## `sous_commande_statut` — Statuts sous-commandes

```sql
CREATE TYPE sous_commande_statut AS ENUM (
  'en_attente',
  'acceptee',
  'refusee',
  'en_preparation',
  'prete',
  'collectee',
  'livree',
  'annulee',
  'remboursee'
);
```

Flux normal : `en_attente → acceptee → en_preparation → prete → collectee → livree`.
Flux échec : `en_attente → refusee` ou `annulee`.
Flux remboursement : `acceptee → annulee → remboursee` ou `livree → remboursee`.

---

## `commande_statut` — Statuts commande principale

```sql
CREATE TYPE commande_statut AS ENUM (
  'en_attente',
  'partiellement_acceptee',
  'acceptee',
  'en_preparation',
  'prete',
  'en_livraison',
  'livree',
  'partiellement_livree',
  'annulee',
  'remboursee'
);
```

Ce statut est **recalculé automatiquement** par le trigger `recalc_statut_commande()` en fonction des statuts des sous-commandes.

---

## `mode_livraison` — Modes de livraison

```sql
CREATE TYPE mode_livraison AS ENUM (
  'golivra',   -- Livreur GoLivra ou entreprise logistique
  'propre'     -- L'établissement livre lui-même
);
```

Note : en pratique, `resolveModeLivraison()` dans `order.service.js` retourne **toujours** `'golivra'`.

---

## `livraison_statut` — Statuts livraisons

```sql
CREATE TYPE livraison_statut AS ENUM (
  'en_attente',
  'attribuee',
  'en_collecte',
  'collectee',
  'en_route',
  'livree',
  'echec',
  'annulee'
);
```

---

## `methode_paiement` — Méthodes de paiement

```sql
CREATE TYPE methode_paiement AS ENUM (
  'especes',
  'airtel_money',
  'mtn_money',
  'mobile_money_autre',
  'carte_bancaire',
  'portefeuille_golivra'
);
```

Clients (Mobile Money) : `airtel_money`, `mtn_money`. Tous les modes : `especes`, `mobile_money_autre`, `carte_bancaire`, `portefeuille_golivra`.

---

## `paiement_statut` — Statuts paiements

```sql
CREATE TYPE paiement_statut AS ENUM (
  'en_attente',
  'valide',
  'echoue',
  'rembourse',
  'partiel'
);
```

---

## `otp_statut` — Statuts OTP

```sql
CREATE TYPE otp_statut AS ENUM (
  'en_attente',
  'verifie',
  'expire'
);
```

---

## `notification_type` — Types de notifications

```sql
CREATE TYPE notification_type AS ENUM (
  'commande_nouvelle',
  'commande_acceptee',
  'commande_refusee',
  'commande_prete',
  'commande_livree',
  'livraison_statut',
  'paiement',
  'promotion',
  'moderation',
  'system',
  'message'
);
```

---

## `adresse_type` — Types d'adresses

```sql
CREATE TYPE adresse_type AS ENUM (
  'domicile',
  'bureau',
  'autre'
);
```

---

## `transaction_type` — Types de transactions portefeuille

```sql
CREATE TYPE transaction_type AS ENUM (
  'credit',
  'debit',
  'commission_golivra',
  'commission_logistique',
  'remboursement',
  'gain_livraison',
  'bonus'
);
```

---

## Résumé visuel des cycles de statuts

```mermaid
stateDiagram-v2
    [*] --> en_attente: création
    en_attente --> acceptee
    en_attente --> refusee
    acceptee --> en_preparation
    en_preparation --> prete
    prete --> collectee
    collectee --> en_route
    en_route --> livree
    en_route --> echec
    echec --> en_attente: retry
    livree --> [*]
```

---

*Voir aussi : [overview.md](./overview.md), [tables.md](./tables.md), [triggers.md](./triggers.md).*
