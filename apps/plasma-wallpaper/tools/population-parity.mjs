import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { fmtInt, fmtSigned } from "../../screensaver-web/src/formatters.js";
import { STATIC_ANCHOR } from "../../screensaver-web/src/population.js";
import { dailyCounts, worldNow } from "../../screensaver-web/src/simulation.js";

const anchorInput = new URL("../../../shared/population-anchor.json", import.meta.url);
const codeDirectory = new URL("../package/contents/code/", import.meta.url);
const anchorOutput = new URL("population-anchor.mjs", codeDirectory);

function renderAnchor() {
  const { baselinePopulation, baselineTimestamp, birthsPerSecond, deathsPerSecond } =
    JSON.parse(readFileSync(anchorInput, "utf8"));
  assert(Number.isSafeInteger(baselinePopulation) && baselinePopulation >= 0, "Invalid baseline population");
  assert(
    typeof baselineTimestamp === "string" && baselineTimestamp.endsWith("Z") &&
      Number.isFinite(Date.parse(baselineTimestamp)),
    "Expected a UTC baseline timestamp",
  );
  assert(
    [birthsPerSecond, deathsPerSecond].every((rate) => Number.isFinite(rate) && rate >= 0),
    "Expected finite, non-negative demographic rates",
  );

  const data = { baselinePopulation, baselineTimestamp, birthsPerSecond, deathsPerSecond };
  return "// Generated from shared/population-anchor.json by population-parity.mjs. Do not edit.\n\n" +
    `export const anchor = Object.freeze(${JSON.stringify(data, null, 2)});\n`;
}

function referenceReading([tag, timestampMs]) {
  const population = worldNow(timestampMs);
  const daily = dailyCounts(timestampMs);

  return {
    tag,
    timestampMs,
    raw: { population, ...daily },
    formatted: {
      population: fmtInt(population),
      birthsToday: fmtInt(Math.floor(daily.birthsToday)),
      deathsToday: fmtInt(Math.floor(daily.deathsToday)),
      netToday: fmtSigned(Math.floor(daily.netToday)),
    },
  };
}

function renderReference() {
  const baseline = STATIC_ANCHOR.baselineTimestampMs;
  const rollover = Date.parse("2026-07-01T00:00:00Z");
  const rows = [
    ["before baseline", baseline - 1],
    ["at baseline", baseline],
    ["after baseline", baseline + 1],
    ["one second after baseline", baseline + 1000],
    ["below world rounding boundary", baseline + 24999],
    ["at world rounding boundary", baseline + 25000],
    ["above world rounding boundary", baseline + 25001],
    ["below daily birth boundary", baseline + 233],
    ["above daily birth boundary", baseline + 234],
    ["below daily death boundary", baseline + 485],
    ["above daily death boundary", baseline + 486],
    ["below daily net boundary", baseline + 450],
    ["above daily net boundary", baseline + 451],
    ["before UTC rollover", rollover - 1],
    ["UTC rollover", rollover],
    ["after UTC rollover", rollover + 1],
    ["leap day", Date.parse("2028-02-29T12:00:00Z")],
    ["far future", Date.parse("2100-01-01T12:00:00.123Z")],
  ];
  const clockChanges = [
    ["initial reading", rollover - 1],
    ["clock jumps forward", rollover + 90000000],
    ["clock jumps backward past baseline", baseline - 1],
    ["clock returns to initial time", rollover - 1],
  ];

  return `export const rows = ${JSON.stringify(rows.map(referenceReading))};\n` +
    `export const clockChanges = ${JSON.stringify(clockChanges.map(referenceReading))};\n`;
}

function verifyParity(expectedAnchor) {
  assert.equal(
    readFileSync(anchorOutput, "utf8"),
    expectedAnchor,
    "The Plasma anchor is stale; rerun population-parity.mjs with --write-anchor",
  );

  const scratch = mkdtempSync(join(tmpdir(), "pulse-population-"));
  try {
    const tests = join(scratch, "tests");
    cpSync(codeDirectory, join(scratch, "package", "contents", "code"), { recursive: true });
    cpSync(new URL("../tests/", import.meta.url), tests, { recursive: true });
    writeFileSync(join(tests, "web-reference.mjs"), renderReference(), "utf8");

    const result = spawnSync("qmltestrunner6", ["-input", tests], {
      env: { ...process.env, QT_QPA_PLATFORM: "offscreen", TZ: "America/New_York" },
      stdio: "inherit",
    });
    if (result.error) throw result.error;
    if (result.signal) throw new Error(`qmltestrunner6 terminated by ${result.signal}`);
    process.exitCode = result.status;
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}

const args = process.argv.slice(2);
if (args.length === 1 && args[0] === "--write-anchor") {
  writeFileSync(anchorOutput, renderAnchor(), "utf8");
} else if (args.length === 0) {
  verifyParity(renderAnchor());
} else {
  throw new Error("Usage: node population-parity.mjs [--write-anchor]");
}
