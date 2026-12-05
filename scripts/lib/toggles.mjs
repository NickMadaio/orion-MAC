// Feature switches set from Settings › Night & games (NightGameSettings.swift writes toggles.json). Missing file or key = on.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { controlledDir } from "./clock.mjs";

export function toggleOn(name, dir = controlledDir()) {
  try {
    const value = JSON.parse(readFileSync(join(dir, "toggles.json"), "utf8"))[name];
    return typeof value === "boolean" ? value : true;
  } catch { return true; }
}
