// Draws the poster set from the game's own levels and colours.
//   node tools/make-posters.mjs        (needs Google Chrome and ImageMagick)
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { CHAPTERS, boardArt, marble } from "../src/board.js";

const here = new URL("./", import.meta.url).pathname;
const out = `${here}../public/posters/`;
const levels = JSON.parse(readFileSync(`${here}../../RollHome/Resources/levels.json`, "utf8")).levels;
const logo = `data:image/webp;base64,${readFileSync(`${here}../public/img/title.webp`).toString("base64")}`;
const clean = (number) => levels[number - 1].rows.map((r) => r.replace(/[^_.#oH]/g, "."));
const at = (s, r, c) => [(c + 0.5) * s, (r + 0.5) * s];
const put = (s, r, c, art) => `<g transform="translate(${at(s, r, c).join(" ")})">${art}</g>`;
const without = (rows, ch) => rows.map((r) => r.replaceAll(ch, "."));

/** Where the marble has just been: a soft tapering trail. */
const trail = (s, [r1, c1], [r2, c2], colour = "#f2785c") => {
	const [x1, y1] = at(s, r1, c1);
	const [x2, y2] = at(s, r2, c2);
	return `<defs><linearGradient id="t" gradientUnits="userSpaceOnUse" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${colour}" stop-opacity="0"/><stop offset="1" stop-color="${colour}" stop-opacity=".5"/></linearGradient></defs><path d="M${x1} ${y1}L${x2} ${y2 + 0.01}" stroke="url(#t)" stroke-width="${s * 0.62}" stroke-linecap="round"/>`;
};

/** A finger swiping: the dot and the way it went. */
const swipe = (s, [r1, c1], [r2, c2]) => {
	const [x1, y1] = at(s, r1, c1);
	const [x2, y2] = at(s, r2, c2);
	return `<defs><linearGradient id="f" gradientUnits="userSpaceOnUse" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="#3b342e" stop-opacity="0"/><stop offset="1" stop-color="#3b342e" stop-opacity=".34"/></linearGradient></defs><path d="M${x1} ${y1}L${x2 + 0.01} ${y2}" stroke="url(#f)" stroke-width="${s * 0.5}" stroke-linecap="round"/><circle cx="${x2}" cy="${y2}" r="${s * 0.33}" fill="#3b342e" fill-opacity=".62" stroke="#fff" stroke-width="${s * 0.05}"/>`;
};

const art = {
	flip(s) {
		const rows = clean(4);
		return [rows, boardArt(rows, "kitchen", s) + trail(s, [0, 4], [6, 4]) + put(s, 6, 4, marble(s * 0.36, { dx: -0.9, dy: -0.9 })) + swipe(s, [5.7, 0], [3.7, 0])];
	},
	wrap(s) {
		const rows = clean(12);
		const w = rows[0].length * s;
		const y = 4.5 * s;
		const half = (x) => `<g transform="translate(${x} ${y})">${marble(s * 0.4, { dx: 1 })}</g>`;
		const e = s * 0.17;
		return [rows, `<defs><clipPath id="c"><rect x="${-e}" y="0" width="${w + 2 * e}" height="${rows.length * s}"/></clipPath></defs>${boardArt(without(rows, "o"), "garden", s)}<g clip-path="url(#c)">${trail(s, [4, 3.2], [4, 5.6])}${half(-e)}${half(w + e)}</g>`];
	},
	runaway(s) {
		const rows = clean(19);
		const moved = without(rows, "H").map((r, i) => (i === 0 ? `H${r.slice(1)}` : r));
		const [x1, y1] = at(s, 4, 2);
		const [x2, y2] = at(s, 0, 0);
		const ring = `<circle cx="${x1}" cy="${y1}" r="${s * 0.4}" fill="none" stroke="#8b7f70" stroke-width="${s * 0.045}" stroke-dasharray="${s * 0.12} ${s * 0.1}" stroke-linecap="round"/>`;
		const hop = `<path d="M${x1 + s * 0.1} ${y1 - s * 0.5}C${x1 + s * 0.9} ${y1 - s * 2.6} ${x2 + s * 1.9} ${y2 - s * 0.1} ${x2 + s * 0.62} ${y2}" fill="none" stroke="#8b7f70" stroke-width="${s * 0.06}" stroke-dasharray="0.1 ${s * 0.17}" stroke-linecap="round"/>`;
		return [rows, boardArt(without(moved, "o"), "desk", s) + trail(s, [5, 0], [5, 1]) + ring + hop + put(s, 5, 1, marble(s * 0.36, { dx: -0.5, dy: -1 }))];
	},
	shadow(s) {
		const rows = clean(29);
		const floor = without(without(rows, "#"), "o");
		let shade = "";
		const lifted = rows.map((r) => r.replace(/[^#]/g, "_"));
		rows.forEach((row, r) => [...row].forEach((ch, c) => { if (ch === "#") shade += `<rect x="${(c + 0.05) * s}" y="${(r + 0.05) * s}" width="${s * 0.9}" height="${s * 0.9}" rx="${s * 0.2}" fill="#23474e" opacity=".42"/>`; }));
		const only = boardArt(lifted, "bath", s).replace(/^<g fill-rule="evenodd">.*?<\/g>/, "");
		return [rows, `${boardArt(floor, "bath", s)}${shade}${trail(s, [8, 5], [5, 5])}<g transform="translate(${-s} ${-s})">${only}</g>${put(s, 5, 5, marble(s * 0.36, { dx: -0.2, dy: -1 }))}`];
	},
	dark(s) {
		const rows = clean(38);
		const r = 6;
		const c = 3;
		const [x, y] = at(s, r, c);
		const [hr, hc] = [rows.findIndex((q) => q.includes("H")), rows.find((q) => q.includes("H")).indexOf("H")];
		const [hx, hy] = at(s, hr, hc);
		return [rows, `<defs><radialGradient id="g" gradientUnits="userSpaceOnUse" cx="${x}" cy="${y}" r="${s * 2.5}"><stop offset="0" stop-color="#fff"/><stop offset=".45" stop-color="#fff" stop-opacity=".85"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient><mask id="k"><circle cx="${x}" cy="${y}" r="${s * 2.5}" fill="url(#g)"/></mask></defs><g mask="url(#k)">${boardArt(without(without(rows, "o"), "H"), "night", s)}</g><circle cx="${hx}" cy="${hy}" r="${s * 0.42}" fill="#0a0a10" stroke="#e3ae45" stroke-width="${s * 0.06}"/>${put(s, r, c, marble(s * 0.36, { dx: hc > c ? 0.9 : -0.9, dy: -0.8 }))}`];
	},
};

const laws = [
	{ id: "1-up-is-down", key: "kitchen", place: "厨房", level: 4, art: "flip", s: 112, zh: '上就是<span style="display:inline-block;transform:scaleY(-1);transform-origin:50% 56%">上</span>', en: "Up is down." },
	{ id: "2-right-is-left", key: "garden", place: "花园", level: 12, art: "wrap", s: 112, zh: "右边连着左边", en: "The right edge leads to the left." },
	{ id: "3-the-hole-runs", key: "desk", place: "书桌", level: 19, art: "runaway", s: 100, zh: "洞会逃跑", en: "The hole runs away." },
	{ id: "4-shadows-are-walls", key: "bath", place: "浴室", level: 29, art: "shadow", s: 90, zh: "影子才是墙", en: "The shadows are the real walls." },
	{ id: "5-lights-out", key: "night", place: "夜空", level: 38, art: "dark", s: 90, zh: "灯不见了", en: "Someone took the lights." },
];

const W = 1080;
const H = 1440;
const css = `*{margin:0;box-sizing:border-box}body{width:${W}px;height:${H}px;overflow:hidden;font-family:"Yuanti SC","PingFang SC","Hiragino Sans GB",sans-serif;position:relative}
.top{position:absolute;left:72px;right:72px;top:64px;display:flex;justify-content:space-between;font-size:30px;font-weight:600;opacity:.72}
h1{position:absolute;left:66px;top:118px;font-size:156px;line-height:1.14;font-weight:700;white-space:nowrap;letter-spacing:-.01em}
.en{position:absolute;left:72px;top:320px;font:600 42px/1.2 "Avenir Next","Helvetica Neue",sans-serif;opacity:.78}
.foot{position:absolute;left:72px;right:72px;bottom:58px;display:flex;justify-content:space-between;align-items:center;font:600 30px "Avenir Next","Helvetica Neue",sans-serif}
.foot img{height:62px}svg{position:absolute;overflow:visible}`;
const foot = `<div class="foot"><img src="${logo}"><span>rollhome.goodbran.com</span></div>`;

const page = (k, back, body) => `<!doctype html><meta charset="utf-8"><style>${css}</style><body style="background:linear-gradient(${back});color:${k.ink}">${body}${foot}</body>`;

const pages = laws.map((law) => {
	const k = CHAPTERS[law.key];
	const [rows, svg] = art[law.art](law.s);
	const w = rows[0].length * law.s;
	const h = rows.length * law.s;
	const top = 418 + (1296 - 418 - h) / 2;
	const back = law.art === "dark" ? "#15151f,#08080d" : k.back.join(",");
	return [law.id, page(k, back, `<div class="top"><span>${law.place} · 第 ${law.level} 关</span><span>法则重写</span></div><h1>${law.zh}</h1><p class="en">${law.en}</p><svg style="left:${(W - w) / 2}px;top:${top}px" width="${w}" height="${h}">${svg}</svg>`)];
});

const v = CHAPTERS.trust;
pages.unshift(["0-what-if", page(v, "#4a2c66,#1b112f", `<div class="top"><span>iPhone 弹珠解谜</span><span>法则重写</span></div><h1 style="font-size:148px;top:130px">如果物理定律<br>会撒谎？</h1><p class="en" style="top:496px">63 levels. The rules keep changing.</p><svg style="left:0;top:0" width="${W}" height="${H}"><g transform="translate(650 930)">${marble(345, { dx: -0.95, dy: -0.95 })}</g></svg>`)]);

const only = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), "posters-"));
for (const [id, html] of pages) {
	if (only.length && !only.some((o) => id.startsWith(o))) continue;
	writeFileSync(join(tmp, `${id}.html`), html);
	execFileSync("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", ["--headless=new", `--user-data-dir=${join(tmp, "p")}`, "--hide-scrollbars", "--force-device-scale-factor=1.5", `--window-size=${W},${H}`, `--screenshot=${join(tmp, `${id}.png`)}`, `file://${join(tmp, `${id}.html`)}`], { stdio: "ignore", timeout: 30000 });
	execFileSync("magick", [join(tmp, `${id}.png`), "-quality", "90", "-strip", `${out}${id}.jpg`]);
}
rmSync(tmp, { recursive: true, force: true });
