-- =============================================================
--  GoLivra — Schéma PostgreSQL v3.0
--  Plateforme de commerce & livraison locale — Brazzaville, Congo
--  Supabase / PostgreSQL
--
--  Fichier : racine du workspace (PostgreSQL natif)
--
--  CHANGEMENTS v3 :
--    - Boutique ≠ Restaurant (tables, catégories et produits séparés)
--    - Rôle 'vendeur' supprimé → 'restaurateur' et 'commercant'
--    - Entreprise logistique autonome (gère ses propres livreurs)
--    - Mode livraison libre (boutique/resto livrent hors GoLivra)
--    - Pas d'abonnements
--    - FCM supprimé — notifications gérées autrement
--    - avatar_url → avatar (BYTEA) pour stockage binaire Supabase
--    - Panier mixte (resto + boutique) autorisé
-- =============================================================

-- ─────────────────────────────────────────────
-- 0. EXTENSIONS
-- ─────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
-- PostGIS optionnel (activer dans Supabase → Database → Extensions)
-- CREATE EXTENSION IF NOT EXISTS "postgis";


-- ─────────────────────────────────────────────
-- 1. TYPES ÉNUMÉRÉS
-- ─────────────────────────────────────────────

-- Rôles utilisateurs
-- 'vendeur' supprimé → remplacé par 'restaurateur' et 'commercant'
CREATE TYPE role_nom AS ENUM (
  'client',
  'restaurateur',   -- propriétaire d'un ou plusieurs restaurants
  'commercant',     -- propriétaire d'une ou plusieurs boutiques
  'admin',
  'livreur',
  'gestionnaire_logistique'  -- gestionnaire d'une entreprise logistique partenaire
);

-- Type d'établissement :
--   'restaurant'  = vend des plats / boissons
--   'boutique'    = vend des articles physiques
--   'logistique'  = entreprise partenaire qui fournit des livreurs
CREATE TYPE etablissement_type AS ENUM ('restaurant', 'boutique', 'logistique');

-- Statuts de modération (validation manuelle admin)
CREATE TYPE etablissement_statut AS ENUM (
  'en_attente',
  'en_examen',
  'active',
  'suspendue',
  'rejetee'
);

-- Statuts sous-commandes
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

-- Statuts commande principale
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

-- Mode de livraison d'une sous-commande
-- 'golivra'  = livreur GoLivra ou partenaire logistique GoLivra
-- 'propre'   = l'établissement livre lui-même (hors GoLivra)
CREATE TYPE mode_livraison AS ENUM ('golivra', 'propre');

-- Statuts livraisons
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

-- Méthodes de paiement (contexte Congo/Brazzaville)
CREATE TYPE methode_paiement AS ENUM (
  'especes',
  'airtel_money',
  'mtn_money',
  'mobile_money_autre',
  'carte_bancaire',
  'portefeuille_golivra'
);

-- Statuts paiements
CREATE TYPE paiement_statut AS ENUM (
  'en_attente',
  'valide',
  'echoue',
  'rembourse',
  'partiel'
);

-- Statuts OTP
CREATE TYPE otp_statut AS ENUM ('en_attente', 'verifie', 'expire');

-- Types de notifications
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

-- Types d'adresses
CREATE TYPE adresse_type AS ENUM ('domicile', 'bureau', 'autre');

-- Types de transactions financières
CREATE TYPE transaction_type AS ENUM (
  'credit',
  'debit',
  'commission_golivra',
  'commission_logistique',
  'remboursement',
  'gain_livraison',
  'bonus'
);


-- ─────────────────────────────────────────────
-- 2. RÔLES
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS roles (
  id          UUID      PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom         role_nom  NOT NULL UNIQUE,
  description TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO roles (nom, description) VALUES
  ('client',       'Utilisateur final — passe des commandes'),
  ('restaurateur', 'Propriétaire de restaurant — gère menu et plats'),
  ('commercant',   'Propriétaire de boutique — gère catalogue et articles'),
  ('admin',        'Administrateur GoLivra — modère la plateforme'),
  ('livreur',      'Agent de livraison — collecte et livre les commandes'),
  ('gestionnaire_logistique', 'Gestionnaire d''une entreprise logistique — supervise ses livreurs')
ON CONFLICT (nom) DO NOTHING;


-- ─────────────────────────────────────────────
-- 3. UTILISATEURS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS utilisateurs (
  id                    UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  telephone             VARCHAR(20)  NOT NULL UNIQUE,  -- format +242XXXXXXXXX
  nom                   VARCHAR(100) NOT NULL,
  prenom                VARCHAR(100),
  email                 VARCHAR(255) UNIQUE,
  mot_de_passe_hash     TEXT         NOT NULL,
  role_id               UUID         NOT NULL REFERENCES roles(id),
  -- Avatar stocké en binaire (Supabase Storage / bytea)
  avatar                BYTEA,
  avatar_mime           VARCHAR(50),                   -- 'image/jpeg', 'image/png'…
  est_actif             BOOLEAN      NOT NULL DEFAULT TRUE,
  est_verifie           BOOLEAN      NOT NULL DEFAULT FALSE,  -- téléphone confirmé OTP
  -- Restaurateurs et commerçants validés manuellement par admin
  est_approuve          BOOLEAN      NOT NULL DEFAULT FALSE,
  raison_rejet          TEXT,
  derniere_connexion    TIMESTAMPTZ,
  langue                VARCHAR(10)  NOT NULL DEFAULT 'fr',
  created_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_utilisateurs_telephone    ON utilisateurs(telephone);
CREATE INDEX idx_utilisateurs_role_id      ON utilisateurs(role_id);
CREATE INDEX idx_utilisateurs_est_actif    ON utilisateurs(est_actif);
CREATE INDEX idx_utilisateurs_est_approuve ON utilisateurs(est_approuve);


-- ─────────────────────────────────────────────
-- 4. OTP
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS otp (
  id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  telephone  VARCHAR(20) NOT NULL,
  code       VARCHAR(10) NOT NULL,
  statut     otp_statut  NOT NULL DEFAULT 'en_attente',
  tentatives SMALLINT    NOT NULL DEFAULT 0,
  expire_at  TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '10 minutes'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_otp_telephone ON otp(telephone);
CREATE INDEX idx_otp_expire_at ON otp(expire_at);


-- ─────────────────────────────────────────────
-- 5. SESSIONS / TOKENS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sessions (
  id             UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id UUID        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  token_hash     TEXT        NOT NULL UNIQUE,
  appareil       VARCHAR(255),
  ip_address     INET,
  user_agent     TEXT,
  expire_at      TIMESTAMPTZ NOT NULL,
  revoque        BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_sessions_utilisateur_id ON sessions(utilisateur_id);
CREATE INDEX idx_sessions_expire_at      ON sessions(expire_at);


-- ─────────────────────────────────────────────
-- 6. ADRESSES
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS adresses (
  id             UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id UUID         REFERENCES utilisateurs(id) ON DELETE CASCADE,
  libelle        VARCHAR(100),
  type           adresse_type NOT NULL DEFAULT 'domicile',
  ligne1         TEXT         NOT NULL,
  ligne2         TEXT,
  quartier       VARCHAR(100),   -- ex: Centre-ville, Bacongo, Poto-Poto…
  ville          VARCHAR(100) NOT NULL DEFAULT 'Brazzaville',
  pays           VARCHAR(100) NOT NULL DEFAULT 'Congo',
  latitude       DECIMAL(10,8),
  longitude      DECIMAL(11,8),
  est_principale BOOLEAN      NOT NULL DEFAULT FALSE,
  instructions   TEXT,           -- ex: "Portail bleu, sonner 2 fois"
  point_reperes  TEXT,           -- ex: "en face station Puma"
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_adresses_utilisateur_id ON adresses(utilisateur_id);


-- ─────────────────────────────────────────────
-- 7a. CATÉGORIES DE RESTAURANTS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS categories_restaurants (
  id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom         VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  icone_url   TEXT,
  ordre       SMALLINT     NOT NULL DEFAULT 0,
  est_active  BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

INSERT INTO categories_restaurants (nom, ordre) VALUES
  ('Restaurant africain',    1),
  ('Fast Food',              2),
  ('Grillades & Brochettes', 3),
  ('Pizza & Pasta',          4),
  ('Boulangerie & Pâtisserie',5),
  ('Jus & Boissons',         6),
  ('Cuisine asiatique',      7),
  ('Végétarien',             8),
  ('Autre',                 99)
ON CONFLICT (nom) DO NOTHING;


-- ─────────────────────────────────────────────
-- 7b. CATÉGORIES DE BOUTIQUES
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS categories_boutiques (
  id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom         VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  icone_url   TEXT,
  ordre       SMALLINT     NOT NULL DEFAULT 0,
  est_active  BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

INSERT INTO categories_boutiques (nom, ordre) VALUES
  ('Épicerie & Alimentation', 1),
  ('Pharmacie',               2),
  ('Supermarché',             3),
  ('Mode & Vêtements',        4),
  ('Électronique',            5),
  ('Beauté & Soins',          6),
  ('Maison & Déco',           7),
  ('Librairie & Papeterie',   8),
  ('Sport',                   9),
  ('Autre',                  99)
ON CONFLICT (nom) DO NOTHING;


-- ─────────────────────────────────────────────
-- 8a. RESTAURANTS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS restaurants (
  id                   UUID                 PRIMARY KEY DEFAULT uuid_generate_v4(),
  proprietaire_id      UUID                 NOT NULL REFERENCES utilisateurs(id),
  categorie_id         UUID                 REFERENCES categories_restaurants(id),
  nom                  VARCHAR(200)         NOT NULL,
  description          TEXT,
  telephone            VARCHAR(20),
  email                VARCHAR(255),
  logo                 BYTEA,               -- image binaire
  logo_mime            VARCHAR(50),
  banniere             BYTEA,
  banniere_mime        VARCHAR(50),
  statut               etablissement_statut NOT NULL DEFAULT 'en_attente',
  est_ouvert           BOOLEAN              NOT NULL DEFAULT FALSE,
  horaires             JSONB,               -- {"lun":{"open":"08:00","close":"22:00"}, …}
  -- Localisation
  adresse_ligne1       TEXT,
  adresse_quartier     VARCHAR(100),
  adresse_ville        VARCHAR(100)         NOT NULL DEFAULT 'Brazzaville',
  adresse_pays         VARCHAR(100)         NOT NULL DEFAULT 'Congo',
  latitude             DECIMAL(10,8),
  longitude            DECIMAL(11,8),
  -- Règles commerciales
  commission_pct       DECIMAL(5,2)         NOT NULL DEFAULT 5.00,
  frais_livraison      DECIMAL(12,2)        NOT NULL DEFAULT 500.00,  -- FCFA
  montant_min_commande DECIMAL(12,2)        NOT NULL DEFAULT 1000.00,
  delai_preparation_min INTEGER             NOT NULL DEFAULT 20,
  rayon_livraison_km   DECIMAL(6,2)         NOT NULL DEFAULT 5.00,
  -- Livraison propre (hors GoLivra) autorisée ?
  livraison_propre     BOOLEAN              NOT NULL DEFAULT FALSE,
  -- Stats
  note_moyenne         DECIMAL(3,2)         NOT NULL DEFAULT 0.00,
  nb_avis              INTEGER              NOT NULL DEFAULT 0,
  -- Métadonnées
  tags                 TEXT[],
  documents_url        TEXT[],              -- docs légaux soumis lors de l'inscription
  note_moderation      TEXT,
  approuve_par         UUID                 REFERENCES utilisateurs(id),
  approuve_at          TIMESTAMPTZ,
  created_at           TIMESTAMPTZ          NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ          NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_restaurants_proprietaire_id ON restaurants(proprietaire_id);
CREATE INDEX idx_restaurants_statut          ON restaurants(statut);
CREATE INDEX idx_restaurants_categorie_id    ON restaurants(categorie_id);
CREATE INDEX idx_restaurants_est_ouvert      ON restaurants(est_ouvert);


-- ─────────────────────────────────────────────
-- 8b. BOUTIQUES
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS boutiques (
  id                   UUID                 PRIMARY KEY DEFAULT uuid_generate_v4(),
  proprietaire_id      UUID                 NOT NULL REFERENCES utilisateurs(id),
  categorie_id         UUID                 REFERENCES categories_boutiques(id),
  nom                  VARCHAR(200)         NOT NULL,
  description          TEXT,
  telephone            VARCHAR(20),
  email                VARCHAR(255),
  logo                 BYTEA,
  logo_mime            VARCHAR(50),
  banniere             BYTEA,
  banniere_mime        VARCHAR(50),
  statut               etablissement_statut NOT NULL DEFAULT 'en_attente',
  est_ouvert           BOOLEAN              NOT NULL DEFAULT FALSE,
  horaires             JSONB,
  -- Localisation
  adresse_ligne1       TEXT,
  adresse_quartier     VARCHAR(100),
  adresse_ville        VARCHAR(100)         NOT NULL DEFAULT 'Brazzaville',
  adresse_pays         VARCHAR(100)         NOT NULL DEFAULT 'Congo',
  latitude             DECIMAL(10,8),
  longitude            DECIMAL(11,8),
  -- Règles commerciales
  commission_pct       DECIMAL(5,2)         NOT NULL DEFAULT 5.00,
  frais_livraison      DECIMAL(12,2)        NOT NULL DEFAULT 500.00,
  montant_min_commande DECIMAL(12,2)        NOT NULL DEFAULT 1000.00,
  delai_livraison_min  INTEGER              NOT NULL DEFAULT 30,
  rayon_livraison_km   DECIMAL(6,2)         NOT NULL DEFAULT 10.00,
  -- Livraison propre (hors GoLivra) autorisée ?
  livraison_propre     BOOLEAN              NOT NULL DEFAULT FALSE,
  -- Stats
  note_moyenne         DECIMAL(3,2)         NOT NULL DEFAULT 0.00,
  nb_avis              INTEGER              NOT NULL DEFAULT 0,
  -- Métadonnées
  tags                 TEXT[],
  documents_url        TEXT[],
  note_moderation      TEXT,
  approuve_par         UUID                 REFERENCES utilisateurs(id),
  approuve_at          TIMESTAMPTZ,
  created_at           TIMESTAMPTZ          NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ          NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_boutiques_proprietaire_id ON boutiques(proprietaire_id);
CREATE INDEX idx_boutiques_statut          ON boutiques(statut);
CREATE INDEX idx_boutiques_categorie_id    ON boutiques(categorie_id);
CREATE INDEX idx_boutiques_est_ouvert      ON boutiques(est_ouvert);


-- ─────────────────────────────────────────────
-- 8c. ENTREPRISES LOGISTIQUES
--     Partenaires indépendants qui fournissent leurs propres livreurs.
--     Totalement autonomes : GoLivra leur confie des livraisons.
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS entreprises_logistiques (
  id               UUID                 PRIMARY KEY DEFAULT uuid_generate_v4(),
  gestionnaire_id  UUID                 NOT NULL REFERENCES utilisateurs(id),
  nom              VARCHAR(200)         NOT NULL,
  description      TEXT,
  telephone        VARCHAR(20),
  email            VARCHAR(255),
  logo             BYTEA,
  logo_mime        VARCHAR(50),
  statut           etablissement_statut NOT NULL DEFAULT 'en_attente',
  -- Localisation
  adresse_ligne1   TEXT,
  adresse_quartier VARCHAR(100),
  adresse_ville    VARCHAR(100)         NOT NULL DEFAULT 'Brazzaville',
  adresse_pays     VARCHAR(100)         NOT NULL DEFAULT 'Congo',
  latitude         DECIMAL(10,8),
  longitude        DECIMAL(11,8),
  -- Tarification partenaire
  commission_pct   DECIMAL(5,2)         NOT NULL DEFAULT 15.00, -- % GoLivra sur frais livraison
  zone_activite    VARCHAR(200),
  -- Métadonnées
  documents_url    TEXT[],
  note_moderation  TEXT,
  approuve_par     UUID                 REFERENCES utilisateurs(id),
  approuve_at      TIMESTAMPTZ,
  note_moyenne     DECIMAL(3,2)         NOT NULL DEFAULT 0.00,
  nb_livraisons    INTEGER              NOT NULL DEFAULT 0,
  created_at       TIMESTAMPTZ          NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ          NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_entreprises_logistiques_gestionnaire ON entreprises_logistiques(gestionnaire_id);
CREATE INDEX idx_entreprises_logistiques_statut       ON entreprises_logistiques(statut);


-- ─────────────────────────────────────────────
-- 9a. CATÉGORIES DE PLATS (par restaurant)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS categories_plats (
  id            UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id UUID         NOT NULL REFERENCES restaurants(id) ON DELETE CASCADE,
  nom           VARCHAR(100) NOT NULL,
  description   TEXT,
  image         BYTEA,
  image_mime    VARCHAR(50),
  ordre         SMALLINT     NOT NULL DEFAULT 0,
  est_active    BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_categories_plats_restaurant ON categories_plats(restaurant_id);


-- ─────────────────────────────────────────────
-- 9b. CATÉGORIES D'ARTICLES (par boutique)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS categories_articles (
  id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  boutique_id UUID         NOT NULL REFERENCES boutiques(id) ON DELETE CASCADE,
  nom         VARCHAR(100) NOT NULL,
  description TEXT,
  image       BYTEA,
  image_mime  VARCHAR(50),
  ordre       SMALLINT     NOT NULL DEFAULT 0,
  est_active  BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_categories_articles_boutique ON categories_articles(boutique_id);


-- ─────────────────────────────────────────────
-- 10a. PLATS (catalogue restaurant)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS plats (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id   UUID          NOT NULL REFERENCES restaurants(id) ON DELETE CASCADE,
  categorie_id    UUID          REFERENCES categories_plats(id) ON DELETE SET NULL,
  nom             VARCHAR(200)  NOT NULL,
  description     TEXT,
  prix            DECIMAL(12,2) NOT NULL CHECK (prix >= 0),
  prix_promo      DECIMAL(12,2) CHECK (prix_promo >= 0),
  promo_debut_at  TIMESTAMPTZ,
  promo_fin_at    TIMESTAMPTZ,
  image           BYTEA,
  image_mime      VARCHAR(50),
  image_url       TEXT,
  images_urls     TEXT[],       -- Galerie photos (max 8 URLs)
  est_disponible  BOOLEAN       NOT NULL DEFAULT TRUE,
  est_en_vedette  BOOLEAN       NOT NULL DEFAULT FALSE,
  stock           INTEGER,      -- NULL = pas de suivi (défaut restaurant)
  allergenes      TEXT[],
  tags            TEXT[],
  -- Options (ex: taille, cuisson, suppléments)
  options         JSONB,        -- [{"nom":"Taille","requis":true,"choix":[{"label":"S","prix_sup":0}]}]
  note_moyenne    DECIMAL(3,2)  NOT NULL DEFAULT 0.00,
  nb_avis         INTEGER       NOT NULL DEFAULT 0,
  nb_ventes       INTEGER       NOT NULL DEFAULT 0,
  nb_vues         INTEGER       NOT NULL DEFAULT 0,
  nb_clics        INTEGER       NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_plats_restaurant_id   ON plats(restaurant_id);
CREATE INDEX idx_plats_categorie_id    ON plats(categorie_id);
CREATE INDEX idx_plats_est_disponible  ON plats(est_disponible);
CREATE INDEX idx_plats_est_en_vedette  ON plats(est_en_vedette);


-- ─────────────────────────────────────────────
-- 10b. ARTICLES (catalogue boutique)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS articles (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  boutique_id     UUID          NOT NULL REFERENCES boutiques(id) ON DELETE CASCADE,
  categorie_id    UUID          REFERENCES categories_articles(id) ON DELETE SET NULL,
  nom             VARCHAR(200)  NOT NULL,
  description     TEXT,
  prix            DECIMAL(12,2) NOT NULL CHECK (prix >= 0),
  prix_promo      DECIMAL(12,2) CHECK (prix_promo >= 0),
  promo_debut_at  TIMESTAMPTZ,
  promo_fin_at    TIMESTAMPTZ,
  image           BYTEA,
  image_mime      VARCHAR(50),
  image_url       TEXT,
  images          BYTEA[],      -- galerie (images binaires)
  images_urls     TEXT[],       -- galerie (images URLs)
  est_disponible  BOOLEAN       NOT NULL DEFAULT TRUE,
  est_en_vedette  BOOLEAN       NOT NULL DEFAULT FALSE,
  stock           INTEGER,      -- NULL = illimité
  reference       VARCHAR(100), -- code article interne boutique
  unite           VARCHAR(50),  -- 'pièce', 'kg', 'lot'…
  tags            TEXT[],
  -- Champs catalogue étendus
  type_produit    VARCHAR(50),
  etat_produit    VARCHAR(50),
  marque          VARCHAR(100),
  poids_kg        DECIMAL(10,2),
  dimensions      JSONB,        -- {l, w, h}
  -- Variantes (ex: couleur, taille)
  options         JSONB,        -- [{"nom":"Couleur","requis":true,"choix":[{"label":"Rouge","prix_sup":0}]}]
  note_moyenne    DECIMAL(3,2)  NOT NULL DEFAULT 0.00,
  nb_avis         INTEGER       NOT NULL DEFAULT 0,
  nb_ventes       INTEGER       NOT NULL DEFAULT 0,
  nb_vues         INTEGER       NOT NULL DEFAULT 0,
  nb_clics        INTEGER       NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_articles_boutique_id    ON articles(boutique_id);
CREATE INDEX idx_articles_categorie_id   ON articles(categorie_id);
CREATE INDEX idx_articles_est_disponible ON articles(est_disponible);
CREATE INDEX idx_articles_est_en_vedette ON articles(est_en_vedette);


-- ─────────────────────────────────────────────
-- 11. PANIERS (mixtes : plats + articles autorisés)
--     Un panier unique par utilisateur.
--     Chaque item référence soit un plat, soit un article (jamais les deux).
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS paniers (
  id             UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id UUID        NOT NULL UNIQUE REFERENCES utilisateurs(id) ON DELETE CASCADE,
  expire_at      TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '3 hours'),
  note_globale   TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS panier_items (
  id               UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  panier_id        UUID          NOT NULL REFERENCES paniers(id) ON DELETE CASCADE,
  -- Source : soit un plat, soit un article (contrainte CHECK ci-dessous)
  plat_id          UUID          REFERENCES plats(id),
  article_id       UUID          REFERENCES articles(id),
  -- Dénomination de l'établissement pour le regroupement en sous-commandes
  restaurant_id    UUID          REFERENCES restaurants(id),
  boutique_id      UUID          REFERENCES boutiques(id),
  quantite         SMALLINT      NOT NULL DEFAULT 1 CHECK (quantite > 0),
  options_choisies JSONB,
  prix_unitaire    DECIMAL(12,2) NOT NULL,  -- snapshot au moment de l'ajout
  note_item        TEXT,
  created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  -- Exactement un produit par ligne
  CONSTRAINT chk_panier_item_produit CHECK (
    (plat_id IS NOT NULL AND article_id IS NULL) OR
    (article_id IS NOT NULL AND plat_id IS NULL)
  ),
  -- Établissement cohérent avec le produit
  CONSTRAINT chk_panier_item_etablissement CHECK (
    (plat_id IS NOT NULL AND restaurant_id IS NOT NULL AND boutique_id IS NULL) OR
    (article_id IS NOT NULL AND boutique_id IS NOT NULL AND restaurant_id IS NULL)
  )
);

CREATE INDEX idx_panier_items_panier_id     ON panier_items(panier_id);
CREATE INDEX idx_panier_items_plat_id       ON panier_items(plat_id);
CREATE INDEX idx_panier_items_article_id    ON panier_items(article_id);
CREATE INDEX idx_panier_items_restaurant_id ON panier_items(restaurant_id);
CREATE INDEX idx_panier_items_boutique_id   ON panier_items(boutique_id);


-- ─────────────────────────────────────────────
-- 12. COMMANDES PRINCIPALES
--     Créées à la validation du panier.
--     Peuvent concerner N restaurants et/ou N boutiques.
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS commandes (
  id                          UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  numero                      VARCHAR(20)      NOT NULL UNIQUE
    DEFAULT ('CMD-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 8))),
  client_id                   UUID             NOT NULL REFERENCES utilisateurs(id),
  adresse_livraison_id        UUID             REFERENCES adresses(id),
  adresse_livraison_snapshot  JSONB,           -- snapshot immuable
  statut                      commande_statut  NOT NULL DEFAULT 'en_attente',
  -- Totaux globaux
  sous_total                  DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  frais_livraison_total       DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  remise_totale               DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  total                       DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  methode_paiement            methode_paiement NOT NULL DEFAULT 'especes',
  code_promo_utilise          VARCHAR(50),
  note_client                 TEXT,
  -- Suivi temporel
  acceptee_at                 TIMESTAMPTZ,
  livree_at                   TIMESTAMPTZ,
  annulee_at                  TIMESTAMPTZ,
  raison_annulation           TEXT,
  annulee_par                 UUID             REFERENCES utilisateurs(id),
  created_at                  TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  updated_at                  TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_commandes_client_id  ON commandes(client_id);
CREATE INDEX idx_commandes_statut     ON commandes(statut);
CREATE INDEX idx_commandes_created_at ON commandes(created_at DESC);


-- ─────────────────────────────────────────────
-- 13. SOUS-COMMANDES (par établissement)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sous_commandes (
  id              UUID                  PRIMARY KEY DEFAULT uuid_generate_v4(),
  commande_id     UUID                  NOT NULL REFERENCES commandes(id) ON DELETE CASCADE,
  -- Établissement source : soit restaurant, soit boutique
  restaurant_id   UUID                  REFERENCES restaurants(id),
  boutique_id     UUID                  REFERENCES boutiques(id),
  numero          VARCHAR(25)           NOT NULL UNIQUE
    DEFAULT ('SC-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 8))),
  statut          sous_commande_statut  NOT NULL DEFAULT 'en_attente',
  -- Mode de livraison choisi pour cette sous-commande
  mode_livraison  mode_livraison        NOT NULL DEFAULT 'golivra',
  sous_total      DECIMAL(12,2)         NOT NULL DEFAULT 0.00,
  frais_livraison DECIMAL(12,2)         NOT NULL DEFAULT 0.00,
  remise          DECIMAL(12,2)         NOT NULL DEFAULT 0.00,
  total           DECIMAL(12,2)         NOT NULL DEFAULT 0.00,
  -- Commission GoLivra
  commission_pct  DECIMAL(5,2)          NOT NULL DEFAULT 5.00,
  commission_ttc  DECIMAL(12,2)         NOT NULL DEFAULT 0.00,
  montant_etablissement DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  note_etablissement TEXT,
  -- Suivi
  acceptee_at     TIMESTAMPTZ,
  refusee_at      TIMESTAMPTZ,
  raison_refus    TEXT,
  prete_at        TIMESTAMPTZ,
  collectee_at    TIMESTAMPTZ,
  livree_at       TIMESTAMPTZ,
  created_at      TIMESTAMPTZ           NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ           NOT NULL DEFAULT NOW(),
  -- Exactement un établissement par sous-commande
  CONSTRAINT chk_sc_etablissement CHECK (
    (restaurant_id IS NOT NULL AND boutique_id IS NULL) OR
    (boutique_id IS NOT NULL AND restaurant_id IS NULL)
  )
);

CREATE INDEX idx_sous_commandes_commande_id   ON sous_commandes(commande_id);
CREATE INDEX idx_sous_commandes_restaurant_id ON sous_commandes(restaurant_id);
CREATE INDEX idx_sous_commandes_boutique_id   ON sous_commandes(boutique_id);
CREATE INDEX idx_sous_commandes_statut        ON sous_commandes(statut);
CREATE INDEX idx_sous_commandes_mode          ON sous_commandes(mode_livraison);


-- ─────────────────────────────────────────────
-- 14. LIGNES DES SOUS-COMMANDES
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sous_commande_items (
  id               UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  sous_commande_id UUID          NOT NULL REFERENCES sous_commandes(id) ON DELETE CASCADE,
  -- Référence optionnelle (peut être NULL si produit supprimé)
  plat_id          UUID          REFERENCES plats(id) ON DELETE SET NULL,
  article_id       UUID          REFERENCES articles(id) ON DELETE SET NULL,
  -- Snapshot immuable
  nom_produit      VARCHAR(200)  NOT NULL,
  description_produit TEXT,
  options_choisies JSONB,
  quantite         SMALLINT      NOT NULL DEFAULT 1 CHECK (quantite > 0),
  prix_unitaire    DECIMAL(12,2) NOT NULL,
  sous_total       DECIMAL(12,2) NOT NULL,
  created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_sci_produit CHECK (
    (plat_id IS NOT NULL AND article_id IS NULL) OR
    (article_id IS NOT NULL AND plat_id IS NULL) OR
    (plat_id IS NULL AND article_id IS NULL)  -- snapshot seul si produit supprimé
  )
);

CREATE INDEX idx_sc_items_sous_commande_id ON sous_commande_items(sous_commande_id);
CREATE INDEX idx_sc_items_plat_id          ON sous_commande_items(plat_id);
CREATE INDEX idx_sc_items_article_id       ON sous_commande_items(article_id);


-- ─────────────────────────────────────────────
-- 15. LIVREURS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS livreurs (
  id                        UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id            UUID          NOT NULL UNIQUE REFERENCES utilisateurs(id),
  -- Affiliation (mutuellement exclusifs — voir contrainte CHECK)
  entreprise_logistique_id  UUID          REFERENCES entreprises_logistiques(id) ON DELETE SET NULL,
  restaurant_id             UUID          REFERENCES restaurants(id) ON DELETE SET NULL,
  boutique_id               UUID          REFERENCES boutiques(id) ON DELETE SET NULL,
  -- Véhicule
  type_vehicule             VARCHAR(50),  -- 'moto', 'voiture', 'velo', 'pied'
  plaque_immatriculation    VARCHAR(30),
  numero_permis             VARCHAR(50),
  photo_vehicule            BYTEA,
  photo_permis              BYTEA,
  photo_identite            BYTEA,
  -- Disponibilité & validation
  est_disponible            BOOLEAN       NOT NULL DEFAULT FALSE,
  est_approuve              BOOLEAN       NOT NULL DEFAULT FALSE,
  zone_activite             VARCHAR(200),
  -- Position GPS temps réel
  latitude_actuelle         DECIMAL(10,8),
  longitude_actuelle        DECIMAL(11,8),
  derniere_position_at      TIMESTAMPTZ,
  -- Stats
  note_moyenne              DECIMAL(3,2)  NOT NULL DEFAULT 0.00,
  nb_livraisons_total       INTEGER       NOT NULL DEFAULT 0,
  nb_livraisons_reussies    INTEGER       NOT NULL DEFAULT 0,
  solde                     DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  created_at                TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at                TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  -- Un livreur n'appartient qu'à une seule entité (ou aucune = GoLivra indépendant)
  CONSTRAINT chk_livreur_affiliation CHECK (
    (entreprise_logistique_id IS NULL AND restaurant_id IS NULL AND boutique_id IS NULL) OR
    (entreprise_logistique_id IS NOT NULL AND restaurant_id IS NULL AND boutique_id IS NULL) OR
    (restaurant_id IS NOT NULL AND entreprise_logistique_id IS NULL AND boutique_id IS NULL) OR
    (boutique_id IS NOT NULL AND entreprise_logistique_id IS NULL AND restaurant_id IS NULL)
  )
);

CREATE INDEX idx_livreurs_utilisateur_id           ON livreurs(utilisateur_id);
CREATE INDEX idx_livreurs_entreprise_logistique_id ON livreurs(entreprise_logistique_id);
CREATE INDEX idx_livreurs_restaurant_id            ON livreurs(restaurant_id);
CREATE INDEX idx_livreurs_boutique_id              ON livreurs(boutique_id);
CREATE INDEX idx_livreurs_est_disponible           ON livreurs(est_disponible);
CREATE INDEX idx_livreurs_est_approuve             ON livreurs(est_approuve);


-- ─────────────────────────────────────────────
-- 16. LIVRAISONS
-- ─────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS tournees (
  id         UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  livreur_id UUID             NOT NULL REFERENCES livreurs(id),
  statut     livraison_statut NOT NULL DEFAULT 'attribuee',
  note       TEXT,
  debut_at   TIMESTAMPTZ,
  fin_at     TIMESTAMPTZ,
  created_at TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_tournees_livreur_id ON tournees(livreur_id);

CREATE TABLE IF NOT EXISTS livraisons (
  id                           UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  type_livraison               VARCHAR(20)      NOT NULL DEFAULT 'commande', -- 'commande' | 'externe' (externe = source logique « direct »)
  sous_commande_id             UUID             UNIQUE REFERENCES sous_commandes(id),
  restaurant_id                UUID             REFERENCES restaurants(id) ON DELETE SET NULL,
  boutique_id                  UUID             REFERENCES boutiques(id) ON DELETE SET NULL,
  client_nom                   TEXT,
  client_telephone             TEXT,
  montant_total                DECIMAL(12,2),
  note                         TEXT,
  livreur_id                   UUID             REFERENCES livreurs(id),
  tournee_id                   UUID             REFERENCES tournees(id) ON DELETE SET NULL,
  entreprise_logistique_id     UUID             REFERENCES entreprises_logistiques(id) ON DELETE SET NULL,
  statut                       livraison_statut NOT NULL DEFAULT 'en_attente',
  adresse_collecte_snapshot    JSONB,
  adresse_livraison_snapshot   JSONB,
  latitude_collecte            DECIMAL(10,8),
  longitude_collecte           DECIMAL(11,8),
  latitude_livraison           DECIMAL(10,8),
  longitude_livraison          DECIMAL(11,8),
  distance_km                  DECIMAL(8,2),
  montant_livreur              DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  commission_logistique        DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
  code_confirmation            VARCHAR(10),
  attribuee_at                 TIMESTAMPTZ,
  collectee_at                 TIMESTAMPTZ,
  livree_at                    TIMESTAMPTZ,
  echec_at                     TIMESTAMPTZ,
  raison_echec                 TEXT,
  nb_tentatives                SMALLINT         NOT NULL DEFAULT 0,
  note_livreur                 DECIMAL(3,2),
  commentaire_livreur          TEXT,
  created_at                   TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  updated_at                   TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_livraison_type_commande CHECK (
    (type_livraison = 'commande' AND sous_commande_id IS NOT NULL)
    OR (type_livraison = 'externe' AND sous_commande_id IS NULL)
  ),
  CONSTRAINT chk_livraison_etablissement_externe CHECK (
    type_livraison = 'commande'
    OR (
      type_livraison = 'externe'
      AND (
        (restaurant_id IS NOT NULL AND boutique_id IS NULL)
        OR (boutique_id IS NOT NULL AND restaurant_id IS NULL)
      )
    )
  ),
  CONSTRAINT chk_livraison_type_valeur CHECK (type_livraison IN ('commande', 'externe'))
);

CREATE INDEX idx_livraisons_sous_commande_id      ON livraisons(sous_commande_id);
CREATE INDEX idx_livraisons_type_livraison          ON livraisons(type_livraison);
CREATE INDEX idx_livraisons_restaurant_id           ON livraisons(restaurant_id);
CREATE INDEX idx_livraisons_boutique_id             ON livraisons(boutique_id);
CREATE INDEX idx_livraisons_livreur_id            ON livraisons(livreur_id);
CREATE INDEX idx_livraisons_statut                ON livraisons(statut);
CREATE INDEX idx_livraisons_entreprise_logistique ON livraisons(entreprise_logistique_id);
CREATE INDEX idx_livraisons_tournee_id            ON livraisons(tournee_id);


-- ─────────────────────────────────────────────
-- 17. PAIEMENTS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS paiements (
  id                 UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  commande_id        UUID             NOT NULL REFERENCES commandes(id),
  utilisateur_id     UUID             NOT NULL REFERENCES utilisateurs(id),
  montant            DECIMAL(12,2)    NOT NULL,
  methode            methode_paiement NOT NULL,
  statut             paiement_statut  NOT NULL DEFAULT 'en_attente',
  reference_externe  TEXT,
  numero_transaction VARCHAR(100),
  metadata           JSONB,
  paye_at            TIMESTAMPTZ,
  created_at         TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_paiements_commande_id    ON paiements(commande_id);
CREATE INDEX idx_paiements_utilisateur_id ON paiements(utilisateur_id);
CREATE INDEX idx_paiements_statut         ON paiements(statut);


-- ─────────────────────────────────────────────
-- 18. COMMISSIONS GoLivra
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS commissions (
  id               UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  sous_commande_id UUID          NOT NULL REFERENCES sous_commandes(id),
  restaurant_id    UUID          REFERENCES restaurants(id),
  boutique_id      UUID          REFERENCES boutiques(id),
  type             VARCHAR(50)   NOT NULL DEFAULT 'marketplace',  -- 'marketplace' | 'livraison'
  base_calcul      DECIMAL(12,2) NOT NULL,
  taux_pct         DECIMAL(5,2)  NOT NULL,
  montant          DECIMAL(12,2) NOT NULL,
  est_verse        BOOLEAN       NOT NULL DEFAULT FALSE,
  verse_at         TIMESTAMPTZ,
  created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_commission_etablissement CHECK (
    (restaurant_id IS NOT NULL AND boutique_id IS NULL) OR
    (boutique_id IS NOT NULL AND restaurant_id IS NULL)
  )
);

CREATE INDEX idx_commissions_sous_commande_id ON commissions(sous_commande_id);
CREATE INDEX idx_commissions_restaurant_id    ON commissions(restaurant_id);
CREATE INDEX idx_commissions_boutique_id      ON commissions(boutique_id);
CREATE INDEX idx_commissions_est_verse        ON commissions(est_verse);


-- ─────────────────────────────────────────────
-- 19. PORTEFEUILLES (Wallet GoLivra)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS portefeuilles (
  id               UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id   UUID          NOT NULL UNIQUE REFERENCES utilisateurs(id),
  solde            DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (solde >= 0),
  solde_en_attente DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  devise           VARCHAR(5)    NOT NULL DEFAULT 'XAF',
  est_actif        BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS transactions_portefeuille (
  id              UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  portefeuille_id UUID             NOT NULL REFERENCES portefeuilles(id),
  type            transaction_type NOT NULL,
  montant         DECIMAL(12,2)    NOT NULL,
  solde_avant     DECIMAL(12,2)    NOT NULL,
  solde_apres     DECIMAL(12,2)    NOT NULL,
  reference_type  VARCHAR(50),     -- 'commande', 'livraison'…
  reference_id    UUID,
  description     TEXT,
  created_at      TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_transactions_portefeuille_id ON transactions_portefeuille(portefeuille_id);
CREATE INDEX idx_transactions_reference_id    ON transactions_portefeuille(reference_id);
CREATE INDEX idx_transactions_type            ON transactions_portefeuille(type);


-- ─────────────────────────────────────────────
-- 20. AVIS & ÉVALUATIONS
-- ─────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS avis_restaurants (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id    UUID        NOT NULL REFERENCES restaurants(id) ON DELETE CASCADE,
  client_id        UUID        NOT NULL REFERENCES utilisateurs(id),
  sous_commande_id UUID        REFERENCES sous_commandes(id),
  note             SMALLINT    NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire      TEXT,
  est_signale      BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(client_id, sous_commande_id)
);

CREATE INDEX idx_avis_restaurants_restaurant_id ON avis_restaurants(restaurant_id);

CREATE TABLE IF NOT EXISTS avis_plats (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  plat_id          UUID        NOT NULL REFERENCES plats(id) ON DELETE CASCADE,
  client_id        UUID        NOT NULL REFERENCES utilisateurs(id),
  sous_commande_id UUID        REFERENCES sous_commandes(id),
  note             SMALLINT    NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire      TEXT,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(client_id, sous_commande_id, plat_id)
);

CREATE INDEX idx_avis_plats_plat_id ON avis_plats(plat_id);

CREATE TABLE IF NOT EXISTS avis_boutiques (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  boutique_id      UUID        NOT NULL REFERENCES boutiques(id) ON DELETE CASCADE,
  client_id        UUID        NOT NULL REFERENCES utilisateurs(id),
  sous_commande_id UUID        REFERENCES sous_commandes(id),
  note             SMALLINT    NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire      TEXT,
  est_signale      BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(client_id, sous_commande_id)
);

CREATE INDEX idx_avis_boutiques_boutique_id ON avis_boutiques(boutique_id);

CREATE TABLE IF NOT EXISTS avis_articles (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  article_id       UUID        NOT NULL REFERENCES articles(id) ON DELETE CASCADE,
  client_id        UUID        NOT NULL REFERENCES utilisateurs(id),
  sous_commande_id UUID        REFERENCES sous_commandes(id),
  note             SMALLINT    NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire      TEXT,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(client_id, sous_commande_id, article_id)
);

CREATE INDEX idx_avis_articles_article_id ON avis_articles(article_id);

CREATE TABLE IF NOT EXISTS avis_livreurs (
  id           UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  livreur_id   UUID        NOT NULL REFERENCES livreurs(id) ON DELETE CASCADE,
  client_id    UUID        NOT NULL REFERENCES utilisateurs(id),
  livraison_id UUID        REFERENCES livraisons(id),
  note         SMALLINT    NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire  TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(client_id, livraison_id)
);

CREATE INDEX idx_avis_livreurs_livreur_id ON avis_livreurs(livreur_id);


-- ─────────────────────────────────────────────
-- 21. FAVORIS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS favoris_restaurants (
  utilisateur_id UUID        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  restaurant_id  UUID        NOT NULL REFERENCES restaurants(id) ON DELETE CASCADE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (utilisateur_id, restaurant_id)
);

CREATE TABLE IF NOT EXISTS favoris_boutiques (
  utilisateur_id UUID        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  boutique_id    UUID        NOT NULL REFERENCES boutiques(id) ON DELETE CASCADE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (utilisateur_id, boutique_id)
);

CREATE TABLE IF NOT EXISTS favoris_plats (
  utilisateur_id UUID        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  plat_id        UUID        NOT NULL REFERENCES plats(id) ON DELETE CASCADE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (utilisateur_id, plat_id)
);

CREATE TABLE IF NOT EXISTS favoris_articles (
  utilisateur_id UUID        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  article_id     UUID        NOT NULL REFERENCES articles(id) ON DELETE CASCADE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (utilisateur_id, article_id)
);


-- ─────────────────────────────────────────────
-- 22. CODES PROMO
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS codes_promo (
  id             UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  code           VARCHAR(50)   NOT NULL UNIQUE,
  description    TEXT,
  type_remise    VARCHAR(20)   NOT NULL DEFAULT 'pourcentage',  -- 'pourcentage' | 'montant_fixe'
  valeur         DECIMAL(12,2) NOT NULL,
  montant_min    DECIMAL(12,2) DEFAULT 0.00,
  limite_usage   INTEGER,
  nb_utilisation INTEGER       NOT NULL DEFAULT 0,
  par_utilisateur INTEGER      DEFAULT 1,
  restaurant_id  UUID          REFERENCES restaurants(id),
  boutique_id    UUID          REFERENCES boutiques(id),
  date_debut     TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  date_fin       TIMESTAMPTZ,
  est_actif      BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at     TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS utilisations_code_promo (
  id             UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  code_promo_id  UUID          NOT NULL REFERENCES codes_promo(id),
  utilisateur_id UUID          NOT NULL REFERENCES utilisateurs(id),
  commande_id    UUID          REFERENCES commandes(id),
  montant_remise DECIMAL(12,2) NOT NULL,
  created_at     TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_codes_promo_code      ON codes_promo(code);
CREATE INDEX idx_codes_promo_est_actif ON codes_promo(est_actif);


-- ─────────────────────────────────────────────
-- 23. NOTIFICATIONS
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS notifications (
  id             UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  utilisateur_id UUID              NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  type           notification_type NOT NULL DEFAULT 'system',
  titre          VARCHAR(200)      NOT NULL,
  corps          TEXT,
  data           JSONB,
  est_lue        BOOLEAN           NOT NULL DEFAULT FALSE,
  lue_at         TIMESTAMPTZ,
  created_at     TIMESTAMPTZ       NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_notifications_utilisateur_id ON notifications(utilisateur_id);
CREATE INDEX idx_notifications_est_lue        ON notifications(est_lue);
CREATE INDEX idx_notifications_created_at     ON notifications(created_at DESC);


-- ─────────────────────────────────────────────
-- 24. POSITIONS GPS DES LIVREURS (historique)
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS positions_livreurs (
  id           UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  livreur_id   UUID          NOT NULL REFERENCES livreurs(id) ON DELETE CASCADE,
  livraison_id UUID          REFERENCES livraisons(id) ON DELETE SET NULL,
  latitude     DECIMAL(10,8) NOT NULL,
  longitude    DECIMAL(11,8) NOT NULL,
  precision_m  DECIMAL(8,2),
  vitesse_kmh  DECIMAL(6,2),
  cap_degres   DECIMAL(6,2),
  created_at   TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_positions_livreur_id   ON positions_livreurs(livreur_id);
CREATE INDEX idx_positions_livraison_id ON positions_livreurs(livraison_id);
CREATE INDEX idx_positions_created_at   ON positions_livreurs(created_at DESC);


-- ─────────────────────────────────────────────
-- 25. LOGS D'ACTIONS ADMIN
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS logs_admin (
  id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  admin_id    UUID         NOT NULL REFERENCES utilisateurs(id),
  action      VARCHAR(100) NOT NULL,
  entite_type VARCHAR(50),
  entite_id   UUID,
  details     JSONB,
  ip_address  INET,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_logs_admin_admin_id   ON logs_admin(admin_id);
CREATE INDEX idx_logs_admin_created_at ON logs_admin(created_at DESC);
CREATE INDEX idx_logs_admin_entite_id  ON logs_admin(entite_id);


-- ─────────────────────────────────────────────
-- 26. PARAMÈTRES SYSTÈME
-- ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS parametres_systeme (
  cle         VARCHAR(100) PRIMARY KEY,
  valeur      TEXT         NOT NULL,
  type        VARCHAR(20)  NOT NULL DEFAULT 'string',
  description TEXT,
  est_public  BOOLEAN      NOT NULL DEFAULT FALSE,
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_par UUID         REFERENCES utilisateurs(id)
);

INSERT INTO parametres_systeme (cle, valeur, type, description, est_public) VALUES
  ('commission_marketplace_defaut_pct',  '5',     'number',  'Commission GoLivra sur ventes (%)',            FALSE),
  ('commission_livraison_min_fcfa',      '200',   'number',  'Commission min par livraison (FCFA)',          FALSE),
  ('commission_livraison_max_fcfa',      '500',   'number',  'Commission max par livraison (FCFA)',          FALSE),
  ('frais_livraison_base_fcfa',          '500',   'number',  'Frais de livraison de base (FCFA)',            TRUE),
  ('frais_livraison_par_km_fcfa',        '150',   'number',  'Frais additionnels par km (FCFA)',             TRUE),
  ('rayon_livraison_defaut_km',          '10',    'number',  'Rayon de livraison par défaut (km)',           TRUE),
  ('montant_min_commande_fcfa',          '1000',  'number',  'Montant minimum de commande (FCFA)',           TRUE),
  ('delai_acceptation_etablissement_min','10',    'number',  'Délai max pour qu''un établissement accepte',  FALSE),
  ('otp_expiration_minutes',             '10',    'number',  'Durée de vie d''un OTP (minutes)',             FALSE),
  ('max_tentatives_otp',                 '3',     'number',  'Tentatives OTP max par session',               FALSE),
  ('auto_approve_etablissements',        'false', 'boolean', 'Auto-validation établissements (dev only)',    FALSE),
  ('validation_manuelle_obligatoire',    'true',  'boolean', 'Restaurateurs/commerçants validés par admin',  FALSE),
  ('panier_expiration_heures',           '3',     'number',  'Durée d''un panier inactif (heures)',          FALSE),
  ('panier_mixte_autorise',              'true',  'boolean', 'Panier mixte restaurant + boutique autorisé',  TRUE)
ON CONFLICT (cle) DO NOTHING;


-- =============================================================
-- FONCTIONS & TRIGGERS
-- =============================================================

-- F1. updated_at automatique
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'utilisateurs','otp','adresses',
    'restaurants','boutiques','entreprises_logistiques',
    'plats','articles',
    'paniers','panier_items',
    'commandes','sous_commandes',
    'livreurs','tournees','livraisons',
    'paiements','portefeuilles',
    'codes_promo','parametres_systeme'
  ]
  LOOP
    EXECUTE FORMAT(
      'DROP TRIGGER IF EXISTS trg_%I_updated_at ON %I',
      t, t
    );
    EXECUTE FORMAT(
      'CREATE TRIGGER trg_%I_updated_at
       BEFORE UPDATE ON %I
       FOR EACH ROW EXECUTE FUNCTION set_updated_at()',
      t, t
    );
  END LOOP;
END$$;


-- F2. Recalcul statut commande principale
CREATE OR REPLACE FUNCTION recalc_statut_commande()
RETURNS TRIGGER AS $$
DECLARE
  v_commande_id  UUID;
  v_total_sc     INTEGER;
  v_acceptees    INTEGER;
  v_en_prep      INTEGER;
  v_pretes       INTEGER;
  v_livrees      INTEGER;
  v_annulees     INTEGER;
  v_refusees     INTEGER;
  nouveau_statut commande_statut;
BEGIN
  v_commande_id := NEW.commande_id;

  SELECT COUNT(*) INTO v_total_sc FROM sous_commandes WHERE commande_id = v_commande_id;
  SELECT COUNT(*) INTO v_acceptees  FROM sous_commandes WHERE commande_id = v_commande_id AND statut IN ('acceptee','en_preparation','prete','collectee','livree');
  SELECT COUNT(*) INTO v_en_prep    FROM sous_commandes WHERE commande_id = v_commande_id AND statut = 'en_preparation';
  SELECT COUNT(*) INTO v_pretes     FROM sous_commandes WHERE commande_id = v_commande_id AND statut = 'prete';
  SELECT COUNT(*) INTO v_livrees    FROM sous_commandes WHERE commande_id = v_commande_id AND statut = 'livree';
  SELECT COUNT(*) INTO v_annulees   FROM sous_commandes WHERE commande_id = v_commande_id AND statut = 'annulee';
  SELECT COUNT(*) INTO v_refusees   FROM sous_commandes WHERE commande_id = v_commande_id AND statut = 'refusee';

  IF    v_livrees = v_total_sc                    THEN nouveau_statut := 'livree';
  ELSIF v_livrees > 0                             THEN nouveau_statut := 'partiellement_livree';
  ELSIF (v_annulees + v_refusees) = v_total_sc   THEN nouveau_statut := 'annulee';
  ELSIF v_pretes > 0                              THEN nouveau_statut := 'prete';
  ELSIF v_en_prep > 0                             THEN nouveau_statut := 'en_preparation';
  ELSIF v_acceptees = v_total_sc                  THEN nouveau_statut := 'acceptee';
  ELSIF v_acceptees > 0                           THEN nouveau_statut := 'partiellement_acceptee';
  ELSE                                                 nouveau_statut := 'en_attente';
  END IF;

  UPDATE commandes SET statut = nouveau_statut WHERE id = v_commande_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_recalc_statut_commande ON sous_commandes;
CREATE TRIGGER trg_recalc_statut_commande
AFTER INSERT OR UPDATE OF statut ON sous_commandes
FOR EACH ROW EXECUTE FUNCTION recalc_statut_commande();


-- F3. Compteurs de ventes (plats et articles)
CREATE OR REPLACE FUNCTION increment_nb_ventes()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.plat_id IS NOT NULL THEN
    UPDATE plats SET nb_ventes = nb_ventes + NEW.quantite WHERE id = NEW.plat_id;
  END IF;
  IF NEW.article_id IS NOT NULL THEN
    UPDATE articles SET nb_ventes = nb_ventes + NEW.quantite WHERE id = NEW.article_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_increment_nb_ventes ON sous_commande_items;
CREATE TRIGGER trg_increment_nb_ventes
AFTER INSERT ON sous_commande_items
FOR EACH ROW EXECUTE FUNCTION increment_nb_ventes();


-- F4. Notes moyennes automatiques

CREATE OR REPLACE FUNCTION update_note_restaurant()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE restaurants SET
    note_moyenne = COALESCE((SELECT AVG(note) FROM avis_restaurants WHERE restaurant_id = NEW.restaurant_id), 0),
    nb_avis      = (SELECT COUNT(*) FROM avis_restaurants WHERE restaurant_id = NEW.restaurant_id)
  WHERE id = NEW.restaurant_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_note_restaurant ON avis_restaurants;
CREATE TRIGGER trg_update_note_restaurant
AFTER INSERT OR UPDATE ON avis_restaurants
FOR EACH ROW EXECUTE FUNCTION update_note_restaurant();

CREATE OR REPLACE FUNCTION update_note_boutique()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE boutiques SET
    note_moyenne = COALESCE((SELECT AVG(note) FROM avis_boutiques WHERE boutique_id = NEW.boutique_id), 0),
    nb_avis      = (SELECT COUNT(*) FROM avis_boutiques WHERE boutique_id = NEW.boutique_id)
  WHERE id = NEW.boutique_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_note_boutique ON avis_boutiques;
CREATE TRIGGER trg_update_note_boutique
AFTER INSERT OR UPDATE ON avis_boutiques
FOR EACH ROW EXECUTE FUNCTION update_note_boutique();

CREATE OR REPLACE FUNCTION update_note_plat()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE plats SET
    note_moyenne = COALESCE((SELECT AVG(note) FROM avis_plats WHERE plat_id = NEW.plat_id), 0),
    nb_avis      = (SELECT COUNT(*) FROM avis_plats WHERE plat_id = NEW.plat_id)
  WHERE id = NEW.plat_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_note_plat ON avis_plats;
CREATE TRIGGER trg_update_note_plat
AFTER INSERT OR UPDATE ON avis_plats
FOR EACH ROW EXECUTE FUNCTION update_note_plat();

CREATE OR REPLACE FUNCTION update_note_article()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE articles SET
    note_moyenne = COALESCE((SELECT AVG(note) FROM avis_articles WHERE article_id = NEW.article_id), 0),
    nb_avis      = (SELECT COUNT(*) FROM avis_articles WHERE article_id = NEW.article_id)
  WHERE id = NEW.article_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_note_article ON avis_articles;
CREATE TRIGGER trg_update_note_article
AFTER INSERT OR UPDATE ON avis_articles
FOR EACH ROW EXECUTE FUNCTION update_note_article();

CREATE OR REPLACE FUNCTION update_stats_livreur()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE livreurs SET
    note_moyenne           = COALESCE((SELECT AVG(note) FROM avis_livreurs WHERE livreur_id = NEW.livreur_id), 0),
    nb_livraisons_total    = (SELECT COUNT(*) FROM livraisons WHERE livreur_id = NEW.livreur_id),
    nb_livraisons_reussies = (SELECT COUNT(*) FROM livraisons WHERE livreur_id = NEW.livreur_id AND statut = 'livree')
  WHERE id = NEW.livreur_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_stats_livreur ON avis_livreurs;
CREATE TRIGGER trg_update_stats_livreur
AFTER INSERT OR UPDATE ON avis_livreurs
FOR EACH ROW EXECUTE FUNCTION update_stats_livreur();


-- F5. Calcul automatique commission sur sous-commande
CREATE OR REPLACE FUNCTION calc_commission_sous_commande()
RETURNS TRIGGER AS $$
DECLARE
  v_taux DECIMAL(5,2);
BEGIN
  IF NEW.restaurant_id IS NOT NULL THEN
    SELECT commission_pct INTO v_taux FROM restaurants WHERE id = NEW.restaurant_id;
  ELSE
    SELECT commission_pct INTO v_taux FROM boutiques WHERE id = NEW.boutique_id;
  END IF;

  NEW.commission_pct        := v_taux;
  NEW.commission_ttc        := ROUND(NEW.sous_total * v_taux / 100, 0);
  NEW.montant_etablissement := NEW.sous_total - NEW.commission_ttc;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_calc_commission ON sous_commandes;
CREATE TRIGGER trg_calc_commission
BEFORE INSERT ON sous_commandes
FOR EACH ROW EXECUTE FUNCTION calc_commission_sous_commande();


-- F6. ensure_base_roles
CREATE OR REPLACE FUNCTION ensure_base_roles()
RETURNS VOID AS $$
BEGIN
  INSERT INTO roles (nom, description) VALUES
    ('client',       'Utilisateur final'),
    ('restaurateur', 'Propriétaire de restaurant'),
    ('commercant',   'Propriétaire de boutique'),
    ('admin',        'Administrateur GoLivra'),
    ('livreur',      'Agent de livraison')
  ON CONFLICT (nom) DO NOTHING;
END;
$$ LANGUAGE plpgsql;

SELECT ensure_base_roles();


-- =============================================================
-- VUES
-- =============================================================

CREATE OR REPLACE VIEW v_commandes AS
SELECT
  c.id,
  c.numero,
  c.statut,
  c.total,
  c.methode_paiement,
  c.created_at,
  u.nom                                         AS client_nom,
  u.telephone                                   AS client_telephone,
  COUNT(sc.id)                                  AS nb_sous_commandes,
  SUM(sc.total)                                 AS total_sous_commandes,
  STRING_AGG(DISTINCT COALESCE(r.nom, b.nom), ', ') AS etablissements_concernes
FROM commandes c
JOIN utilisateurs u     ON c.client_id = u.id
LEFT JOIN sous_commandes sc ON sc.commande_id = c.id
LEFT JOIN restaurants r     ON sc.restaurant_id = r.id
LEFT JOIN boutiques b       ON sc.boutique_id = b.id
GROUP BY c.id, u.nom, u.telephone;

CREATE OR REPLACE VIEW v_sous_commandes AS
SELECT
  sc.id,
  sc.numero,
  sc.statut,
  sc.mode_livraison,
  sc.total,
  sc.commission_ttc,
  sc.montant_etablissement,
  sc.created_at,
  c.numero                                      AS commande_numero,
  u.nom                                         AS client_nom,
  u.telephone                                   AS client_telephone,
  COALESCE(r.nom, b.nom)                        AS etablissement_nom,
  CASE WHEN sc.restaurant_id IS NOT NULL THEN 'restaurant' ELSE 'boutique' END AS etablissement_type,
  COALESCE(r.proprietaire_id, b.proprietaire_id) AS proprietaire_id,
  l.statut                                      AS livraison_statut,
  lv.utilisateur_id                             AS livreur_utilisateur_id
FROM sous_commandes sc
JOIN commandes c       ON sc.commande_id = c.id
JOIN utilisateurs u    ON c.client_id = u.id
LEFT JOIN restaurants r  ON sc.restaurant_id = r.id
LEFT JOIN boutiques b    ON sc.boutique_id = b.id
LEFT JOIN livraisons l   ON l.sous_commande_id = sc.id
LEFT JOIN livreurs lv    ON l.livreur_id = lv.id;

CREATE OR REPLACE VIEW v_stats_restaurants AS
SELECT
  r.id,
  r.nom,
  r.statut,
  r.note_moyenne,
  r.nb_avis,
  COUNT(DISTINCT sc.id)              AS total_sous_commandes,
  COALESCE(SUM(sc.sous_total), 0)   AS chiffre_affaires_brut,
  COALESCE(SUM(sc.commission_ttc),0) AS commissions_versees,
  COALESCE(SUM(sc.montant_etablissement),0) AS revenus_net,
  COUNT(DISTINCT p.id)               AS nb_plats_actifs
FROM restaurants r
LEFT JOIN sous_commandes sc ON sc.restaurant_id = r.id AND sc.statut = 'livree'
LEFT JOIN plats p           ON p.restaurant_id = r.id AND p.est_disponible = TRUE
GROUP BY r.id;

CREATE OR REPLACE VIEW v_stats_boutiques AS
SELECT
  b.id,
  b.nom,
  b.statut,
  b.note_moyenne,
  b.nb_avis,
  COUNT(DISTINCT sc.id)              AS total_sous_commandes,
  COALESCE(SUM(sc.sous_total), 0)   AS chiffre_affaires_brut,
  COALESCE(SUM(sc.commission_ttc),0) AS commissions_versees,
  COALESCE(SUM(sc.montant_etablissement),0) AS revenus_net,
  COUNT(DISTINCT a.id)               AS nb_articles_actifs
FROM boutiques b
LEFT JOIN sous_commandes sc ON sc.boutique_id = b.id AND sc.statut = 'livree'
LEFT JOIN articles a        ON a.boutique_id = b.id AND a.est_disponible = TRUE
GROUP BY b.id;

CREATE OR REPLACE VIEW v_livreurs_disponibles AS
SELECT
  l.id,
  u.nom,
  u.telephone,
  l.type_vehicule,
  l.latitude_actuelle,
  l.longitude_actuelle,
  l.note_moyenne,
  l.nb_livraisons_reussies,
  l.derniere_position_at,
  CASE
    WHEN l.entreprise_logistique_id IS NOT NULL THEN 'logistique'
    WHEN l.restaurant_id IS NOT NULL            THEN 'restaurant'
    WHEN l.boutique_id IS NOT NULL              THEN 'boutique'
    ELSE 'golivra'
  END                                           AS type_affiliation,
  el.nom AS entreprise_logistique_nom,
  r.nom  AS restaurant_nom,
  b.nom  AS boutique_nom
FROM livreurs l
JOIN utilisateurs u           ON l.utilisateur_id = u.id
LEFT JOIN entreprises_logistiques el ON l.entreprise_logistique_id = el.id
LEFT JOIN restaurants r       ON l.restaurant_id = r.id
LEFT JOIN boutiques b         ON l.boutique_id = b.id
WHERE l.est_disponible = TRUE AND l.est_approuve = TRUE AND u.est_actif = TRUE;

CREATE OR REPLACE VIEW v_kpi_admin AS
SELECT
  (SELECT COUNT(*) FROM utilisateurs WHERE role_id = (SELECT id FROM roles WHERE nom = 'client'))        AS nb_clients,
  (SELECT COUNT(*) FROM utilisateurs WHERE role_id = (SELECT id FROM roles WHERE nom = 'restaurateur') AND est_approuve = TRUE) AS nb_restaurateurs_actifs,
  (SELECT COUNT(*) FROM utilisateurs WHERE role_id = (SELECT id FROM roles WHERE nom = 'commercant')   AND est_approuve = TRUE) AS nb_commercants_actifs,
  (SELECT COUNT(*) FROM utilisateurs WHERE role_id IN (SELECT id FROM roles WHERE nom IN ('restaurateur','commercant')) AND est_approuve = FALSE) AS nb_vendeurs_en_attente,
  (SELECT COUNT(*) FROM livreurs WHERE est_approuve = TRUE)                   AS nb_livreurs_approuves,
  (SELECT COUNT(*) FROM livreurs WHERE est_disponible = TRUE AND est_approuve = TRUE) AS nb_livreurs_en_ligne,
  (SELECT COUNT(*) FROM restaurants WHERE statut = 'active')                  AS nb_restaurants_actifs,
  (SELECT COUNT(*) FROM boutiques   WHERE statut = 'active')                  AS nb_boutiques_actives,
  (SELECT COUNT(*) FROM restaurants WHERE statut = 'en_attente') +
  (SELECT COUNT(*) FROM boutiques   WHERE statut = 'en_attente')              AS nb_etablissements_en_attente,
  (SELECT COUNT(*) FROM commandes WHERE DATE(created_at) = CURRENT_DATE)      AS commandes_aujourd_hui,
  (SELECT COALESCE(SUM(total), 0) FROM commandes WHERE DATE(created_at) = CURRENT_DATE AND statut = 'livree') AS ca_aujourd_hui,
  (SELECT COALESCE(SUM(montant), 0) FROM commissions WHERE DATE(created_at) = CURRENT_DATE) AS commissions_aujourd_hui;


-- =============================================================
-- FIN DU SCHÉMA GoLivra v3.0 — PostgreSQL / Supabase
-- =============================================================
-- TABLES (42 au total) — extensions, types ENUM, triggers, vues.
-- Note : exécuter sur une base vide ou adapter en migrations incrémentales.
-- Les triggers updated_at excluent categories_plats / categories_articles
-- (pas de colonne updated_at sur ces tables dans ce script).
-- =============================================================

