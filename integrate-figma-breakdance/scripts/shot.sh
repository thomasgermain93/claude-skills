#!/bin/bash
# shot.sh <url> <nom-fichier-sans-ext> <largeur>
# Capture fullPage FIABLE : neutralise les animations d'entree Breakdance ([data-entrance]
# = visibility:hidden tant que l'element n'est pas entre dans le viewport) et attend
# le chargement des images lazy. Sans ca, des sections entieres sortent vides.
URL="$1"; OUT="$2"; W="$3"
dev-browser --headless <<EOF
const page = await browser.getPage("shot");
await page.setViewportSize({width: $W, height: 900});
await page.goto("$URL", {waitUntil: "networkidle"});
await page.addStyleTag({content: "[data-entrance]{visibility:visible !important}"});
await page.evaluate(async () => {
  const step = window.innerHeight * 0.85;
  for (let y = 0; y < document.body.scrollHeight; y += step) { window.scrollTo(0, y); await new Promise(r => setTimeout(r, 110)); }
  window.scrollTo(0, 0);
  document.querySelectorAll('img[loading="lazy"]').forEach(i => i.loading = 'eager');
});
await new Promise(r => setTimeout(r, 1200));
const buf = await page.screenshot({fullPage: true});
console.log(await saveScreenshot(buf, "$OUT.png"));
console.log("H=" + await page.evaluate(() => document.body.scrollHeight));
EOF
