// REQ-185: at apply time `orion-repair` lets a model id through only when Ollama says it is installed.
// A fake fetch stands in for /api/tags: nothing here reaches a real Ollama.
import test from "node:test";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import { installedOllamaTags, modelConfigIssues } from "../scripts/lib/orion-repair-models.mjs";

const here = dirname(fileURLToPath(import.meta.url));
const policy = await import(join(here, "../plugin/orion-control/dist/selfrepair.js"));
const primary = policy.OPERATIONAL_CONFIG["agents.defaults.model.primary"];
const fallbacks = policy.OPERATIONAL_CONFIG["agents.defaults.model.fallbacks"];
const boolSetting = Object.values(policy.OPERATIONAL_CONFIG).find((s) => s.kind === "boolean");

const tagsFetch = (names) => async (url) => {
  assert.equal(url, "http://127.0.0.1:11434/api/tags");
  return { ok: true, json: async () => ({ models: names.map((name) => ({ name })) }) };
};
const downFetch = async () => {
  throw new Error("connect ECONNREFUSED");
};
const issues = (setting, value, fetchImpl) => modelConfigIssues(policy, setting, value, fetchImpl);

test("lists the installed model names", async () => {
  assert.deepEqual(await installedOllamaTags(tagsFetch(["qwen3.5:9b", "llama3.2:3b"])), ["qwen3.5:9b", "llama3.2:3b"]);
});

test("an installed local model passes", async () => {
  assert.deepEqual(await issues(primary, "ollama/qwen3.5:9b", tagsFetch(["qwen3.5:9b"])), []);
  assert.deepEqual(await issues(fallbacks, ["ollama/qwen3.5:9b"], tagsFetch(["qwen3.5:9b"])), []);
});

test("a model missing from /api/tags is refused", async () => {
  const found = await issues(primary, "ollama/llama3.2:3b", tagsFetch(["qwen3.5:9b"]));
  assert.match(found.join(" "), /not installed/);
});

test("a cloud model is refused even when Ollama lists it by name", async () => {
  const found = await issues(primary, "anthropic/claude-sonnet-5", tagsFetch(["claude-sonnet-5"]));
  assert.notDeepEqual(found, []);
});

test("Ollama down refuses the change, failing closed", async () => {
  const found = await issues(primary, "ollama/qwen3.5:9b", downFetch);
  assert.deepEqual(found, ["cannot check which local models are installed, so the change is refused"]);
});

test("a bad /api/tags answer also fails closed", async () => {
  const bad = async () => ({ ok: false, json: async () => ({}) });
  assert.match((await issues(primary, "ollama/qwen3.5:9b", bad)).join(" "), /cannot check/);
  const noList = async () => ({ ok: true, json: async () => ({}) });
  assert.match((await issues(primary, "ollama/qwen3.5:9b", noList)).join(" "), /cannot check/);
});

test("a shape error is reported without asking Ollama", async () => {
  const found = await issues(primary, "anthropic/claude-sonnet-5", downFetch);
  assert.match(found.join(" "), /installed local model/);
});

test("settings that are not model ids never call Ollama", async () => {
  assert.deepEqual(await issues(boolSetting, true, downFetch), []);
});

test("an Ollama cloud model is refused even when /api/tags lists it", async () => {
  for (const name of ["gpt-oss:120b-cloud", "x:cloud"]) {
    const found = await issues(primary, `ollama/${name}`, tagsFetch([name]));
    assert.deepEqual(found, [`ollama/${name} runs in Ollama's cloud, not on this Mac`]);
  }
});

test("a missing tag matches the installed :latest, and the reverse", async () => {
  assert.deepEqual(await issues(primary, "ollama/nomic-embed-text", tagsFetch(["nomic-embed-text:latest"])), []);
  assert.deepEqual(await issues(primary, "ollama/x:latest", tagsFetch(["x:latest"])), []);
  assert.match((await issues(primary, "ollama/x", tagsFetch(["x:7b"]))).join(" "), /not installed/);
});
