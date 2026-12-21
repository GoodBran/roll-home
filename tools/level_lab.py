#!/usr/bin/env python3
"""Roll Home's level rules in Python: a solver to check levels and a generator to make them.

    python3 tools/level_lab.py check                # solve every level in levels.json, print par
    python3 tools/level_lab.py gen RULES W H PAR [--seed N] [--count K]

The rules here must match Level.swift exactly.

Board characters:
    .  floor            #  block
    o  marble start     H  hole (the first hole spot)
    g  ghost block: drawn like a block, but the marble rolls straight through it
    x  invisible wall: drawn as floor, but the marble stops against it
    2 3 4 ...  where a runaway hole hops next, in order

Rules (by twist): "step" moves one cell per swipe; "wrap" carries the marble off
one edge and in at the other; "runaway" moves the hole to its next spot after each
move. Everything else slides until the next cell is a block, a wall or the edge.
"""
import collections
import json
import os
import random
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LEVELS = os.path.join(ROOT, "RollHome", "Resources", "levels.json")
DIRS = {"R": (1, 0), "L": (-1, 0), "U": (0, -1), "D": (0, 1)}
# Twists whose levels are moved by phone sensors or free physics, not grid swipes.
FREE = {"tilt", "breeze"}


class Board:
    def __init__(self, rows, twist="none"):
        self.rows, self.twist = rows, twist
        self.W, self.H = len(rows[0]), len(rows)
        self.solid, self.ghost, holes = set(), set(), {}
        for r, line in enumerate(rows):
            for c, ch in enumerate(line):
                if ch in "#x":
                    self.solid.add((c, r))
                if ch == "g":
                    self.ghost.add((c, r))
                if ch == "o":
                    self.start = (c, r)
                if ch == "H":
                    holes[1] = (c, r)
                if ch.isdigit():
                    holes[int(ch)] = (c, r)
        self.holes = [holes[k] for k in sorted(holes)]

    def slide(self, pos, d, idx):
        dc, dr = DIRS[d]
        p = pos
        while True:
            n = (p[0] + dc, p[1] + dr)
            if self.twist == "wrap":
                n = (n[0] % self.W, n[1] % self.H)
                if n == pos:
                    return pos, False
            elif not (0 <= n[0] < self.W and 0 <= n[1] < self.H):
                break
            if n in self.solid:
                break
            p = n
            if p == self.holes[idx]:
                return p, True
            if self.twist == "step":
                break
        return p, False

    def after(self, pos, idx):
        """The hole hops after each move on runaway levels; it may land on the marble."""
        if self.twist == "runaway" and len(self.holes) > 1:
            idx = (idx + 1) % len(self.holes)
        return idx, pos == self.holes[idx]

    def solve(self):
        start = (self.start, 0)
        seen = {start: None}
        queue = collections.deque([start])
        while queue:
            state = queue.popleft()
            pos, idx = state
            for d in "RLUD":
                end, home = self.slide(pos, d, idx)
                if end == pos and not home:
                    continue
                nidx = idx
                if not home:
                    nidx, home = self.after(end, idx)
                if home:
                    path = [d]
                    s = state
                    while seen[s]:
                        s, move = seen[s]
                        path.append(move)
                    return "".join(reversed(path))
                nxt = (end, nidx)
                if nxt not in seen:
                    seen[nxt] = (state, d)
                    queue.append(nxt)
        return None


def naive(rows):
    """What the player sees on a liar board: ghosts look solid, invisible walls look open."""
    return [r.replace("g", "#").replace("x", ".") for r in rows]


def plays(rows, twist, path):
    """Whether following `path` under the real rules gets home."""
    b = Board(rows, twist)
    pos, idx = b.start, 0
    for d in path:
        end, home = b.slide(pos, d, idx)
        if home:
            return True
        idx, home = b.after(end, idx)
        if home:
            return True
        pos = end
    return False


def generate(rules, W, H, par, rnd, density=0.17):
    for _ in range(600000):
        g = [["#" if rnd.random() < density else "." for _ in range(W)] for _ in range(H)]
        sc = rnd.randrange(W)
        g[H - 1][sc] = "o"
        open_cells = [(c, r) for r in range(0, H - 2) for c in range(W) if g[r][c] == "."]
        if len(open_cells) < 4:
            continue
        hole_count = 3 if rules == "runaway" else 1
        spots = rnd.sample(open_cells, hole_count)
        g[spots[0][1]][spots[0][0]] = "H"
        for k, (c, r) in enumerate(spots[1:], start=2):
            g[r][c] = str(k)
        if rules == "liar":
            blocks = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "#"]
            floors = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "."]
            for c, r in rnd.sample(blocks, min(3, len(blocks))):
                g[r][c] = "g"
            for c, r in rnd.sample(floors, min(3, len(floors))):
                g[r][c] = "x"
        rows = ["".join(x) for x in g]
        twist = rules if rules in ("step", "wrap", "runaway") else "none"
        s = Board(rows, twist).solve()
        if not s or len(s) != par:
            continue
        if rules == "liar":
            seen = Board(naive(rows)).solve()
            if seen and plays(rows, "none", seen):
                continue  # the lie must matter
        if rules in ("wrap", "step"):
            plain = Board(rows).solve()
            if plain and len(plain) <= par:
                continue  # the new rule must matter
        if rules == "runaway":
            if Board(rows).solve() == s:
                continue
        return rows, s
    return None


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "gen":
        rules, W, H, par = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
        seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 1
        count = int(sys.argv[sys.argv.index("--count") + 1]) if "--count" in sys.argv else 1
        rnd = random.Random(seed)
        for _ in range(count):
            found = generate(rules, W, H, par, rnd)
            print(json.dumps(found[0]) + "  " + found[1] if found else "none found")
        return
    levels = json.load(open(LEVELS))["levels"]
    for i, lv in enumerate(levels, 1):
        if lv["twist"] in FREE:
            print(f"{i:2d} {lv['twist']:9s} (free physics)")
            continue
        s = Board(lv["rows"], lv["twist"]).solve()
        print(f"{i:2d} {lv['twist']:9s} {len(lv['rows'][0])}x{len(lv['rows'])} par {len(s) if s else 'UNSOLVABLE'} {s or ''}")


if __name__ == "__main__":
    main()
