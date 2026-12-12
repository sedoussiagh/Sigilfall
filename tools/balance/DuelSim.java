// Sigilfall duel simulator: bot vs bot on the example map of docs/03, with the real rules
// (grid, line of sight, pushes, shields, shards, stacks, loser bonus). Single file, no dependency.
//   java tools/balance/DuelSim.java [v03|v04] [matches per ordered matchup] [key=value ...]
// Throwaway tool: replaced by the headless Godot runner in M1. See README.md in this folder.
import java.util.*;
import java.util.concurrent.atomic.*;
import java.util.stream.*;

public class DuelSim {
    // ---------- map (docs/03 section 7) ----------
    static final String[] MAP = {
        "..#...........#..", "........#....S...", ".S..........#....", ".....#.~.~.....#.",
        "..#...~..#~.\"\"...", "..1...~...~...2..", "..1.....C.....2..", "..1...~...~...2..",
        "...\"\".~#..~...#..", ".#.....~.~.#.....", "....#..........S.", "...S....#........",
        "..#...........#.." };
    static final int W = 17, H = 13, N = W * H, CENTER = 6 * W + 8;
    static final char[] T = String.join("", MAP).toCharArray();
    static final int[] DX = {1, -1, 0, 0}, DY = {0, 0, 1, -1};
    static final int PYRA = 0, WARDEN = 1, SHADE = 2, KAEL = 3;
    static final String[] NAME = {"Pyra", "Warden", "Shade", "Kael"};
    static final int POWER = 1, HASTE = 2, CHARGE = 3, WARD = 4, MEND = 5;

    // ---------- tunable rules ----------
    static boolean endTurnPickup, loserSecond;                    // false = v0.3 (collected on touch)
    static int firstLand = 1, interval = 3, greaterFrom = 9, maxStacks = 3, loserUlt = 2, ultAt = 6, burnFrom = 99, landSlot = 0;
    static int[] HP = {18, 20, 16, 22}, MOVE = {4, 4, 5, 4}, BASIC = {3, 3, 3, 3};
    static int fireball = 5, inferno = 6, ember = 3, iceShard = 4, blizzard = 5, backstab = 4, stepBonus = 2,
        assassinate = 6, execute = 10, bash = 4, collide = 2, ironSkin = 3, ironBonus = 2, quake = 6, quakeShield = 4, rushSlow = 1, iceSlow = 2, basicMaxW = 3;

    static int wThreat = 40, wNear = 45;             // bot temperament, not a game rule

    static int man(int a, int b) { return Math.abs(a % W - b % W) + Math.abs(a / W - b / W); }
    static int step(int p, int d) {
        int x = p % W + DX[d], y = p / W + DY[d];
        return x < 0 || y < 0 || x >= W || y >= H ? -1 : y * W + x;
    }

    static final class S {
        int[] pos = new int[2], hp = new int[2], shield = new int[2], shieldT = new int[2], ult = new int[2],
            stacks = new int[2], slow = new int[2], haste = new int[2], power = new int[2], nextBasic = new int[2];
        boolean[] root = new boolean[2], onBreak = new boolean[2];
        int[][] cd = new int[2][3];                  // 0 = main ability, 1 = second ability, 2 = swift
        int[] cls;
        byte[] wallHp = new byte[N], wallT = new byte[N], smokeT = new byte[N];
        int[] smokeOwner = {-1, -1};
        byte[] shard = new byte[N];                  // type, +10 if greater
        boolean dyn;                                 // any wall or smoke on the board
        int move; boolean stepped, swiftUsed, charged;
        int firstShard = -1;
        S copy() {
            S s = new S(false);
            s.pos = pos.clone(); s.hp = hp.clone(); s.shield = shield.clone(); s.shieldT = shieldT.clone(); s.ult = ult.clone();
            s.stacks = stacks.clone(); s.slow = slow.clone(); s.haste = haste.clone(); s.power = power.clone(); s.nextBasic = nextBasic.clone();
            s.root = root.clone(); s.onBreak = onBreak.clone(); s.cd = new int[][]{cd[0].clone(), cd[1].clone()}; s.cls = cls;
            s.wallHp = wallHp.clone(); s.wallT = wallT.clone(); s.smokeT = smokeT.clone(); s.smokeOwner = smokeOwner.clone();
            s.shard = shard.clone(); s.dyn = dyn; s.move = move; s.stepped = stepped; s.swiftUsed = swiftUsed; s.charged = charged; s.firstShard = firstShard;
            return s;
        }
        S(boolean x) {}
        boolean open(int p) { return p >= 0 && T[p] != '#' && T[p] != '~' && wallHp[p] == 0; }
        boolean free(int p) { return open(p) && p != pos[0] && p != pos[1]; }
        boolean opaque(int p) { return T[p] == '#' || T[p] == '"' || wallHp[p] > 0 || smokeT[p] > 0; }
        boolean los(int a, int b) {
            int x = a % W, y = a / W, nx = Math.abs(b % W - x), ny = Math.abs(b / W - y);
            int sx = b % W > x ? 1 : -1, sy = b / W > y ? 1 : -1;
            for (int ix = 0, iy = 0; ix < nx || iy < ny; ) {
                int c = (1 + 2 * ix) * ny - (1 + 2 * iy) * nx;
                if (c == 0) {                        // exact corner: blocked only if both side tiles block
                    if (opaque(y * W + x + sx) && opaque((y + sy) * W + x)) return false;
                    x += sx; y += sy; ix++; iy++;
                } else if (c < 0) { x += sx; ix++; } else { y += sy; iy++; }
                int p = y * W + x;
                if (p != b && opaque(p)) return false;
            }
            return true;
        }
        boolean canHit(int from, int target, int min, int max) {
            int d = man(from, target);
            if (d < min || d > max) return false;
            if (T[target] == '"' && d > 1) return false;
            return los(from, target);
        }
        int[] bfs(int from, int blocker) {
            int[] dist = new int[N]; Arrays.fill(dist, 99); dist[from] = 0;
            int[] q = new int[N]; int h = 0, t = 0; q[t++] = from;
            while (h < t) { int p = q[h++]; for (int d = 0; d < 4; d++) { int n = step(p, d); if (n >= 0 && n != blocker && dist[n] == 99 && open(n)) { dist[n] = dist[p] + 1; q[t++] = n; } } }
            return dist;
        }
        void giveShield(int u, int amount, boolean ember) {
            if (amount >= shield[u]) { shield[u] = amount; shieldT[u] = 2; onBreak[u] = ember; }
        }
        /** Raw damage from attacker a to the other unit. */
        void hit(int a, int dmg, boolean main) {
            int e = 1 - a;
            if (main) { dmg += stacks[a] + power[a]; power[a] = 0; }
            if (smokeOwner[e] >= 0 && cls[e] == SHADE && smokeT[pos[e]] > 0) dmg = Math.max(0, dmg - 1);
            int abs = Math.min(shield[e], dmg); shield[e] -= abs; hp[e] -= dmg - abs;
            if (!charged && dmg > 0) { charged = true; ult[a] = Math.min(ultAt, ult[a] + 1); }
            if (abs > 0 && shield[e] == 0 && onBreak[e] && hp[e] > 0) { onBreak[e] = false; if (man(pos[a], pos[e]) == 1) hp[a] -= 2; }
        }
        boolean push(int a, int n) {
            int e = 1 - a, ddx = pos[e] % W - pos[a] % W, ddy = pos[e] / W - pos[a] / W;
            int d = Math.abs(ddx) >= Math.abs(ddy) ? (ddx > 0 ? 0 : 1) : (ddy > 0 ? 2 : 3);
            for (int i = 0; i < n; i++) {
                int p = step(pos[e], d);
                if (p >= 0 && T[p] == '~') { hit(a, 3, false); return false; }
                if (!free(p)) return true;
                pos[e] = p;
            }
            return false;
        }
        void land(int u, boolean turnEnd) {
            int p = pos[u];
            if (shard[p] == 0 || turnEnd != endTurnPickup) return;
            int t = shard[p] % 10, k = shard[p] > 10 ? 2 : 1; shard[p] = 0;
            if (firstShard < 0) firstShard = u;
            if (stacks[u] < maxStacks) stacks[u]++;
            switch (t) {
                case POWER -> power[u] = Math.max(power[u], 2 * k);
                case HASTE -> { haste[u] = turnEnd ? 2 * k + 1 : k + 1; if (!turnEnd) move += k + 1; }
                case CHARGE -> ult[u] = Math.min(ultAt, ult[u] + 2 * k);
                case WARD -> giveShield(u, 3 * k, false);
                case MEND -> hp[u] = Math.min(HP[cls[u]], hp[u] + 3 * k);
            }
        }
        void startTurn(int u) {
            for (int i = 0; i < 3; i++) cd[u][i] = Math.max(0, cd[u][i] - 1);
            ult[u] = Math.min(ultAt, ult[u] + 1);
            move = root[u] ? 0 : Math.max(0, MOVE[cls[u]] + haste[u] - slow[u]); haste[u] = 0;
            if (shield[u] > 0 && --shieldT[u] <= 0) { shield[u] = 0; onBreak[u] = false; }
            dyn = false;
            for (int p = 0; p < N; p++) {
                if (wallHp[p] > 0) { if (cls[u] == WARDEN && wallT[p] / 10 == u && --wallT[p] % 10 == 0) wallHp[p] = 0; else dyn = true; }
                if (smokeT[p] > 0 && smokeOwner[u] >= 0) { smokeT[p]--; if (smokeT[p] > 0) dyn = true; } else if (smokeT[p] > 0) dyn = true;
            }
            stepped = swiftUsed = charged = false;
        }
        void endTurn(int u) { land(u, true); slow[u] = 0; root[u] = false; }
    }

    // ---------- actions: 0 basic, 1 main, 2 second, 3 ultimate ----------
    static boolean canAct(S s, int u, int a) {
        int e = 1 - u, p = s.pos[u], q = s.pos[e], d = man(p, q), c = s.cls[u];
        if (a == 1 || a == 2) if (s.cd[u][a - 1] > 0) return false;
        if (a == 3 && s.ult[u] < ultAt) return false;
        switch (a) {
            case 0: return c == PYRA ? s.canHit(p, q, 2, 5) : c == WARDEN ? s.canHit(p, q, 1, basicMaxW) : d == 1;
            case 1: return c == PYRA ? s.canHit(p, q, 2, 5) : c == WARDEN ? s.canHit(p, q, 1, 4) : d == 1;
            case 2: return c != WARDEN;              // walls are generated separately
            default:
                if (c == PYRA) return (p % W == q % W || p / W == q / W) && d <= 5;
                return c == WARDEN ? d <= 3 : c == SHADE ? d == 1 : d <= 2;
        }
    }
    static void act(S s, int u, int a) {
        int e = 1 - u, c = s.cls[u];
        if (a == 3) s.ult[u] = 0;
        if (a == 1) s.cd[u][0] = 2;
        if (a == 2) s.cd[u][1] = c == KAEL ? 3 : 4;
        switch (a) {
            case 0 -> { int b = s.nextBasic[u]; s.nextBasic[u] = 0; s.hit(u, BASIC[c] + b, true); }
            case 1 -> { switch (c) {
                case PYRA -> s.hit(u, fireball, true);
                case WARDEN -> { s.hit(u, iceShard, true); s.slow[e] = Math.max(s.slow[e], iceSlow); }
                case SHADE -> s.hit(u, backstab + (s.stepped ? stepBonus : 0), true);
                default -> { s.hit(u, bash, true); if (s.hp[e] > 0 && s.push(u, 2)) s.hit(u, collide, false); } } }
            case 2 -> { switch (c) {
                case PYRA -> s.giveShield(u, ember, true);
                case SHADE -> { Arrays.fill(s.smokeT, (byte) 0); s.smokeOwner[u] = s.pos[u]; s.dyn = true; int x = s.pos[u] % W, y = s.pos[u] / W;
                    for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) if (x + i >= 0 && x + i < W && y + j >= 0 && y + j < H) s.smokeT[(y + j) * W + x + i] = 2; }
                default -> { s.giveShield(u, ironSkin, false); s.nextBasic[u] = ironBonus; } } }
            default -> { switch (c) {
                case PYRA -> s.hit(u, inferno, true);
                case WARDEN -> { s.hit(u, blizzard, true); s.root[e] = true; }
                case SHADE -> s.hit(u, s.hp[e] * 2 <= HP[s.cls[e]] ? execute : assassinate, true);
                default -> { s.hit(u, quake, true); if (s.hp[e] > 0) s.push(u, 1); s.giveShield(u, quakeShield, false); } } }
        }
    }
    /** All states reachable with the Swift ability from s. */
    static void swifts(S s, int u, List<S> out) {
        if (s.swiftUsed || s.cd[u][2] > 0) return;
        int c = s.cls[u], e = 1 - u, p = s.pos[u];
        if (c == WARDEN) { if (!s.root[u]) { S n = s.copy(); n.move += 2 + n.slow[u]; n.slow[u] = 0; n.swiftUsed = true; n.cd[u][2] = 3; out.add(n); } return; }
        if (c == SHADE) {
            for (int q = 0; q < N; q++) if (q != p && man(p, q) <= 3 && s.free(q)) { S n = s.copy(); n.pos[u] = q; n.swiftUsed = n.stepped = true; n.cd[u][2] = 2; n.land(u, false); out.add(n); }
            return;
        }
        if (s.root[u]) return;
        for (int d = 0; d < 4; d++) {
            int q = p; boolean crossed = false;
            for (int i = 1; i <= 3; i++) {
                q = step(q, d);
                if (q < 0 || T[q] == '#' || s.wallHp[q] > 0) break;
                if (c == KAEL && (T[q] == '~' || q == s.pos[e])) break;
                if (q == s.pos[e]) { crossed = true; continue; }
                if (T[q] == '~') continue;
                S n = s.copy(); n.pos[u] = q; n.swiftUsed = true; n.cd[u][2] = 3; n.land(u, false);
                if (crossed) n.hit(u, 1, false);
                if (c == KAEL && man(q, n.pos[e]) == 1) n.slow[e] = Math.max(n.slow[e], rushSlow);
                out.add(n);
            }
        }
    }

    // ---------- bot: enumerate turn plans, score the final state ----------
    static final class Bot {
        final SplittableRandom r; S best; double bestV;
        Bot(SplittableRandom r) { this.r = r; }
        S play(S s, int u) {
            best = null; bestV = -1e9;
            List<S> pre = new ArrayList<>(); walk(s, u, pre);
            int walks = pre.size();
            List<S> sw = new ArrayList<>(); for (int i = 0; i < walks; i++) swifts(pre.get(i), u, sw);
            Map<Integer, S> uniq = new HashMap<>();
            for (S x : sw) { int k = x.pos[u] * 4096 + x.hp[1 - u] * 64 + x.slow[1 - u] * 8 + x.stacks[u]; S o = uniq.get(k); if (o == null || o.move < x.move) uniq.put(k, x); }
            for (S x : uniq.values()) if (s.cls[u] == WARDEN) walk(x, u, pre); else { pre.add(x); if (endTurnPickup ? shardNear(x, u) : false) walk(x, u, pre); }
            for (S x : pre) {
                consider(x, u);
                for (int a = 0; a < 4; a++) if (canAct(x, u, a)) {
                    S y = x.copy(); act(y, u, a); y.land(1 - u, false);
                    if (y.hp[1 - u] <= 0 || y.hp[u] <= 0) { consider(y, u); continue; }
                    List<S> post = new ArrayList<>(); walk(y, u, post);
                    if (a != 2) swifts(y, u, post);
                    for (S z : post) consider(z, u);
                }
            }
            if (s.cls[u] == WARDEN && s.cd[u][1] == 0) for (int i = 0; i < walks; i++) {
                S x = pre.get(i); int p = x.pos[u];
                for (int q = 0; q < N; q++) for (int d = 0; d < 3; d += 2) {
                    int q2 = step(q, d); if (man(p, q) > 3 || q2 < 0 || man(p, q2) > 3 || !x.free(q) || !x.free(q2) || x.shard[q] + x.shard[q2] > 0) continue;
                    if (man(q, x.pos[1 - u]) > 3) continue;
                    S y = x.copy(); y.cd[u][1] = 3; y.dyn = true; y.wallHp[q] = y.wallHp[q2] = 3; y.wallT[q] = y.wallT[q2] = (byte) (u * 10 + 3); consider(y, u);
                }
            }
            return best;
        }
        boolean shardNear(S s, int u) { for (int p = 0; p < N; p++) if (s.shard[p] > 0 && man(p, s.pos[u]) <= s.move) return true; return false; }
        void walk(S s, int u, List<S> out) {
            out.add(s); if (s.move <= 0) return;
            int[] d = s.bfs(s.pos[u], s.pos[1 - u]);
            for (int p = 0; p < N; p++) if (d[p] > 0 && d[p] <= s.move) {
                S n = s.copy(); n.pos[u] = p; n.move -= d[p]; boolean got = !endTurnPickup && n.shard[p] > 0; n.land(u, false);
                if (got) walk(n, u, out); else out.add(n);
            }
        }
        void consider(S s, int u) {
            S f = s;
            if (endTurnPickup && s.shard[s.pos[u]] > 0) { f = s.copy(); f.land(u, true); }
            double v = eval(f, u) + r.nextDouble() * 0.6;
            if (v > bestV) { bestV = v; best = s; }
        }
        double eval(S s, int u) {
            int e = 1 - u;
            if (s.hp[u] <= 0) return -1000; if (s.hp[e] <= 0) return 1000;
            double v = s.hp[u] - 1.1 * s.hp[e] + 0.6 * (s.shield[u] - s.shield[e]) + 3.5 * (s.stacks[u] - s.stacks[e])
                + 0.6 * (s.ult[u] - s.ult[e]) + 0.8 * s.power[u] + 0.5 * s.haste[u] + 0.7 * s.nextBasic[u] + 0.5 * s.slow[e] + (s.root[e] ? 1.5 : 0)
                - 0.25 * (s.cd[u][0] + s.cd[u][1] + s.cd[u][2]);
            int[] de = s.bfs(s.pos[e], s.pos[u]);
            double th = threat(s, e, u, de);
            v -= wThreat / 100.0 * Math.max(0, th - s.shield[u]); if (th >= s.hp[u] + s.shield[u]) v -= 8;
            int[] dm = s.bfs(s.pos[u], -1);
            double sh = 0; for (int p = 0; p < N; p++) if (s.shard[p] > 0) sh = Math.max(sh, 3.0 - 0.35 * dm[p]);
            v += sh;
            int d = Math.min(30, dm[s.pos[e]]), want = s.cls[u] == PYRA ? 4 : s.cls[u] == WARDEN ? 3 : 1;
            return v - wNear / 100.0 * Math.abs(d - want);
        }
        /** Best damage unit a could deal next turn to unit b (approximate, no Swift chains for ranged). */
        double threat(S s, int a, int b, int[] da) {
            int c = s.cls[a], q = s.pos[b], mv = s.root[a] ? 0 : Math.max(0, MOVE[c] + s.haste[a] - s.slow[a]);
            boolean sw = s.cd[a][2] <= 1, main = s.cd[a][0] <= 1, ul = s.ult[a] + 1 >= ultAt;
            int bonus = s.stacks[a] + s.power[a]; double best = 0;
            if (c == PYRA || c == WARDEN) {
                int reach = mv + (sw && !s.root[a] ? 2 : 0), min = c == PYRA ? 2 : 1; boolean r3 = false, r4 = false, line = false;
                for (int p = 0; p < N; p++) if (da[p] <= reach) {
                    int d = man(p, q); if (d > 5) continue;
                    if (!line && (c == WARDEN ? d <= 3 : p % W == q % W || p / W == q / W)) line = true;
                    if (d >= min && (!r3 || !r4) && s.canHit(p, q, min, 5)) { if (c == PYRA || d <= 4) r4 = true; if (c == PYRA || d <= basicMaxW) r3 = true; }
                }
                if (r3) best = BASIC[c]; if (r4 && main) best = c == PYRA ? fireball : iceShard;
                if (line && ul) best = Math.max(best, c == PYRA ? inferno : blizzard);
            } else {
                int d = 99; for (int k = 0; k < 4; k++) { int p = step(q, k); if (p >= 0 && da[p] < d) d = da[p]; }
                boolean in = d <= mv, inSw = sw && (c == SHADE ? man(s.pos[a], q) - 1 <= mv + 3 : !s.root[a] && d <= mv + 2);
                if (in || inSw) { best = BASIC[c] + s.nextBasic[a]; if (main) best = Math.max(best, c == KAEL ? bash + 1 : backstab + (sw ? stepBonus : 0));
                    if (ul) best = Math.max(best, c == KAEL ? quake : s.hp[b] * 2 <= HP[s.cls[b]] ? execute : assassinate); }
            }
            return best == 0 ? 0 : best + bonus;
        }
    }

    // ---------- match ----------
    static final int[] SPOTS = IntStream.range(0, N).filter(i -> T[i] == 'S').toArray();
    static final LongAdder turns = new LongAdder(), rounds = new LongAdder(), matches = new LongAdder(), firstWins = new LongAdder(), r1 = new LongAdder(),
        shardWins = new LongAdder(), shardRounds = new LongAdder(), stuck = new LongAdder(), loserRounds = new LongAdder(), loserWins = new LongAdder();
    static final AtomicIntegerArray rt = new AtomicIntegerArray(61), matchTurns = new AtomicIntegerArray(400);

    static int round(int[] cls, int first, int bonusTo, SplittableRandom r, int[] tc) {
        S s = new S(false); s.cls = cls;
        List<Integer> a = new ArrayList<>(), b = new ArrayList<>();
        for (int i = 0; i < N; i++) { if (T[i] == '1') a.add(i); if (T[i] == '2') b.add(i); }
        s.pos[0] = a.get(r.nextInt(a.size())); s.pos[1] = b.get(r.nextInt(b.size()));
        for (int u = 0; u < 2; u++) s.hp[u] = HP[cls[u]];
        if (bonusTo >= 0) s.ult[bonusTo] = loserUlt;
        Bot bot = new Bot(r); int spawn = 0;
        for (int t = 1; t <= 40; t++) {
            boolean due = t >= firstLand && (t - firstLand) % interval == 0;
            for (int k = 0; k < 2; k++) {
                int u = k == 0 ? first : 1 - first;
                if (due && k == landSlot) {
                    int type;
                    if (spawn == 0) type = POWER;
                    else { int x = r.nextInt(100); type = x < 25 ? POWER : x < 45 ? HASTE : x < 65 ? CHARGE : x < 85 ? WARD : MEND; }
                    byte val = (byte) (type + (t >= greaterFrom ? 10 : 0));
                    int cnt = 0; for (byte x : s.shard) if (x > 0) cnt++;
                    int p = spawn % 2 == 0 && s.shard[CENTER] == 0 ? CENTER : SPOTS[r.nextInt(SPOTS.length)];
                    if (cnt < 2) put(s, p, val);
                    spawn++;
                }
                s.startTurn(u); tc[0]++;
                if (t >= burnFrom) s.hp[u] -= t - burnFrom + 1;      // Sigil Burn: guaranteed end of round
                if (s.hp[u] > 0) s = bot.play(s, u);
                if (s.hp[0] > 0 && s.hp[1] > 0) s.endTurn(u);
                if (s.hp[0] <= 0 || s.hp[1] <= 0) {
                    int w = s.hp[1 - u] <= 0 ? u : 1 - u; rt.incrementAndGet(t); rounds.increment();
                    if (s.firstShard >= 0) { shardRounds.increment(); if (s.firstShard == w) shardWins.increment(); }
                    return w;
                }
            }
        }
        stuck.increment(); rounds.increment(); return r.nextInt(2);
    }
    static void put(S s, int p, byte v) { if (s.shard[p] == 0 && s.wallHp[p] == 0) s.shard[p] = v; }

    public static void main(String[] args) throws Exception {
        String preset = args.length > 0 ? args[0] : "v04"; int n = args.length > 1 ? Integer.parseInt(args[1]) : 200;
        if (preset.equals("v04")) v04();
        for (int i = 2; i < args.length; i++) {
            String[] kv = args[i].split("="); var f = DuelSim.class.getDeclaredField(kv[0]);
            if (f.getType() == boolean.class) f.setBoolean(null, Boolean.parseBoolean(kv[1]));
            else if (f.getType() == int.class) f.setInt(null, Integer.parseInt(kv[1]));
            else f.set(null, Arrays.stream(kv[1].split(",")).mapToInt(Integer::parseInt).toArray());
        }
        int[][] wins = new int[4][4];
        for (int a = 0; a < 4; a++) for (int b = 0; b < 4; b++) {
            final int[] cls = {a, b}; final long seed = 7919L * (a * 4 + b);
            wins[a][b] = IntStream.range(0, n).parallel().map(i -> {
                SplittableRandom r = new SplittableRandom(seed * 1_000_003 + i); int[] sc = {0, 0}, tc = {0}; int first = i % 2, bonus = -1;
                while (sc[0] < 2 && sc[1] < 2) {
                    int w = round(cls, first, bonus, r, tc);
                    if (bonus < 0) { r1.increment(); if (w == first) firstWins.increment(); } else { loserRounds.increment(); if (w == bonus) loserWins.increment(); }
                    sc[w]++; bonus = 1 - w; first = loserSecond ? w : bonus;
                }
                matches.increment(); turns.add(tc[0]); matchTurns.incrementAndGet(Math.min(399, tc[0]));
                return sc[0] == 2 ? 1 : 0;
            }).sum();
        }
        System.out.printf("preset %s, %d matches per ordered matchup%n%n%-8s", preset, n, "win %");
        for (String s : NAME) System.out.printf("%8s", s); System.out.printf("%8s%n", "avg");
        for (int a = 0; a < 4; a++) {
            System.out.printf("%-8s", NAME[a]); double sum = 0;
            for (int b = 0; b < 4; b++) { double w = 50.0 * (wins[a][b] + n - wins[b][a]) / n; if (b != a) sum += w; System.out.printf("%8.0f", w); }
            System.out.printf("%8.1f%n", sum / 3);
        }
        System.out.printf("%nfirst player wins round 1   %5.1f %%%n", 100.0 * firstWins.sum() / r1.sum());
        System.out.printf("previous loser wins next    %5.1f %%%n", 100.0 * loserWins.sum() / Math.max(1, loserRounds.sum()));
        System.out.printf("first shard taker wins      %5.1f %%%n", 100.0 * shardWins.sum() / Math.max(1, shardRounds.sum()));
        System.out.printf("round-turns per round       p10 %d  median %d  p90 %d   (no winner after 40: %d)%n", pct(rt, .1), pct(rt, .5), pct(rt, .9), stuck.sum());
        System.out.printf("player turns per match      p10 %d  median %d  p90 %d%n", pct(matchTurns, .1), pct(matchTurns, .5), pct(matchTurns, .9));
    }
    static void v04() { endTurnPickup = true; firstLand = 2; burnFrom = 13; landSlot = 1; loserSecond = true; }
    static int pct(AtomicIntegerArray h, double q) { long tot = 0; for (int i = 0; i < h.length(); i++) tot += h.get(i); long c = 0; for (int i = 0; i < h.length(); i++) { c += h.get(i); if (c >= q * tot) return i; } return -1; }
}
