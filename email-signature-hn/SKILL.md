---
name: email-signature-hn
description: Use when Thomas asks to create an HTML email signature from a Figma design for a Hungry Nuggets client, OR to modify an existing one (replace a photo/logo, add a person, update contact details). Covers Figma MCP export, SVG-to-PNG conversion, OVH S3 upload with public ACL, and HTML table-based signature generation.
---

# Signature Email — Hungry Nuggets Clients

## Overview

Workflow complet pour générer une signature email HTML à partir d'un design Figma, héberger les images sur OVH S3, et produire un fichier HTML prêt à l'emploi.

## Workflow

### 1. Récupérer le design Figma

Utiliser le MCP Figma local (`mcp__figma__get_design_context`).

Extraire depuis l'URL Figma :
- `fileKey` : segment après `/design/`
- `nodeId` : paramètre `node-id`, remplacer `-` par `:`

```
URL : figma.com/design/<figma-file-key>/...?node-id=2970-8841
→ fileKey = <figma-file-key>
→ nodeId  = 2970:8841
```

Les assets retournés sont des URLs Figma (expirent en 7 jours) — les télécharger immédiatement.

### 2. Télécharger et convertir les images

Les assets Figma sont des **SVGs**, pas des PNGs.

```bash
# Télécharger
curl -sL "https://www.figma.com/api/mcp/asset/UUID" -o fichier.svg

# Convertir en PNG (sips natif macOS)
sips -s format png input.svg -z HEIGHT WIDTH --out output.png
```

**Dimensions de référence (exemple d'un projet client) :**
| Fichier | Affichage |
|---------|-----------|
| left-shape.png | 65×61 px |
| logo.png (combiné) | 123×98 px |
| right-shape.png | 60×60 px |

> ⚠️ Vérifier les dimensions dans Figma via les valeurs `w-[...]` et `h-[...]` du code généré.

**Conseil :** Si le client a déjà une version avec images base64, extraire les images directement :

```python
import re, base64
imgs = re.findall(r'data:image/png;base64,([A-Za-z0-9+/=]+)', content)
for i, b64 in enumerate(imgs):
    with open(f'img-{i}.png', 'wb') as f:
        f.write(base64.b64decode(b64))
```

### 3. Uploader sur OVH S3

**Bucket :** `<bucket>` (un projet Public Cloud OVH dédié aux assets, région GRA)
**URL publique :** `https://<bucket>.s3.gra.io.cloud.ovh.net/{client-slug}/fichier.png`
**Endpoint S3 :** `https://s3.gra.io.cloud.ovh.net`

**Credentials S3 (utilisateur S3 `<s3-user-id>`) — syntaxe vérifiée 2026-08 :**
```bash
# CLI ovhcloud (adapter le chemin du binaire)
PROJ=<cloud-project-id>
~/.local/bin/ovhcloud cloud storage object credentials list <s3-user-id> --cloud-project $PROJ
~/.local/bin/ovhcloud cloud storage object credentials get <s3-user-id> <ACCESS_ID> \
  --cloud-project $PROJ --output json > /tmp/s3creds.json    # → {access, secret, ...}
```
> ⚠️ `cloud storage-s3 ...` n'existe pas dans le CLI du VPS. Effacer `/tmp/s3creds.json`
> (`shred -u`) après usage.

**Organisation :** un dossier par client → `client-a/`, `client-b/`, etc.

**Upload depuis le VPS (pas d'`aws` CLI ni de boto3 installés)** — utiliser `s3put.py`,
fourni à côté de ce skill (SigV4 en stdlib Python, pose `x-amz-acl: public-read` dans le PUT) :

```bash
S3_CREDS=/tmp/s3creds.json python3 ~/.claude/skills/email-signature-hn/s3put.py \
  ./photo.png <bucket> client-b/jane.png       # → HTTP 200 "<etag>"
```
L'ETag renvoyé = le md5 du fichier local : c'est la vérification que l'upload est intègre.

> ⚠️ **Piège majeur (vérifié 2026-08).** Une presigned URL PUT
> (`cloud storage object generate-presigned-url ... --method PUT`) **fonctionne** (HTTP 200)
> mais dépose un objet **privé** → l'image renvoie 403 en public et la signature s'affiche cassée
> chez le client. Le bucket n'a pas de policy publique héritée. Il FAUT `x-amz-acl: public-read`
> **au moment du PUT** (ce que fait `s3put.py`) — un header que la presigned URL ne peut pas porter.

**Upload avec retry depuis le Mac** (si `aws` CLI dispo ; OVH S3 peut être instable sur les nouvelles permissions) :

```bash
export AWS_ACCESS_KEY_ID="..."
export AWS_SECRET_ACCESS_KEY="..."
ENDPOINT="https://s3.gra.io.cloud.ovh.net"

for img in *.png; do
  for i in 1 2 3 4 5; do
    result=$(aws s3 cp "$img" "s3://<bucket>/client-slug/$img" \
      --endpoint-url "$ENDPOINT" --region gra 2>&1)
    if echo "$result" | grep -q "upload:"; then
      # Mettre l'ACL public-read sur l'objet
      aws s3api put-object-acl --bucket <bucket> \
        --key "client-slug/$img" --acl public-read \
        --endpoint-url "$ENDPOINT" --region gra
      echo "OK: $img"; break
    fi
    sleep 2
  done
done
```

> ⚠️ OVH S3 ne supporte pas `put-bucket-policy` → utiliser `put-object-acl` par fichier.
> Le `--acl public-read` en upload direct est instable, préférer `put-object-acl` après upload.

### 4. Générer le HTML

**Structure :** table-based, inline styles uniquement (compatibilité email).

**Template de base :**

```html
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="516"
  style="width:516px;background-color:#f8f4f1;border-radius:15px;overflow:hidden;">
  <tr>
    <!-- Décoration gauche -->
    <td valign="top" width="71" style="width:71px;padding:0;vertical-align:top;">
      <img src="https://<bucket>.s3.gra.io.cloud.ovh.net/CLIENT/left-shape.png"
        width="65" height="61" style="display:block;border:0;" />
    </td>

    <!-- Contenu central -->
    <td valign="top" style="padding:24px 16px 18px 0;vertical-align:top;">
      <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">
        <tr>
          <!-- Logo (combiné : favicon + nom + tagline) -->
          <td valign="middle" width="123" style="width:123px;vertical-align:middle;padding-right:36px;">
            <img src="https://<bucket>.s3.gra.io.cloud.ovh.net/CLIENT/logo.png"
              width="123" height="98" style="display:block;border:0;" />
          </td>

          <!-- Séparateur -->
          <td width="1" style="width:1px;border-left:1px dotted #b0bec5;padding:0;">&nbsp;</td>

          <!-- Contact -->
          <td valign="middle" style="padding-left:36px;vertical-align:middle;">
            <p style="margin:0 0 3px 0;font-family:Helvetica,Arial,sans-serif;
               font-size:20px;font-weight:bold;color:#037368;">{{DisplayName}}</p>
            <p style="margin:0 0 20px 0;font-family:Helvetica,Arial,sans-serif;
               font-size:10px;font-weight:bold;color:#4f5e68;">{{JobTitle}}</p>
            <p style="margin:0 0 4px 0;font-family:Helvetica,Arial,sans-serif;
               font-size:10px;color:#4f5e68;">site-client.be</p>
            <p style="margin:0 0 4px 0;font-family:Helvetica,Arial,sans-serif;
               font-size:10px;color:#4f5e68;">+32 XX XX XX XX</p>
            <p style="margin:0 0 4px 0;font-family:Helvetica,Arial,sans-serif;
               font-size:10px;color:#525252;">Adresse complète</p>
            <p style="margin:0;font-family:Helvetica,Arial,sans-serif;
               font-size:9px;color:#525252;white-space:nowrap;">TVA BEXXXXXXXXX</p>
          </td>
        </tr>
      </table>

      <!-- Mention légale -->
      <p style="margin:20px 0 0 0;font-family:Helvetica,Arial,sans-serif;font-size:9px;
         color:rgba(79,94,104,0.6);max-width:369px;">
        Ce message relève de la correspondance privée. Toute publication, utilisation
        ou diffusion, même partielle ou restreinte, doit être autorisée par l'expéditeur.
      </p>
    </td>

    <!-- Décoration droite -->
    <td valign="bottom" width="60" style="width:60px;padding:0;vertical-align:bottom;">
      <img src="https://<bucket>.s3.gra.io.cloud.ovh.net/CLIENT/right-shape.png"
        width="60" height="60" style="display:block;border:0;" />
    </td>
  </tr>
</table>
```

**Placeholders à remplacer par le client :**
- `{{DisplayName}}` — Prénom NOM
- `{{JobTitle}}` — Titre du poste

### 5. Livraison

- Fichier HTML sauvegardé dans `~/Downloads/signature-{client}/signature.html`
- Images PNG dans `~/Downloads/signature-{client}/images/` (copie locale)
- Supprimer les anciens assets S3 si remplacement

## Remplacer une image dans une signature déjà livrée

Cas typique : « change la photo de X ». Procédure vérifiée en production.

1. **Retrouver les assets** — le listing anonyme du bucket marche, pas besoin de credentials :
   ```bash
   curl -s "https://<bucket>.s3.gra.io.cloud.ovh.net/?list-type=2&prefix=<slug>/"
   ```
2. **Relever le format existant** (`identify` / `file`) et s'y conformer : mêmes dimensions,
   même masque circulaire, coins transparents. Vérifier un pixel de coin :
   `convert img.png -format "%[pixel:p{0,0}]" info:` → doit valoir `srgba(0,0,0,0)`.
   Si la photo fournie est brute : recadrer carré + masque rond via ImageMagick, puis exporter
   à la taille cible.
3. **Sauvegarder l'ancienne** dans `~/Downloads/signature-<slug>/backup/<nom>-<date>.png`.
   ⚠️ Le versioning du bucket est **désactivé** → l'écrasement est définitif côté S3.
4. **Tester le mécanisme sur un objet jetable** (`<slug>/_acltest.png`) avant de toucher au vrai
   fichier, puis `curl` anonyme dessus. Ça évite de laisser la signature du client en image
   cassée si l'ACL ne suit pas. Supprimer ensuite :
   ```bash
   ~/.local/bin/ovhcloud cloud storage object object delete <bucket> "<slug>/_acltest.png" \
     --cloud-project $PROJ          # syntaxe positionnelle, PAS --object
   ```
5. **Uploader** avec `s3put.py`, puis **vérifier** : `curl -D-` → `HTTP 200` + `Content-Type: image/png`
   + ETag == md5 local, et relire l'image téléchargée pour confirmer visuellement.

**À dire au client / à Thomas :** garder le même nom de fichier = URL inchangée = personne ne
retouche sa signature. Mais Gmail/Outlook cachent les images : l'ancienne peut persister quelques
jours sur les mails **déjà envoyés**. Un nom neuf force le rafraîchissement mais impose de recoller
le HTML dans le client mail.

## Exemple : design « carte » (photo ronde + logo)

Carte blanche, `border:1px solid #ddd`, `border-radius:12px`, padding `15px 24px`, conteneur interne
de 391 px. À gauche photo ronde 88 px + gap 16 px + bloc texte ; à droite le logo 103×46.
Nom en gras 14 px couleur de marque · fonction et contacts 12 px gris · icônes lien/téléphone
10 px. Générateur d'exemple : `gen_signatures.py` (données factices, une signature par personne +
une page `preview.html`). Tous les assets S3 sont servis en **double densité** (logo 206×92 pour
103×46, icônes 20 px pour 10, photos 176 pour 88).

⚠️ **L'export PNG d'un node « Photo » sort avec des coins BLANCS opaques**, pas transparents : dans
Figma l'arrondi vient d'un enfant `overflow-hidden`, que l'export ne reproduit pas. Toujours
réappliquer le masque après téléchargement, sinon la photo est un carré blanc dans le mail :

```bash
convert photo-export.png -alpha set \
  \( +clone -alpha transparent -fill white -draw "ellipse 87.5,87.5 87.5,87.5 0,360" \) \
  -compose DstIn -composite photo.png
convert photo.png -format "%[pixel:p{0,0}]" info:   # doit valoir srgba(0,0,0,0)
```

Sur le VPS il n'y a **ni `sips` ni `rsvg-convert`** : ImageMagick (`convert`) fait tout le travail, et
`download_assets` avec `defaultFormat:png, defaultScale:2` évite d'avoir à rasteriser les SVG soi-même.

## Pièges courants

| Problème | Solution |
|----------|----------|
| AccessDenied sur upload S3 | Retry loop × 5, délai 2s entre essais |
| Images floues / mauvaises dimensions | Lire les valeurs `w-[]`/`h-[]` dans le code Figma |
| Logo fragmenté (3 images) | Exporter le groupe parent complet comme une seule image |
| SVGs non rendus dans Outlook | Toujours convertir en PNG via `sips` |
| `put-bucket-policy` → NotImplemented | Utiliser `put-object-acl` par objet |
| Image en 403 après upload | L'objet est privé : refaire le PUT avec `x-amz-acl: public-read` (`s3put.py`) |
| Presigned PUT « réussit » mais image cassée | Normal : la presigned URL ne porte pas l'ACL, voir §3 |
| `aws: command not found` sur le VPS | Pas d'aws CLI ni boto3 : utiliser `s3put.py` (stdlib only) |
