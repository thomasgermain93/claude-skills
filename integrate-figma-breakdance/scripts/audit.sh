#!/bin/bash
# audit.sh <slug-url> <nom-court> <largeur1> <largeur2> ...
URL="$1"; NAME="$2"; shift 2
WIDTHS="$*"
dev-browser --headless <<EOF
const page = await browser.getPage("audit");
const widths = [${WIDTHS// /, }];
for (const w of widths) {
  await page.setViewportSize({width: w, height: 900});
  await page.goto("$URL", {waitUntil: "domcontentloaded"});
  await new Promise(r => setTimeout(r, 900));
  const res = await page.evaluate((w) => {
    const out = {w, issues: []};
    const IW = window.innerWidth;
    out.sw = document.documentElement.scrollWidth;
    if (out.sw > IW + 1) out.issues.push("DEBORDEMENT page: scrollWidth=" + out.sw + " > " + IW);
    const skip = (e) => e.closest('.swiper, .bde-logo-list, [class*=marquee], .un-logo-bar, iframe');
    // elements qui depassent a droite ou a gauche
    const over = [];
    document.querySelectorAll('section, header, footer, .bde-div, .bde-container-link, h1,h2,h3,p,img,a,button').forEach(e => {
      if (skip(e)) return;
      const r = e.getBoundingClientRect();
      if (r.width === 0 || r.height === 0) return;
      if (r.right > IW + 2 || r.left < -2) over.push((e.tagName + '.' + String(e.className).split(' ')[0]).slice(0, 46) + ' [' + Math.round(r.left) + '→' + Math.round(r.right) + ']');
    });
    if (over.length) out.issues.push("HORS CADRE (" + over.length + "): " + over.slice(0,4).join(' | '));
    // images cassees ou non chargees
    const broken = [...document.querySelectorAll('img')].filter(i => i.complete && i.naturalWidth === 0);
    if (broken.length) out.issues.push("IMAGES CASSEES: " + broken.length + " → " + broken.slice(0,3).map(i=>(i.src||'').split('/').pop()).join(', '));
    // texte tronque (overflow hidden qui coupe)
    const clipped = [];
    document.querySelectorAll('h1,h2,h3,h4,p,span,a').forEach(e => {
      if (e.children.length) return;
      if (/Skip to main content|Aller au contenu/i.test(e.textContent)) return;
      const cs = getComputedStyle(e);
      if ((cs.overflow === 'hidden' || cs.overflowY === 'hidden') && e.scrollHeight > e.clientHeight + 3 && e.clientHeight > 0)
        clipped.push(e.textContent.trim().slice(0,28));
    });
    if (clipped.length) out.issues.push("TEXTE COUPE (" + clipped.length + "): " + clipped.slice(0,3).join(' | '));
    // chevauchement entre sections de premier niveau
    const secs = [...document.querySelectorAll('body > * section, section')].filter(s => !s.closest('section section'));
    for (let i = 0; i < secs.length - 1; i++) {
      const a = secs[i].getBoundingClientRect(), b = secs[i+1].getBoundingClientRect();
      if (b.top < a.bottom - 3) out.issues.push("SECTIONS QUI SE CHEVAUCHENT: #" + i + " bottom=" + Math.round(a.bottom) + " / #" + (i+1) + " top=" + Math.round(b.top));
    }
    // cibles tactiles trop petites (mobile seulement)
    if (w <= 767) {
      const small = [...document.querySelectorAll('a.button-atom, button, .bde-button, .bde-container-link')].filter(e => {
        const r = e.getBoundingClientRect();
        return r.height > 0 && r.height < 32 && r.width > 0;
      });
      if (small.length) out.issues.push("CIBLE TACTILE <32px: " + small.length);
    }
    // police trop petite
    const tiny = [...document.querySelectorAll('p, span, li, a')].filter(e => {
      if (e.children.length || !e.textContent.trim()) return false;
      const fs = parseFloat(getComputedStyle(e).fontSize);
      return fs > 0 && fs < 12;
    });
    if (tiny.length) out.issues.push("POLICE <12px: " + tiny.length + " → " + tiny.slice(0,2).map(e=>e.textContent.trim().slice(0,20)).join(' | '));
    out.h = document.body.scrollHeight;
    return out;
  }, w);
  console.log("[$NAME] " + res.w + "px  h=" + res.h + (res.issues.length ? "\n    " + res.issues.join("\n    ") : "  OK"));
}
EOF
