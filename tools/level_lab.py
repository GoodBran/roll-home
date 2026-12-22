#!/usr/bin/env python3
"""Roll Home's level rules in Python: a solver to check levels and a generator to make them.

    python3 tools/level_lab.py check                # solve and rate every level, and check they get harder
    python3 tools/level_lab.py gen TWIST W H PAR [--seed N] [--count K]

The board rules match Levels.swift. Paths show movement on the board, before mapping
to finger gestures. Swift checks the control rules and phone interaction stages.

Board characters:
    .  floor            #  block            o  marble start      H  hole (the first hole spot)
    g  ghost block: drawn like a block, but the marble rolls straight through it
    x  invisible wall: drawn as floor, but the marble stops against it
    2 3 4 ...  where a runaway hole hops next, in order
    O  the second marble on twins levels (starts awake; the sleeping `o` moves first)
    p  pillow: soft block that bounces the marble back the way it came, once per move
    < > ^ v  floor arrows. They lie: the marble is pushed the opposite way.
    h  a hole painted on the sticker (peel levels): just floor
    _  not part of the board: shaped boards leave cells out, and the marble stops at their edge

Rules by twist:
    step     one cell per swipe
    wrap     off one edge and in at the other; no move if the line has no blocker
    runaway  the hole hops to its next spot after each move and may land on the marble
    twins    the sleeping marble moves; after each move the two swap who is asleep
    dice     a die tumbles one cell per swipe and drops in only with six on top
    fold     a pinch folds the half without the marble onto the other half (once, free)
    peel     the real hole is under a sticker; peeling (free) uncovers it
Everything else slides until the next cell is a block, a wall or the edge. The shadow,
whoshome and bigscreen twists only change how the board is drawn.

Difficulty: a level's rating adds up
    decisions   changes of direction on the shortest way home
    search      half of log2(positions within reach of a shorter route), how much there is to explore
    risk        twice the share of positions with no way home
    insight     how hard the trick is to work out (INSIGHT, judged by hand)
`check` fails if a level is rated below the one before it.
"""
import collections
import json
import math
import os
import random
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LEVELS = os.path.join(ROOT, "RollHome", "Resources", "levels.json")
DIRS = {"R": (1, 0), "L": (-1, 0), "U": (0, -1), "D": (0, 1)}
OPP = {"R": "L", "L": "R", "U": "D", "D": "U"}
ARROWS = {">": "R", "<": "L", "^": "U", "v": "D"}
# Twists whose levels are moved by phone sensors or free physics, not grid swipes.
FREE = {"tilt", "breeze"}

State = collections.namedtuple("State", "marble twin hole die fold peeled")


def roll(die, d):
    """A die as (top, north, east), tipped over one edge."""
    top, north, east = die
    if d == "U":
        return (7 - north, top, east)
    if d == "D":
        return (north, 7 - top, east)
    if d == "R":
        return (7 - east, north, top)
    return (east, north, 7 - top)


class Board:
    def __init__(self, rows, twist="none", honest_arrows=False):
        self.rows, self.twist, self.honest = rows, twist, honest_arrows
        self.W, self.H = len(rows[0]), len(rows)
        self.solid, self.ghost, self.pillow, self.arrows = set(), set(), set(), {}
        self.void = set()
        self.twin, self.decoy, self.trap = None, None, None
        holes = {}
        for r, line in enumerate(rows):
            for c, ch in enumerate(line):
                p = (c, r)
                if ch in "#x":
                    self.solid.add(p)
                elif ch == "_":
                    self.void.add(p)
                elif ch == "g":
                    self.ghost.add(p)
                elif ch == "p":
                    self.pillow.add(p)
                elif ch in ARROWS:
                    self.arrows[p] = ARROWS[ch]
                elif ch == "o":
                    self.start = p
                elif ch == "X":
                    self.trap = p
                elif ch == "O":
                    self.twin = p
                elif ch == "h":
                    self.decoy = p
                elif ch == "H":
                    holes[1] = p
                elif ch.isdigit():
                    holes[int(ch)] = p
        self.holes = [holes[k] for k in sorted(holes)]

    def initial(self):
        return State(self.start, self.twin if self.twist in ("twins", "jealous") else None, 0,
                     (1, 2, 3) if self.twist == "dice" else None, 0, False)

    def mirror(self, p):
        return (p[0], self.H - 1 - p[1])

    def bounds(self, p, st):
        if not (0 <= p[0] < self.W and 0 <= p[1] < self.H) or p in self.void:
            return False
        if st.fold == 1:
            return p[1] >= self.H // 2
        if st.fold == 2:
            return p[1] < self.H // 2
        return True

    def has(self, cells, p, st):
        return p in cells or (st.fold != 0 and self.mirror(p) in cells)

    def hole(self, st):
        if self.twist == "peel" and not st.peeled:
            return None
        h = self.holes[st.hole]
        if st.fold and not self.bounds(h, st):
            h = self.mirror(h)
        return h

    def move(self, st, d):
        """One swipe: (new state, home) or None if the marble can't move."""
        cur, die, hole = st.marble, st.die, self.hole(st)
        if self.twist == "jealous" and st.twin is not None:
            copy = st.twin
            dc, dr = DIRS[d]
            while True:
                nxt = (copy[0] + dc, copy[1] + dr)
                if nxt in self.solid or not self.bounds(nxt, st):
                    break
                if nxt == self.trap:
                    copy = None
                    break
                copy = nxt
            st = st._replace(twin=copy)
            if copy is not None:
                hole = None
        moved, bounced, seen = False, False, set()
        while (cur, d) not in seen:
            seen.add((cur, d))
            dc, dr = DIRS[d]
            n = (cur[0] + dc, cur[1] + dr)
            if self.twist == "wrap":
                n = (n[0] % self.W, n[1] % self.H)
                if n == st.marble:
                    return None
            elif not self.bounds(n, st):
                break
            if self.has(self.pillow, n, st):
                if bounced:
                    break
                bounced, d = True, OPP[d]
                continue
            if self.has(self.solid, n, st) or (self.twist == "twins" and n == st.twin):
                break
            cur, moved = n, True
            if die:
                die = roll(die, d)
            if cur == hole and (die is None or die[0] == 6):
                return st._replace(marble=cur, die=die), True
            if cur in self.arrows and not st.fold:
                shown = self.arrows[cur]
                d = shown if self.honest else OPP[shown]
            if self.twist in ("step", "dice"):
                break
        if not moved:
            return None
        idx, home = st.hole, False
        if self.twist == "runaway" and len(self.holes) > 1:
            idx = (idx + 1) % len(self.holes)
            home = self.holes[idx] == cur
        if self.twist == "twins":
            return st._replace(marble=st.twin, twin=cur, hole=idx, die=die), False
        return st._replace(marble=cur, hole=idx, die=die), home

    def fold(self, st):
        if self.twist != "fold" or st.fold:
            return None
        side = 1 if st.marble[1] >= self.H // 2 else 2
        m = self.mirror(st.marble)
        if m in self.solid or m in self.pillow:
            return None  # a block on the flap would land on the marble
        ns = st._replace(fold=side)
        return ns, self.hole(ns) == st.marble

    def peel(self, st):
        if self.twist != "peel" or st.peeled:
            return None
        ns = st._replace(peeled=True)
        return ns, self.hole(ns) == st.marble

    def actions(self, st):
        for d in "RLUD":
            out = self.move(st, d)
            if out:
                yield d, 1, out
        for name, act in (("F", self.fold), ("P", self.peel)):
            out = act(st)
            if out:
                yield name, 0, out

    def solve(self, allow=None):
        """Fewest swipes home (folding and peeling are free). Returns the action string."""
        start = self.initial()
        best = {start: 0}
        back = {start: None}
        dq = collections.deque([(0, start)])
        found = None  # (cost, path) of the cheapest way home so far
        while dq:
            cost, st = dq.popleft()
            if found and cost >= found[0]:
                break
            if cost > best.get(st, 1e9):
                continue
            for name, w, (ns, home) in self.actions(st):
                if allow is not None and name not in allow:
                    continue
                nc = cost + w
                if home:
                    if found is None or nc < found[0]:
                        path = [name]
                        s = st
                        while back[s]:
                            s, a = back[s]
                            path.append(a)
                        found = (nc, "".join(reversed(path)))
                    continue
                if nc < best.get(ns, 1e9):
                    best[ns] = nc
                    back[ns] = (st, name)
                    (dq.appendleft if w == 0 else dq.append)((nc, ns))
        return found[1] if found else None


# How hard each idea is to work out, from 0 (nothing hidden) up. The solver measures the boards;
# these are judgements. A pairing costs both parts.
INSIGHT = {
    "none": 0, "flip": 1, "mirror": 1, "step": 0.5, "reverse": 1.5, "sleepy": 2,
    "pillow": 1.5, "arrows": 2, "wrap": 2, "turn": 2, "bigscreen": 2, "twins": 2, "peel": 2.5,
    "runaway": 2.5, "lag": 2.5, "whoshome": 1, "dice": 2, "liar": 2.5, "spin": 3, "shy": 3, "snap": 3.5, "fold": 3.5,
    "shadow": 3, "upside": 3, "patient": 3.5, "away": 3.5, "charge": 3.5, "meta": 3.5, "dark": 4.5, "facedown": 3.5,
}
CONTROL_INSIGHT = {
    "swipe": 0, "sling": 2, "alternate": 2.5, "boomerang": 3, "handoff": 3, "anchor": 1.5,
    "pin": 2, "tap": 2, "cross": 2.5, "counterturn": 2, "chase": 2,
}
TRICK_INSIGHT = {
    "missing": 1, "erase": 3.5, "tutorial": 3.5, "quake": 4, "gravity": 6.5, "jealous": 4.5, "escape": 4.5, "lock": 5,
    "loading": 4, "victory": 4.5, "bridge": 5, "shrink": 5.5, "eclipse": 6, "rewind": 6,
}
# No grid route to measure: steered by sensors or by hand, or (deja) a copy of the board before.
RATED_BY_HAND = {"tilt": 6.5, "breeze": 11.5, "stage": 17.7, "deja": 19.1, "sticker": 19.5}


def decisions(path):
    """Changes of direction: several steps the same way are one thought."""
    keys = [a for a in path if a in "RLUD"]
    return sum(1 for i, a in enumerate(keys) if i == 0 or keys[i - 1] != a)


def explore(board, limit=60000):
    """Every position the player can reach, with its distance from the start, and which can still get home."""
    start = board.initial()
    depth, order, back, good = {start: 0}, collections.deque([start]), collections.defaultdict(list), set()
    while order and len(depth) < limit:
        st = order.popleft()
        for _, w, (ns, home) in board.actions(st):
            if home:
                good.add(st)
                continue
            back[ns].append(st)
            if ns not in depth:
                depth[ns] = depth[st] + w
                (order.appendleft if w == 0 else order.append)(ns)
    todo = list(good)
    while todo:
        for before in back[todo.pop()]:
            if before not in good:
                good.add(before)
                todo.append(before)
    return depth, good


def board_effort(board, path):
    depth, good = explore(board)
    par = swipes(path)
    searched = sum(1 for d in depth.values() if d < par)
    return decisions(path) + math.log2(max(1, searched)) / 2 + 2 * (1 - len(good) / len(depth))


def insight(spec):
    return (INSIGHT[spec["twist"]] + CONTROL_INSIGHT[spec.get("control", "swipe")]
            + TRICK_INSIGHT.get(spec.get("trick"), 0))


def rating(spec, path=None):
    """How hard a level is, or None for the finale: a three-swipe curtain call."""
    if spec.get("trick") == "title":
        return None
    name = spec.get("trick", spec["twist"])
    if name in RATED_BY_HAND:
        return RATED_BY_HAND[name]
    board = Board(spec["rows"], "jealous" if spec.get("trick") == "jealous" else spec["twist"])
    return round(board_effort(board, path or board.solve()) + insight(spec), 1)


def swipes(path):
    return sum(1 for a in path if a in "RLUD")


def plays(board, path):
    """Whether following `path` on the real board gets home."""
    st = board.initial()
    for a in path:
        act = {"F": board.fold, "P": board.peel}.get(a)
        out = act(st) if act else board.move(st, a)
        if not out:
            continue
        st, home = out
        if home:
            return True
    return False


def naive(rows):
    """What the player sees on a liar board: ghosts look solid, invisible walls look open."""
    return [r.replace("g", "#").replace("x", ".") for r in rows]


def shadow_decoy(rows):
    """Where the blocks are drawn on a shadow level: one cell up and left of where they are."""
    H, W = len(rows), len(rows[0])
    g = [list(r.replace("#", ".")) for r in rows]
    for r in range(H):
        for c in range(W):
            if rows[r][c] == "#":
                g[r - 1][c - 1] = "#"
    return ["".join(x) for x in g]


# Twists whose boards stay plain rectangles: edges that join up, a fold across the middle,
# a board wider than the screen, and the free-rolling physics levels.
RECTANGULAR = {"wrap", "fold", "bigscreen"} | FREE


def connected(cells):
    cells = set(cells)
    if not cells:
        return False
    todo, seen = [next(iter(cells))], set()
    while todo:
        c, r = todo.pop()
        if (c, r) in seen:
            continue
        seen.add((c, r))
        todo += [n for n in ((c + 1, r), (c - 1, r), (c, r + 1), (c, r - 1)) if n in cells]
    return seen == cells


def make_shape(W, H, rnd, keep=()):
    """Cells left out of a W x H board: notched corners, a bite out of a side, sometimes a
    window in the middle. Often mirrored left to right, so the board looks designed."""
    for _ in range(1000):
        void = set()
        mirror = rnd.random() < 0.55
        corners = [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]
        for cx, cy in rnd.sample(corners, rnd.choice([1, 2, 2, 3])):
            w, h = rnd.randint(1, 2), rnd.randint(1, 3)
            for dx in range(w):
                for dy in range(h):
                    void.add((W - 1 - dx if cx else dx, H - 1 - dy if cy else dy))
        if rnd.random() < 0.45:
            side = rnd.choice("LR")
            r0 = rnd.randint(2, H - 4)
            for r in range(r0, r0 + rnd.randint(1, 2)):
                void.add((0 if side == "L" else W - 1, r))
        if rnd.random() < 0.3 and W >= 6 and H >= 7:
            void.add((rnd.randint(2, W - 3), rnd.randint(2, H - 4)))
        if mirror:
            void |= {(W - 1 - c, r) for c, r in void}
        void -= set(keep)
        board = {(c, r) for r in range(H) for c in range(W)} - void
        if len(board) < W * H * 0.72 or not connected(board):
            continue
        # No pinches where two board cells meet only at a corner.
        pinch = False
        for r in range(H - 1):
            for c in range(W - 1):
                a, b, d, e = ((c, r) in board, (c + 1, r) in board, (c, r + 1) in board, (c + 1, r + 1) in board)
                if (a and e and not b and not d) or (b and d and not a and not e):
                    pinch = True
        if pinch or not any((c, H - 1) in board for c in range(W)):
            continue
        return void
    return set()


def generate(twist, W, H, par, rnd, shaped=True, tries=400000):
    density = {"dice": 0.12, "bigscreen": 0.15, "fold": 0.16}.get(twist, 0.17)
    shaped = shaped and twist not in RECTANGULAR
    keep = {(W - 1, H - 1), (W - 2, H - 1), (W - 1, H - 2), (W - 2, H - 2)} if twist == "peel" else set()
    for _ in range(tries):
        void = make_shape(W, H, rnd, keep) if shaped else set()
        g = [["_" if (c, r) in void else ("#" if rnd.random() < density else ".") for c in range(W)] for r in range(H)]
        if twist == "shadow":
            for c in range(W):
                if g[0][c] == "#":
                    g[0][c] = "."
            for r in range(H):
                if g[r][0] == "#":
                    g[r][0] = "."
        start_cols = range(min(W, 4)) if twist == "bigscreen" else range(W)
        start_cols = [c for c in start_cols if g[H - 1][c] != "_"]
        if twist == "peel":
            start_cols = [c for c in start_cols if c < W - 2]  # clear of the curled corner
        if not start_cols:
            continue
        sc = rnd.choice(start_cols)
        g[H - 1][sc] = "o"
        if twist == "bigscreen":
            hole_cells = [(c, r) for r in range(H) for c in range(7, W) if g[r][c] == "."]
        elif twist == "fold":
            hole_cells = [(c, r) for r in range(H // 2) for c in range(W) if g[r][c] == "."]
        else:
            hole_cells = [(c, r) for r in range(0, H - 2) for c in range(W) if g[r][c] == "."]
        if len(hole_cells) < 4:
            continue
        hole_count = 3 if twist == "runaway" else 1
        spots = rnd.sample(hole_cells, hole_count)
        g[spots[0][1]][spots[0][0]] = "H"
        for k, (c, r) in enumerate(spots[1:], start=2):
            g[r][c] = str(k)
        floors = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "."]
        blocks = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "#"]
        if twist == "liar":
            for c, r in rnd.sample(blocks, min(3, len(blocks))):
                g[r][c] = "g"
            for c, r in rnd.sample(floors, min(3, len(floors))):
                g[r][c] = "x"
        if twist == "pillow":
            for c, r in rnd.sample(blocks, min(rnd.randint(2, 4), len(blocks))):
                g[r][c] = "p"
        if twist == "arrows":
            for c, r in rnd.sample(floors, rnd.randint(3, 5)):
                g[r][c] = rnd.choice("<>^v")
        if twist == "twins":
            c, r = rnd.choice(floors)
            g[r][c] = "O"
        if twist == "peel":
            c, r = rnd.choice([f for f in floors if f[1] < H - 2])
            g[r][c] = "h"
        rows = ["".join(x) for x in g]
        real = Board(rows, twist)
        s = real.solve()
        if not s or swipes(s) != par:
            continue

        # The twist has to matter: the obvious reading of the board must not work.
        if twist == "liar":
            seen = Board(naive(rows)).solve()
            if seen and plays(Board(rows), seen):
                continue
        if twist in ("wrap", "step"):
            plain = Board(rows).solve()
            if plain and swipes(plain) <= par:
                continue
        if twist == "runaway" and Board(rows).solve() == s:
            continue
        if twist == "shadow":
            decoy = shadow_decoy(rows)
            if any(decoy[r][c] == "#" and rows[r][c] in "oH" for r in range(H) for c in range(W)):
                continue
            if any(decoy[r][c] == "#" and rows[r][c] in "#_" for r in range(H) for c in range(W)):
                continue
            seen = Board(decoy).solve()
            if seen and plays(real, seen):
                continue
        if twist == "pillow":
            seen = Board(rows.copy() and [x.replace("p", "#") for x in rows]).solve()
            if seen and plays(real, seen):
                continue
        if twist == "arrows":
            honest = Board(rows, twist, honest_arrows=True).solve()
            ignore = Board([x.translate(str.maketrans("<>^v", "....")) for x in rows]).solve()
            if (honest and plays(real, honest)) or (ignore and plays(real, ignore)):
                continue
            if not honest:
                continue  # the arrows should look like they offer a way
        if twist == "twins":
            seen = Board([x.replace("O", "#") for x in rows]).solve()
            if seen and plays(real, seen):
                continue
        if twist == "dice":
            plain = Board(rows, "step").solve()
            if not plain or swipes(plain) > par - 3:
                continue
        if twist == "fold":
            if real.solve(allow=set("RLUD")):
                continue
        if twist == "whoshome":
            swapped = Board([x.replace("o", "*").replace("H", "o").replace("*", "H") for x in rows]).solve()
            if swapped and swapped[0] == s[0]:
                continue
        return rows, s
    return None


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "gen":
        twist, W, H, par = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
        seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 1
        count = int(sys.argv[sys.argv.index("--count") + 1]) if "--count" in sys.argv else 1
        rnd = random.Random(seed)
        for _ in range(count):
            found = generate(twist, W, H, par, rnd)
            print(json.dumps(found[0]) + "  " + found[1] if found else "none found")
        return
    levels = json.load(open(LEVELS))["levels"]
    hardest = 0
    for i, lv in enumerate(levels, 1):
        if i % 9 == 1:
            print(f"-- chapter {i // 9 + 1}")
        rated = rating(lv)
        if rated is not None and rated < hardest:
            raise SystemExit(f"Level {i} ({lv['id']}) is rated {rated}, easier than the level before it ({hardest})")
        hardest = max(hardest, rated or 0)
        shown = f"{rated:4.1f}" if rated is not None else "  --"
        if lv["twist"] in FREE:
            print(f"{i:2d} {shown}  {lv['id']:19s} (free physics)")
            continue
        board_rule = "jealous" if lv.get("trick") == "jealous" else lv["twist"]
        s = Board(lv["rows"], board_rule).solve()
        if not s:
            raise SystemExit(f"Level {i} is unsolvable")
        par = swipes(s) + (1 if lv["twist"] == "lag" else 0)
        if lv.get("trick") == "deja":
            s = "".join(OPP[key] for key in reversed(s)) + " (default trace)"
        if lv.get("trick") == "rewind":
            par += 3
        if lv.get("trick") in {"deja", "stage", "sticker"}:
            par = "timed"
        print(f"{i:2d} {shown}  {lv['id']:19s} {len(lv['rows'][0])}x{len(lv['rows'])} par {par} {s}")


if __name__ == "__main__":
    main()
