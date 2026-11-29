import { GATEWAY_URL, OLLAMA_URL, PROBE_TIMEOUT_MS } from "./config.mjs";

async function httpOk(fetchImpl, url) {
  try {
    const res = await fetchImpl(url, { signal: AbortSignal.timeout(PROBE_TIMEOUT_MS) });
    return res.ok;
  } catch {
    return false;
  }
}

/** deps: { fetch, run(cmd, args) -> {code, stdout} }. Read-only; never throws. */
export async function probeAll({ fetch, run }) {
  const safe = async (cmd, args) => {
    try { return await run(cmd, args); } catch { return { code: 1, stdout: "" }; }
  };
  const [ollama, gateway, app, link] = await Promise.all([
    httpOk(fetch, `${OLLAMA_URL}/api/version`),
    httpOk(fetch, GATEWAY_URL),
    safe("/usr/bin/pgrep", ["-f", "Orion.app/Contents/MacOS/Orion"]).then((r) => r.code === 0),
    // The link is an SMAppService login item with a generated launchd label, so probe the process by name.
    safe("/usr/bin/pgrep", ["-x", "ORION Link"]).then((r) => r.code === 0),
  ]);
  return { ollama, gateway, app, link };
}
