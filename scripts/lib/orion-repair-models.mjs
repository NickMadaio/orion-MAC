/*
 Apply-time model check for `orion-repair` (REQ-185).

 The plan-time validator in `selfrepair.ts` has no network, so it only checks that
 a model id is shaped like `ollama/<name>`. Here, just before `openclaw config set`,
 we also ask Ollama which models are installed. If Ollama does not answer we refuse:
 a model change that cannot be checked is not made. Kept apart from
 `orion-repair-classify.mjs` (which runs its CLI on import) so a test can inject a fake fetch.
*/

const TAGS_URL = "http://127.0.0.1:11434/api/tags";
const TIMEOUT_MS = 3000;
const MODEL_KINDS = new Set(["model_id", "model_id_array"]);
export const CANNOT_CHECK =
  "cannot check which local models are installed, so the change is refused";

/** Names Ollama reports as installed. Throws if it cannot say. */
export async function installedOllamaTags(fetchImpl = fetch) {
  const response = await fetchImpl(TAGS_URL, { signal: AbortSignal.timeout(TIMEOUT_MS) });
  if (!response.ok) throw new Error(`ollama answered ${response.status}`);
  const body = await response.json();
  if (!Array.isArray(body?.models)) throw new Error("ollama gave no model list");
  return body.models.map((model) => model?.name).filter((name) => typeof name === "string");
}

/** Policy issues for a config value; model settings also need the installed list. */
export async function modelConfigIssues(policy, setting, value, fetchImpl = fetch) {
  if (!MODEL_KINDS.has(setting.kind)) return policy.validateConfigValue(setting, value);
  // A malformed id is refused on shape alone, without waiting on Ollama.
  const shape = policy.validateConfigValue(setting, value);
  if (shape.length > 0) return shape;
  try {
    return policy.validateConfigValue(setting, value, await installedOllamaTags(fetchImpl));
  } catch {
    return [CANNOT_CHECK];
  }
}
