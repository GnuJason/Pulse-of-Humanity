import { anchor } from "./population-anchor.mjs";

const MS_PER_SECOND = 1000;
const baselineTimestampMs = Date.parse(anchor.baselineTimestamp);
const netPerSecond = anchor.birthsPerSecond - anchor.deathsPerSecond;

export function calculate(timestampMs) {
  if (!Number.isFinite(timestampMs)) {
    throw new RangeError("Population requires a finite epoch timestamp in milliseconds");
  }

  const date = new Date(timestampMs);
  const midnight = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate());
  if (!Number.isFinite(midnight)) {
    throw new RangeError("Population timestamp is outside the supported date range");
  }

  const elapsed = Math.max(0, (timestampMs - baselineTimestampMs) / MS_PER_SECOND);
  const secondsToday = Math.max(0, (timestampMs - midnight) / MS_PER_SECOND);

  return {
    population: anchor.baselinePopulation + elapsed * netPerSecond,
    birthsToday: secondsToday * anchor.birthsPerSecond,
    deathsToday: secondsToday * anchor.deathsPerSecond,
    netToday: secondsToday * netPerSecond,
  };
}

export function format(metrics) {
  const locale = Qt.locale("en_US");
  const grouped = (integer) => integer.toLocaleString(locale, "f", 0);
  const net = Math.floor(metrics.netToday);

  return {
    population: grouped(Math.round(metrics.population)),
    birthsToday: grouped(Math.floor(metrics.birthsToday)),
    deathsToday: grouped(Math.floor(metrics.deathsToday)),
    netToday: (net >= 0 ? "+" : "") + grouped(net),
  };
}
