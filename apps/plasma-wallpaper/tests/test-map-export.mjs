import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import { CONTINENT_TINTS } from "../../screensaver-web/src/continent-style.js";
import { continentForFeature } from "../../screensaver-web/src/country-continent.js";
import { generateWorldMap } from "../tools/export-map.mjs";

const asset = new URL("../package/contents/images/world-map.svg", import.meta.url);
const source = new URL("../../screensaver-web/assets/world-110m.json", import.meta.url);
const { geometries } = JSON.parse(readFileSync(source, "utf8")).objects.countries;
const svg = readFileSync(asset, "utf8");
const countries = [...svg.matchAll(/<path fill="([^"]+)" d="([^"]+)"\/>/g)];
const viewWidth = Number(svg.match(/viewBox="0 0 (\d+) \d+"/)?.[1]);

function subpaths(d) {
  return d.split("M").slice(1).map((part) => part.replace(/Z$/, "").split("L").map(
    (pair) => pair.split(" ").map(Number),
  ));
}

test("the committed asset is deterministic and has no external resources", () => {
  const generated = generateWorldMap();
  assert.equal(generated, generateWorldMap());
  assert.equal(svg, generated, "Regenerate with tools/export-map.mjs");
  assert.doesNotMatch(svg, /<(?:script|style|filter|animate|image|use)\b|\b(?:href|style|filter)\s*=/);
  assert.doesNotMatch(svg, /url\((?!#)/);
});

test("every country has one path in its original continent tint, alongside the graticule", () => {
  assert.equal(countries.length, geometries.length);
  assert.equal(new Set(countries.map(([, , d]) => d)).size, geometries.length);
  for (const [index, [, fill]] of countries.entries()) {
    const country = geometries[index];
    assert.equal(fill, CONTINENT_TINTS[continentForFeature(country)].base, country.properties.name);
  }
  assert.equal([...svg.matchAll(/<path d="/g)].length, 18);
});

test("Fiji and Russia keep closed fragments on both sides of the dateline", () => {
  for (const id of ["242", "643"]) {
    const index = geometries.findIndex((country) => country.id === id);
    const rings = subpaths(countries[index][2]);
    const label = geometries[index].properties.name;
    assert(rings.some((ring) => ring.every(([x]) => x < viewWidth / 4)), `${label}: missing western edge`);
    assert(rings.some((ring) => ring.every(([x]) => x > viewWidth * 3 / 4)), `${label}: missing eastern edge`);
    for (const ring of rings) {
      assert(ring.length >= 4, `${label}: degenerate fragment`);
      assert.deepEqual(ring[0], ring.at(-1), `${label}: coastline does not close`);
      for (let i = 1; i < ring.length; i++) {
        assert(Math.abs(ring[i][0] - ring[i - 1][0]) < viewWidth / 10, `${label}: line crosses the map`);
      }
    }
  }
});

test("only Antarctica's horizontal south edge spans more than half the map", () => {
  const longEdges = [];
  for (const [index, [, , d]] of countries.entries()) {
    for (const ring of subpaths(d)) {
      for (const [i, [x, y]] of ring.entries()) {
        const [nextX, nextY] = ring[(i + 1) % ring.length];
        if (Math.abs(x - nextX) > viewWidth / 2) {
          longEdges.push([geometries[index].id, y === nextY]);
        }
      }
    }
  }
  assert.deepEqual(longEdges, [["010", true]]);
});
