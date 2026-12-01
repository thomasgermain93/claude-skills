---
name: wordpress-maintenance
description: Use when performing any WordPress work (maintenance, update, bug fix, content, DNS, integration) for Hungry Nuggets clients on Plesk servers — consult vault before, work, log after
---

# Maintenance WordPress — Hungry Nuggets

## Vault

Le vault Obsidian est accédé via `rclone` (ici un remote `Google Drive:`, à adapter) :

```
Google Drive:Obsidian/Vault/
```

- Fiches clients : `Clients/<NomSite> - <domaine>.be.md`
- Journal : `Maintenance/Journal/YYYY-MM-DD.md`
- Référence rapide : `Référence rapide.md`
- Snippets Fluent : `WordPress/Snippets/Fluent Snippets - INDEX.md`

---

## PHASE 1 — AVANT : Consulter le vault

**Toujours faire avant de toucher quoi que ce soit.**

Trouver la fiche client (par nom/domaine) :
```bash
rclone lsf "Google Drive:Obsidian/Vault/Clients/" | grep -i "<domaine ou nom client>"
```

Puis la lire :
```bash
rclone cat "Google Drive:Obsidian/Vault/Clients/NomSite - domaine.be.md"
```

Recherche full-text dans tout le vault (si le nom/domaine ne suffit pas) :
```bash
rclone copy "Google Drive:Obsidian/Vault/" /tmp/vault-search --include "*.md"
grep -ril "<terme recherché>" /tmp/vault-search
```

**Lire aussi les mails du client — label Gmail `Clients/<domaine>`**

Thomas labellise chaque forward client avec le domaine, dès réception. C'est la source la plus fraîche
sur un chantier, souvent en avance sur la fiche vault :

```
search_threads · query: "label:Clients/<domaine>"          # ex. label:Clients/client-a.be
```

⚠️ `search_threads` **n'affiche pas toujours le dernier message d'un thread** — ouvrir le thread avec
`get_thread` avant de conclure qu'une demande est sans réponse.
Les clients repris d'une autre agence peuvent être rangés sous un autre label parent.

**Ce que je cherche dans la fiche :**
- Quel serveur ? (`serveur: <plesk-server>`)
- Stack : thème, constructeur, plugins clés
- Snippets Fluent actifs → voir `Fluent Snippets - INDEX`
- Historique : interventions passées, particularités, IDs de pages

**SSH rapide :**
```bash
ssh <plesk-server>
# Sites : /var/www/vhosts/<domaine>/httpdocs/
```

**WP-CLI (Plesk) : wrapper `wpa`, toujours après `cd` dans `httpdocs/`** (un wrapper maison qui choisit le binaire PHP du site).

⚠️ **Règle : tout ce qui modifie un site tourne sous l'utilisateur système de l'abonnement, jamais en root.** Ça vaut pour WP-CLI d'écriture (plugin/theme/core update ou install, `eval`/`eval-file` qui écrit, snippets, mu-plugins, media import, search-replace, cache flush qui écrit sur disque…) et pour toute création ou copie de fichier dans le docroot (`cp`, `tee`, `cat >`, `tar x`, `rsync`).
**Pourquoi** : un fichier créé par root ne peut plus être écrasé par PHP, et les mises à jour WordPress échouent (« certains fichiers n'ont pas pu être copiés »). Constaté sur la quasi-totalité d'un parc d'une centaine de sites à cause de `--allow-root` systématiques.
```bash
# Écriture : sous l'utilisateur du site (récupéré depuis le propriétaire de httpdocs)
ssh <plesk-server> 'D=/var/www/vhosts/<domaine>/httpdocs; su -s /bin/bash "$(stat -c %U "$D")" -c "cd $D && wpa plugin update --all"'
# Lecture seule (plugin list, option get, db query SELECT…) : root toléré
ssh <plesk-server> 'cd /var/www/vhosts/<domaine>/httpdocs && wpa plugin list --allow-root'
# Fichier créé en root malgré tout : le rendre au site tout de suite
chown <user>:psacln <fichier>
# Contrôle : doit renvoyer 0
find /var/www/vhosts/<domaine>/httpdocs -xdev -mindepth 1 ! -user <user> | wc -l
```

---

## PHASE 2 — PENDANT : Intervention

**Maintenance vs Intégration :**
- **Maintenance** : modification ponctuelle sur site existant (texte, page, bug, update)
- **Intégration** : mise en place technique, développement (CPT, shortcodes, plugin)

**Toujours noter en temps réel :**
- IDs de pages WordPress découverts
- Slugs de CPT/taxonomies
- Particularités techniques rencontrées
- Commandes WP-CLI utilisées

---

## PHASE 3 — APRÈS : Logger et mettre à jour

### 3a. Journal du jour

Fichier : `Maintenance/Journal/YYYY-MM-DD.md`

```markdown
### [[Clients/NomSite - domaine.be]] — Résumé court
- **Type** : Maintenance / Bug / Contenu / DNS / Sécurité / Mise à jour / Intégration
- **Action** : Ce qui a été fait (concis)
- **Statut** : ✅ Résolu / ⚠️ Partiel / ❌ Échec
```

`rclone` n'a pas d'append natif — copier le fichier existant en local, ajouter le contenu, puis renvoyer :
```bash
rclone copy "Google Drive:Obsidian/Vault/Maintenance/Journal/YYYY-MM-DD.md" /tmp/ 2>/dev/null
# éditer /tmp/YYYY-MM-DD.md (créer si absent), puis :
rclone copy /tmp/YYYY-MM-DD.md "Google Drive:Obsidian/Vault/Maintenance/Journal/"
```

Incrémenter `interventions: N` dans le frontmatter.

### 3b. Fiche client

Mettre à jour dans `Clients/<NomSite> - <domaine>.be.md` :

1. **Tableau historique** — ajouter une ligne :

```markdown
## Historique maintenance
| Date | Demande | Détail |
|------|---------|--------|
| 2026-03-29 | Texte page Accueil | [[#Détail 2026-03-29]] |
```

2. **Section détail** avec checklist :

```markdown
### Détail maintenance 2026-03-29

**Modifications :**
- [x] Texte hero mis à jour
- [ ] Photo équipe (en attente client)

**Notes techniques :**
- Section Elementor ID #4521
```

3. **Stack technique** — mettre à jour si versions découvertes (PHP, WP, plugins)

4. **Structure du site** — ajouter IDs/slugs découverts

---

## Mise en ligne d'un site dev → domaine final

Quand un site développé sur le serveur Coolify (dev) passe sur son domaine définitif (Plesk), checklist complète (voir aussi le skill `golive-site-hn`) :

**1. Vérifier DNS/MX** (`dig +short <domaine> A` et `MX`) — doivent déjà pointer sur le Plesk cible.

**2. Nettoyer les références à l'ancien domaine dev** — même si WordPress tolère des GUID "obsolètes" en théorie, ici le site dev va être supprimé donc toute URL absolue qui traîne cassera :
```bash
# Sur le Plesk, sous l'utilisateur du site (cf règle WP-CLI plus haut) :
D=/var/www/vhosts/<domaine>/httpdocs; U=$(stat -c %U "$D")
su -s /bin/bash "$U" -c "cd $D && wpa search-replace 'ancien-domaine-dev' 'domaine-final' --all-tables --dry-run"   # vérifier le volume d'abord
su -s /bin/bash "$U" -c "cd $D && wpa search-replace 'ancien-domaine-dev' 'domaine-final' --all-tables"             # puis réellement
su -s /bin/bash "$U" -c "cd $D && wpa rewrite flush --hard && wpa cache flush"
```

**3. Bannière cookie** — convention HN actuelle : **custom code Breakdance** (TermsFeed + Google Consent Mode v2 en footer, PAS Complianz par défaut sauf demande explicite du client). Template complet et technique d'injection : voir skill `cookie-banner-hn`.

**4. SMTP** — un serveur Postmark **par client** (pas mutualisé), FluentSMTP côté WP. Piège : vérifier le mode d'encryption (TLS/STARTTLS) attendu par le port choisi, et envoyer un mail de test réel.

**5. Décommissionner le site dev (serveur Coolify)** :
```bash
# a. Backup de sécurité AVANT toute suppression
docker exec <container> sh -c "cd /var/www/vhosts/localhost/html && wp db export /tmp/dump.sql --allow-root"
docker cp <container>:/tmp/dump.sql ~/backups/<client>-dev-decommission-YYYY-MM-DD/
docker exec <container> sh -c "cd .../wp-content && tar czf /tmp/wpcontent.tar.gz --exclude=cache ."
docker cp <container>:/tmp/wpcontent.tar.gz ~/backups/<client>-dev-decommission-YYYY-MM-DD/

# b. Supprimer le service Coolify proprement (PAS un simple docker rm — laisse la DB Coolify orpheline)
sudo docker exec -it coolify php artisan services:delete
# TUI interactif (Laravel Prompts) : nécessite un vrai TTY → si headless, lancer dans tmux et naviguer
# avec tmux send-keys (Down/Space pour cocher/Enter pour valider), une touche à la fois avec un sleep
# entre chaque — envoyer plusieurs touches d'un coup ne marche pas de façon fiable.
# Menu : "What service do you want to delete?" → choisir "Service" (pas Application/Database/Server)
# puis cocher le nom du client dans la liste, Enter, confirmer "Yes".

# c. Vérifier la suppression complète (le retrait DB est ASYNC, attendre ~30s)
docker ps -a | grep <client>          # doit être vide
sudo rm -rf <staging-root>/sites/<client>/   # fichiers hôte, PAS supprimés automatiquement par services:delete, chown root donc sudo requis
```

**6. Nettoyer le DNS Cloudflare** du sous-domaine dev (`<slug>.<dev-domain>`) si un token API Cloudflare est disponible — sinon le sous-domaine renvoie un 404 propre (Traefik sans backend), pas bloquant.

**7. Mettre à jour la fiche client + fiche serveur** (stack réel post-migration : thème/constructeur/plugins/PHP/WP peuvent tous avoir changé par rapport à ce qui était documenté avant la refonte) + journal du jour.

## Types d'intervention

| Type | Quand |
|------|-------|
| Mise à jour | Plugin, thème, WP core |
| Bug | Erreur PHP, JS, visuelle |
| Contenu | Texte, images, pages |
| DNS / Serveur | Zone DNS, SSL, Plesk |
| Sécurité | Malware, mots de passe, 2FA |
| Maintenance | Backup, nettoyage, optimisation |
| Intégration | Développement feature, CPT, plugin |

---

## Informations critiques à toujours noter

- IDs de pages WordPress (retrouver rapidement)
- Slugs des CPT/taxonomies custom
- Noms des templates/sections globales Elementor/Breakdance
- Particularités techniques spécifiques au site
- Emails des contacts pour les brouillons de réponse

## Batch multi-sites : contrôle anti-cloaking d'abord

Avant toute intervention batch sur plusieurs sites (édition de code, retrait de plugin, migration), faire un contrôle anti-cloaking/malware : requête avec un User-Agent réel (et un UA Googlebot), comparée au contenu attendu d'un WordPress normal, avant de toucher quoi que ce soit. Ce contrôle repère ce qu'une session admin normale ne montre pas : cloaking SEO (contenu différent servi au public, y compris sur `/wp-admin/`) et backdoors (mu-plugin imitant GTM, plugins webshell, admin fantôme).

## Règle d'or

Si ce n'est pas dans le vault, ça n'existe pas. Toute info utile pour l'avenir se note.
