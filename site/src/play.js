// Three levels from the game, with its rules: the marble rolls until a block
// or the edge stops it, and drops in if it crosses the hole.
import { boardArt, marble } from "./board.js";

const LEVELS = [
	{ par: 1, rows: ["...._", ".#...", "_....", ".....", "_.H.#", "_..__", "_.o__"], note: "Swipe up.", won: "That’s the whole game. Try level 3." },
	{ par: 3, rows: ["...._", ".H...", ".....", "#..#.", "__.#.", "__#..", "__.o."], note: "The walls are your brakes.", won: "Good. Now level 4." },
	{ par: 3, flip: true, rows: ["_.#...", "..#H..", "_.#...", "..._.#", ".#....", "..#.._", "...#o_"], note: "Same rules. Honest.", won: "Up was down. In the game, there is another way to fix that." },
];
const STEP = { up: [-1, 0], down: [1, 0], left: [0, -1], right: [0, 1] };
const FLIP = { up: "down", down: "up", left: "left", right: "right" };
const S = 60;
const still = matchMedia("(prefers-reduced-motion: reduce)");

const host = document.querySelector("[data-board]");
const status = document.querySelector("[data-status]");
const note = document.querySelector("[data-note]");
const tabs = [...document.querySelectorAll("[data-level]")];

let level = LEVELS[0];
let at = [0, 0];
let moves = 0;
let busy = false;
let done = false;
let run = 0;
let ball;

const cell = (r, c) => level.rows[r]?.[c] ?? "_";
const place = ([r, c]) => `translate(${(c + 0.5) * S}px, ${(r + 0.5) * S}px)`;

function face(options) {
	ball.innerHTML = marble(S * 0.34, options);
}

function load(index) {
	run++;
	level = LEVELS[index];
	const r = level.rows.findIndex((row) => row.includes("o"));
	at = [r, level.rows[r].indexOf("o")];
	moves = 0;
	busy = done = false;
	const [w, h] = [level.rows[0].length * S, level.rows.length * S];
	host.innerHTML = `<svg viewBox="-14 -14 ${w + 28} ${h + 32}" aria-hidden="true">${boardArt(level.rows, "kitchen", S)}<g data-ball></g></svg>`;
	ball = host.querySelector("[data-ball]");
	ball.style.transform = place(at);
	face({});
	for (const [i, tab] of tabs.entries()) tab.setAttribute("aria-pressed", String(i === index));
	status.textContent = `Moves 0 of ${level.par}`;
	note.textContent = level.note;
}

async function roll(swipe) {
	if (busy || done) return;
	const [dr, dc] = STEP[level.flip ? FLIP[swipe] : swipe];
	const from = at;
	let [r, c] = at;
	let home = false;
	while (!"_#".includes(cell(r + dr, c + dc))) {
		r += dr;
		c += dc;
		if (cell(r, c) === "H") {
			home = true;
			break;
		}
	}
	const mine = run;
	busy = true;
	const cells = Math.abs(r - from[0]) + Math.abs(c - from[1]);
	if (!cells) {
		// Nothing to roll into: lean on the wall and come back.
		if (!still.matches) await ball.animate([{ transform: place(from) }, { transform: place([from[0] + dr * 0.1, from[1] + dc * 0.1]) }, { transform: place(from) }], 140).finished;
		if (mine === run) busy = false;
		return;
	}
	at = [r, c];
	moves++;
	face({ dx: dc, dy: dr });
	const skin = ball.querySelector(".ball-skin");
	ball.style.transform = place(at);
	if (!still.matches) {
		const time = 110 + cells * 48;
		skin.animate([{ transform: "rotate(0)" }, { transform: `rotate(${(dc || dr) * cells * 120}deg)` }], { duration: time, easing: "ease-out" });
		await ball.animate([{ transform: place(from) }, { transform: place(at) }], { duration: time, easing: "cubic-bezier(.3,.1,.4,1)" }).finished;
	}
	if (mine !== run) return;
	status.textContent = `Moves ${moves} of ${level.par}`;
	if (home) {
		done = true;
		face({ happy: true, shadow: false });
		if (!still.matches) await ball.animate([{ transform: place(at) }, { transform: `${place(at)} scale(1.12)`, offset: 0.35 }, { transform: `${place(at)} scale(.62)` }], { duration: 420, easing: "ease-in" }).finished;
		if (mine !== run) return;
		ball.style.transform = `${place(at)} scale(.62)`;
		status.textContent = moves === 1 ? "Home in 1 move" : `Home in ${moves} moves`;
		note.textContent = level.won;
	} else {
		face({});
	}
	busy = false;
}

host.addEventListener("keydown", (event) => {
	const way = { ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right" }[event.key];
	if (!way || event.metaKey || event.ctrlKey || event.altKey) return;
	event.preventDefault();
	roll(way);
});

let press;
host.addEventListener("pointerdown", (event) => {
	press = [event.clientX, event.clientY];
	host.setPointerCapture(event.pointerId);
});
host.addEventListener("pointermove", (event) => {
	if (!press) return;
	const [x, y] = [event.clientX - press[0], event.clientY - press[1]];
	if (Math.max(Math.abs(x), Math.abs(y)) < 24) return;
	press = null;
	roll(Math.abs(x) > Math.abs(y) ? (x > 0 ? "right" : "left") : y > 0 ? "down" : "up");
});
for (const type of ["pointerup", "pointercancel"]) host.addEventListener(type, () => (press = null));

for (const [i, tab] of tabs.entries())
	tab.addEventListener("click", () => {
		load(i);
		// Ready for the arrow keys at once.
		host.focus({ preventScroll: true });
	});
document.querySelector("[data-reset]").addEventListener("click", () => {
	load(LEVELS.indexOf(level));
	host.focus({ preventScroll: true });
});

load(0);

// The trailer: one big button first, then the browser's own controls.
const film = document.querySelector("[data-film]");
const play = document.querySelector("[data-film-play]");
play.addEventListener("click", () => {
	play.hidden = true;
	film.controls = true;
	film.play();
	film.focus();
});
film.addEventListener("ended", () => {
	film.controls = false;
	film.load();
	play.hidden = false;
});

// The marble in "Trust the marble" watches the pointer, or the last touch.
const eyes = document.querySelector("[data-eyes]");
if (eyes && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
  const look = (event) => {
    const box = eyes.ownerSVGElement.getBoundingClientRect();
    if (box.bottom < 0 || box.top > innerHeight) return;
    const x = event.clientX - (box.left + box.width / 2);
    const y = event.clientY - (box.top + box.height / 2);
    const far = Math.hypot(x, y) || 1;
    const reach = Math.min(1, far / (box.width / 2));
    eyes.style.transform = `translate(${((x / far) * reach * 9).toFixed(2)}px, ${((y / far) * reach * 8).toFixed(2)}px)`;
  };
  addEventListener("pointermove", look, { passive: true });
  addEventListener("pointerdown", look, { passive: true });
}
