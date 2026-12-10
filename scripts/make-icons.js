// Gera os ícones e a tela de abertura a partir dos personagens 3D (precisa do rsvg-convert).
// Ícone: rosto do primeiro personagem. Abertura: a turma inteira.
// Uso: node scripts/make-icons.js && npm run icons
const fs = require("fs"), path = require("path"), { execSync } = require("child_process");
const A = path.join(__dirname, ".."), ASSETS = path.join(A, "assets"), P = path.join(A, "web/personagens");
fs.mkdirSync(path.join(ASSETS, "pwa"), { recursive: true });
const uri = f => "data:image/png;base64," + fs.readFileSync(path.join(P, f)).toString("base64");
const ids = fs.readdirSync(P).filter(f => /^personagem-\d+\.png$/.test(f)).sort();
const face = uri(ids[0].replace(".png", "-rosto.png"));
const img = (href, x, y, w, h) => `<image href="${href}" x="${x}" y="${y}" width="${w}" height="${h}" preserveAspectRatio="xMidYMid meet"/>`;
const spark = (x, y, s, c = "#fff") => `<path transform="translate(${x} ${y}) scale(${s})" d="M12 0C13 8 16 11 24 12C16 13 13 16 12 24C11 16 8 13 0 12C8 11 11 8 12 0Z" fill="${c}"/>`;
const svg = (w, h, body, bg) => `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 ${w} ${h}">${bg ? `<rect width="${w}" height="${h}" fill="${bg}"/>` : ""}${body}</svg>`;
const out = (name, s, size) => { const f = path.join(ASSETS, name.replace(/\.png$/, ".svg")); fs.writeFileSync(f, s); execSync(`rsvg-convert -w ${size[0]} -h ${size[1]} "${f}" -o "${path.join(ASSETS, name)}"`); fs.unlinkSync(f); };
const full = svg(512, 512, spark(60, 64, 2.2) + spark(420, 120, 1.2) + img(face, 56, 56, 400, 400), "#7B5CF5");
for (const s of [192, 512]) out(`pwa/icon-${s}.png`, full, [s, s]);
out("pwa/apple-touch-icon.png", full, [180, 180]); out("pwa/favicon-48.png", full, [48, 48]);
out("pwa/icon-maskable-512.png", svg(512, 512, img(face, 106, 106, 300, 300), "#7B5CF5"), [512, 512]);
// entradas do @capacitor/assets (Android)
out("icon-only.png", full, [1024, 1024]);
out("icon-foreground.png", svg(1024, 1024, img(face, 312, 312, 400, 400)), [1024, 1024]);
out("icon-background.png", svg(1024, 1024, "", "#7B5CF5"), [1024, 1024]);
// abertura: a turma lado a lado, no centro (área segura)
const W = 2732, row = ids.map((f, i) => img(uri(f), 866 + i * 250, 1066, 250, 600)).join("");
const splash = bg => svg(W, W, spark(980, 960, 3) + spark(1700, 1010, 2) + row, bg);
out("splash.png", splash("#7B5CF5"), [W, W]); out("splash-dark.png", splash("#2B0B8F"), [W, W]);
console.log("ícones gerados em assets/ com", ids.length, "personagens");
