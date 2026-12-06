// One pass of orion-revive. deps = { services(), exists(path), isLoaded(label), bootstrap(label) -> true | false | error text, now()?,
//   alert(text) (throws on failure), readState(), writeState(s), log(msg), home?, uid? }
import { join } from "node:path";

// The plist-backed ORION agents (BackgroundServices.swift) minus two on purpose: `dashboard` runs `open -na Orion`,
// so re-bootstrapping it would open a second app; the watchdog owns the app, link and Ollama.
export const LABELS = [
  "ai.openclaw.gateway",
  "com.nickmadaio.orion.tts",
  "com.nickmadaio.orion.voiceid",
  "com.nickmadaio.orion.remote",
  "com.nickmadaio.orion.watchdog",
  "com.nickmadaio.orion.ollama-env",
];
export const ALERT_AFTER_PASSES = 3;

export const ALERT_RETRY_BASE_MS = 60_000;
export const ALERT_RETRY_MAX_MS = 30 * 60_000;

// alertTries/retryAt back off a failing alert script (webhook off, no network) instead of hammering it every pass.
export const emptyState = () => ({ fails: 0, alerted: false, pending: null, down: [], alertTries: 0, retryAt: 0 });

// Saved file over defaults; the guards only stop a corrupt file from crashing a pass.
export function normaliseState(raw) {
  const s = { ...emptyState(), ...(raw && typeof raw === "object" ? raw : {}) };
  return {
    ...s,
    fails: Number(s.fails) || 0,
    alertTries: Number(s.alertTries) || 0,
    retryAt: Number(s.retryAt) || 0,
    down: Array.isArray(s.down) ? s.down : [],
  };
}

const shortName = (label) => label.split(".").pop();

// The user's off switches. An unreadable file means "nothing off", the same reading the watchdog uses.
function wanted(services) {
  const disabled = Array.isArray(services?.disabled) ? services.disabled : [];
  return LABELS.filter((l) => !disabled.includes(l));
}

/** Pure: the next state after a pass, given which labels are still unloaded. */
export function nextState(prev, stillDown) {
  if (stillDown.length === 0) {
    const pending = prev.alerted ? "back" : prev.pending === "down" ? null : prev.pending;
    return { ...prev, fails: 0, pending, down: [] };
  }
  const fails = prev.fails + 1;
  const raise = fails >= ALERT_AFTER_PASSES && !prev.alerted && prev.pending !== "down";
  return { ...prev, fails, pending: raise ? "down" : prev.pending, down: stillDown };
}

const messageFor = (state) => state.pending === "down"
  ? `ORION is down: ${state.down.map(shortName).join(", ")} not loaded. revive could not reload.`
  : "ORION is back: every background service is loaded again.";

// A failed alert leaves `pending` set and waits 1, 2, 4 ... min (cap 30) before the next try; success clears it.
async function flush(state, deps, now) {
  if (!state.pending || now < state.retryAt) return state;
  try {
    await deps.alert(messageFor(state));
    return { ...state, pending: null, alerted: state.pending === "down", alertTries: 0, retryAt: 0 };
  } catch (error) {
    const wait = Math.min(ALERT_RETRY_BASE_MS * 2 ** state.alertTries, ALERT_RETRY_MAX_MS);
    deps.log(`alert failed, retry in ${wait / 60_000} min: ${error.message}`);
    return { ...state, alertTries: state.alertTries + 1, retryAt: now + wait };
  }
}

// `bootstrap` may report failure while the job is in fact loaded (already loaded / in progress, exit 5 or 37), so a
// failure is only believed after a re-check. A label that was already down last pass is not logged again.
async function bootstrapMissing(deps, labels, alreadyDown) {
  const failed = [];
  for (const label of labels) {
    const result = await deps.bootstrap(label);
    if (result === true || (await deps.isLoaded(label))) { deps.log(`loaded ${label}`); continue; }
    failed.push(label);
    if (!alreadyDown.includes(label)) deps.log(`could not load ${label}${typeof result === "string" ? `: ${result}` : ""}`);
  }
  return failed;
}

export async function runPass(deps, { dryRun = false } = {}) {
  const services = await deps.services();
  const now = deps.now ? deps.now() : Date.now();
  if (services?.shutdown === true) {
    // The user stopped ORION on purpose. Forget the outage so it cannot leak into the next one. A landed "down" alert
    // is cleared without a "back" message: "ORION is back" would be false while it is deliberately off.
    if (!dryRun) await deps.writeState(emptyState());
    return { suspended: "shutdown", wouldLoad: [], stillDown: [] };
  }
  const home = deps.home ?? "";
  const candidates = wanted(services).filter((l) => deps.exists(join(home, "Library/LaunchAgents", `${l}.plist`)));
  const missing = [];
  for (const label of candidates) if (!(await deps.isLoaded(label))) missing.push(label);
  if (dryRun) return { suspended: null, wouldLoad: missing, stillDown: [] };

  const prev = normaliseState(await deps.readState());
  const stillDown = await bootstrapMissing(deps, missing, prev.down);
  const next = await flush(nextState(prev, stillDown), deps, now);
  await deps.writeState(next);
  return { suspended: null, wouldLoad: missing, stillDown };
}
