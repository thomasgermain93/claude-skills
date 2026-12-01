---
name: maquette-figma-hn
description: Use when creating or reworking a Figma mockup of a Hungry Nuggets client website (design system, wireframes, page designs, design proposals, a section to invent), or applying Thomas's feedback to one, before any Breakdance integration.
---

# Maquette Figma d'un site client HN

## Principe

Une maquette HN est une **composition**, pas une mise en page. Un jour, trois propositions propres (grille, composants, placeholders gris) ont été rejetées par Thomas : « c'est ignoble, pas créatif du tout, tu n'as pas respecté mes inspirations ». Ce qui manquait : ses formes, ses doodles, ses portraits détourés, ses photos. Les assets du client et les explorations de Thomas sont le **matériau** : on les clone et on compose avec.

Deuxième pilier : la **cohérence**, que Thomas juge avant tout (« la cohérence dans mes designs c'est le plus important »). Une seule famille d'icônes, un seul modèle par type de bloc, aucune valeur ressaisie à la main.

Outillage Figma : charger `figma:figma-use` avant tout `use_figma`, et `figma:figma-generate-design` pour assembler une page section par section (une section par appel, `get_screenshot` après chaque). Cette skill ne répète pas leurs règles d'API ; elle ajoute la méthode HN et les pièges vécus.

## Avant d'écrire dans le fichier

1. **Fichier dans une équipe Figma en plan Pro**. Un compte Starter plafonne les appels MCP en pleine génération.
2. **Lire ce qui existe** : page d'inspiration, maquettes déjà validées, design system, fiche client et charte `Clients/<domaine>/DESIGN.md` du Drive si elle existe (gabarit : `~/.claude/skills/integrate-figma-breakdance/charte-design-md.md`). Les décisions de Thomas qui y figurent ne se re-litigent pas.
3. **Largeur de frame = celle du fichier**, jamais une valeur par défaut : 1440, 1280 ou 1526 selon le projet. Mobile en 390. Points de rupture : ceux de Breakdance (1119 / 1023 / 767 / 479).
4. Le MCP Desktop n'expose que la page ouverte : si un nœud voisin renvoie « not found », demander à Thomas un lien `node-id` vers la page voulue au lieu de sonder des ids.
5. **Plusieurs agents sur le même fichier** : une bande de coordonnées x exclusive par agent (vérifier qu'elle est vide avant d'écrire), un seul agent propriétaire des composants partagés, les autres proposent sans appliquer.

## Ordre de travail

1. **Design system d'abord**, dans le fichier : variables (couleurs nommées par rôle, espacements, rayons), styles de texte, puis composants (bouton, carte, champ, icônes). C'est aussi l'ordre de Thomas dans Breakdance, donc tout ce qui est posé ici se transpose en presets. Valeurs d'espacement sur une grille de 4 px. Référence d'un DS HN : échelle typographique fluide (type Utopia), conteneur unique, cibles tactiles 44 px.
2. **Structure section par section**, dans cet ordre de préférence :
   - une section déjà validée dans le fichier : **cloner la plus proche** et la modifier. Méthode éprouvée : cloner la frame de l'accueil, la vider, reconstruire chaque section par clonage. Aucune couleur, typo ni espacement ressaisi, donc aucune dérive ;
   - un élément des explorations de Thomas ou du client : cloner (`page.loadAsync()` puis `clone()`, sans `setCurrentPageAsync` sur la page source) ;
   - rien d'existant : **Relume** comme modèle de structure (section suivante).
3. **Habillage** : lier chaque couleur, espacement et rayon aux variables, chaque texte à un style. Poser les vraies images et les éléments graphiques du client. Header, footer, CTA final et tout bloc répété deviennent des composants dont les pages consomment des instances.
4. **Contenu** : textes du client ou du site actuel en priorité. Contenu inventé : plausible et métier, aucun chiffre inventé ; il passe en lorem ipsum dès qu'un tiers a accès. Tics à éviter quand rien ne tranche : `~/.claude/skills/integrate-figma-breakdance/tics-ia.md`.
5. **Vérification visuelle** (section suivante), puis **point d'arrêt**.

## Relume : modèle de structure

Outils `mcp__claude_ai_Relume_MCP__*` (vérifiés en octobre 2026) :

- `list_categories` donne les 50 catégories ; `list_components` (avec `category`, ex. `faq-sections`) parcourt une catégorie de façon fiable ; `search_components` cherche en langage naturel mais reste approximatif (« hero avec portraits d'équipe » renvoie surtout des `team-sections`). Préférer `list_components` dès que la catégorie est connue.
- Chaque résultat porte slug, tags (colonnes, alignement, type d'image) et un lien **`preview`** : seuls `list_components` et `search_components` le donnent, pas `get_component`. Le PNG est un wireframe noir et blanc en 2800 px de large (rendu 1400 en 2x), lisible : le télécharger dans le scratchpad (`curl`) et le lire pour juger la structure. Les composants récents ont un GIF animé de 640 px, moins précis.
- `get_component` (avec `primitives: "names-only"`) renvoie le TSX : la grille et les proportions s'y lisent dans les classes Tailwind (ex. FAQ 3 : `lg:grid-cols-[.75fr,1fr]`, `lg:gap-x-20`, `py-16 md:py-24 lg:py-28`).

On reprend la **hiérarchie et le découpage** (colonnes, ordre des blocs, proportions), on reconstruit en auto-layout dans Figma, puis on remplace toutes les valeurs par celles du design system du client (conteneur, espacements, rayons, typo). Le style Relume (noir et blanc, angles droits, typo neutre) ne survit jamais. Le code React ne va pas non plus dans Breakdance.

## Règles de maquette validées par Thomas

- **Logique habituelle de Thomas** : maximum 3 colonnes, desktop compris ; au-delà de 3 éléments, carrousel horizontal (dernière carte coupée au bord, intention dans le nom du calque) plutôt que chevauchement ou rangée de 4 à 6 ; une seule échelle d'espacements (base 8), même valeur pour le même rôle partout. Wireframes : pas d'annotations sauf demande.
- Tout contenu reste dans le conteneur : la section est pleine largeur, son enfant direct porte la largeur du conteneur en `maxWidth` (oublié une fois, texte collé au bord). Un conteneur intermédiaire en `FILL` prend la largeur de la section, pas du conteneur : le poser en `FIXED`.
- Deux blocs visuels (photo, fond coloré) ne se touchent jamais.
- Pas de mot orphelin en fin de paragraphe : élargir le bloc de texte.
- Une bande visuelle = une section.
- Icônes : une seule famille par bloc et idéalement par site. Réseaux sociaux : glyphes officiels seuls, dans un contenant identique, vérifiés en zoom x3. Une seule icône flèche dans tout le fichier.
- Portraits et avatars en rond : vérifier le cadrage dans le rond, jamais à plat. Le cadrage d'une photo se règle par `scaleMode` + `imageTransform`, pas par la taille du cadre.
- Placeholders image seulement où aucune image n'existe ; une section clonée garde les photos de son modèle. Thomas masque des libellés de repérage sous ses photos : les réafficher avec un placeholder, les remasquer avec la photo.
- Ce que le client retire « en attendant » se **masque** (`visible = false`, suffixe explicite dans le nom), ne se supprime pas.
- Une intention sans propriété Figma (sticky, animation) se porte dans le **nom du calque** pour l'intégration.
- Textes affichés : ni tiret cadratin ni point médian.

Ces règles viennent de retours de Thomas sur plusieurs projets clients et sur la refonte du site de l'agence.

## Vérifier en regardant

- `get_screenshot` **par section**, desktop et mobile, et lire chaque capture. Valider la qualité graphique, pas seulement la structure : « qu'est-ce qui rend les références de Thomas vivantes, et est-ce présent chez moi ? » Si la réponse est « des aplats et du texte », ne pas livrer.
- `get_screenshot` isole le nœud : ce qui appartient au parent (trame, filets, overlay) n'apparaît pas. Pour voir la zone composée, `figma.createSlice()` aux coordonnées canvas, capturer, puis `slice.remove()` et balayer les SLICE restants.
- Export d'une frame plus haute que 4096 px : exporter en tranches et recoller.
- Après tout clonage desktop vers mobile : chercher les CTA en double et les conteneurs carrés devenus rectangles.

## Pièges les plus coûteux

| Symptôme | Cause | Fix |
|---|---|---|
| Aplat blanc inattendu derrière une case vide | `createAutoLayout()` pose un fond blanc | `fills = []` sur tout conteneur de mise en page ; remonter les parents avant d'accuser l'enfant |
| Gap réglé mais aucun espace, texte collé à l'icône | `SPACE_BETWEEN` ignore `itemSpacing` | Passer en `MIN` |
| Carte écrasée à 10 px de haut | `resize()` après `primaryAxisSizingMode = 'AUTO'` le remet en `FIXED` | `resize()` d'abord, modes de dimensionnement ensuite |
| Texte qui déborde en silence après override | `textAutoResize: 'NONE'` sur le composant | Passer en `'HEIGHT'` sur le composant |
| Contenu rogné, cartes aplaties | Enfant en `FILL` sur l'axe de croissance d'un parent en hauteur auto | Enfant en `HUG` (cartes à image) |
| Libellé de bouton collé à gauche | Conteneur en `MIN`, texte en `HUG` (`textAlignHorizontal` n'y peut rien) | Conteneur en `CENTER` |
| Frame ajoutée hors de sa section, section qui paraît vide | Coordonnées des enfants d'une SECTION relatives | Coordonnées relatives, contrôle par `absoluteBoundingBox`, `resizeWithoutConstraints` après ajout |
| Rectangle ajouté qui décale toute la page mobile | Frame mobile en auto-layout vertical | `layoutPositioning = 'ABSOLUTE'` |
| Instances qui perdent leurs couleurs | Contenu du composant remplacé, overrides détruits | Re-poser les overrides sur toutes les instances |
| La « sauvegarde » d'une page change avec l'original | `page.clone()` garde les instances liées | `detachInstance()` sur les instances de la copie |
| Image blanche malgré `success:true` | Figma ne restitue pas le WebP | Envoyer du JPEG ou PNG |
| Fill de bandeau impossible à recopier | Fill `PATTERN` refusé en écriture | Cloner le nœud source |
| Titres trop serrés | `letterSpacing` sans unité, tantôt px tantôt % | Lire le `tracking-[…]` de `get_design_context` |
| Badge en capitales, libellé souligné | Le style de texte impose `textCase` ou `textDecoration` | Remettre `ORIGINAL` / `NONE` après application du style |
| Jambages coupés | `leadingTrim: CAP_HEIGHT` dans un cadre qui clippe | `clipsContent = false` sur ces cadres sans fond |
| Position relue fausse | Calque retourné : `node.x` = bord droit | Lire `relativeTransform` |
| Index décalés dans une instance | Calques masqués absents de `children` | Garder les références avant de masquer |

## Thomas édite en même temps

Une valeur qui a changé entre deux lectures sans que l'agent l'ait touchée, c'est Thomas : demander avant de « corriger » (un recadrage fait à la main a déjà été écrasé ainsi). Dès qu'il annonce travailler sur une frame, travailler sur une copie et vérifier par capture que rien de sien n'a été écrasé.

## Point d'arrêt : validation par Thomas

Aucune page suivante, aucune déclinaison et aucune intégration avant son retour. Exporter les captures (desktop, mobile, détail du hero) dans `~/Downloads/maquette-<client>-<page>-{desktop,mobile}.png`, les envoyer sur Telegram avec les liens `node-id`, et lister en quelques lignes les choix tranchés seul (contenus inventés, prénoms posés sur des portraits, écarts au DS). Ses retours s'appliquent ensuite capture par capture et deviennent des règles du projet : les consigner dans la fiche client.

Une fois la maquette validée, l'intégration suit la skill `integrate-figma-breakdance`.
