# Admin Web — Composants

Ce document liste les composants UI de l'admin web et leur usage.

## Composants shadcn/Radix

L'admin utilise **shadcn/ui** (basé sur Radix UI) pour les composants primitifs. Tous sont dans `src/components/ui/` :

| Composant | Usage |
|-----------|-------|
| `button.tsx` | Boutons (variants : default, destructive, outline, secondary, ghost, link) |
| `card.tsx` | Cartes de contenu |
| `dialog.tsx` | Fenêtres modales |
| `dropdown-menu.tsx` | Menus déroulants |
| `table.tsx` | Tableaux de données |
| `form.tsx` | Formulaires (avec react-hook-form) |
| `input.tsx` | Champs de saisie |
| `select.tsx` | Listes déroulantes |
| `tabs.tsx` | Onglets |
| `badge.tsx` | Badges de statut |
| `sheet.tsx` | Panneaux latéraux |
| `skeleton.tsx` | Placeholders de chargement |
| `tooltip.tsx` | Infobulles |
| `avatar.tsx` | Avatars |
| `separator.tsx` | Séparateurs |
| `switch.tsx` | Interrupteurs |
| `checkbox.tsx` | Cases à cocher |
| `radio-group.tsx` | Boutons radio |
| `calendar.tsx` | Calendrier/sélecteur de date |
| `chart.tsx` | Graphiques (wrapper recharts) |
| `progress.tsx` | Barres de progression |
| `sonner.tsx` | Toasts de notification |
| `tabs.tsx` | Navigation par onglets |
| `pagination.tsx` | Pagination |
| `breadcrumb.tsx` | Fil d'Ariane |
| `accordion.tsx` | Accordéons |
| `carousel.tsx` | Carrousels |
| `command.tsx` | Palette de commandes (⌘K) |
| `drawer.tsx` | Tiroirs responsives |
| `hover-card.tsx` | Cartes au survol |
| `input-otp.tsx` | Champ OTP |
| `menubar.tsx` | Barre de menu |
| `navigation-menu.tsx` | Menu de navigation |
| `popover.tsx` | Popovers |
| `resizable.tsx` | Panneaux redimensionnables |
| `scroll-area.tsx` | Zone défilante |
| `sidebar.tsx` | Barre latérale (shadcn) |
| `slider.tsx` | Curseurs |
| `textarea.tsx` | Zones de texte |
| `toggle.tsx` | Boutons toggle |
| `toggle-group.tsx` | Groupes de toggle |
| `alert.tsx` | Alertes |
| `alert-dialog.tsx` | Alertes modales |
| `aspect-ratio.tsx` | Ratio d'aspect |
| `collapsible.tsx` | Sections repliables |
| `context-menu.tsx` | Menus contextuels |
| `label.tsx` | Étiquettes |
| `toggle-group.tsx` | Groupes de bascule |

## Composants métier (admin)

| Composant | Fichier | Usage |
|-----------|---------|-------|
| Sidebar | `components/admin/Sidebar.tsx` | Navigation latérale admin |
| Topbar | `components/admin/Topbar.tsx` | Barre supérieure admin |
| KpiCard | `components/admin/KpiCard.tsx` | Carte d'indicateur KPI |
| DataTable | `components/admin/DataTable.tsx` | Tableau de données filtré/triable |
| DashboardCharts | `components/admin/DashboardCharts.tsx` | Graphiques du dashboard |
| PageHeader | `components/admin/PageHeader.tsx` | En-tête de page |
| EmptyState | `components/admin/EmptyState.tsx` | État vide |
| CommerceStatsPanel | `components/admin/CommerceStatsPanel.tsx` | Statistiques commerces |
| LogisticsStatsPanel | `components/admin/LogisticsStatsPanel.tsx` | Statistiques logistique |
| OrderAmountBreakdown | `components/admin/OrderAmountBreakdown.tsx` | Détail montant commande |
| EventTimeline | `components/admin/EventTimeline.tsx` | Timeline événements |
| UsageDashboardPanel | `components/admin/UsageDashboardPanel.tsx` | Panel d'usage |

## Composants métier (entreprise logistique)

| Composant | Fichier | Usage |
|-----------|---------|-------|
| EntrepriseSidebar | `components/entreprise/EntrepriseSidebar.tsx` | Navigation latérale entreprise |
| EntrepriseTopbar | `components/entreprise/EntrepriseTopbar.tsx` | Barre supérieure entreprise |
| CourierAvailabilityBadge | `components/entreprise/CourierAvailabilityBadge.tsx` | Badge disponibilité livreur |
| CreateCourierForm | `components/entreprise/CreateCourierForm.tsx` | Formulaire création livreur |
| DeliveryDelayBadge | `components/entreprise/DeliveryDelayBadge.tsx` | Badge retard livraison |
| OperationDeliveryCard | `components/entreprise/OperationDeliveryCard.tsx` | Carte opération livraison |

## Convention de nommage

Les composants suivent la convention :
- `PascalCase.tsx` pour les fichiers
- Export nommé par défaut
- Props typées avec `interface ComponentProps`

```typescript
interface KpiCardProps {
  title: string;
  value: string | number;
  trend?: number;
  icon: React.ReactNode;
}

export default function KpiCard({ title, value, trend, icon }: KpiCardProps) {
  // ...
}
```

---

*Voir aussi : [structure.md](./structure.md), [routing.md](./routing.md).*
