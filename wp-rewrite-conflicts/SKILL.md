---
name: wp-rewrite-conflicts
description: Use when a WordPress CPT single page returns 404, when rewrite rules are broken, or when a taxonomy slug conflicts with a CPT slug. Diagnoses and fixes WordPress rewrite rule conflicts between CPTs and taxonomies registered via SCF/ACF.
---

# WordPress — Conflits de règles Rewrite (CPT vs Taxonomie)

## Symptôme

Un single post d'un CPT retourne **404** alors que le post existe en DB et que `get_permalink()` retourne une URL correcte.

## Cause typique

Une **taxonomie** dont le slug rewrite est **identique** à celui d'un CPT. WordPress enregistre les règles de taxonomie **avant** les règles de CPT singles, donc la taxonomie intercepte les URLs en premier.

Exemple :
```
# Taxonomie categorie-de-projet (slug = "projet") → INTERCEPTE
projet/([^/]+)/?$ → index.php?categorie-de-projet=$matches[1]

# CPT projet single → jamais atteint
projet/([^/]+)/?$ → index.php?projet=$matches[1]
```

## Diagnostic

### 1. Vérifier les règles rewrite actives

```php
// Script à lancer via WP-CLI eval-file
$cpts = get_post_types(['public' => true, '_builtin' => false], 'objects');
$taxes = get_taxonomies(['public' => true, '_builtin' => false], 'objects');

foreach ($taxes as $tax) {
    $tax_slug = $tax->rewrite['slug'] ?? $tax->name;
    foreach ($cpts as $cpt) {
        $cpt_slug = $cpt->rewrite['slug'] ?? $cpt->name;
        if ($tax_slug === $cpt_slug) {
            echo "CONFLIT: taxonomie '{$tax->name}' (slug='$tax_slug') vs CPT '{$cpt->name}'\n";
        }
    }
}
```

### 2. Inspecter les règles rewrite en DB

```php
$rules = get_option('rewrite_rules');
foreach ((array)$rules as $pattern => $query) {
    if (strpos($pattern, 'mon-cpt/([^/]+)') !== false) {
        echo "$pattern → $query\n";
    }
}
```

Chercher une ligne comme :
```
mon-cpt/([^/]+)/?$ → index.php?ma-taxonomie=$matches[1]
```
→ Si la query pointe vers une **taxonomie** plutôt que le CPT, c'est le problème.

## Fix

### Trouver le post SCF de la taxonomie conflictuelle

```php
global $wpdb;
$tax_post = $wpdb->get_row("
    SELECT ID, post_content
    FROM {$wpdb->posts}
    WHERE post_type='acf-taxonomy'
    AND post_content LIKE '%ma-taxonomie%'
    LIMIT 1
");
echo "ID: {$tax_post->ID}\n";
$config = maybe_unserialize($tax_post->post_content);
echo "Slug actuel: " . ($config['rewrite']['slug'] ?? '(none)') . "\n";
```

### Changer le slug (convention : `{archive-cpt}/type`)

```php
$config['rewrite']['slug'] = 'mon-cpt-archive/type';  // ex: 'projets/thematique', 'evenements/type'
$wpdb->update($wpdb->posts, ['post_content' => serialize($config)], ['ID' => $tax_post->ID]);
echo "OK\n";
```

### Flusher les règles (dans un second processus PHP)

```bash
wp rewrite flush --hard --path=/var/www/vhosts/...
```

**Important** : le flush doit être dans un **processus séparé** — dans le même processus, le CPT est déjà enregistré avec l'ancien slug.

### Vérifier que le conflit est résolu

```bash
wp rewrite list --path=... | grep 'mon-cpt'
# La ligne problématique (→ taxonomie) doit avoir disparu
# La ligne single (→ index.php?mon-cpt=$matches[1]) doit être présente
```

## Convention de nommage des slugs taxonomies (exemple réel)

Pour éviter tout conflit futur, suivre ce pattern :

| CPT | Archive slug | Taxonomie | Slug taxonomie |
|-----|-------------|-----------|----------------|
| `projet` | `projets` | `categorie-de-projet` | `projets/thematique` |
| `evenement` | `evenements` | `type-d-evenement` | `evenements/type` |
| `ressource` | `ressources` | `public`, `thematique`, `type-de-ressource` | `ressources/public`, `ressources/thematique`, `ressources/type-de-ressource` |
| `service` | `service` | `type-de-service` | `service/type` |
| `guide` | `guides/fiches` | `theme-de-guide` | `guides/` |

→ Le slug de la taxonomie commence toujours par le **slug de l'archive du CPT** + `/type` ou `/thematique`.

## Changer le slug rewrite d'un CPT (SCF)

Le champ `permalink_rewrite` dans la config SCF détermine la source du slug :
- `"post_type_key"` → utilise le nom du CPT (défaut)
- `"custom_permalink"` → utilise le champ `slug` custom

```php
$config['rewrite']['permalink_rewrite'] = 'custom_permalink';
$config['rewrite']['slug'] = 'projets'; // le slug voulu
$wpdb->update($wpdb->posts, ['post_content' => serialize($config)], ['ID' => $cpt_post_id]);
// Puis flush dans un second processus :
// wp rewrite flush --hard
```

**Convention :** le slug single = slug archive (ex: archive `projets` → single `/projets/[slug]`).

## Faux positifs

Un slug taxonomie comme `service/type` détecté comme "conflit" n'en est pas un : le segment supplémentaire (`/type`) empêche tout conflit réel. Les règles rewrite seraient `service/type/([^/]+)` qui ne peut pas intercepter `service/([^/]+)`.

## Script de diagnostic complet

```php
<?php
// check_rewrite_conflicts.php
global $wpdb;

$cpts = get_post_types(['public' => true, '_builtin' => false], 'objects');
$taxes = get_taxonomies(['public' => true, '_builtin' => false], 'objects');

echo "=== CPTs ===\n";
foreach ($cpts as $cpt) {
    echo "  {$cpt->name} → slug='" . ($cpt->rewrite['slug'] ?? $cpt->name) . "'\n";
}

echo "\n=== Taxonomies ===\n";
foreach ($taxes as $tax) {
    echo "  {$tax->name} → slug='" . ($tax->rewrite['slug'] ?? $tax->name) . "'\n";
}

echo "\n=== CONFLITS ===\n";
$found = false;
foreach ($taxes as $tax) {
    $tax_slug = $tax->rewrite['slug'] ?? $tax->name;
    foreach ($cpts as $cpt) {
        $cpt_slug = $cpt->rewrite['slug'] ?? $cpt->name;
        // Conflit réel = slug identique (pas juste préfixe avec segment sup.)
        if ($tax_slug === $cpt_slug) {
            echo "  CONFLIT RÉEL: '{$tax->name}' (slug='$tax_slug') vs CPT '{$cpt->name}'\n";
            $found = true;
        }
    }
}
if (!$found) echo "  Aucun conflit réel.\n";
```
