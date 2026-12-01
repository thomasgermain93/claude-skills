---
name: cookie-banner-hn
description: Use when installing, fixing, styling, or verifying a cookie consent banner (TermsFeed + Google Consent Mode v2) on a Hungry Nuggets Breakdance site, or when a "Gérer les cookies" link does not reopen the cookie preferences center.
---

# Cookie Banner HN (Breakdance + TermsFeed)

## Overview

Convention HN pour le consentement cookies sur les sites Breakdance : **TermsFeed Cookie Consent + Google Consent Mode v2** injectés en **Custom Code footer** (pas de plugin type Complianz par défaut). Ce skill pose la bannière, câble le lien de réouverture « Gérer les cookies », la style à la charte, et **vérifie en navigateur** avant de valider.

Fichiers : [`footer-code-template.html`](footer-code-template.html) (code complet paramétré) · [`verify-cookie-banner.js`](verify-cookie-banner.js) (vérif dev-browser).

## When to use

- Mettre une bannière cookie / RGPD / consentement sur un nouveau site HN Breakdance
- Un lien « Gérer les cookies » (footer/menu) ne rouvre pas le centre de préférences
- Restyler la bannière/le popup TermsFeed à la charte d'un site
- Vérifier qu'une bannière existante fonctionne vraiment

## Pièges qui cassent le bouton (lire AVANT de coder)

| Piège | Réalité |
|-------|---------|
| `cookieconsent.open_preferences_center()` | **N'EXISTE PAS** en TermsFeed 4.2.0. La méthode est **`openPreferencesCenter()`** (camelCase). Snake_case = bouton mort. |
| Handler `if (e.target.id === '...')` | Faux négatif si le clic tombe sur un `<span>`/`<a>` enfant. Utiliser `e.target.closest('#open_preferences_center, .hn-cookie-reopen')`. |
| Lien = item de menu WordPress | L'UI menu ne permet pas d'`id` custom → donner la **classe CSS** `hn-cookie-reopen` (champ « Classes CSS » de l'item) ; le `<li>` la porte, `closest()` la capte. |
| Écrire le code via `wp option update` | Corrompt les options Breakdance. Toujours `\Breakdance\Data\set_global_option('breakdance_settings_tracking_code_footer', $code)`. |
| Nowdoc `<<'HTML'` (2 chevrons) | Erreur de parse cryptique. Il en faut **trois** : `<<<'HTML'`. |
| « Le static grep dit que c'est bon » | Insuffisant : le bug (nom de méthode) est runtime. **Vérif dev-browser obligatoire** (vrai clic → popup visible). |
| Site sombre : styler `.cc-nb-main-container` | Insuffisant. TermsFeed tourne en `palette: "light"` : le **wrapper** `.termsfeed-com---nb.termsfeed-com---palette-light` garde son fond `#f2f2f2` et laisse un liseré clair sous le bloc et dans ses coins arrondis. Restyler **les deux**, et retirer l'ombre en double sur le bloc intérieur. |

## Procédure

1. **Rassembler** (avant d'écrire) :
   - Nom du site (`wp option get blogname`).
   - Page « Politique de confidentialité » : `wp post list --post_type=page --fields=ID,post_name` → construire l'URL.
   - GA4/GTM déjà actif ? (si oui, section 4 du template ; sinon l'omettre).
   - Couleurs charte : gradient des vrais boutons CTA du site + police (inspecter le site).

2. **Adapter** `footer-code-template.html` : remplacer `{{SITE_NAME}}`, `{{PRIVACY_URL}}`, `{{CTA_FROM}}`, `{{CTA_TO}}`, `{{FONT}}`.

3. **Écrire** via `wp eval-file` (le PHP est trop long pour `wp eval` inline). Sur Plesk : wrapper `wpa` **sous l'utilisateur du site**, jamais en root (un fichier créé par root bloque ensuite les mises à jour WP) : `D=/var/www/vhosts/<domaine>/httpdocs; su -s /bin/bash "$(stat -c %U "$D")" -c "cd $D && wpa eval-file /tmp/cookie.php"` (fichier PHP posé dans `/tmp`, hors docroot) :
   ```php
   <?php
   $code = <<<'HTML'
   …contenu adapté du template…
   HTML;
   \Breakdance\Data\set_global_option('breakdance_settings_tracking_code_footer', $code);
   echo "OK " . strlen($code) . " octets\n";
   ```
   Puis `wp cache flush`.

4. **Câbler le lien de réouverture** (une des deux voies) :
   - Élément Breakdance : lien avec `id="open_preferences_center"`.
   - Item de menu WP : `update_post_meta($item_id, '_menu_item_classes', ['hn-cookie-reopen'])` (ou champ « Classes CSS » dans l'UI menu).

5. **Vérifier** (REQUIS) : adapter l'`URL` dans `verify-cookie-banner.js` puis `dev-browser --headless run verify-cookie-banner.js`. Attendre `✅ OK — le centre de préférences s'ouvre`. Screenshot pour preuve.

6. **Logger le vault** (voir skill `wordpress-maintenance` phase 3) : journal + fiche client.

## Remarques

- Consent Mode v2 est posé « tout refusé par défaut » même sans tracking actif (prévention) — rien à gâter tant qu'aucun GA4/GTM n'existe.
- Le même bug de nom de méthode a affecté le pattern historique dans `wp-breakdance` → si tu interviens sur un site plus ancien avec la bannière, vérifier/corriger `open_preferences_center` → `openPreferencesCenter`.
- **Classe `.hn-cookie-reopen`** = convention HN standard pour tout lien « gérer les cookies », volontairement réutilisée par le futur plugin maison **hn-cookie-banner** (en planification, destiné à remplacer TermsFeed). En câblant toujours cette classe, le lien footer restera fonctionnel après le passage au plugin — seul le moteur de bannière changera.
- **Google Site Kit** : si Site Kit gère le tag GA4, activer son Consent Mode v2 natif (option `googlesitekit_consent_mode.enabled = true`, régions EEA) : il injecte lui-même le `consent default` avant le tag GA4. Inutile d'injecter un bloc consent-default à la main.
- **Lien réellement rendu** : un item « Gérer les cookies » dans un menu WP ne sert à rien si ce menu n'est pas placé dans le template Breakdance footer/« Everywhere ». Vérifier le lien dans le DOM du front, pas seulement que la fonction JS existe.
- **FluentSnippets** : une priorité de hook < 1 est silencieusement ramenée à 10 (v10.55). Si un tag manager (ex. GTM4WP) tourne en priorité 1 sur `wp_head`, le consent-default posé par snippet passera après lui : utiliser une autre technique.
- **Refus après coup** : la bannière TermsFeed ne transmet à Consent Mode / Clarity que les accords, jamais un refus ou un retrait fait plus tard dans le centre de préférences. Ajouter un listener sur `cc_userConsentSaved` qui renvoie l'état complet (accordé ET refusé) : `ad_storage`/`ad_user_data`/`ad_personalization` liés à la catégorie publicité, `analytics_storage` à la catégorie statistiques.
- Détails de stockage Breakdance et édition custom code : skill `wp-breakdance`.
