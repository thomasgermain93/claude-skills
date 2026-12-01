#!/bin/bash
# contrast.sh <url> <nom> <largeur>
# Repere les textes clairs poses sur une image de fond, masque le texte, capture le fond
# a l'emplacement EXACT (recalcule apres scroll, gere fixed/sticky) et calcule le contraste.
URL="$1"; NAME="$2"; W="$3"
dev-browser --headless <<EOF > /tmp/contrast-run.log 2>&1
const page = await browser.getPage("contrast");
await page.setViewportSize({width: $W, height: 900});
await page.goto("$URL", {waitUntil: "networkidle"});
// declencher les animations d'entree Breakdance (sinon opacity:0 et lazy-load non resolus)
await page.evaluate(async () => {
  const step = window.innerHeight * 0.8;
  for (let y = 0; y < document.body.scrollHeight; y += step) { window.scrollTo(0, y); await new Promise(r => setTimeout(r, 90)); }
  window.scrollTo(0, 0);
});
await new Promise(r => setTimeout(r, 900));
const zones = await page.evaluate(() => {
  const lum = (r,g,b) => { const f = c => { c/=255; return c<=0.03928 ? c/12.92 : Math.pow((c+0.055)/1.055,2.4); }; return 0.2126*f(r)+0.7152*f(g)+0.0722*f(b); };
  const parse = s => (s.match(/[\d.]+/g)||[]).map(Number);
  const out = [];
  let idx = 0;
  document.querySelectorAll('h1,h2,h3,h4,p,span,a,li').forEach(e => {
    if (e.children.length || !e.textContent.trim()) return;
    const r = e.getBoundingClientRect();
    if (r.width < 20 || r.height < 8) return;
    if (r.left < 0 || r.right > window.innerWidth) return;          // hors ecran (slides de carrousel)
    const cs = getComputedStyle(e);
    if (cs.visibility === 'hidden' || cs.display === 'none' || parseFloat(cs.opacity) < 0.9) return;
    const col = parse(cs.color);
    if (col.length < 3 || lum(col[0],col[1],col[2]) < 0.5) return;   // texte clair uniquement
    let p = e, hasImg = false, hidden = false, fixed = false;
    while (p && p !== document.body) {
      const c = getComputedStyle(p);
      if (c.display === 'none' || c.visibility === 'hidden' || parseFloat(c.opacity) < 0.05) { hidden = true; break; }
      if (c.position === 'fixed' || c.position === 'sticky') fixed = true;
      if (c.backgroundImage !== 'none' && !/gradient/.test(c.backgroundImage)) hasImg = true;
      p = p.parentElement;
    }
    if (hidden) return;
    // ou : une image se trouve dans la pile de rendu sous le texte
    if (!hasImg) {
      const stack = document.elementsFromPoint(Math.round(r.left + r.width/2), Math.round(r.top + r.height/2)) || [];
      hasImg = stack.some(s => s.tagName === 'IMG' || (getComputedStyle(s).backgroundImage !== 'none' && !/gradient/.test(getComputedStyle(s).backgroundImage)));
    }
    if (!hasImg) return;
    e.setAttribute('data-zone', idx);
    out.push({i: idx++, t: e.textContent.trim().slice(0,32), fs: parseFloat(cs.fontSize), fixed,
              top: Math.round(r.top + window.scrollY), inSwiper: !!e.closest('.swiper, .bde-advancedslider')});
  });
  return out;
});
console.log("ZONES:" + JSON.stringify(zones));
await page.evaluate(() => { document.querySelectorAll('*').forEach(e => { if (!e.children.length && e.textContent.trim()) e.style.visibility = 'hidden'; }); });
for (const z of zones) {
  // header en overlay ou element deja dans le premier ecran : NE PAS scroller,
  // sinon on mesure le fond du contenu scrolle au lieu du hero (et le header peut changer d'etat)
  const noScroll = z.fixed || z.top < 900;
  await page.evaluate((args) => {
    if (args.noScroll) { window.scrollTo(0, 0); return; }
    document.querySelector('[data-zone="' + args.i + '"]').scrollIntoView({block: 'center', inline: 'nearest'});
  }, {i: z.i, noScroll});
  await new Promise(r => setTimeout(r, 450));
  const rect = await page.evaluate((i) => {
    const r = document.querySelector('[data-zone="' + i + '"]').getBoundingClientRect();
    return {x: Math.round(r.left), y: Math.round(r.top), width: Math.round(r.width), height: Math.round(r.height)};
  }, z.i);
  if (rect.y < 0 || rect.y + rect.height > 900 || rect.width < 5) continue;
  const buf = await page.screenshot({clip: rect});
  await saveScreenshot(buf, "zone-$NAME-$W-" + z.i + ".png");
}
EOF
grep -o 'ZONES:.*' /tmp/contrast-run.log > /tmp/contrast-zones.json 2>/dev/null
python3 - "$NAME" "$W" <<'PY'
import json, subprocess, sys, os
name, w = sys.argv[1], sys.argv[2]
raw = open('/tmp/contrast-zones.json').read().strip()
zones = json.loads(raw[len('ZONES:'):]) if raw.startswith('ZONES:') else []
def lin(c):
    c/=255
    return c/12.92 if c<=0.03928 else ((c+0.055)/1.055)**2.4
def lum(r,g,b): return 0.2126*lin(r)+0.7152*lin(g)+0.0722*lin(b)
def ratio(L): return 1.05/(L+0.05)
bad=[]; ok=0; swiper=[]
for z in zones:
    if z.get('inSwiper'):
        # Une slide peut se decaler entre la mesure et la capture (translate3d de Swiper) :
        # le ratio calcule serait faux. On signale la zone au lieu de la noter.
        swiper.append(z['t'])
        continue
    f = os.path.expanduser("~/.dev-browser/tmp/") + f"zone-{name}-{w}-{z['i']}.png"
    if not os.path.exists(f): continue
    txt = subprocess.run(['convert', f, 'txt:-'], capture_output=True, text=True).stdout
    ls=[]
    for line in txt.splitlines()[1:]:
        h = line.split('#')
        if len(h)<2: continue
        hx = h[1][:6]
        try: r,g,b = int(hx[0:2],16), int(hx[2:4],16), int(hx[4:6],16)
        except: continue
        ls.append(lum(r,g,b))
    if not ls: continue
    ls.sort(); n=len(ls)
    seuil = 3.0 if z['fs'] >= 24 else 4.5
    pct = sum(1 for L in ls if ratio(L) < seuil)*100/n
    worst = ratio(ls[-1])
    if pct > 1.0: bad.append((pct, z['t'], z['fs'], seuil, worst))
    else: ok += 1
if bad:
    bad.sort(reverse=True)
    print(f"  ⚠️  {name} @{w}px — {len(bad)} zone(s) sous le seuil / {ok+len(bad)} mesurées :")
    for pct,t,fs,seuil,worst in bad[:8]:
        print(f"     {pct:5.1f}% sous {seuil}:1 (pire {worst:.2f}:1) — {fs:.0f}px — « {t} »")
else:
    print(f"  ✅ {name} @{w}px — {ok} zone(s) texte-sur-photo, toutes conformes")
if swiper:
    uniq = list(dict.fromkeys(swiper))
    print(f"     ↳ {len(swiper)} zone(s) dans un carrousel non mesurées (slides mobiles) — à regarder sur la capture : " + ", ".join(f"« {t} »" for t in uniq[:4]))
PY
rm -f $HOME/.dev-browser/tmp/zone-*.png
