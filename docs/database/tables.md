# Dictionnaire des tables

Ce document décrit chaque table du schéma GoLivra v3. Pour le diagramme de relations, voir [schema-diagram.md](./schema-diagram.md). Pour les types ENUM, voir [enums.md](./enums.md).

---

## 1. `roles`
Définition des rôles utilisateurs.

| Colonne | Type | Contrainte | Description |
|---------|------|------------|-------------|
| `id` | UUID | PK DEFAULT uuid_generate_v4() | |
| `nom` | role_nom | UNIQUE NOT NULL | Nom du rôle |
| `description` | TEXT | | Description |
| `created_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |

**Données initiales** : `client`, `restaurateur`, `commercant`, `admin`, `livreur`, `gestionnaire_logistique`.

---

## 2. `utilisateurs`
Tous les utilisateurs de la plateforme (tous rôles confondus).

| Colonne | Type | Contrainte | Description |
|---------|------|------------|-------------|
| `id` | UUID | PK | |
| `telephone` | VARCHAR(20) | NOT NULL UNIQUE | Format +242XXXXXXXXX |
| `nom` | VARCHAR(100) | NOT NULL | Nom de famille |
| `prenom` | VARCHAR(100) | | Prénom |
| `email` | VARCHAR(255) | UNIQUE | Email (optionnel) |
| `mot_de_passe_hash` | TEXT | NOT NULL | Hash bcrypt |
| `role_id` | UUID | NOT NULL FK→roles | |
| `avatar` | BYTEA | | Avatar binaire |
| `avatar_mime` | VARCHAR(50) | | MIME type avatar |
| `est_actif` | BOOLEAN | NOT NULL DEFAULT TRUE | Compte actif |
| `est_verifie` | BOOLEAN | NOT NULL DEFAULT FALSE | Téléphone confirmé OTP |
| `est_approuve` | BOOLEAN | NOT NULL DEFAULT FALSE | Validation admin (vendeurs) |
| `raison_rejet` | TEXT | | Motif de rejet |
| `derniere_connexion` | TIMESTAMPTZ | | |
| `langue` | VARCHAR(10) | NOT NULL DEFAULT 'fr' | |
| `created_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |
| `updated_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |

**Index** : telephone, role_id, est_actif, est_approuve.

---

## 3. `otp`
Codes OTP pour vérification téléphone.

| Colonne | Type | Contrainte | Description |
|---------|------|------------|-------------|
| `id` | UUID | PK | |
| `telephone` | VARCHAR(20) | NOT NULL | |
| `code` | VARCHAR(10) | NOT NULL | Code à 6 chiffres |
| `statut` | otp_statut | NOT NULL DEFAULT 'en_attente' | |
| `tentatives` | SMALLINT | NOT NULL DEFAULT 0 | |
| `expire_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW()+10min | |
| `created_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |
| `updated_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |

---

## 4. `sessions`
Jetons de session opaque.

| Colonne | Type | Contrainte | Description |
|---------|------|------------|-------------|
| `id` | UUID | PK | |
| `utilisateur_id` | UUID | NOT NULL FK→utilisateurs CASCADE | |
| `token_hash` | TEXT | NOT NULL UNIQUE | SHA-256 du token |
| `appareil` | VARCHAR(255) | | |
| `ip_address` | INET | | |
| `user_agent` | TEXT | | |
| `expire_at` | TIMESTAMPTZ | NOT NULL | ~30 jours |
| `revoque` | BOOLEAN | NOT NULL DEFAULT FALSE | |
| `created_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |

---

## 5. `adresses`
Adresses de livraison des utilisateurs.

| Colonne | Type | Contrainte | Description |
|---------|------|------------|-------------|
| `id` | UUID | PK | |
| `utilisateur_id` | UUID | FK→utilisateurs CASCADE | |
| `libelle` | VARCHAR(100) | | Nom (ex. "Maison", "Bureau") |
| `type` | adresse_type | NOT NULL DEFAULT 'domicile' | |
| `ligne1` | TEXT | NOT NULL | Description principale |
| `ligne2` | TEXT | | Complément |
| `quartier` | VARCHAR(100) | | Quartier Brazzaville |
| `ville` | VARCHAR(100) | NOT NULL DEFAULT 'Brazzaville' | |
| `pays` | VARCHAR(100) | NOT NULL DEFAULT 'Congo' | |
| `latitude` | DECIMAL(10,8) | | |
| `longitude` | DECIMAL(11,8) | | |
| `est_principale` | BOOLEAN | NOT NULL DEFAULT FALSE | |
| `instructions` | TEXT | | "Portail bleu, sonner 2 fois" |
| `point_reperes` | TEXT | | "en face station Puma" |
| `created_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |
| `updated_at` | TIMESTAMPTZ | NOT NULL DEFAULT NOW() | |

---

## 6. `restaurants` / `boutiques` / `entreprises_logistiques`

Même structure de base. Différences clés :

| Colonne | Restaurant | Boutique | Entreprise logistique |
|---------|------------|----------|----------------------|
| `proprietaire_id` | FK→utilisateurs | FK→utilisateurs | `gestionnaire_id` FK→utilisateurs |
| `categorie_id` | →categories_restaurants | →categories_boutiques | — |
| `delai_*` | `delai_preparation_min` (20) | `delai_livraison_min` (30) | — |
| `commission_pct` | 5% | 5% | 15% (sur frais livraison) |
| `livraison_propre` | BOOLEAN | BOOLEAN | — |
| `zone_activite` | — | — | VARCHAR(200) |

Colonnes communes : nom, description, telephone, email, logo, banniere, statut, est_ouvert, horaires (JSONB), adresse, lat/lng, rayon_livraison_km, note_moyenne, nb_avis, tags, documents_url, note_moderation, approuve_par, approuve_at.

---

## 7. `plats` / `articles`

Catalogue produit par type d'établissement.

| Colonne | Plats | Articles |
|---------|-------|----------|
| FK parent | `restaurant_id` | `boutique_id` |
| `categorie_id` | →categories_plats | →categories_articles |
| Images | `images_urls TEXT[]` | `images_urls TEXT[]` + `images BYTEA[]` |
| Stock | `INTEGER` (NULL=illimité) | `INTEGER` (NULL=illimité) |
| Spécifique | `allergenes TEXT[]` | `reference, unite, type_produit, etat_produit, marque, poids_kg, dimensions JSONB` |
| Options | JSONB (taille, cuisson) | JSONB (couleur, taille) |
| Prix | `prix`, `prix_promo` + dates promo | Même chose |

Champs communs : nom, description, prix, prix_promo, promo_debut_at, promo_fin_at, est_disponible, est_en_vedette, options JSONB, note_moyenne, nb_avis, nb_ventes, nb_vues, nb_clics.

---

## 8. `paniers` / `panier_items`

Un panier **unique par utilisateur** (`utilisateur_id UNIQUE`).

`panier_items` : chaque ligne référence soit un `plat_id`, soit un `article_id` (CHECK). Le `prix_unitaire` est un **snapshot** au moment de l'ajout.

---

## 9. `commandes`
Commande principale. Numéro auto-généré `CMD-XXXXXXXX`.

| Colonne | Type | Note |
|---------|------|------|
| `numero` | VARCHAR(20) UNIQUE | Auto MD5 |
| `client_id` | FK→utilisateurs | |
| `statut` | commande_statut | Recalculé par trigger |
| `sous_total`, `frais_livraison_total`, `remise_totale`, `total` | DECIMAL(12,2) | |
| `methode_paiement` | methode_paiement | |
| `adresse_livraison_snapshot` | JSONB | Snapshot immuable |
| `acceptee_at`, `livree_at`, `annulee_at` | TIMESTAMPTZ | |

---

## 10. `sous_commandes` / `sous_commande_items`

Éclatement par établissement. Chaque sous-commande référence soit un `restaurant_id`, soit un `boutique_id` (CHECK). `sous_commande_items` contient le **snapshot immuable** des produits (nom_produit, prix_unitaire).

---

## 11. `livreurs`
Affiliation mutuellement exclusive (CHECK) : entreprise_logistique_id / restaurant_id / boutique_id / aucun (livreur GoLivra indépendant).

---

## 12. `livraisons`
Peut être de type `commande` (lié à une sous-commande) ou `externe` (livraison directe créée par un vendeur).

---

## 13. `paiements`, `commissions`, `portefeuilles`, `transactions_portefeuille`

Tables financières. Voir [payments/overview.md](../payments/overview.md) pour le détail du flux.

`portefeuilles.solde CHECK(solde >= 0)` — le solde ne peut jamais être négatif.

---

## 14. Vues

| Vue | Rôle |
|-----|------|
| `v_commandes` | Commandes avec nom client, nb sous-commandes, établissements |
| `v_sous_commandes` | Sous-commandes avec commande, client, établissement, livraison |
| `v_stats_restaurants` | CA brut, commissions, revenus net par restaurant |
| `v_stats_boutiques` | CA brut, commissions, revenus net par boutique |
| `v_livreurs_disponibles` | Livreurs disponibles avec type d'affiliation |
| `v_kpi_admin` | KPI globaux (nb clients, commandes du jour, CA, commissions) |

---

*Voir aussi : [schema-diagram.md](./schema-diagram.md), [enums.md](./enums.md), [triggers.md](./triggers.md).*
