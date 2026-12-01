---
name: integrate-figma-breakdance
description: Use when integrating a Figma design into a Breakdance WordPress site for a Hungry Nuggets client — building a new page, reworking a section, applying client feedback to an integrated page, or checking an integration against the mockup and across breakpoints.
---

# Intégrer un Figma dans Breakdance

## Principe

Thomas ne décalque pas le Figma, il le **traduit dans son système** : design system d'abord, réglages natifs, rem arrondis à 4px, et le responsive porté par les presets. Le Figma est une intention, pas une spec.

Sa consigne, mot pour mot : « tu fais, tu regardes le rendu, tu corriges, tu améliores ta manière, et ainsi de suite » — et **comparer au Figma à la fin de chaque boucle**.

Deux reproches déjà reçus, à ne pas refaire :
1. **Ne pas livrer une liste de défauts — les corriger.** Remonter « ce qui reste à faire » au lieu de le faire est l'inverse de la boucle.
2. **Ne pas juger le rendu à l'œil nu.** Montage côte à côte Figma | rendu, section par section.

Là où le Figma ne dit rien (responsive, contrastes), **trancher soi-même** avec des principes UI/UX plutôt que de bloquer Thomas. Pour trancher sans tomber dans le design générique, voir [`tics-ia.md`](tics-ia.md).

## Ordre de travail

**Avant la première page** — design system global (presets typo avec leur échelle sur 5 breakpoints, palette nommée en français, `vertical_padding` / `horizontal_padding` / `container_width`), navbar et footer sortis en header/footer globaux, incohérences du Figma relevées et valeurs normalisées décidées. Écrire ou mettre à jour `Clients/<domaine>/DESIGN.md` (gabarit : [`charte-design-md.md`](charte-design-md.md)) à partir des Globals posés : c'est la référence que relit tout agent avant de toucher au site.

**Pour chaque section, dans cet ordre** — jamais styliser avant que la structure soit posée :
1. **Squelette** : Section → Div → containers, vides
2. **Widgets** : éléments natifs posés dans les conteneurs
3. **Stylisation** : tag HTML selon la sémantique, preset selon le visuel, couleurs en variables de palette
4. **Responsive** : passe séparée, une fois le desktop validé

**⏸ Point d'arrêt après la première section** — dès que la **première section** d'une page est stylisée (étape 3 faite, avant le responsive et avant d'enchaîner), capture et envoi à Thomas sur Telegram, puis on attend son retour. Une seule fois par page, pas à chaque section. Ce qui se valide là, c'est **l'interprétation du Figma** — rythme vertical, presets, couleurs, densité : la corriger sur une section coûte cinq minutes, sur une page entière c'est tout à refaire. Ne pas rester bloqué pour autant : s'il ne répond pas, enchaîner sur la section suivante, mais **s'arrêter après deux sections** sans retour plutôt que dérouler la page.

**Réflexe de départ** : chercher une section déjà intégrée au design proche et la **cloner** plutôt que repartir de zéro. Une page entière peut se monter par clonage d'une page sœur.

**Section à inventer (rien dans le Figma, rien à cloner) → Relume.** Connecteur `mcp__claude_ai_Relume_MCP__*`, usage détaillé dans la skill `maquette-figma-hn` : de préférence, la section se maquette d'abord dans Figma. Le code Relume sort en React + Tailwind : il ne se copie **jamais** tel quel dans Breakdance. Il sert de modèle de structure (layout, hiérarchie, proportions) qu'on refait en éléments natifs, avec les presets et la palette du client.

## Règles permanentes

| Règle | Détail |
|---|---|
| Rem base 16, grille 4px | `0.5 · 0.75 · 1 · 1.25 · 1.5 · 2 · 3 · 4 · 5rem`. `0.85rem` ou `1.15rem` = erreur |
| Jamais de valeur en dur | Couleur = `var(--bde-palette-color-…)`, typo = preset. Le direct est réservé au layout |
| Grille 3 colonnes | `layout: grid`, `g_items_per_row: 3`, bloc large en `grid-column: span 2`. Pas de flex en % |
| Custom CSS d'élément | Seulement quand l'UI n'expose pas le réglage. Une règle, sur l'élément concerné |
| Carrousel dès 4 éléments | 3 colonnes max hors header et footer, **même si le Figma en montre 4** (maquette d'un tiers comprise) : adapter et le signaler, sauf exception validée par Thomas pour un site précis. Une grille qui passe à la ligne est un écart. Slides par vue en décimales pour le peek |
| Cartes cliquables | `WrapperLink` en racine, **aucun** lien à l'intérieur (piège `<a>` dans `<a>`) |
| Ne toucher un breakpoint que s'il casse | Sauf champ dont la valeur *est* le comportement responsive (slides per view) |
| Rangée de logos | Élément **`LogoList`**, en marquee animé (`list.type: animated`, stop-on-hover, fondu des deux côtés dans la couleur de fond). Jamais des `Image2` alignés à la main |
| Padding vertical de section | **Le sien, pas celui du Figma** — réglage global, ~5 à 6rem. La maquette ne donne que le rythme *interne* |
| Visuel posé sur le fond | **Bordure ou non : selon le site** (fiche projet ou sections déjà validées ; HN : ni bordure ni ombre). Sans règle écrite, reprendre ce que fait le site, jamais d'ombre portée ajoutée d'office. Et demander le **SVG** plutôt que recadrer un raster |
| Animations d'entrée | **Courtes** (retour de Thomas : « trop lentes sur tout le site ») : entête en `fade` 300 ms, contenu en `slideUp` 400 ms avec translation de 20 px et décalage de +100 ms, cascade de 70 ms entre les éléments d'une liste, déclenchement à 20 px de l'entrée dans l'écran, une seule fois. Le **hero ne dépend jamais du JS** : il entre en CSS (~300 ms) dès le premier affichage. Respecter `prefers-reduced-motion`. `settings.animations.entrance_animation` |
| Propriété de texte | Chercher d'abord dans `customTypography.advanced` (`textWrap`, `letterSpacing`, `textTransform`…) — `text-wrap: balance` s'y règle, inutile d'écrire du CSS |
| Pile de police | Recopier le `font-family` de l'app du client **dans son ordre exact**, sans l'interpréter |
| Fin de section | Aucune Div vide, aucune couleur en dur, aucun `margin`/`max_width` sans effet, aucun lien hérité d'un clonage |

## Vérifier — obligatoire avant de dire « c'est fait »

Trois scripts dans `scripts/`, tous éprouvés en production :

```bash
./scripts/shot.sh <url> <nom> <largeur>          # capture fullPage FIABLE
./scripts/audit.sh <url> <nom> 1440 1280 1119 1023   # puis 767 479 390
./scripts/contrast.sh <url> <nom> <largeur>      # texte sur photo, texte masqué
```

- `shot.sh` neutralise `[data-entrance]{visibility:hidden}` — **sans ça des sections entières sortent vides** et on diagnostique un faux bug.
- `audit.sh` remonte débordement, éléments hors cadre, chevauchement, images cassées, texte tronqué, cibles tactiles, police < 12px. Largeurs à couvrir : **1440 / 1280 / 1119 / 1023 / 767 / 479 / 390** (les 4 breakpoints Breakdance encadrés).
- `contrast.sh` masque le texte avant d'échantillonner le fond, sinon l'antialiasing des lettres blanches est compté comme fond clair et gonfle le taux de non-conformité. Il **ne note pas** les textes situés dans un carrousel (les slides bougent entre la mesure et la capture) : il les liste pour vérification à l'œil.

⚠️ **La police du VPS n'est pas celle du client.** Si la pile commence par une police système
(Helvetica Neue, SF Pro…), elle est absente du serveur et Chromium retombe sur la suivante : la
capture ne montre pas ce que Thomas voit, et les coupures de ligne diffèrent. Forcer un substitut
métrique dans le `addStyleTag` (`Nimbus Sans` pour la famille Helvetica) ou lui demander une capture.

**Puis REGARDER les captures.** Les métriques répondent à « est-ce cassé ? », jamais à « est-ce lisible et juste ? ». Une largeur non regardée ne figure pas dans le rapport. La règle vit aussi dans `wp-breakdance`.

**Avant mise en ligne, dérouler la recette** de [`recette.md`](recette.md) : clavier, focus, formulaires, cibles tactiles, typographie, mouvement réduit. Ce sont les points que les scripts ne voient pas.

**Montage de comparaison** :
```bash
convert figma.png -crop 1280xH+0+Y +repage -resize 700x -bordercolor gray -border 2 /tmp/f.png
convert rendu.png -crop 1280xH+0+Y +repage -resize 700x -bordercolor gray -border 2 /tmp/r.png
montage /tmp/f.png /tmp/r.png -tile 2x1 -geometry +4+4 -background white cmp.png
```

## Pièges qui coûtent le plus cher

| Symptôme | Cause | Fix |
|---|---|---|
| Section vide sur la capture | `[data-entrance]{visibility:hidden}` | `addStyleTag` avant capture (`shot.sh`) |
| Ma modif JSON n'a aucun effet | Mauvaise clé — elles diffèrent **par type d'élément** | Dumper les chemins réels avant d'écrire. Ex. colonnes d'un PostsLoop = `design.list.items_per_row`, pas `content.layout` |
| Padding/largeur ignorés sur un Div | Section ≠ Div | Div : `design.container.padding.padding.<bp>` et `design.container.width` |
| Règle CSS d'élément écrasée | Les `post-<id>-defaults.css` des global blocks redéclarent le générique | Redéclarer **toutes** les propriétés du groupe (`display` **et** `flex-direction`) |
| Dégradé d'overlay inchangé | Breakdance rend depuis `value`, pas depuis `points` | Réécrire `points`, `value` **et** `svgValue` |
| Overlay pas déclinable par breakpoint | Le champ n'accepte pas de valeur responsive | Custom CSS sur `%%SELECTOR%% > .section-background-overlay` en media query |
| Shortcode WP affiché littéralement | Breakdance n'exécute que ses propres shortcodes | Enregistrer un **champ Dynamic Data** custom |
| La page refuse de s'ouvrir dans le builder | `_nextNodeId` non mis à jour après un clonage | `_nextNodeId` = plus grand id de nœud + 1 |
| Cache-buster qui renvoie une autre page | `?w=` et `?m=` sont des query vars WordPress | Utiliser `?v=` ou `?nocache=` |
| Icône avec bande noire | `.breakdance-icon-atom` a un fond noir par défaut | Poser `background: Transparent` + `padding: 0` |
| Autoplay / IntersectionObserver qui ne démarre jamais | L'élément observé est en `display: contents` : il **n'a aucune boîte**, `getBoundingClientRect()` = 0×0, l'observer ne le voit jamais et `pointerenter/leave` ne s'y déclenchent pas | Observer un ancêtre qui a une vraie boîte (`closest('.bde-div')`) |
| Halo décoratif coupé net au bord de la section | Un `radial-gradient` dont centre + rayon dépasse 100 % est **clippé** par la boîte : ça souligne la fin de section au lieu de la fondre | Porter le halo sur un `::after` en `inset: 0` et le **masquer** verticalement (`mask-image: linear-gradient(to bottom,#000 0 55%,transparent 88%)`) — garde la forme, éteint le bord |
| Mes écritures ont disparu | Sauvegarde depuis le builder | Breakdance ne fusionne jamais : prévenir avant d'écrire, vérifier après |

## Contenu client : vérifier sur le HTML servi

Une demande « retirer X partout » ne se vérifie **pas** dans `_breakdance_data` seulement — les templates Single/Archive affichent des user meta et champs dynamiques qui ne sont dans aucune page :

```bash
for u in "" "page/" "blog/" "un-article/" "contact/" "category/x/"; do
  printf "%-30s " "/$u"; curl -s "https://site/$u" | grep -oiE "motif" | sort -u | tr '\n' ' '; echo
done
```

## ⚠️ Dès qu'il a ouvert le builder, on ne régénère plus : on patche

Un script qui reconstruit l'arbre entier écrase ses retouches. À la première sauvegarde de sa part,
basculer sur : **dump de l'arbre vivant → modification ciblée par chemin d'index → réécriture**.
Le script de construction ne sert plus qu'à documenter la passe initiale.

Pour savoir ce qu'il a changé, diffe **ton arbre écrit par script** contre l'arbre en base — pas
les révisions WordPress, qui ne contiennent que ses propres sauvegardes. Compare la structure
(chemin d'index + type d'élément) et les seules valeurs que tu avais posées : le builder ré-expanse
tous les défauts, un diff brut noie le signal sous des centaines de faux positifs.

## Écriture par script

Générer le tree → `docker cp` dans le container → `wp eval-file` avec `$wpdb->update()` direct (jamais `wp_update_post`, il encode les apostrophes) et `JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES` → `wp_cache_flush()` → `\Breakdance\Render\generateCacheForPost($id)`.
**Toujours** relire le CSS généré (`uploads/breakdance/css/post-<id>.css`) : écrire dans le JSON ne prouve rien, une mauvaise clé est ignorée en silence.

⚠️ Container Coolify : `--path=/var/www/vhosts/localhost/html`, et **jamais en root** (`-u ubuntu`).

## Pour aller plus loin

- **`wp-breakdance`** — structure des données, Isotope, loops, conditions PHP
- **`obsidian-maintenance-log`** — journaliser l'intervention après coup
