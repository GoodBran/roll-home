// Draws the site's pictures from the game's own levels and colours.
//   npm run art        (needs rsvg-convert and cwebp)
import { execFileSync } from "node:child_process";
import { readFileSync, rmSync, writeFileSync } from "node:fs";
import { CHAPTERS, SKINS, boardArt, boardSvg, marble } from "../src/board.js";

const here = new URL("./", import.meta.url).pathname;
const out = `${here}../public/img/`;
const levels = JSON.parse(readFileSync(`${here}../../RollHome/Resources/levels.json`, "utf8")).levels;
const rows = (number) => levels[number - 1].rows;

// One board from each chapter, on its own backdrop.
const pick = { kitchen: 3, garden: 14, desk: 25, bath: 31, night: 38, trust: 53, backstage: 59 };
for (const [key, number] of Object.entries(pick)) writeFileSync(`${out}board-${key}.svg`, boardSvg(rows(number), key, 60, { dy: -0.6 }));

for (const skin of Object.keys(SKINS))
	writeFileSync(`${out}marble-${skin}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-54 -54 108 112">${marble(48, { skin })}</svg>`);

// The key art: level 3, seen from close up, running off the right of the page.
const W = 2880;
const H = 1800;
const k = CHAPTERS.kitchen;
const s = 400;
const big = ["_..__.", "......", ".H.#..", "...#..", "_.....", "_..#.."].map((r) => r.padEnd(6, "."));
const hero = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}"><rect width="${W}" height="${H}" fill="${k.back[0]}"/><g transform="translate(1530 -250)">${boardArt(big, "kitchen", s)}<g transform="translate(${1.5 * s} ${4.5 * s})">${marble(s * 0.36, { dx: 0.1, dy: -0.9 })}</g></g></svg>`;
writeFileSync(`${here}hero.svg`, hero);
execFileSync("rsvg-convert", [`${here}hero.svg`, "-o", `${here}hero.png`]);
execFileSync("cwebp", ["-quiet", "-lossless", "-m", "6", `${here}hero.png`, "-o", `${out}hero.webp`]);
rmSync(`${here}hero.svg`);
rmSync(`${here}hero.png`);

// The privacy page: the marble with its eyes shut on a bath board, seen from close up.
const bath = CHAPTERS.bath;
const ps = 560;
const pool = ["_.....", "......", "....#.", "_.....", "......"];
const shut = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}"><rect width="${W}" height="${H}" fill="#e6f1f3"/><g transform="translate(1500 -420)">${boardArt(pool, "bath", ps)}<g transform="translate(${1.5 * ps} ${2.5 * ps})">${marble(ps * 0.4, { happy: true })}</g></g></svg>`;
writeFileSync(`${here}shut.svg`, shut);
execFileSync("rsvg-convert", [`${here}shut.svg`, "-o", `${here}shut.png`]);
execFileSync("cwebp", ["-quiet", "-lossless", "-m", "6", `${here}shut.png`, "-o", `${out}privacy.webp`]);
rmSync(`${here}shut.svg`);
rmSync(`${here}shut.png`);

// What the game uses on the phone: saved stars, how loud it is, which way is down.
const card = (key, body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -60 480 480"><defs><linearGradient id="b" x2="0" y2="1"><stop stop-color="${CHAPTERS[key].back[0]}"/><stop offset="1" stop-color="${CHAPTERS[key].back[1]}"/></linearGradient></defs><rect y="-60" width="480" height="480" fill="url(#b)"/>${body}</svg>`;
const starAt = (x, y, r, fill) => `<polygon points="${Array.from({ length: 10 }, (_, i) => { const a = -Math.PI / 2 + (i * Math.PI) / 5; const q = i % 2 ? r * 0.5 : r; return `${(x + Math.cos(a) * q).toFixed(1)},${(y + Math.sin(a) * q).toFixed(1)}`; }).join(" ")}" fill="${fill}" stroke="${fill}" stroke-width="3" stroke-linejoin="round"/>`;
const tile = (x, y, stars) => `<rect x="${x}" y="${y + 6}" width="104" height="104" rx="22" fill="#d9b45c"/><rect x="${x}" y="${y}" width="104" height="104" rx="22" fill="#fdf0c8"/>${[0, 1, 2].map((i) => starAt(x + 24 + i * 28, y + 54 - (i === 1 ? 8 : 0), 12, i < stars ? "#dea93a" : "#e6dcc0")).join("")}`;
writeFileSync(`${out}privacy-saves.svg`, card("garden", `<path d="M120 116H360V244H120" fill="none" stroke="#c9a24a" stroke-width="12" stroke-linejoin="round"/>${tile(68, 64, 3)}${tile(188, 64, 2)}${tile(308, 64, 3)}${tile(308, 192, 1)}${tile(188, 192, 3)}<rect x="68" y="192" width="104" height="104" rx="22" fill="#9cb87a"/><g transform="translate(120 244)">${marble(36, { dx: 0.6, dy: -0.3 })}</g>`));
const bars = [34, 62, 96, 58, 128, 84, 150, 104, 72, 118, 54, 80, 40];
writeFileSync(`${out}privacy-sound.svg`, card("desk", `${bars.map((h, i) => `<rect x="${64 + i * 28}" y="${308 - h}" width="16" height="${h}" rx="8" fill="${i > 4 && i < 8 ? "#f2785c" : "#387a77"}" opacity="${i > 4 && i < 8 ? 1 : 0.55}"/>`).join("")}<g transform="translate(240 88)">${marble(46, { dy: 0.9, shadow: false })}</g>`));
writeFileSync(`${out}privacy-tilt.svg`, card("night", `<g transform="translate(240 186) rotate(-24)"><rect x="-172" y="-94" width="344" height="188" rx="34" fill="#0d0f1a"/><rect x="-160" y="-82" width="320" height="164" rx="24" fill="${CHAPTERS.bath.board}"/><rect x="-166" y="-26" width="16" height="52" rx="8" fill="#0d0f1a"/><path d="M60 46H-96" stroke="#f2785c" stroke-opacity=".28" stroke-width="44" stroke-linecap="round"/><g transform="translate(-112 46)"><g transform="rotate(24)">${marble(32, { dx: -0.9, dy: 0.5, shadow: false })}</g></g><circle cx="112" cy="-32" r="28" fill="${CHAPTERS.bath.rim}"/><circle cx="112" cy="-32" r="22" fill="#3b342e"/></g>`));
writeFileSync(`${out}privacy-mail.svg`, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 300"><rect x="44" y="24" width="392" height="262" rx="26" fill="#cdb893"/><rect x="44" y="14" width="392" height="262" rx="26" fill="#fdf8ee"/><path d="M58 262L196 150M422 262L284 150" stroke="#e3d6bd" stroke-width="5" stroke-linecap="round"/><path d="M54 32Q60 22 74 20H406Q420 22 426 32L262 170Q240 187 218 170Z" fill="#f3e8d3" stroke="#e3d6bd" stroke-width="5" stroke-linejoin="round"/><g transform="translate(240 164)">${marble(44, { dy: 0.3 })}</g></svg>`);
writeFileSync(`${out}marble-shut.svg`, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-54 -54 108 112">${marble(48, { happy: true })}</svg>`);
