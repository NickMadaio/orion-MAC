import test from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { toggleOn } from "../scripts/lib/toggles.mjs";

test("a missing toggles file or key means on; a false key means off", () => {
  const dir = mkdtempSync(join(tmpdir(), "orion-toggles-"));
  try {
    assert.equal(toggleOn("bedtimeLock", dir), true);
    writeFileSync(join(dir, "toggles.json"), JSON.stringify({ bedtimeLock: false }));
    assert.equal(toggleOn("bedtimeLock", dir), false);
    assert.equal(toggleOn("somethingElse", dir), true);
  } finally { rmSync(dir, { recursive: true, force: true }); }
});

test("the bedtime guard does nothing while the Settings switch is off", () => {
  const dir = mkdtempSync(join(tmpdir(), "orion-toggles-guard-"));
  try {
    writeFileSync(join(dir, "toggles.json"), JSON.stringify({ bedtimeLock: false }));
    const r = spawnSync(process.execPath, [new URL("../scripts/orion-bedtime-shutdown", import.meta.url).pathname, "guard", "--json"], { env: { ...process.env, ORION_CONTROLLED_DIR: dir }, encoding: "utf8" });
    const out = JSON.parse(r.stdout.trim().split("\n").at(-1));
    assert.equal(out.action, "off");
  } finally { rmSync(dir, { recursive: true, force: true }); }
});
