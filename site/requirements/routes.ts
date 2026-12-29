// アプリが AMATE に出す要求の目録（routes.md）と、それから作る外部の物×処理（data/xops.json）を、Swift のコードから作る。
// node site/requirements/routes.ts [--check]
//   --check: 書き出さずに、今の file と同じかだけを見る（違えば 1）
//
// 目録の鍵は道だけ（method は決めない）。道は次の 2 つから拾う。
//   - 文字列の literal で "api/" か "auth/" で始まるもの、または client の fetch・request などの最初の引数の literal
//     （補間 \(…) は :id にする。補間が `条件 ? "a" : "b"` なら a と b の 2 本にする）
//   - 変数に足して組む道（path + "/ingestion" など）は literal から拾えないので、data/routes-extra.json に目印で書く
//     （末尾が変数の literal を extra で書き分けたときは、その literal を replaced に目印で書いて外す）
// 呼ぶ所の行をパッチが変えるときは止める（在処が作ったアプリの行とずれるため）。
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parseArgs } from "node:util";
import { checkUnpatched, type Mark, patchedLines, resolveMark, ROOT, Stop, UPSTREAM } from "./lib.ts";

type Json = Record<string, any>;
type Site = { path: string; at: string };

const SOURCES = [UPSTREAM, "Amate"];
const CALLS = /(?:\.|\b)(?:fetch|request|send|sendDetached|stream|upload)\(\s*$/;
const DATA = join(ROOT, "site/requirements/data");

/** Swift の 1 file から文字列の literal を拾う。複数行の literal と注記は飛ばす。 */
export function literals(text: string): Array<{ line: number; alts: string[]; before: string }> {
  const out: Array<{ line: number; alts: string[]; before: string }> = [];
  let i = 0;
  let line = 1;
  const n = text.length;
  // i は開きの " の次。閉じの " の次を返し、補間を :id か 2 つの文字列に直した形を alts に入れる
  const scan = (): { end: number; alts: string[] } => {
    let alts = [""];
    while (i < n) {
      const c = text[i]!;
      if (c === "\n") return { end: i, alts: [] }; // 閉じない literal は拾わない
      if (c === '"') {
        i++;
        return { end: i, alts };
      }
      if (c === "\\" && text[i + 1] === "(") {
        i += 2;
        const start = i;
        let depth = 1;
        while (i < n && depth > 0) {
          const d = text[i]!;
          if (d === '"') {
            i++;
            scan();
            continue;
          }
          if (d === "(") depth++;
          if (d === ")") depth--;
          if (d === "\n") line++;
          i++;
        }
        const body = text.slice(start, i - 1);
        const choice = body.match(/^[^"?]+\?\s*"([^"\\]*)"\s*:\s*"([^"\\]*)"\s*$/);
        const parts = choice ? [choice[1]!, choice[2]!] : [":id"];
        alts = alts.flatMap((a) => parts.map((p) => a + p));
        continue;
      }
      if (c === "\\") {
        alts = alts.map((a) => a + text[i + 1]);
        i += 2;
        continue;
      }
      alts = alts.map((a) => a + c);
      i++;
    }
    return { end: i, alts: [] };
  };
  while (i < n) {
    const c = text[i]!;
    if (c === "\n") {
      line++;
      i++;
    } else if (c === "/" && text[i + 1] === "/") {
      while (i < n && text[i] !== "\n") i++;
    } else if (c === "/" && text[i + 1] === "*") {
      const end = text.indexOf("*/", i + 2);
      const stop = end === -1 ? n : end + 2;
      line += text.slice(i, stop).split("\n").length - 1;
      i = stop;
    } else if (text.startsWith('"""', i)) {
      const end = text.indexOf('"""', i + 3);
      const stop = end === -1 ? n : end + 3;
      line += text.slice(i, stop).split("\n").length - 1;
      i = stop;
    } else if (c === '"') {
      const at = line;
      const before = text.slice(Math.max(0, i - 40), i);
      i++;
      const r = scan();
      if (r.alts.length) out.push({ line: at, alts: r.alts, before });
    } else {
      i++;
    }
  }
  return out;
}

const isPath = (s: string, before: string): boolean =>
  /^(?:api|auth)\/[^\s]*$/.test(s) || (CALLS.test(before) && /^[a-z][a-z0-9-]*(?:\/[^\s]*)?$/.test(s));

const swiftFiles = (dir: string): string[] =>
  readdirSync(join(ROOT, dir), { recursive: true, withFileTypes: true })
    .filter((e) => e.isFile() && e.name.endsWith(".swift"))
    .map((e) => join(e.parentPath.slice(ROOT.length + 1), e.name))
    .sort();

export function collect(patched: Map<string, Set<number>>): Map<string, string[]> {
  const sites: Site[] = [];
  for (const dir of SOURCES) {
    for (const file of swiftFiles(dir)) {
      for (const lit of literals(readFileSync(join(ROOT, file), "utf8"))) {
        for (const s of lit.alts) {
          if (!isPath(s, lit.before)) continue;
          checkUnpatched(file, lit.line, lit.line, patched, `目録 ${s}`);
          sites.push({ path: `/${s.split("?")[0]}`, at: `${file}:${lit.line}` });
        }
      }
    }
  }
  const data = JSON.parse(readFileSync(join(DATA, "routes-extra.json"), "utf8"));
  const extra: Array<{ path: string; mark: Mark }> = data.extra;
  for (const x of extra) sites.push({ path: x.path, at: resolveMark(x.mark, patched, `routes-extra ${x.path}`) });
  // A literal whose last segment is a variable (mutate(action) and the like) reads as ":id".
  // When extra lists each real route it builds, drop the literal's own site.
  const replaced: Array<{ path: string; mark: Mark }> = data.replaced ?? [];
  for (const r of replaced) {
    const at = resolveMark(r.mark, patched, `routes-extra replaced ${r.path}`);
    const i = sites.findIndex((s) => s.path === r.path && s.at === at);
    if (i === -1) throw new Stop(`routes-extra replaced: ${r.path} is not read at ${at}`);
    sites.splice(i, 1);
  }
  const byPath = new Map<string, string[]>();
  for (const s of sites) byPath.set(s.path, [...new Set([...(byPath.get(s.path) ?? []), s.at])]);
  return new Map([...byPath].sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0)));
}

export function renderRoutes(routes: Map<string, string[]>): string {
  return [
    "# AMATE に出す要求の目録",
    "",
    "`site/requirements/routes.ts` が Swift のコードから作る（手で直さない）。鍵は道だけで、method は書かない。",
    "呼ぶ所は commit された上流の写し（`upstream/qm-ios/QM/`）と `Amate/` の行で、パッチが変える行は指さない。",
    "",
    "| 道 | 呼ぶ所 |",
    "|---|---|",
    ...[...routes].map(([p, at]) => `| \`${p}\` | ${at.join(", ")} |`),
    "",
  ].join("\n");
}

/** 外部の物×処理。目録の道ごとに 1 行。手で書く例外（data/xops-manual.json）は、道の行を上書きするか、道の無い行を足す。 */
export function buildXops(routes: Map<string, string[]>, manual: Json, external: Json): Json {
  const systems = new Map<string, string>(external.XS.map((x: Json) => [x.id, x.name]));
  const byPath = new Map<string, Json>();
  for (const m of manual.rows) {
    if (m.path === undefined) continue;
    if (!routes.has(m.path)) throw new Stop(`xops-manual: 道 ${m.path} が目録に無い`);
    if (byPath.has(m.path)) throw new Stop(`xops-manual: 道 ${m.path} が 2 度ある`);
    byPath.set(m.path, m);
  }
  const common = manual.common;
  const rows: Json[] = [];
  let n = 0;
  const id = (): string => `XO-${String(++n).padStart(3, "0")}`;
  for (const [path, at] of routes) {
    const m = byPath.get(path) ?? {};
    const system = m.system ?? common.system;
    rows.push({
      id: id(),
      system,
      system_name: systems.get(system) ?? "?",
      object: m.object ?? `\`${path}\``,
      verb: m.verb ?? common.verb,
      tool: at.join(", "),
      routes: [{ path }],
      ...(m.gate === undefined ? {} : { gate: m.gate }),
      ...(m.external_gate === undefined ? {} : { external_gate: m.external_gate }),
      ...(m.destination === undefined ? {} : { destination: m.destination }),
      a_ops: m.a_ops ?? [],
      certainty: m.certainty ?? common.certainty,
      ...(m.note === undefined ? {} : { note: m.note }),
    });
  }
  const patched = patchedLines();
  for (const m of manual.rows.filter((r: Json) => r.path === undefined)) {
    rows.push({
      id: id(),
      system: m.system,
      system_name: systems.get(m.system) ?? "?",
      object: m.object,
      verb: m.verb,
      tool: m.tool_mark.map((x: Mark) => resolveMark(x, patched, `xops-manual ${m.object}`)).join(", "),
      gate: m.gate,
      external_gate: m.external_gate,
      destination: m.destination,
      a_ops: m.a_ops ?? [],
      certainty: m.certainty,
      ...(m.note === undefined ? {} : { note: m.note }),
    });
  }
  for (const r of rows) if (!systems.has(r.system)) throw new Stop(`${r.id}: 外部システム ${r.system} が external.json に無い`);
  // 操作 → 外部システム、外部システム → 操作。xops の a_ops から導き、元の file には書かない
  const opext: Record<string, string[]> = {};
  for (const r of rows) for (const o of r.a_ops) opext[o] = [...new Set([...(opext[o] ?? []), r.system])].sort();
  const parents: Record<string, string[]> = {};
  for (const [o, xs] of Object.entries(opext)) for (const x of xs) parents[x] = [...(parents[x] ?? []), o].sort();
  return {
    _note: "routes.ts が routes.md・xops-manual.json・external.json から作る（手で直さない）",
    XOR_COMMON: { gate: common.gate, external_gate: common.external_gate, destination: common.destination },
    XOR: rows,
    OPEXT: Object.fromEntries(Object.entries(opext).sort()),
    XS_PARENTS: Object.fromEntries(Object.entries(parents).sort()),
  };
}

function main(): number {
  const { values } = parseArgs({ options: { check: { type: "boolean", default: false } } });
  const read = (f: string): Json => JSON.parse(readFileSync(join(DATA, f), "utf8"));
  let md: string;
  let xops: string;
  try {
    const routes = collect(patchedLines());
    md = renderRoutes(routes);
    xops = `${JSON.stringify(buildXops(routes, read("xops-manual.json"), read("external.json")), null, 1)}\n`;
  } catch (e) {
    if (!(e instanceof Stop)) throw e;
    process.stderr.write(`赤: ${e.message}\n`);
    return 1;
  }
  const outs: Array<[string, string]> = [
    [join(ROOT, "site/requirements/routes.md"), md],
    [join(DATA, "xops.json"), xops],
  ];
  if (values.check) {
    const stale = outs.filter(([f, body]) => {
      try {
        return readFileSync(f, "utf8") !== body;
      } catch {
        return true;
      }
    });
    for (const [f] of stale) process.stderr.write(`赤: ${f.slice(ROOT.length + 1)} が古い（node site/requirements/routes.ts で作り直す）\n`);
    if (stale.length) return 1;
    process.stdout.write("緑: 目録と外部の物×処理は今のコードと同じ\n");
    return 0;
  }
  for (const [f, body] of outs) writeFileSync(f, body);
  process.stdout.write(`目録 ${md.split("\n").filter((l) => l.startsWith("| `")).length} 本を書いた\n`);
  return 0;
}

process.exit(main());
