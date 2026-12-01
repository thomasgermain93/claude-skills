# Claude Code skills

Personal [Claude Code](https://claude.com/claude-code) skills by Thomas, CTO of **Hungry Nuggets**, a communication agency in Belgium. These are the skills I use for our clients' websites (WordPress, Breakdance, Plesk, Figma).

These are the skills I actually run day to day, published as they are. Most of them are written in French. Client names, servers, domains and IDs have been replaced with placeholders such as `<client-domain>`, `<plesk-server>`, `<dev-domain>` or `<bucket>`: swap in your own values.

## Skills

| Skill | What it does |
|---|---|
| `cookie-banner-hn` | Install, style and verify a TermsFeed cookie banner with Google Consent Mode v2 on a Breakdance site. |
| `email-signature-hn` | Turn a Figma design into table-based HTML email signatures, with images hosted on S3. |
| `golive-site-hn` | Move a staging site built on Coolify to production on a Plesk server (DNS, SSL, database, checks). |
| `integrate-figma-breakdance` | Integrate a Figma mockup into a Breakdance WordPress site, with audit, contrast and screenshot scripts. |
| `maquette-figma-hn` | Build or rework a website mockup in Figma (design system, wireframes, pages). |
| `obsidian-maintenance-log` | Log every client-site intervention in an Obsidian maintenance journal. |
| `wordpress-maintenance` | Before / during / after routine for WordPress maintenance on Plesk servers. |
| `wp-breakdance` | Edit Breakdance content and templates over SSH/PHP: data storage quirks, encoding, loops, conditions. |
| `wp-rewrite-conflicts` | Diagnose and fix 404s caused by CPT and taxonomy rewrite-rule conflicts. |


## Installation

Copy the skills you want into your personal skills folder:

```bash
git clone https://github.com/thomasgermain93/claude-skills.git
mkdir -p ~/.claude/skills
cp -r claude-skills/wp-breakdance ~/.claude/skills/
```

Claude Code picks up every `~/.claude/skills/<name>/SKILL.md` on its next session.

## Assumptions

These skills are tied to my own stack, so expect to adapt them:

- They assume WordPress with the Breakdance builder, Plesk servers, Coolify for staging, OVH, Cloudflare and Figma (through the Figma MCP server).
- Several skills drive a logged-in Chrome browser or SSH aliases (`ssh mac`, `<plesk-server>`) that you need to set up yourself.
