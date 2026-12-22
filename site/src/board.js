// Draws Roll Home boards as SVG, with the shapes and colours of the game
// (RollHome/Game/Chapters.swift, Pieces.swift, MarbleNode.swift).
// Rows: "_" outside the board, "." floor, "#" block, "o" marble, "H" hole.

export const CHAPTERS = {
	kitchen: { name: "Kitchen", mood: "Gentle", back: ["#f8f3ea", "#ede3d3"], board: "#eef2f1", side: "#c4d0d0", block: "#fffdf9", edge: "#d5cec2", rim: "#b2bcbf", mark: "#cad6d6", ink: "#3b342e" },
	garden: { name: "Garden", mood: "Easygoing", back: ["#f3f5e6", "#e1e9cb"], board: "#b5d18e", side: "#86a862", block: "#6c9c4c", edge: "#4d7a37", rim: "#9a7853", mark: "#93b56c", ink: "#3b342e" },
	desk: { name: "Desk", mood: "Curious", back: ["#e9d7bb", "#d8bf9a"], board: "#fbf8f0", side: "#d6cbb4", block: "#f2a7a1", edge: "#cf7f7a", rim: "#d3c8b5", mark: "#b3cbe6", ink: "#3b342e" },
	bath: { name: "Bath", mood: "Slippery", back: ["#f0f7f8", "#dceaed"], board: "#d9eef0", side: "#a8ccd1", block: "#f6dde8", edge: "#d9b6c8", rim: "#b7c5ca", mark: "#bcdce1", ink: "#3b342e" },
	night: { name: "Night Sky", mood: "Hard", back: ["#2b304b", "#181b2c"], board: "#343a5c", side: "#1f2338", block: "#7076a8", edge: "#4d5283", rim: "#7a80b9", mark: "#8a91c4", ink: "#edebf7" },
	trust: { name: "Trust Issues", mood: "Devious", back: ["#352048", "#1b112f"], board: "#483764", side: "#271938", block: "#ac92de", edge: "#7658a5", rim: "#f5b577", mark: "#745892", ink: "#edebf7" },
	backstage: { name: "Backstage", mood: "Merciless", back: ["#5c1d2e", "#270d17"], board: "#ead5b4", side: "#a87b4f", block: "#a6334a", edge: "#701d31", rim: "#e3ae45", mark: "#d3b78c", ink: "#edebf7" },
};

export const SKINS = {
	classic: { name: "Classic", needs: 0, light: "#ffa48a", body: "#f2785c", rim: "#d9603f" },
	golf: { name: "Golf Ball", needs: 4, light: "#ffffff", body: "#f4f1ea", rim: "#cfc8bc" },
	moon: { name: "Moon", needs: 8, light: "#f1eee6", body: "#cfcac0", rim: "#a29c91" },
	beach: { name: "Beach Ball", needs: 13, light: "#9ed8d3", body: "#4fb0a9", rim: "#2f7f7a" },
	bowling: { name: "Bowling Ball", needs: 19, light: "#6d7895", body: "#3b4560", rim: "#232a3d", dark: true },
	gold: { name: "Gold", needs: 27, light: "#fff0b0", body: "#e8be45", rim: "#b98a1e" },
};

const n = (x) => Math.round(x * 100) / 100;

/** The closed outlines around a set of cells, clockwise, in cell units. */
function outlines(has, rows, cols) {
	const next = new Map();
	const add = (a, b) => {
		const key = a.join();
		if (!next.has(key)) next.set(key, []);
		next.get(key).push(b);
	};
	for (let r = 0; r < rows; r++)
		for (let c = 0; c < cols; c++) {
			if (!has(r, c)) continue;
			if (!has(r - 1, c)) add([c, r], [c + 1, r]);
			if (!has(r, c + 1)) add([c + 1, r], [c + 1, r + 1]);
			if (!has(r + 1, c)) add([c + 1, r + 1], [c, r + 1]);
			if (!has(r, c - 1)) add([c, r + 1], [c, r]);
		}
	const loops = [];
	while (next.size) {
		const start = next.keys().next().value.split(",").map(Number);
		const loop = [];
		let at = start;
		let from = null;
		do {
			const options = next.get(at.join());
			// Where two cells touch at a corner, turn right and stay with the same cell.
			let i = 0;
			if (options.length > 1 && from) {
				const d = [at[0] - from[0], at[1] - from[1]];
				i = options.findIndex((o) => o[0] - at[0] === -d[1] && o[1] - at[1] === d[0]);
				if (i < 0) i = 0;
			}
			const [to] = options.splice(i, 1);
			if (!options.length) next.delete(at.join());
			loop.push(at);
			from = at;
			at = to;
		} while (at.join() !== start.join());
		// Keep the corners only.
		loops.push(
			loop.filter((p, i) => {
				const a = loop[(i + loop.length - 1) % loop.length];
				const b = loop[(i + 1) % loop.length];
				return !((a[0] === p[0] && p[0] === b[0]) || (a[1] === p[1] && p[1] === b[1]));
			}),
		);
	}
	return loops;
}

/** Rounded path round those outlines, grown by `grow` and scaled to `cell`. */
function shape(loops, cell, grow, radius) {
	return loops
		.map((loop) => {
			const dir = (a, b) => [Math.sign(b[0] - a[0]), Math.sign(b[1] - a[1])];
			const pts = loop.map((p, i) => {
				const d1 = dir(loop[(i + loop.length - 1) % loop.length], p);
				const d2 = dir(p, loop[(i + 1) % loop.length]);
				// Clockwise, so outward is to the left of travel.
				return [p[0] * cell + (d1[1] + d2[1]) * grow, p[1] * cell - (d1[0] + d2[0]) * grow];
			});
			const bits = pts.map((p, i) => {
				const a = pts[(i + pts.length - 1) % pts.length];
				const b = pts[(i + 1) % pts.length];
				const cut = (q) => {
					const len = Math.hypot(q[0] - p[0], q[1] - p[1]);
					const k = Math.min(radius, len / 2) / len;
					return [p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k];
				};
				const [s, e] = [cut(a), cut(b)];
				return `${i ? "L" : "M"}${n(s[0])} ${n(s[1])}Q${n(p[0])} ${n(p[1])} ${n(e[0])} ${n(e[1])}`;
			});
			return `${bits.join("")}Z`;
		})
		.join("");
}

const jitter = (r, c, k) => {
	const x = Math.sin(r * 127.1 + c * 311.7 + k * 74.7) * 43758.5453;
	return x - Math.floor(x);
};

const star = (x, y, r, fill) => {
	const pts = Array.from({ length: 10 }, (_, i) => {
		const a = -Math.PI / 2 + (i * Math.PI) / 5;
		const q = i % 2 ? r * 0.45 : r;
		return `${n(x + Math.cos(a) * q)},${n(y + Math.sin(a) * q)}`;
	});
	return `<polygon points="${pts.join(" ")}" fill="${fill}"/>`;
};

function floorMark(key, art, r, c, s) {
	const x = c * s;
	const y = r * s;
	const mid = [x + s / 2, y + s / 2];
	const dot = `<circle cx="${n(mid[0])}" cy="${n(mid[1])}" r="${n(s * 0.035)}" fill="${art.mark}"/>`;
	if (key === "kitchen" || key === "bath")
		return `<rect x="${n(x + s * 0.022)}" y="${n(y + s * 0.022)}" width="${n(s * 0.956)}" height="${n(s * 0.956)}" rx="${n(s * (key === "bath" ? 0.12 : 0.045))}" fill="none" stroke="${art.mark}" stroke-width="${n(s * 0.018)}"/>`;
	if (key === "garden") {
		if (jitter(r, c, 1) >= 0.4) return dot;
		const bx = mid[0] + (jitter(r, c, 2) - 0.5) * s * 0.3;
		const by = mid[1] + s * 0.08;
		return `<path d="${[-1, 0, 1].map((k) => `M${n(bx)} ${n(by)}L${n(bx + k * s * 0.07)} ${n(by - s * (k ? 0.12 : 0.17))}`).join("")}" stroke="${art.mark}" stroke-width="${n(s * 0.03)}" stroke-linecap="round"/>`;
	}
	if (key === "desk") return `<path d="M${n(x)} ${n(y + s - 1)}h${n(s)}" stroke="${art.mark}" stroke-width="${n(s * 0.018)}"/>${dot}`;
	if (key === "backstage") {
		const j = x + s * (0.2 + jitter(r, c, 3) * 0.6);
		const b = jitter(r, c, 4) < 0.5 ? y : y + s / 2;
		return `<path d="M${n(x)} ${n(y + s)}h${n(s)}M${n(x)} ${n(y + s / 2)}h${n(s)}M${n(j)} ${n(b)}v${n(s / 2)}" stroke="${art.mark}" stroke-width="${n(s * 0.018)}" fill="none"/>`;
	}
	return jitter(r, c, 1) < 0.35 ? star(mid[0], mid[1], s * 0.07, art.mark) : dot;
}

function blockDetail(key, r, c, s) {
	const at = (u, v) => [n((c + u) * s), n((r + v) * s)];
	if (key === "kitchen")
		return [0, 1, 2]
			.map((k) => {
				const [x, y] = at(0.32 + jitter(r, c, k + 5) * 0.36, 0.3 + jitter(r, c, k + 9) * 0.4);
				const d = n(s * 0.028);
				return `<path d="M${x} ${n(y - d)}l${d} ${d}l${-d} ${d}l${-d} ${-d}z" fill="#d9d3c8"/>`;
			})
			.join("");
	if (key === "night" || key === "trust")
		return [0, 1]
			.map((k) => {
				const [x, y] = at(0.3 + jitter(r, c, k + 5) * 0.4, 0.35 + jitter(r, c, k + 9) * 0.35);
				return `<circle cx="${x}" cy="${y}" r="${n(s * (0.05 + jitter(r, c, k + 13) * 0.05))}" fill="#000" opacity=".16"/>`;
			})
			.join("");
	if (key === "backstage")
		return [0.3, 0.5, 0.7].map((u) => `<path d="M${at(u, 0.3).join(" ")}V${n((r + 0.76) * s)}" stroke="#701d31" stroke-width="${n(s * 0.045)}" stroke-linecap="round"/>`).join("");
	if (key === "desk") return `<path d="M${at(0.05, 0.5).join(" ")}h${n(s * 0.9)}" stroke="#8fb2dd" stroke-width="${n(s * 0.2)}"/>`;
	if (key === "garden")
		return [0, 1, 2]
			.map((k) => {
				const [x, y] = at(0.28 + jitter(r, c, k + 5) * 0.44, 0.3 + jitter(r, c, k + 9) * 0.4);
				return `<circle cx="${x}" cy="${y}" r="${n(s * 0.05)}" fill="#84b362"/>`;
			})
			.join("");
	return "";
}

let ids = 0;

/** A marble of radius r centred on 0,0, looking toward dx, dy (-1 to 1). */
export function marble(r, { skin = "classic", dx = 0, dy = 0, happy = false, shadow = true } = {}) {
	const s = SKINS[skin];
	const id = `m${++ids}`;
	const p = (x) => n(x * r);
	const surface = {
		classic: `<path d="M${p(-1)} ${p(-0.62)}C${p(-0.3)} ${p(-1)} ${p(-0.1)} ${p(0.1)} ${p(0.35)} ${p(0.42)}S${p(0.85)} ${p(0.4)} ${p(1.05)} ${p(0)}" fill="none" stroke="#ffe8af" stroke-opacity=".48" stroke-width="${p(0.26)}"/><circle cx="${p(-0.84)}" cy="${p(0.02)}" r="${p(0.2)}" fill="#fff" opacity=".3"/><circle cx="${p(0.3)}" cy="${p(-0.76)}" r="${p(0.13)}" fill="${s.rim}" opacity=".6"/><circle cx="${p(0.06)}" cy="${p(0.7)}" r="${p(0.1)}" fill="#fff" opacity=".46"/>`,
		golf: Array.from({ length: 49 }, (_, i) => [((i % 7) - 3) * 0.31 + (Math.floor(i / 7) % 2 ? 0.155 : 0), (Math.floor(i / 7) - 3) * 0.29])
			.filter(([x, y]) => Math.hypot(x, y) < 0.94 && !(Math.abs(y + 0.08) < 0.24 && Math.abs(x) < 0.5))
			.map(([x, y]) => `<circle cx="${p(x)}" cy="${p(y)}" r="${p(0.065)}" fill="#cfc7b8"/>`)
			.join(""),
		moon: [[-0.55, 0.42, 0.2], [0.62, -0.5, 0.15], [0.42, 0.55, 0.17], [-0.05, -0.68, 0.1]].map(([x, y, q]) => `<circle cx="${p(x)}" cy="${p(y)}" r="${p(q)}" fill="#9f978b"/>`).join(""),
		beach: `<path d="M${p(-1)} ${p(-0.55)}Q${p(0.3)} ${p(-0.2)} ${p(0.75)} ${p(1)}" fill="none" stroke="#fff4e2" stroke-width="${p(0.5)}"/>`,
		bowling: [[0.42, -0.62], [0.68, -0.4], [0.36, -0.36]].map(([x, y]) => `<circle cx="${p(x)}" cy="${p(y)}" r="${p(0.09)}" fill="#161b28"/>`).join(""),
		gold: `<circle cx="${p(0.6)}" cy="${p(0.45)}" r="${p(0.06)}" fill="#fff" opacity=".8"/><circle cx="${p(-0.5)}" cy="${p(0.66)}" r="${p(0.04)}" fill="#fff" opacity=".7"/>`,
	}[skin];
	const eyes = [-0.3, 0.3]
		.map((x) => {
			const [ex, ey] = [x + dx * 0.16, -0.08 + dy * 0.16];
			if (happy) return `<path d="M${p(ex - 0.17)} ${p(ey + 0.05)}Q${p(ex)} ${p(ey - 0.2)} ${p(ex + 0.17)} ${p(ey + 0.05)}" fill="none" stroke="${s.dark ? "#fff" : "#3b342e"}" stroke-width="${p(0.09)}" stroke-linecap="round"/>`;
			return `${s.dark ? `<ellipse cx="${p(ex)}" cy="${p(ey)}" rx="${p(0.2)}" ry="${p(0.25)}" fill="#fff"/>` : ""}<ellipse cx="${p(ex)}" cy="${p(ey)}" rx="${p(0.125)}" ry="${p(0.185)}" fill="#3b342e"/><circle cx="${p(ex + 0.04)}" cy="${p(ey - 0.07)}" r="${p(0.065)}" fill="#fff"/>`;
		})
		.join("");
	return `${shadow ? `<ellipse class="ball-shadow" cx="${p(0.14)}" cy="${p(0.72)}" rx="${p(0.95)}" ry="${p(0.45)}" fill="#000" opacity=".13"/>` : ""}<g class="ball-body"><defs><radialGradient id="${id}" cx=".5" cy=".5" r=".51" fx=".35" fy=".31"><stop offset="0" stop-color="${s.light}"/><stop offset=".55" stop-color="${s.body}"/><stop offset="1" stop-color="${s.rim}"/></radialGradient><clipPath id="${id}c"><circle r="${p(1)}"/></clipPath></defs><circle r="${p(1)}" fill="url(#${id})"/><g class="ball-skin" clip-path="url(#${id}c)">${surface}</g><ellipse cx="${p(-0.38)}" cy="${p(-0.52)}" rx="${p(0.25)}" ry="${p(0.16)}" fill="#fff" opacity=".6" transform="rotate(-28 ${p(-0.38)} ${p(-0.52)})"/><g class="ball-eyes">${eyes}</g></g>`;
}

/** Everything but the marble, as an SVG group in cell units of `s`. */
export function boardArt(rows, key, s) {
	const art = CHAPTERS[key];
	const h = rows.length;
	const w = rows[0].length;
	const cell = (r, c) => rows[r]?.[c] ?? "_";
	const inside = (r, c) => cell(r, c) !== "_";
	const solid = (r, c) => cell(r, c) === "#";
	const tray = shape(outlines(inside, h, w), s, s * 0.17, s * 0.3);
	const blocks = shape(outlines(solid, h, w), s, -s * 0.045, s * 0.2);
	let marks = "";
	let detail = "";
	let hole = "";
	for (let r = 0; r < h; r++)
		for (let c = 0; c < w; c++) {
			const ch = cell(r, c);
			if (ch === "." || ch === "o") marks += floorMark(key, art, r, c, s);
			if (ch === "#") detail += blockDetail(key, r, c, s);
			if (ch === "H") {
				const [x, y] = [n((c + 0.5) * s), n((r + 0.5) * s)];
				hole = `<g class="hole"><circle cx="${x}" cy="${y}" r="${n(s * 0.45)}" fill="${art.rim}"/><circle cx="${x}" cy="${y}" r="${n(s * 0.355)}" fill="#3b342e"/><circle cx="${x}" cy="${n(y + s * 0.05)}" r="${n(s * 0.27)}" fill="#29231f"/>${key === "kitchen" ? `<path d="M${n(x - s * 0.24)} ${n(y - s * 0.12)}h${n(s * 0.48)}M${n(x - s * 0.24)} ${y}h${n(s * 0.48)}M${n(x - s * 0.24)} ${n(y + s * 0.12)}h${n(s * 0.48)}" stroke="${art.rim}" stroke-width="${n(s * 0.022)}" stroke-linecap="round"/>` : ""}</g>`;
			}
		}
	return `<g fill-rule="evenodd"><path d="${tray}" fill="${art.side}" transform="translate(0 ${n(s * 0.085)})"/><path d="${tray}" fill="${art.board}"/></g>${marks}<path d="${blocks}" fill="${art.edge}" transform="translate(0 ${n(s * 0.06)})"/><path d="${blocks}" fill="${art.block}" stroke="${art.edge}" stroke-width="${n(s * 0.012)}"/>${detail}${hole}`;
}

/** A finished picture of a board, marble included. */
export function boardSvg(rows, key, s = 60, options = {}) {
	const h = rows.length;
	const w = rows[0].length;
	const r = rows.findIndex((row) => row.includes("o"));
	const c = rows[r].indexOf("o");
	const pad = s * 0.24;
	return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${n(-pad)} ${n(-pad)} ${n(w * s + pad * 2)} ${n(h * s + pad * 2.2)}">${boardArt(rows, key, s)}<g transform="translate(${n((c + 0.5) * s)} ${n((r + 0.5) * s)})">${marble(s * 0.34, options)}</g></svg>`;
}
