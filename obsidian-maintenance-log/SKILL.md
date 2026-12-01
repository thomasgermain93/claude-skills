---
name: obsidian-maintenance-log
description: Use when performing any action on a WordPress client site (update, fix, content change, DNS, server config) — log the intervention automatically in Thomas's Obsidian vault maintenance journal
---

# Obsidian Maintenance Log

## Overview

After every intervention on a client site, **always** log it in the Obsidian vault maintenance journal. This is non-negotiable — the vault is the source of truth for client history.

## Vault Path

Le vault est accédé via `rclone` (ici un remote `Google Drive:`, adapte le nom de remote et le chemin à ton installation) :

```
Google Drive:Obsidian/Vault/
```

Lecture : `rclone copy "Google Drive:Obsidian/Vault/<chemin>.md" <dossier local>` puis Read/Edit sur la copie, ou `rclone cat`.
Écriture : `rclone rcat "Google Drive:Obsidian/Vault/<chemin>.md"` (stdin) ou `rclone copy` d'un fichier modifié localement vers le vault.

## Logging an Intervention

**1. Open (or create) today's journal:**
```
Maintenance/Journal/YYYY-MM-DD.md
```

**2. Add entry using this format:**
```markdown
### [[Clients/SiteName - domain.tld]] — Résumé court
- **Type** : Maintenance / Bug / Contenu / DNS / Sécurité / Mise à jour
- **Action** : Ce qui a été fait (concis)
- **Statut** : ✅ Résolu / ⚠️ Partiel / ❌ Échec
```

**3. Update the frontmatter counter:**
```yaml
interventions: N  ← increment by 1
```

## Creating a New Daily Note

If the file doesn't exist yet:

```markdown
---
date: YYYY-MM-DD
interventions: 1
---

# Journal — YYYY-MM-DD

## Interventions

### [[Clients/SiteName - domain.tld]] — Résumé
- **Type** : ...
- **Action** : ...
- **Statut** : ✅ Résolu

---
*Synthèse hebdo : [[Maintenance/Semaines/YYYY-SXX]]*
```

## Week Number Helper

```bash
date +%Y-S%V  # returns e.g. 2026-S13
```

## Weekly Summary

Generate on demand or every Friday. File: `Maintenance/Semaines/YYYY-SXX.md`

```markdown
---
semaine: YYYY-SXX
du: YYYY-MM-DD
au: YYYY-MM-DD
---

# Semaine XX — YYYY

## Interventions

| Date | Client | Type | Résumé |
|------|--------|------|--------|
| 2026-03-29 | [[Clients/Client A - client-a.be]] | Mise à jour | Elementor Pro → 3.25 |

## Stats
- **Nb interventions** : N
- **Clients touchés** : N
```

## Rules

- **Always use wikilinks** for client names: `[[Clients/SiteName - domain.be]]`
- **Always log** even minor actions (cache flush, text change, DNS check)
- **One entry per intervention**, not per site visit
- **Never skip** — even if intervention failed, log it with ❌
- **Parallel agents** : if several sub-agents log in the same daily file at once, writes can collide (duplicates, lost entries). Serialize journal writes (file lock, or let the main session write after the agents finish).
- **Internal work** : keep a dedicated `Clients/Interne` (or `Infra`) note for server-wide or non-client interventions, otherwise they get refused or silently attached to the wrong client.

## Quick Reference — Types

| Type | Quand |
|------|-------|
| Mise à jour | Plugin, thème, WP core |
| Bug | Erreur PHP, JS, visuelle |
| Contenu | Texte, images, pages |
| DNS / Serveur | Zone DNS, SSL, Plesk |
| Sécurité | Malware, mots de passe, 2FA |
| Maintenance | Backup, nettoyage, optimisation |
