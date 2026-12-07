// Gera os ícones e a tela de abertura a partir da Pipoca (precisa do rsvg-convert).
// Uso: node scripts/make-icons.js && npm run icons
const fs = require("fs"), path = require("path"), { execSync } = require("child_process");
const A = path.join(__dirname, "..", "assets"); fs.mkdirSync(path.join(A, "pwa"), { recursive: true });
const pipoca = (tx, ty, s) => `<g transform="translate(${tx} ${ty}) scale(${s})">
<circle cx="52" cy="52" r="28" fill="#F2EE3A"/><circle cx="52" cy="52" r="13" fill="#F6C4D8"/><circle cx="148" cy="52" r="28" fill="#F2EE3A"/><circle cx="148" cy="52" r="13" fill="#F6C4D8"/>
<path d="M100 38 C156 38 182 78 182 124 C182 172 146 200 100 200 C54 200 18 172 18 124 C18 78 44 38 100 38Z" fill="#F2EE3A"/>
<ellipse cx="74" cy="108" rx="24" ry="19" fill="#FBF8B8"/><ellipse cx="126" cy="108" rx="24" ry="19" fill="#FBF8B8"/>
<circle cx="76" cy="108" r="8" fill="#16122B"/><circle cx="124" cy="108" r="8" fill="#16122B"/><circle cx="79" cy="105" r="2.6" fill="#fff"/><circle cx="127" cy="105" r="2.6" fill="#fff"/>
<ellipse cx="52" cy="134" rx="14" ry="10" fill="#F6C4D8"/><ellipse cx="148" cy="134" rx="14" ry="10" fill="#F6C4D8"/><ellipse cx="100" cy="124" rx="9" ry="6" fill="#16122B"/>
<path d="M88 138 Q100 148 112 138" stroke="#16122B" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M40 176 Q100 200 160 176 L152 200 L48 200Z" fill="#EE8DB6"/></g>`;
const spark = (x, y, s, c = "#fff") => `<path transform="translate(${x} ${y}) scale(${s})" d="M12 0C13 8 16 11 24 12C16 13 13 16 12 24C11 16 8 13 0 12C8 11 11 8 12 0Z" fill="${c}"/>`;
const svg = (w, h, body, bg) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}">${bg ? `<rect width="${w}" height="${h}" fill="${bg}"/>` : ""}${body}</svg>`;
const out = (name, s, size) => { const f = path.join(A, name.replace(/\.png$/, ".svg")); fs.writeFileSync(f, s); execSync(`rsvg-convert -w ${size[0]} -h ${size[1]} "${f}" -o "${path.join(A, name)}"`); fs.unlinkSync(f); };
const full = svg(512, 512, spark(92, 96, 2.2) + spark(396, 150, 1.3) + pipoca(106, 118, 1.5), "#7B5CF5");
for (const s of [192, 512]) out(`pwa/icon-${s}.png`, full, [s, s]);
out("pwa/apple-touch-icon.png", full, [180, 180]); out("pwa/favicon-48.png", full, [48, 48]);
out("pwa/icon-maskable-512.png", svg(512, 512, spark(130, 120, 1.6) + pipoca(141, 150, 1.15), "#7B5CF5"), [512, 512]);
// entradas do @capacitor/assets (Android)
out("icon-only.png", full, [1024, 1024]);
out("icon-foreground.png", svg(1024, 1024, spark(290, 280, 2.6) + pipoca(322, 330, 1.9)), [1024, 1024]);
out("icon-background.png", svg(1024, 1024, "", "#7B5CF5"), [1024, 1024]);
const splash = bg => svg(2732, 2732, spark(1080, 1060, 4) + spark(1640, 1180, 2.6) + pipoca(1166, 1150, 2.0), bg);
out("splash.png", splash("#7B5CF5"), [2732, 2732]); out("splash-dark.png", splash("#2B0B8F"), [2732, 2732]);
console.log("ícones gerados em assets/");
