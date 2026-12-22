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
