// places.ts と routes.ts が使う部品。在処は commit された道（upstream/・patches/・Amate/・project.yml など）で書く。
import { spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, readdirSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), "../..");
export const UPSTREAM = "upstream/qm-ios/QM";
const PATCHES = "patches/qm-ios";

export class Stop extends Error {}

export const readText = (path: string): string => readFileSync(join(ROOT, path), "utf8");

/**
 * パッチが変える上流の行。鍵は根からの道（upstream/qm-ios/QM/<file>）、値は上流の行番号。
 * 上流の写しにパッチを順に当て、当てる前と後の差（-U0）の古い側の行を集める。足すだけの所は行を変えないので入れない。
 */
export function patchedLines(): Map<string, Set<number>> {
  const work = mkdtempSync(join(tmpdir(), "amate-req-"));
  try {
    cpSync(join(ROOT, UPSTREAM), join(work, "QM"), { recursive: true });
    for (const p of readdirSync(join(ROOT, PATCHES)).filter((f) => f.endsWith(".patch")).sort()) {
      const r = spawnSync("git", ["apply", "-p1", join(ROOT, PATCHES, p)], { cwd: work, encoding: "utf8" });
      if (r.status !== 0) throw new Stop(`パッチ ${p} を当てられない: ${r.stderr}`);
    }
    const d = spawnSync("git", ["diff", "--no-index", "-U0", "--no-color", "--no-renames", join(ROOT, UPSTREAM), join(work, "QM")], {
      encoding: "utf8",
      maxBuffer: 64 * 1024 * 1024,
    });
    if (d.status !== 0 && d.status !== 1) throw new Stop(`git diff が落ちた: ${d.stderr}`);
    const out = new Map<string, Set<number>>();
    let file = "";
    for (const line of d.stdout.split("\n")) {
      if (line.startsWith("--- ")) {
        const head = line.match(/^--- a\/.*\/QM\/(.+)$/);
        file = head ? `${UPSTREAM}/${head[1]}` : "";
        continue;
      }
      const hunk = line.match(/^@@ -(\d+)(?:,(\d+))? /);
      if (!hunk || file === "") continue;
      const start = Number(hunk[1]);
      const n = hunk[2] === undefined ? 1 : Number(hunk[2]);
      const set = out.get(file) ?? new Set<number>();
      for (let i = start; i < start + n; i++) set.add(i);
      out.set(file, set);
    }
    return out;
  } finally {
    rmSync(work, { recursive: true, force: true });
  }
}

/** pick は find が複数行のとき、在処にする行（find の中の何行目か）。無ければ find の行すべて */
export type Mark = { file: string; find: string; pick?: number };

/** 目印を file:行 に直す。find が file にちょうど 1 回在り、その行をパッチが変えないこと。 */
export function resolveMark(mark: Mark, patched: Map<string, Set<number>>, where: string): string {
  let text: string;
  try {
    text = readText(mark.file);
  } catch {
    throw new Stop(`${where}: 目印の file ${mark.file} が無い`);
  }
  const at: number[] = [];
  for (let i = text.indexOf(mark.find); i !== -1; i = text.indexOf(mark.find, i + mark.find.length)) {
    at.push(text.slice(0, i).split("\n").length);
  }
  if (at.length !== 1) throw new Stop(`${where}: 目印 ${JSON.stringify(mark.find)} が ${mark.file} に ${at.length} 回（1 回でない）`);
  const span = mark.find.split("\n").length;
  if (mark.pick !== undefined && !(mark.pick >= 1 && mark.pick <= span)) throw new Stop(`${where}: pick ${mark.pick} が find の行（${span}）の外`);
  const first = at[0]! + (mark.pick ?? 1) - 1;
  const last = mark.pick === undefined ? at[0]! + span - 1 : first;
  checkUnpatched(mark.file, first, last, patched, where);
  return first === last ? `${mark.file}:${first}` : `${mark.file}:${first}-${last}`;
}

export function checkUnpatched(file: string, first: number, last: number, patched: Map<string, Set<number>>, where: string): void {
  const lines = patched.get(file);
  if (!lines) return;
  for (let n = first; n <= last; n++) {
    if (lines.has(n)) throw new Stop(`${where}: ${file}:${n} はパッチが変える行（パッチの側を目印にする）`);
  }
}

/** 7 覧の 6 つの file（手順を除く）を 1 つにまとめる。頁の台本・details.ts・nonfunctional.ts が読む形。鍵は file の間で重ならない。 */
export const LIST_FILES = ["rows", "screens", "settings", "external", "xops", "dmodel"];
export function readLists(): Record<string, any> {
  const lists: Record<string, any> = {};
  for (const name of LIST_FILES) {
    for (const [key, value] of Object.entries(JSON.parse(readText(`site/requirements/data/${name}.json`)))) {
      if (key.startsWith("_")) continue;
      if (key in lists) throw new Stop(`${name}.json の ${key} が、前の file にも在る`);
      lists[key] = value;
    }
  }
  return lists;
}
