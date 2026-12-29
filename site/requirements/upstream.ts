// Copies, from AMATE's table of web entrances and the promises that hold them
// (deploy/layers/amate/six-lists/links/route-promises.json in son-risa/amate), the routes this app calls,
// into data/upstream-routes.json. req-tools links.ts reads that file as `upstream`: a route of routes.md
// held there by at least one AMATE promise is AMATE's promise, not a hole of this app.
//
// node site/requirements/upstream.ts <route-promises.json> <amate commit sha>
//
// Only "<METHOD> <path>" keys are kept, and only those whose path has the shape of a path in routes.md
// (a whole ":name" segment matches any name, as in links.ts). Run it again after taking in a newer AMATE.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./lib.ts";

const [file, commit] = process.argv.slice(2);
if (!file || !commit || !/^[0-9a-f]{40}$/.test(commit)) {
  process.stderr.write("usage: node site/requirements/upstream.ts <route-promises.json> <amate commit sha (40 hex)>\n");
  process.exit(2);
}

const shapeOf = (path: string): string =>
  path
    .split("/")
    .map((s) => (/^:[^:]+$/.test(s) ? ":" : s))
    .join("/");

const called = new Set(
  readFileSync(join(ROOT, "site/requirements/routes.md"), "utf8")
    .split("\n")
    .map((l) => l.match(/^\| `([^`]+)` \|/)?.[1])
    .filter((p): p is string => p !== undefined)
    .map(shapeOf),
);
if (!called.size) throw new Error("routes.md has no routes");

const table = JSON.parse(readFileSync(file, "utf8")).routes as Record<string, { promises?: unknown }>;
const routes: Record<string, { promises: string[] }> = {};
for (const [key, v] of Object.entries(table).sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0))) {
  const m = key.match(/^([A-Z]+) (\S+)$/);
  if (!m || !called.has(shapeOf(m[2]!))) continue;
  const ps = Array.isArray(v?.promises) ? v.promises.filter((x): x is string => typeof x === "string") : [];
  routes[key] = { promises: ps };
}

const out = { source: { repo: "son-risa/amate", commit }, routes };
writeFileSync(join(ROOT, "site/requirements/data/upstream-routes.json"), JSON.stringify(out, null, 2) + "\n");
const held = Object.values(routes).filter((r) => r.promises.length).length;
process.stdout.write(`wrote ${Object.keys(routes).length} routes (${held} held by a promise) from son-risa/amate@${commit.slice(0, 7)}\n`);
