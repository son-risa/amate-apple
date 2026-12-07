// 7 覧の元の file の目印（<欄>_mark）を、実装の在処（<欄> の file:行）に直す。在処は手で書かない。
// node site/requirements/places.ts [--check]
//   --check: 書き出さずに、今の file と同じかだけを見る（違えば 1）
// 目印は { file, find }（file の中にちょうど 1 回在る文字列）か、その配列。配列なら在処も配列にする。
// find が 1 回でないとき、パッチが変える上流の行を指すときは止める（lib.ts）。
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parseArgs } from "node:util";
import { type Mark, patchedLines, resolveMark, ROOT, Stop } from "./lib.ts";

export const SOURCES = ["rows.json", "screens.json", "settings.json", "external.json", "dmodel.json"];
const DATA = join(ROOT, "site/requirements/data");

function fill(x: unknown, patched: Map<string, Set<number>>, where: string): void {
  if (Array.isArray(x)) {
    x.forEach((v, i) => fill(v, patched, `${where}[${i}]`));
    return;
  }
  if (!x || typeof x !== "object") return;
  const o = x as Record<string, unknown>;
  const w = typeof o.id === "string" ? `${where} ${o.id}` : where;
  for (const key of Object.keys(o)) {
    if (!key.endsWith("_mark")) {
      fill(o[key], patched, `${w}.${key}`);
      continue;
    }
    const to = key.slice(0, -"_mark".length);
    const mark = o[key] as Mark | Mark[];
    o[to] = Array.isArray(mark)
      ? mark.map((m) => resolveMark(m, patched, `${w}.${key}`))
      : resolveMark(mark, patched, `${w}.${key}`);
  }
}

function main(): number {
  const { values } = parseArgs({ options: { check: { type: "boolean", default: false } } });
  const outs: Array<[string, string, string]> = [];
  try {
    const patched = patchedLines();
    for (const f of SOURCES) {
      const path = join(DATA, f);
      const before = readFileSync(path, "utf8");
      const data = JSON.parse(before);
      fill(data, patched, f);
      outs.push([path, before, `${JSON.stringify(data, null, 1)}\n`]);
    }
  } catch (e) {
    if (!(e instanceof Stop)) throw e;
    process.stderr.write(`赤: ${e.message}\n`);
    return 1;
  }
  const stale = outs.filter(([, before, after]) => before !== after);
  if (values.check) {
    for (const [f] of stale) process.stderr.write(`赤: ${f.slice(ROOT.length + 1)} の在処が目印と合わない（node site/requirements/places.ts で直す）\n`);
    if (stale.length) return 1;
    process.stdout.write("緑: 在処は目印と合う\n");
    return 0;
  }
  for (const [f, , after] of stale) writeFileSync(f, after);
  process.stdout.write(`在処を直した file: ${stale.length}\n`);
  return 0;
}

process.exit(main());
