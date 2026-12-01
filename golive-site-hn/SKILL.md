---
name: golive-site-hn
description: Use when Thomas asks to put a Hungry Nuggets dev/staging site (built on Coolify, `<slug>.<dev-domain>`) live in production on a Plesk server — "mets en ligne le site X", "passe X en prod", "déploie X sur le Plesk", go-live, mise en ligne, mise en prod, migration Coolify vers Plesk.
---

# Mettre en ligne un site dev HN (Coolify → prod Plesk)

Objectif : Thomas dit « mets le site `<slug>` en ligne sur `<domaine>` » → tu déroules la migration complète du dev Coolify vers un Plesk, DNS + SSL compris, zéro question inutile.

## Contexte

- **Source** = site dev sur le serveur Coolify `<coolify-host>` (container OpenLiteSpeed `ols-<uuid>`, cloné depuis un site template). Tu tournes directement dessus (Docker en local).
- **Cible** = un des 4 VPS Plesk. Accès SSH depuis `<coolify-host>` via des alias `~/.ssh/config` (`ssh <plesk-server>`). WP-CLI sur Plesk = wrapper **`wpa`** (pas `wp`), toujours `cd .../httpdocs` d'abord. ⚠️ Toute commande qui écrit dans le site tourne **sous l'utilisateur de l'abonnement** (`su -s /bin/bash <login> -c '…'`), jamais en root : un fichier root bloque ensuite les mises à jour WP (constaté sur la quasi-totalité d'un parc d'une centaine de sites).
- Convention Plesk : **1 customer par client**, login = domaine collé (ex. `clientabe` pour `client-a.be`). Pas de service plan template → plan `Unlimited`.
- Domaine généralement chez **OVH** (zone DNS OVH). CLI `ovhcloud` déjà authentifié.

## Étapes

### 1. Choisir le Plesk
Checker les 4 en direct, prendre le plus sain :
```bash
for h in plesk-a plesk-b plesk-c plesk-d; do echo "== $h =="; ssh $h '
  cut -d" " -f1-3 /proc/loadavg; df -h / | tail -1; ls /opt/plesk/php/ | tr "\n" " "; echo;
  ls /var/www/vhosts/ | grep -vE "^(chroot|default|system|\.)" | wc -l'; done
```
→ préférer **disque le plus libre** + PHP récent (8.2–8.5). **Éviter tout Plesk à >85 % de disque.**

### 2. Vérifier la zone DNS OVH
```bash
ovhcloud domain-zone record list <domaine>     # A @ + www doivent pointer vers l'IP du Plesk choisi
dig +short A <domaine> @1.1.1.1                 # propagation publique
```
⚠️ **Domaine `.be` fraîchement enregistré = parking OVH** (`213.186.33.5`, NS `parking1/2.ovh.net`) le temps que la délégation `.be` propage (quelques heures). Tant que ça ne résout pas vers le Plesk, **le SSL Let's Encrypt échouera** (validation → parking). NS cibles corrects = les `dnsNNN/nsNNN.ovh.net` attribués (`ovhcloud domain-name get <domaine>`).

### 3. Créer customer + abonnement + PHP (sur le Plesk)
```bash
CUST_PW="$(openssl rand -hex 12)Ab3#Kq"; SYS_PW="$(openssl rand -hex 12)Zt7#Mw"
plesk bin customer --create <login> -name "<Nom>" -passwd "$CUST_PW" -email <you>@<agency-domain> -company "<Nom>"
plesk bin subscription --create <domaine> -owner <login> -login <login> -passwd "$SYS_PW" -ip <IP_PLESK> -service-plan Unlimited
plesk bin site --update <domaine> -php_handler_id plesk-php83-fpm
```

### 4. Créer la DB (sur le Plesk)
```bash
DBPW="$(openssl rand -hex 12)Db5Vn"
plesk bin database --create <db> -domain <domaine> -type mysql -server localhost -add-user <dbuser> -passwd "$DBPW"
```

### 5. Migrer le site (dev → Plesk)
Sur `<coolify-host>` (container dev `<ols>`) :
```bash
docker exec <ols> sh -c 'cd /var/www/vhosts/localhost/html && wp --allow-root db export /tmp/s.sql --default-character-set=utf8mb4 --quiet \
  && tar czf /tmp/s.tgz --exclude=./wp-config.php --exclude=./wp-content/uploads/breakdance/css .'
docker cp <ols>:/tmp/s.sql /tmp/s.sql; docker cp <ols>:/tmp/s.tgz /tmp/s.tgz
scp /tmp/s.sql /tmp/s.tgz <plesk-server>:/tmp/
```
Sur le Plesk (`R=/var/www/vhosts/<domaine>/httpdocs`) :
```bash
rm -f $R/index.html; tar xzf /tmp/s.tgz -C $R
rm -f $R/wp-content/mu-plugins/hn-mailpit-router.php       # artefact dev (route les mails vers Mailpit)
chown -R <login>:psacln $R && chown <login>:psaserv $R     # tar extrait en root : rendre les fichiers au site AVANT WP-CLI
chmod 644 /tmp/s.sql                                       # lisible par <login> pour le db import
W() { su -s /bin/bash <login> -c "cd $R && wpa $*"; }      # WP-CLI sous l'utilisateur du site, jamais --allow-root
W config create --dbname=<db> --dbuser=<dbuser> --dbpass=<DBPW> --dbhost=localhost --dbprefix=wp_ --force
W db import /tmp/s.sql
W search-replace '<slug>.<dev-domain>' '<domaine>' --all-tables --precise
W rewrite flush --hard
W breakdance clear_cache                                   # si Breakdance
find $R -xdev -mindepth 1 ! -user <login> | wc -l          # contrôle : doit afficher 0
```

### 6. Déclarer le WP dans WP Toolkit (sur le Plesk)
```bash
DID=$(plesk db -Ne "SELECT id FROM domains WHERE name='<domaine>'")
plesk ext wp-toolkit --register -main-domain-id $DID -path /httpdocs
```
⚠️ `-path /httpdocs` (PAS `/`, qui pointe le webspace root → instance "Broken"). Retirer une instance broken : `plesk ext wp-toolkit --detach -instance-id <id>` — **JAMAIS `--remove`** (efface les fichiers).

### 7. SSL Let's Encrypt (une fois le DNS propagé vers le Plesk)
```bash
plesk bin extension --exec letsencrypt cli.php -d <domaine> -d www.<domaine> -m <you>@<agency-domain>
```
(la commande peut ne rien afficher même en cas de succès — vérifier à l'étape 8.)

### 8. Vérifier — ⚠️ via l'IP publique, PAS 127.0.0.1
```bash
IP=<IP_PLESK>
curl -sk --resolve <domaine>:443:$IP -o /dev/null -w "HTTPS %{http_code}\n" https://<domaine>/
curl -s  --resolve <domaine>:80:$IP  -o /dev/null -w "HTTP %{http_code} redir=%{redirect_url}\n" http://<domaine>/
echo | openssl s_client -connect <domaine>:443 -servername <domaine> 2>/dev/null | openssl x509 -noout -issuer   # Let's Encrypt ?
```
Un test sur `127.0.0.1` tombe sur le **vhost par défaut → 404 trompeur** (les vhosts Plesk écoutent sur l'IP publique). Si 404 même via l'IP après avoir posé les fichiers : `plesk repair web -y <domaine>`.

## Image de partage (Open Graph) : obligatoire à chaque mise en ligne
Thomas y tient : c'est ce qu'on voit quand le lien circule sur WhatsApp, Facebook ou LinkedIn. Une photo brute ne suffit pas.
- **Composition validée** : 1200×630, la photo du hero en fond, le **logo du site** en haut à gauche, le **H1 de l'accueil** en bas à gauche avec la même police et la même mise en couleur que sur le site, et un dégradé sombre à gauche pour la lisibilité.
- **Fabrication** : une page HTML (fond `background:url(photo) center/cover`, `<img>` du logo SVG du site, `<h1>` avec la police Google du site), puis `google-chrome --headless=new --window-size=1200,630 --virtual-time-budget=5000 --screenshot=...`, puis conversion en WebP ou JPG. Le logo SVG et la police se lisent dans le HTML servi et les variables CSS globales Breakdance.
- **Branchement** : image par défaut de Rank Math et image de l'accueil (par ID d'attachement, pas par URL). Pour la modifier ensuite, écraser le même fichier : l'ID et l'URL ne changent pas.
- **Terminé quand** : `curl -s https://<domaine>/ | grep og:image` donne l'URL de l'image, et tu as **regardé** l'image servie à cette URL (logo et H1 lisibles). Préviens Thomas que Facebook garde l'ancienne image en cache (outil : developers.facebook.com/tools/debug).

## Après la mise en ligne
- **Crédit footer** : « Site réalisé par Hungry Nuggets » sur la ligne du copyright, lien UTM `https://<agency-domain>/?utm_source=<domaine>&utm_medium=referral&utm_campaign=credit-footer`.
- **Sauvegardes UpdraftPlus Premium vers le S3 OVH** (le jour même de la mise en ligne) : copier le plugin et la config d'un site du même Plesk, préfixe `<bucket>/<domaine>`, standard du parc. **Terminé quand** `rclone lsl "<s3-remote>:<bucket>/<domaine>/"` liste une 1re sauvegarde complète (db, plugins, uploads, others). Un site a déjà tourné plusieurs jours en prod sans sauvegarde faute de cette vérification.
- **Bannière cookie** → [[cookie-banner-hn]]. **Pages légales** (droit belge, vraies infos BCE) + **SEO Rank Math** (title/desc/keyword, `noindex` sur légales & Style Guide, image de partage : section ci-dessus) à remplir. **Email prod** = Postmark (un serveur Postmark par client).
- **Décommissionner le dev** (quand Thomas valide) : backup puis `DELETE /api/v1/services/{uuid}` Coolify + purge DB `hn_<slug>` sur le MariaDB partagé. Suppression définitive : double sauvegarde (S3 + copie NAS) avant.
- **Site piloté par MCP** (plugin `Agent Connector for WP` actif) : la connexion ne suit pas le domaine. Retirer `Universal Abilities` **avant** que le site soit public (`shell-exec` + `php-eval` derrière l'application password = équivalent SSH), réécrire l'URL du serveur dans `mcpServers` de `~/.claude.json`, libérer `agent_connector_for_wp_locked_host` (host épinglé à l'activation, Settings → Protection), réactiver la licence Breakdance sur le nouveau domaine. L'application password, lui, migre avec la base. 
- **Réalisation sur le site de l'agence** (consigne de Thomas, à chaque mise en ligne) : créer la fiche du site dans le CPT « Réalisation » du site de l'agence, sur le modèle des fiches existantes : capture de l'accueil, client, type de projet, services liés, lien vers le site ; titre et description via le gabarit Rank Math. Brouillon d'abord si des infos manquent, montré à Thomas avant publication.
- **Post LinkedIn** (consigne de Thomas) : préparer le texte (voix de Thomas, court, le client et ce que le site lui apporte, lien vers la fiche Réalisation) et le visuel (capture ou mockup), à valider par Thomas. Thomas publie lui-même (pas d'automatisation) : lui envoyer sur Telegram le texte prêt à coller + le visuel en fichier.
- **Logger** : journal vault + fiche client → [[wordpress-maintenance]] / [[obsidian-maintenance-log]].

## Pièges (vécus en production)
| Piège | Réalité |
|-------|---------|
| Test rendu sur `127.0.0.1` → 404 | Vhosts Plesk écoutent sur l'IP publique → `curl --resolve <domaine>:443:<IP>` |
| WP Toolkit `-path /` → "Broken" | Utiliser `-path /httpdocs` |
| `--remove` sur instance broken | Efface les fichiers → utiliser `--detach` |
| SSL échoue sur domaine neuf | DNS encore en parking OVH → attendre la propagation `.be` avant l'étape 7 |
| Mails prod partent nulle part | Retirer `hn-mailpit-router.php` (mu-plugin dev) |
| `wp` sur Plesk = mauvaise version PHP | Utiliser `wpa`, `cd httpdocs` d'abord |
| `search-replace` sans `--precise` rate des URLs Breakdance | Toujours `--all-tables --precise` |
| Police perso Breakdance chargée depuis le domaine du dev (CORS, titres en police de repli) | `wp-content/uploads/breakdance/font_styles/*.css` contient l'URL absolue du dev ; ni `search-replace` (fichier) ni `breakdance clear_cache` ne le régénèrent → `sed` sous l'utilisateur, puis `grep -rIl "<slug>.<dev-domain>" httpdocs` doit être vide |
| Sitemap Rank Math en cache avec les URL du dev | Vider `wp-content/uploads/rank-math/rank_math_*.xml` après le search-replace |
| `plesk bin database --create` refusé (« no available resources ») sur un abonnement existant | Plan verrouillé à 1 base : `plesk bin subscription_settings --update <domaine> -max_db 2` pour garder l'ancienne base intacte |
| Bascule sur un domaine déjà en ligne | Préparer le site dans `httpdocs-new` (wp-config, import, search-replace, plugins), puis échanger les dossiers en 2 `mv` : coupure < 1 s, ancien docroot gardé hors racine web |
| wp-admin sans CSS après la bascule | La conf nginx Plesk bloque `load-styles.php`/`load-scripts.php` (WP Toolkit) : poser `CONCATENATE_SCRIPTS` à `false` dans le nouveau wp-config (`wpa config set CONCATENATE_SCRIPTS false --raw --type=constant`) |
| Clés API vides en prod (ex. passerelle Alma sur un webshop) | Certains plugins chiffrent leurs clés avec les salts du wp-config (Alma : `NONCE_SALT`) : garder les salts du staging, ou déchiffrer côté staging et rechiffrer côté prod avec le helper du plugin ; puis tester chaque passerelle de paiement sur le domaine de prod |
| WP Toolkit `--register` sur un site en **www** | Il remet home/siteurl en apex ET fait un search-replace `www.<domaine>` → `<domaine>` dans tout le contenu → boucle 301 avec `-seo-redirect www`. Enregistrer WP Toolkit AVANT le search-replace final, ou refaire `search-replace "//<domaine>" "//www.<domaine>"` + forme `\/\/` après, et revérifier `option get home` |
| Site encore en `noindex` global / `<title>` du template | Un clone du template hérite de « Décourager les moteurs de recherche » coché et du nom du template comme `blogname` : vérifier `wpa option get blog_public` (doit valoir 1) et `wpa option get blogname` avant de déclarer la mise en ligne finie |
