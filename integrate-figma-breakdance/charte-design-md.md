# Gabarit de charte client (format DESIGN.md)

Une charte remplie par client vit dans le Drive : `Clients/<domaine>/DESIGN.md`. Tout agent la relit avant de toucher au site. Lint possible (non testé, clés FR peut-être refusées) : `npx @google/design.md lint DESIGN.md`.

```markdown
---
name: <Client>
source: <lien Figma>, Globals Breakdance de <site>
colors:            # noms = noms de la palette Breakdance
  Titre sombre: "#..."
  Texte corps: "#..."
  Accent: "#..."         # une seule couleur d'action
  Gris bordure: "#..."
typography:        # presets Breakdance, échelle sur 5 breakpoints (rem)
  H1/Text-6xl: { font: "<pile exacte du client>", weight: 400, size: [4, 3.625, 3.25, 2.875, 2.5], lineHeight: 1.15 }
  Body/Text-base: { ... }
rounded: { sm: 0.5rem, md: 1rem, lg: 1.75rem, pill: 999px }
spacing:           # grille 4 px, rem base 16
  section_vertical: 5rem
  container_width: 70.5rem
  gap: [0.5, 0.75, 1, 1.5, 2, 3, 4]
components:
  Primary/Icone: { background: "{colors.Accent}", text: "...", radius: "{rounded.pill}" }
icons: <une seule famille, style, contenant>
---
## Identité en une phrase
## Couleurs (rôle de chaque slot)
## Typographie
## Espacements et grille
## Composants (presets bouton, cartes, formulaires)
## Mouvement (entrées : fade / slideUp +200 ms / cascade 200 ms)
## À faire / À ne pas faire (règles propres au client)
## Journal des décisions (date, décision, qui a tranché)
## Zones non couvertes par le Figma
```
