# Diagrammes de GoLivra

Index de tous les diagrammes (Mermaid) du projet. Ils sont rendus nativement par GitHub, GitLab et VS Code (extension Mermaid).

## 1. Architecture globale

```mermaid
flowchart TB
    Mobile["📱 Mobile\nExpo RN"]
    Admin["🖥️ Admin\nTanStack"]
    Vitrine["🌐 Vitrine\n(statique)"]
    API["🔒 Backend Express"]
    SB[(Supabase PG)]
    TW[Twilio]
    PW[PawaPay]
    Expo[Expo Push]

    Mobile --> API
    Admin --> API
    Vitrine -.-> API
    API --> SB
    API --> TW
    API <--> PW
    API --> Expo
```

## 2. Zones de confiance

```mermaid
flowchart LR
    subgraph UN["❌ Non fiable"]
        U1[Appareils utilisateurs]
        U2[Réseau Internet]
    end
    subgraph MID["🔁 Frontière"]
        T[TLS / HTTPS]
        V[Validation entrées]
        RL[Rate limiting]
        A[Auth session]
    end
    subgraph TR["✅ Fiable"]
        S[Serveur Node]
        SEC[Secrets env]
        DB[(Supabase)]
    end
    U1 --> U2 --> T --> V --> RL --> A --> S
    S --> SEC
    S --> DB
```

## 3. Architecture des rôles et permissions

```mermaid
flowchart TB
    subgraph Roles["6 rôles (table roles)"]
        Client[client]
        Resto[restaurateur]
        Com[commercant]
        Admin[admin]
        Liv[livreur]
        Gest[gestionnaire_logistique]
    end

    subgraph Perms["Périmètre d'action"]
        P1[Commander, payer, évaluer]
        P2[Gérer restaurant + plats]
        P3[Gérer boutique + articles]
        P4[Modérer, finances, observabilité]
        P5[Livrer missions]
        P6[Gérer entreprise logistique + flotte]
    end

    Client --> P1
    Resto --> P2
    Com --> P3
    Admin --> P4
    Liv --> P5
    Gest --> P6
```

| Route | Rôles autorisés |
|-------|-----------------|
| `POST /api/orders` | client, admin |
| `POST /api/products/enterprise/:id` | restaurateur, commercant, admin |
| `PATCH /api/orders/:id/status` | restaurateur, commercant, admin |
| `POST /api/delivery/courier/accept/:id` | livreur, admin |
| `POST /api/logistics/livreurs` | gestionnaire_logistique, admin |
| `/api/admin/*` | admin uniquement |

## 4. Flux d'authentification (inscription + OTP)

```mermaid
sequenceDiagram
    participant U as App mobile
    participant API as Backend
    participant SB as Supabase
    participant TW as Twilio SMS

    U->>API: POST /api/otp/request {telephone}
    API->>SB: génère code, insert otp (expire 10 min)
    alt OTP_TEST_MODE=0
        API->>TW: sendSms(telephone, code)
        TW-->>U: SMS reçu
    else OTP_TEST_MODE=1
        API-->>U: code renvoyé dans la réponse (dev)
    end
    U->>API: POST /api/otp/verify {telephone, code}
    API->>SB: marque otp statut=verifie
    API-->>U: {verified: true}
    U->>API: POST /api/auth/register {telephone, code, password, role...}
    API->>SB: crée utilisateur + session (token_hash)
    API-->>U: {token, user}
```

## 5. Flux d'une commande (complet)

```mermaid
stateDiagram-v2
    [*] --> panier
    panier --> en_attente: POST /api/orders
    en_attente --> payee: POST /api/orders/:id/pay (webhook COMPLETED)
    payee --> acceptee: marchand accepte sous-commande
    acceptee --> en_preparation
    en_preparation --> prete
    prete --> collectee: livreur collecte
    collectee --> en_route
    en_route --> livree
    livree --> [*]: escrow.release()
    en_attente --> annulee: refus / expiration
    payee --> remboursee: escrow.refund()
    annulee --> [*]
    remboursee --> [*]
```

## 6. Flux de paiement & escrow

```mermaid
flowchart TB
    Pay["Client paie\nPOST /orders/:id/pay"] --> Init["payment.service.initiate"]
    Init --> PP["PawaPay /deposits"]
    PP --> WH["Webhook deposit COMPLETED"]
    WH --> Hold["escrow.hold()\nargent bloqué plateforme"]
    Hold --> Wait{Commande livrée ?}
    Wait -->|oui| Rel["escrow.release()"]
    Wait -->|annulée| Ref["escrow.refund()"]
    Rel --> Merch["Marchand crédité\n(vente - commission)"]
    Rel --> LIV["Livreur crédité\n(frais - commission)"]
    Rel --> Plat["Plateforme conserve\ncommission"]
    Ref --> Cli["Client remboursé"]
```

## 7. Flux de livraison

```mermaid
sequenceDiagram
    participant SC as Sous-commande (prete)
    participant D as dispatch.service
    participant L as Livreur
    participant API as Backend
    participant C as Client

    SC->>D: onSousCommandeReady()
    D->>API: attribue à un livreur disponible
    API->>L: notif + Expo push "mission"
    L->>API: POST /delivery/courier/accept/:id
    API->>C: notif "livreur en route"
    L->>API: /advance (en_collecte → collectee → en_route)
    L->>API: /complete → livrée
    API->>API: escrow.release()
    API->>C: notif "livré"
```

## 8. Flux de notifications

```mermaid
flowchart LR
    Event[Événement métier<br/>commande, paiement...] --> NS[notification.service]
    NS --> DB[(table notifications)]
    NS --> Push[push.service → Expo Push API]
    DB --> Mobile[mobile: GET /api/notifications]
    Push --> Mobile2[mobile: push native]
```

## 9. Cycle d'une session

```mermaid
stateDiagram-v2
    [*] --> active: login/register (token_hash créé)
    active --> expired: expire_at dépassé
    active --> revoked: logout / change-password / delete-account
    active --> active: requête Bearer valide
    expired --> [*]
    revoked --> [*]
```

## 10. Gestion des erreurs

```mermaid
flowchart TB
    Err[Erreur levée] --> Norm[normalizeSupabaseError]
    Norm --> Map{Mapping status → code}
    Map -->|400| REQUETE_INVALIDE
    Map -->|401| NON_AUTORISE
    Map -->|403| INTERDIT
    Map -->|404| INTROUVABLE
    Map -->|409| CONFLIT
    Map -->|429| RATE_LIMIT
    Map -->|5xx| ERREUR_SERVEUR
    Norm --> Obs[recordIncidentAsync si 4xx/5xx]
    REQUETE_INVALIDE --> Resp["{message, code, requestId}"]
    Obs --> Resp
```

## 11. Architecture de la base de données (vue macro)

```mermaid
erDiagram
    utilisateurs ||--o{ sessions : a
    utilisateurs ||--o{ adresses : a
    utilisateurs ||--o{ restaurants : possede
    utilisateurs ||--o{ boutiques : possede
    utilisateurs ||--o{ livreurs : est
    restaurants ||--o{ plats : vend
    boutiques ||--o{ articles : vend
    utilisateurs ||--o{ paniers : a
    paniers ||--o{ panier_items : contient
    utilisateurs ||--o{ commandes : passe
    commandes ||--o{ sous_commandes : eclatee_en
    sous_commandes ||--o{ sous_commande_items : contient
    sous_commandes ||--o{ livraisons : genère
    commandes ||--o{ paiements : paye_par
    sous_commandes ||--o{ commissions : genere
    utilisateurs ||--o{ portefeuilles : possede
    portefeuilles ||--o{ transactions_portefeuille : enregistre
```

## 12. Architecture du monorepo (sous-modules Git)

```mermaid
flowchart TB
    Parent["Dépôt parent\nGo Livra App"]
    Parent -->|"gitlink 160000"| M[golivra]
    Parent -->|"gitlink 160000"| B[golivra-backendcd]
    Parent -->|"gitlink 160000"| A[golivra-admin]
    Parent -->|"gitlink 160000"| V[golivra-site-vitrine]
    M -.->|"bump commit"| Parent
    B -.->|"bump commit"| Parent
    A -.->|"bump commit"| Parent
    V -.->|"bump commit"| Parent
```

## 13. Pipeline de déploiement

```mermaid
flowchart LR
    subgraph Dev["🔧 Dev local"]
        Code[Édition]
        Code --> Test["npm test / expo start"]
    end
    subgraph Prod["🚀 Production"]
        subgraph Backend
            Push1[git push GolivraBack] --> Render1[Render Web Service]
            Render1 --> API[API golivraback.onrender.com]
        end
        subgraph AdminSite
            Push2[git push GolivraSiteAdmin] --> Render2[Render Static Site]
            Render2 --> AdminSite[golivra-admin.onrender.com]
        end
        subgraph MobileApp
            EAS[eas build] --> Store[Play Store / App Store]
        end
    end
    Dev --> Prod
```

## 14. Architecture logistique multi-tenant

```mermaid
flowchart TB
    GL[GoLivra]
    subgraph Affiliation["Affiliation livreur (mutuellement exclusive)"]
        D1[Livreur indépendant GoLivra]
        D2[Livreur entreprise logistique]
        D3[Livreur restaurant/boutique]
    end
    EL[Entreprise logistique autonome]
    EL --> D2
    GL --> D1
    Restaurant[Restaurant] --> D3
    Boutique[Boutique] --> D3
    EL --> Z1[Zone activité]
    EL --> Veh[Véhicules]
    EL --> Disp[Disponibilités]
```

---

*Pour le détail de chaque flux, voir les documents correspondants dans `payments/`, `backend/`, `database/`.*
