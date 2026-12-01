// Vérif bannière cookie HN via dev-browser (headless).
// Usage : remplacer URL puis :  dev-browser --headless run verify-cookie-banner.js
// (ou piper le contenu en stdin). Teste un VRAI clic sur le lien "Gérer les cookies"
// et confirme que le centre de préférences s'ouvre.
const URL = "https://example.com/";

const page = await browser.getPage("cookieverify");
await page.goto(URL, { waitUntil: "networkidle", timeout: 40000 });
await new Promise(r => setTimeout(r, 2500)); // laisser TermsFeed s'initialiser

const before = await page.evaluate(() => {
  const cc = window.cookieconsent;
  // le lien peut être un id OU une classe sur un item de menu WP
  const link = document.querySelector('#open_preferences_center, .hn-cookie-reopen a, .hn-cookie-reopen');
  const out = {
    cookieconsent_loaded: !!cc,
    openPreferencesCenter_is_fn: cc ? (typeof cc.openPreferencesCenter === 'function') : false,
    reopen_link_found: !!link
  };
  if (link) link.click(); // exerce le handler document + closest + openPreferencesCenter
  return out;
});

await new Promise(r => setTimeout(r, 1500));

const after = await page.evaluate(() => {
  const pc = document.querySelector('#termsfeed-com---preferences-center, .cc-pc-container');
  if (!pc) return { pc_exists: false, visible: false };
  const cs = getComputedStyle(pc);
  return { pc_exists: true, visible: pc.offsetWidth > 0 && cs.display !== 'none' && cs.visibility !== 'hidden', display: cs.display };
});

console.log("AVANT clic :", JSON.stringify(before));
console.log("APRES clic :", JSON.stringify(after));
console.log(after.visible ? "✅ OK — le centre de préférences s'ouvre" : "❌ KO — popup ne s'ouvre pas (vérifier openPreferencesCenter + câblage du lien)");

const buf = await page.screenshot();
await saveScreenshot(buf, "cookie-verify");
