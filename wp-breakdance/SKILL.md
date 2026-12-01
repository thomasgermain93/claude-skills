---
name: wp-breakdance
description: Use when intervening on a WordPress site built with Breakdance builder — editing texts, templates, or layouts via SSH/PHP or Chrome MCP, handling data storage quirks, apostrophe encoding, Isotope.js filtering, template access issues, Post Loop Builder dynamic queries, or Breakdance conditions.
---

# Breakdance Builder — Guide d'intervention

## Overview

Breakdance est un page builder WordPress qui stocke son contenu dans des meta JSON imbriquées. Les textes ne sont **pas** dans `post_content` — ils sont dans `_breakdance_data`. Toute intervention directe requiert une connaissance de cette structure.

## ⛔ Règle n°1 : vérifier le VISUEL, pas seulement le code

**Une intervention n'est jamais « vérifiée » tant que je n'ai pas REGARDÉ le rendu**, à chaque largeur que j'annonce — au minimum **390px et une largeur desktop**.

Les métriques au DOM (`scrollWidth > innerWidth`, `flex-direction`, `gridTemplateColumns`, nombre de nœuds) répondent à « est-ce cassé ? », **jamais** à « est-ce lisible et juste ? ». Elles laissent passer : un texte blanc devenu illisible sur la zone claire d'une photo, des éléments qui partent en escalier, une hiérarchie visuelle cassée, un vide béant, un libellé de bouton de la même couleur que son fond.

*Incident fondateur (un site client, été 2026)* : page Contact livrée avec « vérifié à 1440/1000/767/390, pas de débordement, le split passe en colonne » — toutes les mesures justes. Retour de Thomas : « Check le responsive pcq là ça va pas du tout ». Le voile du hero, calibré sur un cadrage desktop sombre, laissait le texte blanc illisible en mobile.

**En pratique**
1. `saveScreenshot()` à chaque largeur annoncée, puis **lire** l'image (outil Read). Une largeur non regardée ne figure pas dans le rapport.
2. Texte posé sur une image → **mesurer le contraste sur la capture** (échantillonner le fond aux emplacements du texte, calculer le ratio, viser ≥ 4,5:1). Une opacité d'overlay validée en desktop ne vaut rien en mobile : le cadrage `cover` change tout.
3. Comparer côte à côte avec la maquette (`montage -tile 2x1`) plutôt que de se fier à son souvenir du design.
4. Piège de capture : en headless, une capture `fullPage` **ne rend pas les iframes tierces** (Google Maps, Tally, YouTube) — elles apparaissent en vides blancs. Recapturer en viewport après scroll avant de conclure à un bug.

## Structure des données

### Meta principale : `_breakdance_data`

```php
$meta = get_post_meta($post_id, '_breakdance_data', true);
// C'est une chaîne JSON. Elle contient :
// {
//   "tree_json_string": "{ ... JSON encodé en string ... }",
//   ...
// }
```

**Double encodage** : `_breakdance_data` est JSON → `tree_json_string` est lui-même JSON encodé en string à l'intérieur.

### Décoder le tree

```php
$decoded = json_decode($meta_value, true);
$tree = json_decode($decoded['tree_json_string'], true);
```

### Textes en unicode échappé

Les chaînes de caractères sont stockées en séquences `\uXXXX`. Pour trouver les textes :

```php
preg_match_all('/"text":"([^"]{10,200})"/', $meta_value, $matches);
foreach ($matches[1] as $raw) {
    $txt = json_decode('"' . $raw . '"'); // décode l'unicode
    echo bin2hex(mb_substr($txt, 0, 3)); // vérifier les apostrophes
}
```

### Apostrophes : piège majeur

- Apostrophe droite `'` = U+0027 = `27` en hex
- Apostrophe typographique `'` = U+2019 = `e28099` en hex (UTF-8)

Breakdance utilise des **apostrophes typographiques** dans ses textes. Les recherches PHP doivent utiliser `\xe2\x80\x99` ou la constante UTF-8 directement.

## Modifier un texte via PHP/SSH

**Ne jamais utiliser `wp_update_post()`** — il encode les apostrophes en `&#039;` via `wp_filter_post_kses`.

Utiliser **`$wpdb->update()` direct** :

```php
function update_bd_text($post_id, $old_text, $new_text) {
    global $wpdb;
    $row = $wpdb->get_row($wpdb->prepare(
        "SELECT meta_id, meta_value FROM {$wpdb->postmeta} WHERE post_id = %d AND meta_key = '_breakdance_data'",
        $post_id
    ));
    $decoded = json_decode($row->meta_value, true);
    $tree = json_decode($decoded['tree_json_string'], true);

    $found = false;
    array_walk_recursive($tree, function(&$val) use ($old_text, $new_text, &$found) {
        if (is_string($val) && $val === $old_text) {
            $val = $new_text;
            $found = true;
        }
    });

    $decoded['tree_json_string'] = json_encode($tree, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    $new_meta = json_encode($decoded, JSON_UNESCAPED_UNICODE);
    $wpdb->update($wpdb->postmeta, ['meta_value' => $new_meta], ['meta_id' => $row->meta_id]);
    return $found;
}
```

**Flags obligatoires** : `JSON_UNESCAPED_UNICODE` + `JSON_UNESCAPED_SLASHES` pour que les textes restent lisibles (pas de `\u00e9` etc.).

## Templates Breakdance

Les templates sont des posts de type `breakdance_template`. Ils ne sont **pas** éditables via `post.php?action=edit` standard (erreur "pas d'autorisation").

**Accès direct dans l'éditeur :**
```
https://example.com/?breakdance=builder&id={TEMPLATE_ID}
```

**Trouver les IDs des templates :**
```sql
SELECT ID, post_title FROM wp_posts WHERE post_type = 'breakdance_template';
```

## Isotope.js dans Breakdance

Breakdance intègre Isotope.js pour les layouts masonry sous la classe `.bde-loop-isotope`.

```js
// Accéder à l'instance
const iso = Isotope.data(document.querySelector('.bde-loop-isotope'));

// Filtrer
iso.arrange({ filter: '.ma-classe' });

// Après ajout dynamique de classes
iso.reloadItems();
iso.arrange();
```

**Important** : utiliser `Isotope.data()` (pas `jQuery.data()`).

## Labels CPT/Taxonomies — fix apostrophes SCF

SCF (Secure Custom Fields) encode les apostrophes en `&#039;` lors du `register_post_type()`. Fix via filtre WordPress :

```php
add_filter('post_type_labels_mon-cpt', function($labels) {
    foreach ((array) $labels as $key => $val) {
        if (is_string($val)) $labels->$key = html_entity_decode($val, ENT_QUOTES, 'UTF-8');
    }
    return $labels;
});
// Même pattern pour taxonomy_labels_{slug}
```

## Sauvegarde via Chrome MCP

- Le bouton **Save** de l'éditeur Breakdance peut ne pas changer d'état visuellement après la sauvegarde, mais la sauvegarde est bien effectuée.
- Pour forcer via JavaScript : `document.querySelector('button[class*="save"], button').click()` (chercher le bouton "Save")
- Heartbeat WordPress peut bloquer les soumissions de formulaire JS — toujours faire sauvegarder manuellement en cas de doute.

## Bannière cookie (custom code)

> **Skill dédié** : pour poser, réparer, styler ou vérifier une bannière complète, utiliser le skill **`cookie-banner-hn`** (template paramétré + script de vérif dev-browser + table des pièges, dont le nom de méthode `openPreferencesCenter`). La section ci-dessous n'est qu'un rappel condensé — le skill dédié fait autorité.

Convention HN actuelle (pas Complianz par défaut) : injecter TermsFeed + Google Consent Mode v2 directement en **Breakdance → Settings → Custom Code → Footer**, via `set_global_option()` (jamais `wp option update` brut, qui corrompt les options Breakdance). Pattern vérifié sur plusieurs sites en production.

**Écrire le custom code (via `wp eval-file`, pas `wp eval` inline — le PHP est trop long pour une ligne de commande) :**

```php
<?php
$code = <<<'HTML'
<!-- 1) TermsFeed Cookie Consent loader -->
<script type="text/javascript" src="https://www.termsfeed.com/public/cookie-consent/4.2.0/cookie-consent.js" charset="UTF-8"></script>

<!-- 2) Google Consent Mode v2 : tout refusé par défaut -->
<script>
  window.dataLayer = window.dataLayer || [];
  function gtag(){ dataLayer.push(arguments); }
  gtag('consent', 'default', {
    ad_storage: 'denied', analytics_storage: 'denied', functionality_storage: 'denied',
    personalization_storage: 'denied', security_storage: 'granted',
    ad_user_data: 'denied', ad_personalization: 'denied'
  });
</script>

<!-- 3) Bannière + mise à jour consentement -->
<script type="text/javascript" charset="UTF-8">
  document.addEventListener('DOMContentLoaded', function () {
    cookieconsent.run({
      notice_banner_type: "simple", consent_type: "express", palette: "light", language: "fr",
      page_load_consent_levels: ["strictly-necessary"],
      notice_banner_reject_button_hide: false, preferences_center_close_button_hide: false,
      page_refresh_confirmation_buttons: false,
      website_name: "NOM_DU_SITE",
      website_privacy_policy_url: "https://DOMAINE/politique-de-confidentialite/",
      callbacks: {
        scripts_specific_loaded: function(level) {
          if (level === 'tracking') gtag('consent', 'update', {analytics_storage:'granted', ad_storage:'granted', ad_user_data:'granted', ad_personalization:'granted'});
          if (level === 'functionality') gtag('consent', 'update', {functionality_storage:'granted', personalization_storage:'granted'});
          if (level === 'targeting') gtag('consent', 'update', {ad_storage:'granted', ad_user_data:'granted', ad_personalization:'granted'});
        }
      },
      callbacks_force: true
    });
    document.addEventListener('click', function(e) {
      // closest() : capte aussi le clic sur un <a> enfant (ex. item de menu WP dont
      // la classe est portée par le <li>). id OU classe .open-cookie-preferences.
      var t = e.target.closest ? e.target.closest('#open_preferences_center, .open-cookie-preferences') : null;
      if (t) {
        e.preventDefault();
        // ⚠️ TermsFeed cookie-consent 4.2.0 : la méthode est openPreferencesCenter (camelCase),
        // PAS open_preferences_center (vérifié via Object.keys(window.cookieconsent) → run,
        // cookieConsentObject, openPreferencesCenter). L'ancien nom snake_case ne marche pas.
        if (window.cookieconsent && typeof window.cookieconsent.openPreferencesCenter === 'function') {
          window.cookieconsent.openPreferencesCenter();
        }
      }
    });
  });
</script>

<!-- 4) Si GA4/GTM déjà présent sur le site : ajouter le script gtag avec type="text/plain" data-cookie-consent="tracking" -->
<!-- Sinon (pas de tracking configuré) : ne pas ajouter cette section, le bloc Consent Mode v2 seul suffit en prévention -->

<!-- Lien réouverture : soit <a href="#" id="open_preferences_center">Gérer les cookies</a>,
     soit (si c'est un item de menu WordPress, l'UI ne permet pas d'id custom) lui donner la
     classe CSS "open-cookie-preferences" dans le champ "Classes CSS" du menu → le handler ci-dessus
     la capte via closest(). -->
HTML;

\Breakdance\Data\set_global_option('breakdance_settings_tracking_code_footer', $code);
echo "OK - " . strlen($code) . " octets écrits\n";
```

**⚠️ Piège nowdoc** : `<<<'HTML'` avec **trois** `<` — une coquille à deux `<` (`<<'HTML'`) donne une erreur de parse cryptique ("unexpected token '<<'") sur `eval-file`.

**Avant d'écrire, adapter** : `website_name`, `website_privacy_policy_url` (chercher la page "Politique de confidentialité" existante via `wp post list --post_type=page`), et vérifier si le site a déjà GA4/GTM actif (sinon omettre la section 4).

**Sur Plesk**, `eval-file` et `cache flush` se lancent sous l'utilisateur du site, jamais en root : `D=/var/www/vhosts/<domaine>/httpdocs; su -s /bin/bash "$(stat -c %U "$D")" -c "cd $D && wpa eval-file /tmp/cookie.php && wpa cache flush"` (un fichier créé par root bloque ensuite les mises à jour WordPress).

**Après écriture** : `wpa cache flush` (même forme), puis vérifier en direct : `curl -s https://domaine/ | grep -o "cookieconsent.run"`.

## Accès SSH (Plesk)

Accès par clé en root (`ssh <plesk-server>`). Un script qui écrit tourne sous l'utilisateur du site, jamais en root :

```bash
ssh <plesk-server> 'D=/var/www/vhosts/<domaine>/httpdocs; su -s /bin/bash "$(stat -c %U "$D")" -c "cd $D && wpa eval-file /tmp/script.php"'
```

## Loop Builder — Identifier les items par post ID

Les `article.bde-loop-item` n'ont pas de `data-*` avec le post ID, mais les **éléments enfants** ont le post ID dans leur classe :

```
bde-div-{elementId}-{depth}-{postId}-{elementId}-{instance}
// ex: bde-div-1193-100-1207-1193-1 → post ID = 1207
```

Pour extraire le post ID en JS :
```js
function extractPostId(item) {
    var el = item.querySelector('[class*="bde-"]');
    if (!el) return null;
    var match = el.className.match(/bde-[a-z]+-\d+-\d+-(\d+)-\d+-\d+/);
    return match ? parseInt(match[1], 10) : null;
}
```

**Cas d'usage** : filtrage AJAX quand les liens du loop ne pointent pas vers `/cpt/slug/` (ex: liens `mailto:`, `tel:`, ou `#`).

## "Post Terms" Taxonomy vide dans le builder

Le dropdown Taxonomy de l'élément "Post Terms" affiche "No data available" quand le builder ne connaît pas le post type du contexte courant. Cela arrive typiquement en éditant un **global item** via la fenêtre intégrée "Edit Global" depuis un autre template.

→ **Solution** : ouvrir le template directement dans un nouvel onglet (`/?breakdance=builder&id={TEMPLATE_ID}`) — dans ce contexte, Breakdance connaît le post type cible et la liste des taxonomies apparaît correctement.

## Post Loop Builder — Requêtes dynamiques

### Structure de la query dans `_breakdance_data`

La query d'un `EssentialElements\PostsLoop` est stockée dans :
`element.data.properties.content.query.query` avec les clés :

```json
{
  "active": "text",        // "text" | "custom" | "php"
  "text":   "post_type=membre&posts_per_page=-1&ma_var=1",
  "custom": { ... },       // visual query builder (Custom tab)
  "php":    "return [...];" // PHP code (Array/PHP tab)
}
```

**`active: "php"` avec `php: ""` → crash immédiat** (`eval("")` → `false` → `array_merge(defaults, false)` → TypeError). Corriger via PHP direct :

```php
// Trouver et corriger un loop avec php vide
function fix_loop_php_empty(&$node) {
    if (!is_array($node)) return;
    if (($node['data']['type'] ?? '') === 'EssentialElements\\PostsLoop') {
        $q = &$node['data']['properties']['content']['query']['query'];
        if (($q['active'] ?? '') === 'php' && empty($q['php'])) {
            $q['active'] = 'text';
            echo "Fixed loop id=" . $node['id'] . "\n";
        }
    }
    foreach ($node as &$v) if (is_array($v)) fix_loop_php_empty($v);
}
```

### Requête dynamique via `pre_get_posts`

Le mode **Text** accepte des query vars custom. Un filtre `pre_get_posts` les intercepte pour injecter une logique PHP dynamique. C'est le seul moyen fiable de faire des queries dynamiques dans Breakdance.

```php
// Dans un mu-plugin
add_action('pre_get_posts', function($query) {
    if ($query->get('hn_liaison') !== '1') return;

    $posts = get_field('mon_champ_relationship'); // retourne des WP_Post objects
    $ids   = $posts ? array_map(fn($p) => $p->ID, $posts) : [0];
    $query->set('post__in', $ids);
    $query->set('orderby',  'post__in');
    $query->set('hn_liaison', ''); // nettoyer le marker
});
```

**Query Text dans le loop :** `post_type=membre&posts_per_page=-1&hn_liaison=1`

**⚠️ ACF relationship fields** retournent des **WP_Post objects** (pas des IDs) → toujours faire `array_map(fn($p) => $p->ID, $posts)` avant de passer à `post__in`.

### Relation inverse (meta LIKE)

Pour afficher les posts qui référencent le post courant dans un champ relationship ACF :

```php
add_action('pre_get_posts', function($query) {
    if ($query->get('hn_actu_membre') !== '1') return;
    $member_id = get_the_ID();
    $query->set('meta_query', [[
        'key'     => 'mon_champ_relationship',
        'value'   => '"' . $member_id . '"',
        'compare' => 'LIKE',
    ]]);
    $query->set('hn_actu_membre', '');
});
```

ACF stocke les IDs de relationship sous forme sérialisée contenant `"123"` → le LIKE sur `"ID"` fonctionne.

## Conditions PHP dans Breakdance

Le PHP Editor des conditions exécute du code inline qui doit `return true/false`.

**✅ Fonctionne :**
```php
// get_field() → pas de WP_Query déclenchée
$members = get_field('mon_champ_relationship', get_the_ID());
return !empty($members);
```

```php
// $wpdb direct — vérifier si le post courant est référencé dans un champ relationship
// (relation inverse : ex. "afficher section si au moins une offre lie ce membre")
global $wpdb;
$mid = intval(get_the_ID());
$count = $wpdb->get_var(
    "SELECT COUNT(*) FROM {$wpdb->postmeta} pm
     JOIN {$wpdb->posts} p ON p.ID = pm.post_id
     WHERE pm.meta_key = 'liaison_avec_un_membre'
     AND pm.meta_value LIKE '%\"" . $mid . "\"%'
     AND p.post_type = 'offre-emploi'
     AND p.post_status = 'publish'"
);
return $count > 0;
```

Ajouter `JOIN {$wpdb->posts}` + filtre `post_type` quand le même champ est utilisé sur plusieurs CPTs (ex: `liaison_avec_un_membre` sur `post` ET `offre-emploi`).

**❌ NE PAS utiliser `get_posts()` dans les conditions** → déclenche un WP_Query → Breakdance essaie de rendre un loop imbriqué → crash 500 (`array_merge(): Argument #2 must be of type array, false given` dans `query-control.php`).

## Inspecter / modifier le tree d'un template via PHP

```php
global $wpdb;
$post_id = 584; // ID du template

// Lire
$meta = $wpdb->get_var("SELECT meta_value FROM {$wpdb->postmeta} WHERE post_id=$post_id AND meta_key='_breakdance_data'");
$data = json_decode($meta, true);
$tree = json_decode($data['tree_json_string'], true);

// Lister tous les types d'éléments
function list_elements($node, $depth = 0) {
    if (!is_array($node)) return;
    if (isset($node['id'], $node['data']['type'])) {
        echo str_repeat('  ', $depth) . "[{$node['id']}] {$node['data']['type']}\n";
        foreach ($node['children'] ?? [] as $child) list_elements($child, $depth + 1);
    } else {
        foreach ($node as $child) if (is_array($child)) list_elements($child, $depth);
    }
}
list_elements($tree);

// Modifier et sauvegarder
$data['tree_json_string'] = json_encode($tree, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
$wpdb->update($wpdb->postmeta, ['meta_value' => json_encode($data, JSON_UNESCAPED_UNICODE)], ['post_id' => $post_id, 'meta_key' => '_breakdance_data']);
```

**Types d'éléments courants :** `EssentialElements\Section`, `EssentialElements\Div`, `EssentialElements\PostsLoop`, `EssentialElements\Heading`, `EssentialElements\PostContent`, `EssentialElements\Globalblock`, `EssentialElements\DynamicDataLoop`

## Pièges courants

| Piège | Solution |
|-------|----------|
| `wp_update_post()` encode `'` en `&#039;` | Utiliser `$wpdb->update()` direct |
| Apostrophes typographiques U+2019 non trouvées | Utiliser `\xe2\x80\x99` en PHP |
| `json_encode()` réencode les chars spéciaux | Ajouter `JSON_UNESCAPED_UNICODE` |
| Template inaccessible via WP Admin | URL directe `/?breakdance=builder&id=X` |
| `jQuery.data()` ne retourne pas l'instance Isotope | Utiliser `Isotope.data()` |
| Supprimer un élément dans le builder | Uniquement via Chrome MCP (corbeille panneau gauche) |
| Taxonomy vide dans "Post Terms" | Template sans conditions définies → régler le post type cible |
| Loop items sans lien vers le CPT | Extraire post ID depuis classes enfants `bde-*` (voir section Loop Builder) |
| Loop crash 500 `array_merge false` | `active:"php"` avec code vide → passer en `active:"text"` via PHP |
| `get_posts()` dans condition PHP → 500 | Utiliser `get_field()` ou `$wpdb` direct à la place |
| ACF relationship → `post__in` ne filtre pas | `get_field()` retourne des WP_Post objects → extraire les IDs avec `array_map` |
| Query custom var crashe le builder | Ne pas sauvegarder en mode PHP vide — corriger via `$wpdb` directement |
| Shortcode dans le `href` d'un lien/bouton Breakdance (site TranslatePress) | Il n'est pas exécuté. Pour une cible qui varie par langue : endpoint fixe (ex. `/menu-pdf/`, que TranslatePress préfixe par langue) + mu-plugin qui redirige selon la langue courante, avec repli sur la langue par défaut |
