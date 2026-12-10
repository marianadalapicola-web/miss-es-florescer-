// Gera a versão PWA a partir do index.html do artefato
const fs = require("fs"), path = require("path"), { execSync } = require("child_process");
const ROOT = path.join(__dirname, ".."), SRC = path.join(ROOT, "web/index.html"), OUT = path.join(ROOT, "www");
process.chdir(ROOT);
const VERSION = "v" + require(path.join(ROOT, "package.json")).version + "-" + Date.now().toString(36);
fs.rmSync(OUT, { recursive: true, force: true });
for (const d of ["", "js", "css", "fonts", "icons", "personagens"]) fs.mkdirSync(path.join(OUT, d), { recursive: true });

const html = fs.readFileSync(SRC, "utf8");
const jsx = html.split('data-presets="react">')[1].split("</script>")[0];
const customCss = html.split("<style>")[1].split("</style>")[0];
const twConfig = html.split("tailwind.config = ")[1].split(";\n</script>")[0];

// 1) JSX -> JS (sem Babel no navegador)
const B = require("@babel/standalone");
const app = B.transform(jsx, { presets: [["env", { targets: "defaults" }], "react"] }).code;
fs.writeFileSync(path.join(OUT, "js/app.js"), app);

// 2) Tailwind compilado (só as classes usadas)
const TMP = fs.mkdtempSync(path.join(require("os").tmpdir(), "mf-"));
fs.writeFileSync(path.join(TMP, "tw.config.js"), `module.exports = { content: [${JSON.stringify(OUT + "/js/app.js")}], ...${twConfig} };`);
const fontFace = [400, 500, 600, 700].map(w => `@font-face{font-family:'Inter Tight';font-style:normal;font-display:swap;font-weight:${w};src:url(../fonts/inter-tight-latin-${w}-normal.woff2) format('woff2')}`).join("\n");
fs.writeFileSync(path.join(TMP, "in.css"), `${fontFace}\n@tailwind base;\n@tailwind components;\n@tailwind utilities;\n${customCss}`);
execSync(`npx tailwindcss -c "${TMP}/tw.config.js" -i "${TMP}/in.css" -o "${OUT}/css/app.css" --minify`, { stdio: "inherit" });
for (const w of [400, 500, 600, 700]) fs.copyFileSync(`node_modules/@fontsource/inter-tight/files/inter-tight-latin-${w}-normal.woff2`, `${OUT}/fonts/inter-tight-latin-${w}-normal.woff2`);

// 3) bibliotecas locais
fs.copyFileSync("node_modules/react/umd/react.production.min.js", `${OUT}/js/react.min.js`);
fs.copyFileSync("node_modules/react-dom/umd/react-dom.production.min.js", `${OUT}/js/react-dom.min.js`);
fs.copyFileSync("node_modules/lucide-react/dist/umd/lucide-react.min.js", `${OUT}/js/lucide-react.min.js`);
fs.copyFileSync("node_modules/@supabase/supabase-js/dist/umd/supabase.js", `${OUT}/js/supabase.js`);
for (const f of fs.readdirSync("node_modules/@supabase/supabase-js/dist/umd")) if (f.endsWith(".js") && f !== "supabase.js") fs.copyFileSync(`node_modules/@supabase/supabase-js/dist/umd/${f}`, `${OUT}/js/${f}`);
fs.copyFileSync(path.join(ROOT, "web/config.js"), `${OUT}/js/config.js`);
fs.copyFileSync("node_modules/@google/model-viewer/dist/model-viewer-umd.min.js", `${OUT}/js/model-viewer.min.js`);

// 3b) personagens 3D (.glb + imagens)
for (const f of fs.readdirSync(path.join(ROOT, "web/personagens"))) fs.copyFileSync(path.join(ROOT, "web/personagens", f), `${OUT}/personagens/${f}`);

// 4) ícones (gerados uma vez em assets/pwa — ver scripts/make-icons.sh)
for (const f of fs.readdirSync(path.join(ROOT, "assets/pwa"))) fs.copyFileSync(path.join(ROOT, "assets/pwa", f), `${OUT}/icons/${f}`);

// 5) manifest
fs.writeFileSync(`${OUT}/manifest.webmanifest`, JSON.stringify({
  name: "Missões Florescer", short_name: "Missões", description: "Missões de casa da terapia para adolescentes: o jovem joga com o seu personagem 3D, a psicóloga acompanha e decide se a família participa.",
  lang: "pt-BR", start_url: "./", scope: "./", display: "standalone", orientation: "portrait",
  background_color: "#7B5CF5", theme_color: "#7B5CF5", categories: ["health", "education", "lifestyle"],
  icons: [{ src: "icons/icon-192.png", sizes: "192x192", type: "image/png" }, { src: "icons/icon-512.png", sizes: "512x512", type: "image/png" },
    { src: "icons/icon-maskable-512.png", sizes: "512x512", type: "image/png", purpose: "maskable" }],
  shortcuts: [{ name: "Jovem", url: "./#crianca" }, { name: "Pais", url: "./#pais" }, { name: "Psicóloga", url: "./#psi" }],
}, null, 2));

// 7) index.html
const meta = html.match(/<meta name="claude:search"[^>]*>/)[0].replace("claude:search", "description");
fs.writeFileSync(`${OUT}/index.html`, `<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Missões Florescer</title>
${meta}
<meta name="theme-color" content="#7B5CF5">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="default">
<meta name="apple-mobile-web-app-title" content="Missões">
<link rel="manifest" href="manifest.webmanifest">
<link rel="icon" type="image/png" href="icons/favicon-48.png">
<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">
<link rel="preload" href="fonts/inter-tight-latin-400-normal.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="css/app.css">
</head>
<body>
<div id="root"><p style="font:500 18px system-ui,sans-serif;padding:40px;color:#66637A">Carregando as Missões Florescer…</p></div>
<script src="js/react.min.js"></script>
<script src="js/react-dom.min.js"></script>
<script>window.react = window.React;</script>
<script src="js/lucide-react.min.js"></script>
<script src="js/supabase.js"></script>
<script src="js/model-viewer.min.js"></script>
<script src="js/config.js"></script>
<script src="js/app.js"></script>
<script>
if (!window.Capacitor && "serviceWorker" in navigator) window.addEventListener("load", () => navigator.serviceWorker.register("./sw.js").catch(() => {}));
</script>
</body>
</html>
`);
// 6) service worker (offline)
const files = [];
(function walk(d) { for (const f of fs.readdirSync(d)) { const p = path.join(d, f); fs.statSync(p).isDirectory() ? walk(p) : files.push("./" + path.relative(OUT, p).split(path.sep).join("/")); } })(OUT);
const precache = ["./", ...files.filter(f => f !== "./sw.js")];
fs.writeFileSync(`${OUT}/sw.js`, `// Missões Florescer — service worker (${VERSION})
const CACHE = "missoes-${VERSION}";
const FILES = ${JSON.stringify(precache, null, 2)};
self.addEventListener("install", e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener("activate", e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin) return;
  if (new URL(e.request.url).pathname.endsWith("/js/config.js")) { e.respondWith(fetch(e.request).then(res => { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return res; }).catch(() => caches.match(e.request))); return; }
  if (e.request.mode === "navigate") { e.respondWith(fetch(e.request).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || caches.match("./index.html")).then(r => r || caches.match("./")))); return; }
  e.respondWith(caches.match(e.request).then(r => r || fetch(e.request).then(res => { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return res; })));
});
`);

console.log("ok", VERSION, precache.length, "arquivos no cache");
