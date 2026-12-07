// 7 覧の 6 つの file を、頁の台本（kit の build.ts）が読む 1 つの JSON にまとめて書く。commit しない。
// 頁は外部システムの行の parents と、外部の物×処理の行ごとの関門・持ち込み先を読むので、
// XS_PARENTS と XOR_COMMON（xops.json に 1 回だけ書いた共通の値）をここで行に広げる。
// node site/requirements/lists.ts <出す file>
import { writeFileSync } from "node:fs";
import { readLists } from "./lib.ts";

const out = process.argv[2];
if (!out) {
  process.stderr.write("usage: node site/requirements/lists.ts <out.json>\n");
  process.exit(2);
}
const lists = readLists();
for (const x of lists.XS) x.parents = lists.XS_PARENTS[x.id] ?? [];
lists.XOR = lists.XOR.map((r: Record<string, unknown>) => ({ ...lists.XOR_COMMON, ...r }));
writeFileSync(out, JSON.stringify(lists));
