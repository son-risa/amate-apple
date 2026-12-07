// 7 覧のデータを確かめる。食い違いが 1 つでもあれば 1 で終わる。
// node site/requirements/check.ts
// 在処と経路の目録が目印・コードと合うかは places.ts --check と routes.ts --check が見る。ここは id の結びと値の形を見る。
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./lib.ts";

type Json = Record<string, any>;

const DATA = join(ROOT, "site/requirements/data");
const read = (f: string): any => JSON.parse(readFileSync(join(DATA, f), "utf8"));
const ROWS: Json[] = read("rows.json").ROWS;
const SC: Json = read("screens.json");
const STF: Json = read("settings.json");
const EX: Json = read("external.json");
const XJ: Json = read("xops.json");
const DM: Json = read("dmodel.json");
const TJ: Json[] = read("steps.json");
const CFG: Json = read("config.json");
const RD: Json[] = read("details.json").RD;
const NF: Json[] = read("nonfunctional.json").NF;

const errors: string[] = [];
const fail = (msg: string): void => {
  errors.push(msg);
};
const unique = (name: string, ids: string[]): Set<string> => {
  const seen = new Set<string>();
  for (const id of ids) {
    if (seen.has(id)) fail(`${name}: ${id} が 2 度ある`);
    seen.add(id);
  }
  return seen;
};
const mustHave = (where: string, set: Set<string>, id: string, what: string): void => {
  if (!set.has(id)) fail(`${where}: ${what} ${id} が無い`);
};

const ops = unique("ROWS", ROWS.map((r) => r.id));
const screens = unique("SCREENS", SC.SCREENS.map((s: Json) => s.id));
const settings = unique("ST", STF.ST.map((s: Json) => s.id));
const settingNames = unique("ST の名", STF.ST.map((s: Json) => s.name));
const systems = unique("XS", EX.XS.map((x: Json) => x.id));
const xops = unique("XOR", XJ.XOR.map((x: Json) => x.id));
const tables = unique("DMR の名", DM.DMR.map((t: Json) => t.id));
const dids = unique("DMR の id", DM.DMR.map((t: Json) => t.did));
const pids = new Set<string>(ROWS.flatMap((r) => r.children.map((_: Json, i: number) => `${r.id}#${i + 1}`)));

// 1. routes.md の道が、外部の物×処理の routes にちょうど 1 回ずつ在る
const listed = readFileSync(join(ROOT, "site/requirements/routes.md"), "utf8")
  .split("\n")
  .map((line) => line.match(/^\| `([^`]+)` \|/))
  .filter((m): m is RegExpMatchArray => m !== null)
  .map((m) => m[1]!);
const listedSet = unique("routes.md", listed);
const used = new Map<string, number>();
for (const x of XJ.XOR) {
  for (const r of x.routes ?? []) {
    used.set(r.path, (used.get(r.path) ?? 0) + 1);
    if (!listedSet.has(r.path)) fail(`${x.id}: 道 ${r.path} が routes.md に無い`);
  }
}
for (const p of listed) {
  const n = used.get(p) ?? 0;
  if (n !== 1) fail(`routes.md の ${p} が外部の物×処理に ${n} 回ある`);
}

// 2. 権限のマス。誰の列は config.json の actors（relations は使わない）
const CELLS = new Set(["可", "断", "条件つき", "該当しない", "口無し", "未確認", "入口で違う"]);
const count = CFG.actors.length;
for (const a of CFG.actors) if (a.relations) fail(`config.json: ${a.key} が relations を持つ（このアプリは関係の列を使わない）`);
for (const r of ROWS) {
  const rc: string[] | undefined = r.cells;
  if (!rc) fail(`${r.id}: マスが無い`);
  else if (rc.length !== count) fail(`${r.id}: マスが ${rc.length} 個（${count} 個のはず）`);
  for (const v of rc ?? []) if (!CELLS.has(v)) fail(`${r.id}: マスの値 ${v}`);
  for (const [i, c] of r.children.entries()) {
    if (!c.cells) continue;
    if (!Array.isArray(c.show)) fail(`${r.id}#${i + 1}: cells があるのに show が無い`);
    if (c.cells.length !== count) fail(`${r.id}#${i + 1}: マスが ${c.cells.length} 個`);
    c.cells.forEach((v: string, j: number) => {
      if (!CELLS.has(v)) fail(`${r.id}#${i + 1}: マスの値 ${v}`);
    });
  }
}

// 3. 結び
for (const s of SC.SCREENS) {
  for (const o of s.ops ?? []) mustHave(`画面 ${s.id}`, ops, o, "操作");
  for (const o of s.opens ?? []) mustHave(`画面 ${s.id}`, screens, o, "画面");
  if (s.parent) mustHave(`画面 ${s.id}`, screens, s.parent, "親の画面");
  if (s.kind === "メニュー") {
    if (!s.dest?.at) fail(`画面 ${s.id}: メニューの dest に at が無い`);
    else if (s.dest.t === "移る") mustHave(`画面 ${s.id}`, screens, s.dest.what, "行き先の画面");
    else if (s.dest.t === "操作") mustHave(`画面 ${s.id}`, ops, s.dest.what, "操作");
  }
}
for (const x of EX.XO.not_listed ?? []) {
  for (const k of ["entry", "why", "at"]) if (!x[k]) fail(`XO.not_listed ${x.entry}: ${k} が無い`);
}
for (const [k, list] of Object.entries((SC.CHECK ?? {}) as Record<string, Json[]>)) {
  for (const x of list) {
    if (x.op) mustHave(`CHECK.${k}`, ops, x.op, "操作");
    if (x.screen) mustHave(`CHECK.${k}`, screens, x.screen, "画面");
  }
}
if (JSON.stringify(Object.keys(STF.SCL).sort()) !== JSON.stringify([...settings].sort())) fail("SCL の鍵が ST の id と揃わない");
for (const [pid, ids] of Object.entries(STF.GATE as Record<string, string[]>)) {
  mustHave("GATE", pids, pid, "子の行");
  for (const id of ids) mustHave(`GATE ${pid}`, settings, id, "設定");
}
for (const id of Object.keys(STF.GN)) mustHave("GN", settings, id, "設定");
for (const x of EX.XS) for (const n of x.settings) mustHave(`XS ${x.id}`, settingNames, n, "設定の名");
for (const x of XJ.XOR) {
  mustHave(`XOR ${x.id}`, systems, x.system, "外部システム");
  for (const o of x.a_ops) mustHave(`XOR ${x.id}`, ops, o, "操作");
}
for (const [o, list] of Object.entries(XJ.OPEXT as Record<string, string[]>)) {
  mustHave("OPEXT", ops, o, "操作");
  for (const x of list) mustHave(`OPEXT ${o}`, systems, x, "外部システム");
}
for (const t of DM.DMR) {
  for (const rel of t.rels) for (const to of rel.to.split("|")) mustHave(`DMR ${t.id} の rels`, tables, to, "表");
}
if (JSON.stringify(Object.keys(DM.DMOP).sort()) !== JSON.stringify([...tables].sort())) fail("DMOP の鍵が DMR の表と揃わない");
for (const [name, u] of Object.entries(DM.DMOP as Record<string, Json>)) {
  for (const o of [...u.o, ...u.m]) mustHave(`DMOP ${name}`, ops, o, "操作");
}

// 4. 手順。段の誰は config.json の actors の label
const actorLabels = new Set<string>(CFG.actors.map((a: Json) => a.label));
const goals = unique("TJ", TJ.map((g) => g.id));
const known: Record<string, Set<string>> = { ops, screens, settings, ext: systems, xops, dm: dids };
unique("TJ の段", TJ.flatMap((g) => g.steps.map((s: Json) => s.id)));
for (const g of TJ) {
  if (g.checked === undefined || g.source === undefined) fail(`${g.id}: checked と source が要る`);
  for (const n of g.needs ?? []) mustHave(g.id, goals, n, "前提の目的");
  for (const s of g.steps) {
    mustHave(s.id, actorLabels, s.who, "誰");
    for (const [k, set] of Object.entries(known)) for (const id of s[k]) mustHave(s.id, set, id, k);
  }
}

// 5. 要件詳細。番号は RD-62 から（それより前の番号は使わない）。from は 7 覧の行の id で、1 つは要る
const RD_ID = /^RD-([1-9][0-9]*)$/;
const RD_FIRST = 62;
const rows7 = new Set([...ops, ...screens, ...settings, ...systems, ...xops, ...dids]);
unique("要件詳細", RD.map((d) => d.id));
for (const d of RD) {
  const m = d.id.match(RD_ID);
  if (!m) fail(`要件詳細 ${d.id}: id の形が RD-<数> でない`);
  else if (Number(m[1]) < RD_FIRST) fail(`要件詳細 ${d.id}: 番号が RD-${RD_FIRST} より前`);
  for (const lang of ["en", "ja"]) if (typeof d[lang] !== "string" || !d[lang].trim()) fail(`要件詳細 ${d.id}: ${lang} の文が無い`);
  const from: string[] = d.from ?? [];
  if (from.length === 0) fail(`要件詳細 ${d.id}: from が無い`);
  for (const f of from) mustHave(`要件詳細 ${d.id}`, rows7, f, "7 覧の行");
}

// 6. 非機能要件。結びは 7 覧の行・要件詳細・ほかの非機能要件の id。確かめ方の参照は repo の file か「workflow の file#job」で、
// 試験（test）は試験を走らせる workflow の job だけを指す
const NF_ID = /^NF-[1-9][0-9]*$/;
const IPA_NO = /^[A-F]\.[1-9][0-9]*\.[1-9][0-9]*\.[1-9][0-9]*$/;
const NF_KINDS = new Set(["level", "list", "assurance"]);
const NF_HOWS = new Set(["ci", "test", "manual"]);
const nfIds = unique("非機能要件", NF.map((n) => n.id));
const nfTargets = new Set([...rows7, ...RD.map((d) => d.id), ...nfIds]);
const refExists = (where: string, ref: string, how: string): void => {
  const [path, job] = ref.split("#");
  let text: string;
  try {
    text = readFileSync(join(ROOT, path!), "utf8");
  } catch {
    fail(`${where}: 確かめ方の ${path} が無い`);
    return;
  }
  const workflow = path!.startsWith(".github/workflows/");
  if (how === "test" && (!workflow || !job)) fail(`${where}: 試験の確かめ方は workflow の job を指す（${ref}）`);
  if (job !== undefined) {
    if (!workflow) fail(`${where}: #job は workflow の file にだけ付ける（${ref}）`);
    else if (!text.split("\n").includes(`  ${job}:`)) fail(`${where}: ${path} に job ${job} が無い`);
  }
};
for (const n of NF) {
  const w = `非機能要件 ${n.id}`;
  if (!NF_ID.test(n.id)) fail(`${w}: id の形が NF-<数> でない`);
  if (!NF_KINDS.has(n.kind)) fail(`${w}: 種類 ${n.kind}`);
  for (const lang of ["en", "ja"]) if (typeof n[lang] !== "string" || !n[lang].trim()) fail(`${w}: ${lang} の文が無い`);
  if (!Array.isArray(n.ipa)) fail(`${w}: ipa が配列でない`);
  else {
    for (const no of n.ipa) if (!IPA_NO.test(no)) fail(`${w}: IPA の項番 ${no} の形が違う`);
    if (new Set(n.ipa).size !== n.ipa.length) fail(`${w}: IPA の項番が重なる`);
  }
  if (!Array.isArray(n.verify) || n.verify.length === 0) fail(`${w}: 確かめ方が無い`);
  for (const v of n.verify ?? []) {
    if (!NF_HOWS.has(v.how)) fail(`${w}: 確かめ方の種類 ${v.how}`);
    if (v.ref === undefined) {
      if (v.how !== "manual") fail(`${w}: ${v.how} の確かめ方に ref が無い`);
    } else refExists(w, v.ref, v.how);
  }
  for (const l of n.links ?? []) {
    if (l === n.id) fail(`${w}: 自分を結ぶ`);
    else mustHave(w, nfTargets, l, "結び");
  }
}

// 7. 在処は手で書かない。7 覧の元の file の在処の欄（文字列か文字列の配列）には、横に目印（<欄>_mark）が要る
const PLACE_KEYS = ["at", "file", "e", "reader"];
let places = 0;
const walkPlaces = (x: unknown, where: string): void => {
  if (Array.isArray(x)) x.forEach((v, i) => walkPlaces(v, `${where}[${i}]`));
  else if (x && typeof x === "object") {
    const o = x as Json;
    const w = typeof o.id === "string" ? `${where} ${o.id}` : where;
    for (const k of PLACE_KEYS) {
      const v = o[k];
      if (typeof v !== "string" && !(Array.isArray(v) && v.every((t) => typeof t === "string"))) continue;
      places++;
      if (!(`${k}_mark` in o)) fail(`${w}.${k}: 在処に目印 ${k}_mark が無い`);
    }
    for (const [k, v] of Object.entries(o)) if (!k.endsWith("_mark")) walkPlaces(v, `${w}.${k}`);
  }
};
for (const f of ["rows.json", "screens.json", "settings.json", "external.json", "dmodel.json"]) walkPlaces(read(f), f);
if (places === 0) fail("7 覧の元の file から在処が 1 つも読めない");

if (errors.length) {
  for (const e of errors) process.stderr.write(`赤: ${e}\n`);
  process.stderr.write(`${errors.length} 件\n`);
  process.exit(1);
}
process.stdout.write(
  `緑: 道 ${listed.length}・操作 ${ops.size}・画面 ${screens.size}・設定 ${settings.size}・外部 ${systems.size}・外部の物×処理 ${xops.size}・表 ${tables.size}・手順 ${goals.size}・要件詳細 ${RD.length}・非機能要件 ${NF.length}・在処 ${places}\n`,
);
