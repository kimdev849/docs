# Triggers et fonctions automatiques

Le schéma GoLivra inclut **7 triggers** qui automatise des opérations de maintenance. Ils garantissent que certaines données sont toujours cohérentes sans intervention applicative.

---

## F1. `set_updated_at()` — Mise à jour automatique du timestamp

**Sur** : `utilisateurs`, `otp`, `adresses`, `restaurants`, `boutiques`, `entreprises_logistiques`, `plats`, `articles`, `paniers`, `panier_items`, `commandes`, `sous_commandes`, `livreurs`, `tournees`, `livraisons`, `paiements`, `portefeuilles`, `codes_promo`, `parametres_systeme`.

```sql
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger BEFORE UPDATE sur chaque table listée
CREATE TRIGGER trg_<table>_updated_at
BEFORE UPDATE ON <table>
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
```

**Effet** : à chaque `UPDATE`, la colonne `updated_at` est automatiquement mise à la date courante. Les développeurs n'ont **jamais besoin** de la gérer manuellement.

> ⚠️ `categories_plats` et `categories_articles` n'ont **pas** ce trigger (pas de colonne `updated_at` dans le schéma v3).

---

## F2. `recalc_statut_commande()` — Recalcul automatique du statut commande

**Sur** : `INSERT OR UPDATE OF statut` sur `sous_commandes`.

```sql
CREATE TRIGGER trg_recalc_statut_commande
AFTER INSERT OR UPDATE OF statut ON sous_commandes
FOR EACH ROW EXECUTE FUNCTION recalc_statut_commande();
```

**Logique** : le statut de la **commande principale** est recalculé à partir des statuts de **toutes** ses sous-commandes :

| Condition sur les sous-commandes | Statut commande |
|----------------------------------|----------------|
| Toutes `livree` | `livree` |
| Au moins une `livree`, pas toutes | `partiellement_livree` |
| Toutes `annulee` + `refusee` | `annulee` |
| Au moins une `prete` | `prete` |
| Au moins une `en_preparation` | `en_preparation` |
| Toutes acceptées | `acceptee` |
| Au moins une acceptée | `partiellement_acceptee` |
| Sinon | `en_attente` |

**Conséquence** : les services n'ont **jamais besoin** de mettre à jour le statut de la commande principale eux-mêmes. C'est fait automatiquement dès qu'une sous-commande change.

---

## F3. `increment_nb_ventes()` — Compteur de ventes auto-incrémenté

**Sur** : `INSERT` sur `sous_commande_items`.

```sql
CREATE TRIGGER trg_increment_nb_ventes
AFTER INSERT ON sous_commande_items
FOR EACH ROW EXECUTE FUNCTION increment_nb_ventes();
```

**Logique** :
- Si `plat_id` → `UPDATE plats SET nb_ventes = nb_ventes + NEW.quantite`
- Si `article_id` → `UPDATE articles SET nb_ventes = nb_ventes + NEW.quantite`

À chaque insertion d'une ligne de sous-commande, le compteur de ventes du produit est incrémenté. Les services n'ont pas à le gérer.

---

## F4. `update_note_*()` — Notes moyennes automatiques

**Sur** : `avis_restaurants`, `avis_boutiques`, `avis_plats`, `avis_articles`, `avis_livreurs`.

```sql
-- Exemple pour restaurants
CREATE TRIGGER trg_update_note_restaurant
AFTER INSERT OR UPDATE ON avis_restaurants
FOR EACH ROW EXECUTE FUNCTION update_note_restaurant();
```

**Logique** : à chaque nouvel avis ou modification, recalcule :
```sql
UPDATE restaurants SET
  note_moyenne = COALESCE(AVG(note) des avis, 0),
  nb_avis      = COUNT(*) des avis
WHERE id = NEW.restaurant_id;
```

Les 5 entités notées (restaurants, boutiques, plats, articles, livreurs) ont chacune leur trigger équivalent. Les `note_moyenne` et `nb_avis` sont donc **toujours à jour**.

---

## F5. `update_stats_livreur()` — Stats du livreur auto-mises à jour

**Sur** : `INSERT OR UPDATE` sur `avis_livreurs`.

```sql
CREATE TRIGGER trg_update_stats_livreur
AFTER INSERT OR UPDATE ON avis_livreurs
FOR EACH ROW EXECUTE FUNCTION update_stats_livreur();
```

**Logique** : recalcule les stats du livreur :
- `note_moyenne` = AVG des avis
- `nb_livraisons_total` = COUNT(*) des livraisons
- `nb_livraisons_reussies` = COUNT(*) des livraisons avec statut `livree`

---

## F6. `calc_commission_sous_commande()` — Commission auto-calculée

**Sur** : `BEFORE INSERT` sur `sous_commandes`.

```sql
CREATE TRIGGER trg_calc_commission
BEFORE INSERT ON sous_commandes
FOR EACH ROW EXECUTE FUNCTION calc_commission_sous_commande();
```

**Logique** :
1. Charge le `commission_pct` du restaurant ou de la boutique.
2. Calcule `commission_ttc = ROUND(sous_total * taux / 100, 0)`.
3. Calcule `montant_etablissement = sous_total - commission_ttc`.

Les 3 colonnes sont pré-remplies **avant** l'insertion. Le service de commande n'a pas à les calculer manuellement.

---

## F7. `ensure_base_roles()` — Initialisation des rôles

**Appelée** : au démarrage du serveur (`server.js` → `ensureBaseRoles()`).

```sql
CREATE OR REPLACE FUNCTION ensure_base_roles()
RETURNS VOID AS $$
BEGIN
  INSERT INTO roles (nom) VALUES ('client'), ('restaurateur'), ...
  ON CONFLICT (nom) DO NOTHING;
END;
$$ LANGUAGE plpgsql;
```

Idempotent : insère les rôles manquants, ne duplique pas les existants.

---

## Résumé

| # | Trigger | Déclencheur | Effet |
|---|---------|-------------|-------|
| F1 | `set_updated_at` | BEFORE UPDATE sur 19 tables | `updated_at = NOW()` |
| F2 | `recalc_statut_commande` | AFTER INSERT/UPDATE statut sous_commandes | Recalcule `commandes.statut` |
| F3 | `increment_nb_ventes` | AFTER INSERT sous_commande_items | Incrémente `nb_ventes` plats/articles |
| F4 | `update_note_*` (×5) | AFTER INSERT/UPDATE avis_* | Recalcule `note_moyenne` + `nb_avis` |
| F5 | `update_stats_livreur` | AFTER INSERT/UPDATE avis_livreurs | Recalcule stats livreur |
| F6 | `calc_commission_sous_commande` | BEFORE INSERT sous_commandes | Calcule commission + montant_net |
| F7 | `ensure_base_roles` | Appel serveur (démarrage) | Insère rôles de base si manquants |

**Règle** : si une donnée peut être dérivée automatiquement, un trigger doit s'en charger. Les services ne doivent pas dupliquer cette logique.

---

*Voir aussi : [overview.md](./overview.md), [enums.md](./enums.md), [migrations.md](./migrations.md).*
