# API Livraison

## Statut — `/api/delivery`

### `GET /api/delivery/status/:orderId`

Statut de livraison pour une commande. **Auth requise.**

**Réponse :**
```json
{
  "sous_commandes": [
    {
      "id": "uuid",
      "statut": "en_attente",
      "livraison": {
        "statut": "en_collecte",
        "livreur": { "nom": "...", "telephone": "..." },
        "position": { "lat": -4.269, "lng": 15.271 }
      }
    }
  ]
}
```

## Côté livreur

### `PATCH /api/delivery/courier/availability`

Changement de disponibilité. **Auth requise** (livreur, admin).

**Corps :**
```json
{
  "disponible": true
}
```

### `POST /api/delivery/courier/position`

Mise à jour de la position GPS. **Auth requise** (livreur, admin).

**Corps :**
```json
{
  "latitude": -4.269,
  "longitude": 15.271
}
```

### `POST /api/delivery/courier/accept/:deliveryId`

Accepter une mission de livraison. **Auth requise** (livreur, admin).

### `POST /api/delivery/courier/advance/:deliveryId`

Avancer le statut de livraison (en_collecte → collectee → en_route). **Auth requise** (livreur, admin).

### `POST /api/delivery/courier/complete/:deliveryId`

Marquer la livraison comme terminée. Déclenche `escrow.release()`. **Auth requise** (livreur, admin).

## Côté vendeur

### `GET /api/delivery/vendor/enterprise/:enterpriseId`

Livraisons d'un établissement. **Auth requise** (vendeur).

## Logistique — `/api/logistics`

### `POST /api/logistics/livreurs`

Ajout d'un livreur à une entreprise logistique. **Auth requise** (gestionnaire_logistique, admin).

### `GET /api/logistics/livreurs`

Liste des livreurs de l'entreprise. **Auth requise** (gestionnaire_logistique, admin).

---

*Voir aussi : [orders.md](./orders.md), [admin.md](./admin.md), [payments/escrow-flow.md](../payments/escrow-flow.md).*
