# Diagramme du schéma de base de données

## Vue macro (entités principales)

```mermaid
erDiagram
    roles ||--o{ utilisateurs : "a"
    utilisateurs ||--o{ sessions : "a"
    utilisateurs ||--o{ otp : "genere"
    utilisateurs ||--o{ adresses : "a"
    utilisateurs ||--o{ restaurants : "possede"
    utilisateurs ||--o{ boutiques : "possede"
    utilisateurs ||--o{ entreprises_logistiques : "gere"
    utilisateurs ||--o{ livreurs : "est"
    utilisateurs ||--o{ paniers : "a"
    utilisateurs ||--o{ commandes : "passe"
    utilisateurs ||--o{ portefeuilles : "a"
    utilisateurs ||--o{ notifications : "recoit"

    categories_restaurants ||--o{ restaurants : "classifie"
    categories_boutiques ||--o{ boutiques : "classifie"

    restaurants ||--o{ categories_plats : "a"
    restaurants ||--o{ plats : "vend"
    restaurants ||--o{ avis_restaurants : "recoit"
    restaurants ||--o{ favoris_restaurants : "est_favori"
    restaurants ||--o{ sous_commandes : "est_source"
    restaurants ||--o{ livraisons : "collecte"
    restaurants ||--o{ livreurs : "emploie"
    restaurants ||--o{ commissions : "genere"

    boutiques ||--o{ categories_articles : "a"
    boutiques ||--o{ articles : "vend"
    boutiques ||--o{ avis_boutiques : "recoit"
    boutiques ||--o{ favoris_boutiques : "est_favori"
    boutiques ||--o{ sous_commandes : "est_source"
    boutiques ||--o{ livraisons : "collecte"
    boutiques ||--o{ livreurs : "emploie"
    boutiques ||--o{ commissions : "genere"

    categories_plats ||--o{ plats : "contient"
    categories_articles ||--o{ articles : "contient"

    plats ||--o{ panier_items : "reference"
    plats ||--o{ sous_commande_items : "snapshot"
    plats ||--o{ avis_plats : "recoit"
    plats ||--o{ favoris_plats : "est_favori"

    articles ||--o{ panier_items : "reference"
    articles ||--o{ sous_commande_items : "snapshot"
    articles ||--o{ avis_articles : "recoit"
    articles ||--o{ favoris_articles : "est_favori"

    paniers ||--o{ panier_items : "contient"
    panier_items }o--|| plats : "plat_id"
    panier_items }o--|| articles : "article_id"

    commandes ||--o{ sous_commandes : "eclatee_en"
    commandes ||--o{ paiements : "payee_par"
    commandes }o--|| adresses : "livraison"
    commandes }o--|| codes_promo : "utilise"

    sous_commandes ||--o{ sous_commande_items : "contient"
    sous_commandes ||--o{ livraisons : "genere"
    sous_commandes ||--o{ commissions : "genere"
    sous_commandes }o--|| restaurants : "restaurant_id"
    sous_commandes }o--|| boutiques : "boutique_id"

    livraisons }o--|| livreurs : "assuree_par"
    livraisons }o--|| tournees : "appartient"
    livraisons ||--o{ avis_livreurs : "evaluee"
    livraisons }o--|| entreprises_logistiques : "entreprise_logistique_id"

    livreurs }o--|| entreprises_logistiques : "affilie_a"
    livreurs ||--o{ positions_livreurs : "historique"

    portefeuilles ||--o{ transactions_portefeuille : "historique"

    codes_promo ||--o{ utilisations_code_promo : "utilisations"
```

## Flux financier

```mermaid
erDiagram
    commandes ||--|| paiements : "1:1 (commande → paiement)"
    paiements {
        UUID id PK
        UUID commande_id FK
        UUID utilisateur_id FK
        DECIMAL montant
        methode_paiement methode
        paiement_statut statut
        TEXT reference_externe
    }

    paiements ||--o{ escrows : "genere"
    escrows {
        UUID id PK
        UUID commande_id FK
        UUID paiement_id FK
        TEXT statut
        DECIMAL montant
        DECIMAL montant_marchand
        DECIMAL montant_livreur
        DECIMAL commission
    }

    portefeuilles ||--o{ transactions_portefeuille : "mouvements"
    commissions {
        UUID id PK
        UUID sous_commande_id FK
        VARCHAR type
        DECIMAL montant
        BOOLEAN est_verse
    }
```

## Clusters de tables par domaine

| Domaine | Tables |
|---------|--------|
| **Identité** | `roles`, `utilisateurs`, `otp`, `sessions` |
| **Adresses** | `adresses` |
| **Etablissements** | `categories_restaurants`, `restaurants`, `categories_plats` |
| | `categories_boutiques`, `boutiques`, `categories_articles` |
| | `entreprises_logistiques` |
| **Catalogue** | `plats`, `articles` |
| **Panier** | `paniers`, `panier_items` |
| **Commandes** | `commandes`, `sous_commandes`, `sous_commande_items` |
| **Livraison** | `livreurs`, `tournees`, `livraisons`, `positions_livreurs` |
| **Finance** | `paiements`, `commissions`, `portefeuilles`, `transactions_portefeuille` |
| **Avis** | `avis_restaurants`, `avis_plats`, `avis_boutiques`, `avis_articles`, `avis_livreurs` |
| **Favoris** | `favoris_restaurants`, `favoris_boutiques`, `favoris_plats`, `favoris_articles` |
| **Promos** | `codes_promo`, `utilisations_code_promo` |
| **Notifications** | `notifications` |
| **Admin** | `logs_admin`, `parametres_systeme` |
| **Observabilité** | Tables ajoutées par amendments (incidents, endpoint_health...) |

## Contraintes CHECK notables

Plusieurs contraintes SQL garantissent l'intégrité au niveau applicatif :

| Table | Contrainte | Règle |
|-------|-----------|-------|
| `panier_items` | `chk_panier_item_produit` | Exactement un de `plat_id` OU `article_id` |
| `panier_items` | `chk_panier_item_etablissement` | Etablissement cohérent avec le produit |
| `sous_commandes` | `chk_sc_etablissement` | Exactement un de `restaurant_id` OU `boutique_id` |
| `sous_commande_items` | `chk_sci_produit` | Plat ou article (ou aucun si produit supprimé) |
| `livreurs` | `chk_livreur_affiliation` | Mutuellement exclusif : entreprise_logistique / restaurant / boutique |
| `livraisons` | `chk_livraison_type_commande` | `commande` → sous_commande_id requis |
| `livraisons` | `chk_livraison_type_valeur` | type_livraison IN ('commande', 'externe') |
| `avis_*` | `UNIQUE(client, sous_commande)` | Un avis par client par commande |
| `portefeuilles` | `CHECK(solde >= 0)` | Solde jamais négatif |

---

*Voir aussi : [overview.md](./overview.md), [tables.md](./tables.md), [enums.md](./enums.md), [triggers.md](./triggers.md).*
