// One pass of orion-revive. deps = { services(), exists(path), isLoaded(label), bootstrap(label) -> bool,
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

export const emptyState = () => ({ fails: 0, alerted: false, pending: null, down: [] });

export function normaliseState(raw) {
  const s = raw && typeof raw === "object" ? raw : {};
  return {
    fails: Number.isInteger(s.fails) && s.fails >= 0 ? s.fails : 0,
    alerted: s.alerted === true,
    pending: s.pending === "down" || s.pending === "back" ? s.pending : null,
    down: Array.isArray(s.down) ? s.down.filter((l) => typeof l === "string") : [],
  };
}

const shortName = (label) => label.replace(/^(ai\.openclaw|com\.nickmadaio\.orion)\./, "");

// The user's off switches. An unreadable file means "nothing off", the same reading the watchdog uses.
function wanted(services) {
  const disabled = Array.isArray(services?.disabled) ? services.disabled : [];
  return LABELS.filter((l) => !disabled.includes(l));
}

/** Pure: the next state after a pass, given which labels are still unloaded. */
export function nextState(prev, stillDown) {
  if (stillDown.length === 0) {
    const pending = prev.alerted ? "back" : prev.pending === "down" ? null : prev.pending;
    return { fails: 0, alerted: prev.alerted, pending, down: [] };
  }
  const fails = prev.fails + 1;
  const raise = fails >= ALERT_AFTER_PASSES && !prev.alerted && prev.pending !== "down";
  return { fails, alerted: prev.alerted, pending: raise ? "down" : prev.pending, down: stillDown };
}

const messageFor = (state) => state.pending === "down"
  ? `ORION is down: ${state.down.map(shortName).join(", ")} not loaded. revive could not load ${state.down.length > 1 ? "them" : "it"}.`
  : "ORION is back: every background service is loaded again.";

// A failed alert leaves `pending` set, so the next pass tries again; success clears it.
async function flush(state, deps) {
  if (!state.pending) return state;
  try {
    await deps.alert(messageFor(state));
    return { ...state, pending: null, alerted: state.pending === "down" };
  } catch (error) {
    deps.log(`alert failed, will retry: ${error.message}`);
    return state;
  }
}

async function bootstrapMissing(deps, labels) {
  const failed = [];
  for (const label of labels) {
    const ok = await deps.bootstrap(label);
    deps.log(`${ok ? "loaded" : "could not load"} ${label}`);
    if (!ok) failed.push(label);
  }
  return failed;
}

export async function runPass(deps, { dryRun = false } = {}) {
  const services = await deps.services();
  if (services?.shutdown === true) return { suspended: "shutdown", wouldLoad: [], stillDown: [] };
  const home = deps.home ?? "";
  const candidates = wanted(services).filter((l) => deps.exists(join(home, "Library/LaunchAgents", `${l}.plist`)));
  const missing = [];
  for (const label of candidates) if (!(await deps.isLoaded(label))) missing.push(label);
  if (dryRun) return { suspended: null, wouldLoad: missing, stillDown: [] };

  const stillDown = await bootstrapMissing(deps, missing);
  const prev = normaliseState(await deps.readState());
  const next = await flush(nextState(prev, stillDown), deps);
  await deps.writeState(next);
  return { suspended: null, wouldLoad: missing, stillDown };
}
