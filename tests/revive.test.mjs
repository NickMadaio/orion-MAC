import { test } from "node:test";
import assert from "node:assert/strict";
import { runPass, emptyState, LABELS } from "../scripts/lib/revive.mjs";

const GATEWAY = "ai.openclaw.gateway";
const TTS = "com.nickmadaio.orion.tts";
const without = (label) => LABELS.filter((l) => l !== label);

// Fake world: `loaded` is what launchd has; bootstrap loads a label unless it is in `stuck`.
function world({ loaded = LABELS, services = {}, missingPlists = [], stuck = [], alertFails = 0 } = {}) {
  const w = { loaded: new Set(loaded), bootstraps: [], alerts: [], logs: [], alertCalls: 0, now: 1_000_000, saved: null, alertFails, state: emptyState() };
  w.deps = {
    services: async () => services,
    exists: (path) => !missingPlists.some((l) => path.endsWith(`${l}.plist`)),
    isLoaded: async (label) => w.loaded.has(label),
    bootstrap: async (label) => {
      w.bootstraps.push(label);
      if (stuck.includes(label)) return false;
      w.loaded.add(label);
      return true;
    },
    alert: async (text) => {
      w.alertCalls += 1;
      if (w.alertFails > 0) { w.alertFails -= 1; throw new Error("curl failed"); }
      w.alerts.push(text);
    },
    readState: async () => w.state,
    writeState: async (s) => { w.saved = s; w.state = s; },
    log: (m) => w.logs.push(m),
    now: () => w.now,
  };
  return w;
}
const MIN = 60_000;
const pass = (w, opts) => { w.now += MIN; return runPass(w.deps, opts); };
const passes = async (w, n) => { for (let i = 0; i < n; i++) await pass(w); };

test("an unloaded, enabled agent is bootstrapped", async () => {
  const w = world({ loaded: without(TTS) });
  await pass(w);
  assert.deepEqual(w.bootstraps, [TTS]);
  assert.deepEqual(w.alerts, []);
});

test("everything loaded: nothing is touched", async () => {
  const w = world();
  await pass(w);
  assert.deepEqual(w.bootstraps, []);
});

test("shutdown:true loads nothing and alerts nothing, even after many passes", async () => {
  const w = world({ loaded: [], services: { shutdown: true } });
  await passes(w, 5);
  assert.deepEqual(w.bootstraps, []);
  assert.deepEqual(w.alerts, []);
});

test("a label in disabled is left alone; the others are loaded", async () => {
  const w = world({ loaded: [], services: { disabled: [TTS] } });
  await pass(w);
  assert.ok(!w.bootstraps.includes(TTS));
  assert.ok(w.bootstraps.includes(GATEWAY));
});

test("a missing plist is never bootstrapped and never counted as a failure", async () => {
  const w = world({ loaded: without(TTS), missingPlists: [TTS] });
  await passes(w, 5);
  assert.deepEqual(w.bootstraps, []);
  assert.deepEqual(w.alerts, []);
});

test("an unreadable services file means nothing disabled", async () => {
  const w = world({ loaded: [GATEWAY], services: null });
  await pass(w);
  assert.ok(w.bootstraps.includes(TTS));
});

test("still down after 3 passes: exactly one alert, naming what is down", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY] });
  await passes(w, 2);
  assert.deepEqual(w.alerts, []);
  await pass(w);
  assert.equal(w.alerts.length, 1);
  assert.match(w.alerts[0], /gateway/);
  await passes(w, 5);
  assert.equal(w.alerts.length, 1);
});

test("recovery after an alert sends exactly one back message", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY] });
  await passes(w, 3);
  w.deps.bootstrap = async (label) => { w.loaded.add(label); return true; };
  await passes(w, 3);
  assert.equal(w.alerts.length, 2);
  assert.match(w.alerts[1], /back/i);
});

test("a revive that works before the 3rd pass is silent", async () => {
  const w = world({ loaded: without(TTS) });
  await passes(w, 3);
  assert.deepEqual(w.alerts, []);
});

test("a failed alert is retried with backoff (1, 2 min), then lands once with no duplicate", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY], alertFails: 2 });
  await passes(w, 3);           // pass 3 raises the alert; it fails, retry in 1 min
  assert.equal(w.alertCalls, 1);
  await pass(w);                // t+1 min: retry fails, next in 2 min
  assert.equal(w.alertCalls, 2);
  await pass(w);                // t+1 min later: still waiting
  assert.equal(w.alertCalls, 2);
  await pass(w);                // 2 min elapsed: lands
  assert.equal(w.alerts.length, 1);
  await passes(w, 3);
  assert.equal(w.alerts.length, 1);
});

test("alert backoff caps at 30 minutes", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY], alertFails: 99 });
  await passes(w, 200);
  const calls = w.alertCalls;
  await passes(w, 31);
  assert.ok(w.alertCalls - calls <= 2, "at most about one retry per 30 min");
  assert.ok(w.alertCalls < 20);
});

test("a Full Shutdown resets the counters, so the next outage needs 3 fresh passes", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY] });
  await passes(w, 2);
  w.deps.services = async () => ({ shutdown: true });
  await pass(w);
  assert.equal(w.state.fails, 0);
  w.deps.services = async () => ({});
  await passes(w, 2);
  assert.deepEqual(w.alerts, []);
  await pass(w);
  assert.equal(w.alerts.length, 1);
});

test("a shutdown after a landed alert clears it silently: no misleading back message, no stale pending", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY] });
  await passes(w, 3);
  assert.equal(w.alerts.length, 1);
  w.deps.services = async () => ({ shutdown: true });
  await passes(w, 2);
  assert.equal(w.alerts.length, 1);
  assert.deepEqual(w.state, emptyState());
});

test("bootstrap that reports failure but leaves the label loaded (already loaded, exit 5/37) is a success", async () => {
  const w = world({ loaded: without(TTS) });
  w.deps.bootstrap = async (label) => { w.bootstraps.push(label); w.loaded.add(label); return false; };
  await passes(w, 4);
  assert.deepEqual(w.alerts, []);
  assert.equal(w.state.fails, 0);
});

test("a label that cannot be loaded is logged once per outage, not every pass", async () => {
  const w = world({ loaded: without(GATEWAY), stuck: [GATEWAY] });
  await passes(w, 5);
  assert.equal(w.logs.filter((m) => m.includes("could not load")).length, 1);
  w.deps.bootstrap = async (label) => { w.loaded.add(label); return true; };
  await pass(w);
  w.loaded.delete(GATEWAY);
  w.deps.bootstrap = async () => false;
  await pass(w);
  assert.equal(w.logs.filter((m) => m.includes("could not load")).length, 2);
});

test("--dry-run bootstraps nothing, alerts nothing, writes nothing", async () => {
  const w = world({ loaded: without(TTS) });
  const result = await pass(w, { dryRun: true });
  assert.deepEqual(w.bootstraps, []);
  assert.equal(w.saved, null);
  assert.deepEqual(result.wouldLoad, [TTS]);
});
