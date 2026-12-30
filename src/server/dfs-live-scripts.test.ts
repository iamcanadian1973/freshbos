// DFS (HQ 6603): Kyle's two live-update scripts, run against stand-ins for curl, git and pnpm, so
// every stop can be tried with odd or missing answers. Nothing here reaches the network.
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  chmodSync,
  copyFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  utimesSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { afterEach, describe, expect, it } from "vite-plus/test";

const SOURCE = path.resolve(__dirname, "../../scripts/dfs-live");
const SHA = "abcdef0123456789abcdef0123456789abcdef01";
const temp: string[] = [];
afterEach(() => {
  for (const dir of temp.splice(0)) rmSync(dir, { recursive: true, force: true });
});

const answer = (body: string, code = 200) => `${body}\n${code}`;
const health = (version: string, commit: string) =>
  answer(JSON.stringify({ ok: true, runtime: "worker", version, commit }));
const OLD = health("0.2.0", "fdc4684");
const NEW = health("0.8.25", "abcdef0");
const UNDONE = health("0.2.0", "undo684");
const BROKEN = answer(JSON.stringify({ recovery: true, ok: false }), 503);
const NOTHING = "NO ANSWER";

/** A copy of the scripts in an empty folder, with stand-in programs first on PATH. */
function sandbox() {
  const root = mkdtempSync(path.join(tmpdir(), "dfs-live-"));
  temp.push(root);
  const bin = path.join(root, "bin");
  const scripts = path.join(root, "repo/scripts/dfs-live");
  for (const dir of [bin, scripts, path.join(root, "answers"), path.join(root, "code")])
    mkdirSync(dir, { recursive: true });
  for (const name of readdirSync(SOURCE))
    copyFileSync(path.join(SOURCE, name), path.join(scripts, name));
  writeFileSync(path.join(root, "code/package.json"), '{"version":"0.8.25"}');
  writeFileSync(path.join(root, "merge.ts"), "AND name NOT LIKE '_cf_%'");
  writeFileSync(path.join(root, "subjects"), "PayPal stays in test mode (HQ 6656) (#12)\n");
  const fake = (name: string, body: string) => {
    writeFileSync(path.join(bin, name), `#!/bin/bash\nroot="${root}"\n${body}\n`);
    chmodSync(path.join(bin, name), 0o755);
  };
  // curl: answers in order; the last one repeats.
  fake(
    "curl",
    `n=$(cat "$root/n" 2>/dev/null || echo 0); echo $((n+1)) > "$root/n"
f="$root/answers/$n"; [ -f "$f" ] || f=$(ls "$root"/answers/* | sort -V | tail -1)
[ "$(cat "$f")" = "${NOTHING}" ] && exit 28
cat "$f"`,
  );
  fake(
    "git",
    `[ "$1" = -C ] && shift 2
case "$1" in
  show) case "$2" in *merge-uncategorized.ts) cat "$root/merge.ts" ;; *) cat "$root/code/package.json" ;; esac ;;
  log) cat "$root/subjects" ;;
  archive) tar -cf - -C "$root/code" package.json ;;
  merge-base) exit \${FAKE_NOT_ON_MAIN:-0} ;;
esac
exit 0`,
  );
  fake(
    "pnpm",
    `[ "$1" = --silent ] && shift
echo "$* commit=\${WORKERS_CI_COMMIT_SHA:-} account=\${CLOUDFLARE_ACCOUNT_ID:-}" >> "$root/pnpm.log"
case "$*" in
  install*) exit \${FAKE_INSTALL:-0} ;;
  "exec cf deploy --dry-run")
    made=.cloudflare/output/v1/workers/default; mkdir -p "$made"
    echo "{\\"workersDev\\":\${FAKE_WORKERS_DEV:-false},\\"previewUrls\\":false}" > "$made/worker.config.json"
    exit \${FAKE_DRY_RUN:-0} ;;
  "run deploy") exit \${FAKE_DEPLOY:-0} ;;
  "exec cf r2 objects get "*) f="$root/bucket/$6"; [ -f "$f" ] || exit 1; cat "$f" ;;
esac
exit 0`,
  );
  const run = (
    script: string,
    args: string[],
    { answers = [OLD], input = "", env = {} as Record<string, string> } = {},
  ) => {
    rmSync(path.join(root, "n"), { force: true });
    answers.forEach((a, i) => writeFileSync(path.join(root, "answers", String(i)), a));
    const result = spawnSync("bash", [path.join(scripts, script), ...args], {
      input,
      encoding: "utf-8",
      env: {
        ...process.env,
        PATH: `${bin}:${process.env.PATH}`,
        TMPDIR: root,
        DFS_LIVE_TRIES: "3",
        DFS_LIVE_WAIT: "0",
        DFS_DOWNLOADS: path.join(root, "downloads"),
        DFS_BACKUPS: path.join(root, "drive/backups/client"),
        ...env,
      },
    });
    const log = path.join(root, "pnpm.log");
    const calls = existsSync(log) ? readFileSync(log, "utf-8") : "";
    return { code: result.status, out: result.stdout + result.stderr, calls };
  };
  return { root, run };
}

/** A backup folder as backup.sh leaves it; without `finished` it is a failed one. */
function backupFolder(root: string, { hoursOld = 1, finished = true } = {}) {
  const folder = path.join(root, "drive/backups/client/2026-12-21_0900-fusionbooks-before-update");
  mkdirSync(folder, { recursive: true });
  const file = path.join(folder, finished ? "finished" : "database.sql");
  writeFileSync(file, "");
  const then = new Date(Date.now() - hoursOld * 3_600_000);
  utimesSync(file, then, then);
  return folder;
}

describe("live.sh check", () => {
  it.each([
    [OLD, "OLD version (version 0.2.0, commit fdc4684)"],
    [UNDONE, "put back by undo"],
    [health("9.9.9", "1234567"), "version 9.9.9, commit 1234567 (not the old 0.2.0)"],
    [BROKEN, "LIVE NOW: BROKEN"],
    [NOTHING, "CANNOT TELL (no answer"],
    [answer("<html>Error 1101</html>"), "CANNOT TELL (odd answer from the site (HTTP 200))"],
    [answer("", 502), "CANNOT TELL (odd answer from the site (HTTP 502))"],
    [answer('{"ok":false}'), "CANNOT TELL"],
    [answer(JSON.stringify({ ok: true, version: "0.2.0", commit: "fdc4684" }), 500), "CANNOT TELL"],
    [answer('{"ok":true}'), "CANNOT TELL"],
    [answer("null"), "CANNOT TELL"],
  ])("says what is live for %s", (reply, said) => {
    expect(sandbox().run("live.sh", ["check"], { answers: [reply] }).out).toContain(said);
  });

  it.each([
    ["the old version", OLD, "Next: nothing is updated", 0],
    ["the undone version", UNDONE, "Next: restore the database", 0],
    ["a newer version", NEW, "Next: just updated? Do the checks", 0],
    ["a broken app", BROKEN, "Next: bash scripts/dfs-live/live.sh undo", 1],
    ["no answer", NOTHING, "Next: wait 2 minutes", 1],
    ["an odd answer", answer("", 502), "Next: wait 2 minutes", 1],
    ["0.2.0 from an unknown commit", health("0.2.0", "1234567"), "Next: send Tim", 1],
  ])("gives one next step for %s", (_name, reply, next, code) => {
    const r = sandbox().run("live.sh", ["check"], { answers: [reply] });
    expect(r.out.match(/^Next:.*$/gm)).toEqual([expect.stringContaining(next)]);
    expect(r.code).toBe(code);
  });
});

describe("live.sh update", () => {
  const update = (options: Parameters<ReturnType<typeof sandbox>["run"]>[2]) => {
    const box = sandbox();
    backupFolder(box.root);
    return box.run("live.sh", ["update", SHA], options);
  };
  const go = "UPDATE\n";

  it.each([
    ["there is no backup", null],
    ["the backup never finished", { finished: false }],
    ["the backup is 13 hours old", { hoursOld: 13 }],
  ])("refuses when %s", (_name, backup) => {
    const box = sandbox();
    if (backup) backupFolder(box.root, backup);
    const r = box.run("live.sh", ["update", SHA], { input: go });
    expect(r.out).toContain("no finished backup from the last 12 hours");
    expect(r.out).toContain("LIVE NOW: the OLD version");
    expect(r.out).toContain("Next: do the backup");
    expect(r.calls).toBe("");
    expect(r.code).toBe(1);
  });

  it("goes on with an 11 hour old backup and names its folder", () => {
    const box = sandbox();
    const folder = backupFolder(box.root, { hoursOld: 11 });
    const r = box.run("live.sh", ["update", SHA], { answers: [OLD, NEW], input: go });
    expect(r.out).toContain(folder);
    expect(r.out).toContain("DONE.");
  });

  it("puts the tested commit on the one account and says the new version is live", () => {
    const r = update({ answers: [OLD, OLD, NEW], input: go });
    expect(r.out).toContain("LIVE NOW: the NEW version");
    expect(r.out).toContain("DONE.");
    expect(r.calls).toContain(`run deploy commit=${SHA} account=c116fb7e055d9e33993ced0ceaeb3697`);
    expect(r.code).toBe(0);
  });

  it("believes the live site, not the deploy tool, when the tool says it failed", () => {
    const r = update({ answers: [OLD, NEW], input: go, env: { FAKE_DEPLOY: "1" } });
    expect(r.out).toContain("DONE.");
    expect(r.code).toBe(0);
  });

  it("does not claim success when the tool says fine but the old version still answers", () => {
    const r = update({ answers: [OLD], input: go });
    expect(r.out).toContain("The update is not showing");
    expect(r.out).toContain("LIVE NOW: the OLD version");
    expect(r.code).toBe(1);
  });

  it("points at undo when the new version shows the recovery page", () => {
    const r = update({ answers: [OLD, BROKEN], input: go });
    expect(r.out).toContain("LIVE NOW: BROKEN");
    expect(r.out).toContain("Next: bash scripts/dfs-live/live.sh undo");
    expect(r.code).toBe(1);
  });

  it("does not claim anything when the site stops answering", () => {
    const r = update({ answers: [OLD, NOTHING], input: go });
    expect(r.out).toContain("CANNOT TELL");
    expect(r.out).toContain("live.sh check");
    expect(r.code).toBe(1);
  });

  it.each([
    ["no word", { input: "\n" }],
    ["another word", { input: "yes\n" }],
    ["no input at all", { input: "" }],
    ["a failed install", { input: go, env: { FAKE_INSTALL: "1" } }],
    ["a failed build check", { input: go, env: { FAKE_DRY_RUN: "1" } }],
    ["a failed address check", { input: go, env: { FAKE_WORKERS_DEV: "true" } }],
    ["a commit that is not on main", { input: go, env: { FAKE_NOT_ON_MAIN: "1" } }],
    ["a recovery page before it starts", { input: go, answers: [BROKEN] }],
    ["an unknown version before it starts", { input: go, answers: [health("9.9.9", "1234567")] }],
    ["no answer before it starts", { input: go, answers: [NOTHING] }],
  ])("stops without deploying on %s, and says what is live", (_name, options) => {
    const r = update(options);
    expect(r.calls).not.toContain("run deploy");
    expect(r.out).toContain("STOP:");
    expect(r.out).toContain("LIVE NOW:");
    expect(r.out).toContain("Next:");
    expect(r.code).toBe(1);
  });

  it.each([
    ["without the crash fix", "merge.ts", "AND name NOT LIKE 'sqlite_%'", "crash fix (HQ 6603)"],
    ["before the PayPal fix", "subjects", "Text false (HQ 6640) (#10)\n", "PayPal fix (HQ 6656)"],
    [
      "that only mentions the PayPal fix",
      "subjects",
      "Wait for HQ 6656 before updating (HQ 6603) (#11)\n",
      "PayPal fix (HQ 6656)",
    ],
  ])("refuses a commit %s", (_name, file, text, why) => {
    const box = sandbox();
    writeFileSync(path.join(box.root, file), text);
    const r = box.run("live.sh", ["update", SHA], { input: go });
    expect(r.out).toContain(why);
    expect(r.calls).toBe("");
    expect(r.code).toBe(1);
  });

  it("accepts the PayPal fix merged with a merge commit", () => {
    const box = sandbox();
    writeFileSync(
      path.join(box.root, "subjects"),
      "Merge pull request #12 from example/hq/task-6656\n",
    );
    backupFolder(box.root);
    const r = box.run("live.sh", ["update", SHA], { answers: [OLD, NEW], input: go });
    expect(r.out).toContain("DONE.");
  });

  it.each(["0.8.9", "0.8.18", "0.8.24", "0.8.25-beta", "0.9", ""])(
    "refuses version '%s' before it builds",
    (version) => {
      const box = sandbox();
      backupFolder(box.root);
      writeFileSync(path.join(box.root, "code/package.json"), JSON.stringify({ version }));
      const r = box.run("live.sh", ["update", SHA], { input: go });
      expect(r.out).toContain("Only 0.8.25 or newer can go live.");
      expect(r.out.match(/^Next:.*$/gm)).toHaveLength(1);
      expect(r.calls).toBe("");
      expect(r.code).toBe(1);
    },
  );

  it.each(["0.8.25", "0.10.0", "1.0.0"])("accepts version %s", (version) => {
    const box = sandbox();
    backupFolder(box.root);
    writeFileSync(path.join(box.root, "code/package.json"), JSON.stringify({ version }));
    const r = box.run("live.sh", ["update", SHA], {
      answers: [OLD, health(version, "abcdef0")],
      input: go,
    });
    expect(r.out).toContain("DONE.");
  });

  it("refuses a short commit", () => {
    const r = sandbox().run("live.sh", ["update", "abcdef0"], { input: go });
    expect(r.out).toContain("40-character");
    expect(r.calls).toBe("");
  });

  it("does nothing when the new version is already live", () => {
    const r = update({ answers: [NEW], input: go });
    expect(r.out).toContain("Already done");
    expect(r.calls).toBe("");
    expect(r.code).toBe(0);
  });
});

describe("live.sh undo", () => {
  const undo = (options: Parameters<ReturnType<typeof sandbox>["run"]>[2]) =>
    sandbox().run("live.sh", ["undo"], options);

  it.each([BROKEN, NEW, NOTHING])("puts 0.2.0 back and says to restore (from %s)", (before) => {
    const r = undo({ answers: [before, UNDONE], input: "UNDO\n" });
    expect(r.calls).toContain("run deploy commit=undo684");
    expect(r.out).toContain("put back by undo");
    expect(r.out).toContain("Restore points");
    expect(r.code).toBe(0);
  });

  it("stops without deploying when the undo build fails the address check", () => {
    const r = undo({ answers: [NEW], input: "UNDO\n", env: { FAKE_WORKERS_DEV: "true" } });
    expect(r.out).toContain("STOP: the address check failed.");
    expect(r.calls).not.toContain("run deploy");
    expect(r.code).toBe(1);
  });

  it("does nothing when the old version is already live", () => {
    const r = undo({ answers: [OLD], input: "UNDO\n" });
    expect(r.out).toContain("Nothing to undo");
    expect(r.calls).toBe("");
  });

  it("only repeats the restore step when the undo already happened", () => {
    const r = undo({ answers: [UNDONE] });
    expect(r.out).toContain("Restore points");
    expect(r.calls).toBe("");
  });

  it("stops without deploying unless UNDO is typed", () => {
    const r = undo({ answers: [NEW], input: "UPDATE\n" });
    expect(r.calls).not.toContain("run deploy");
    expect(r.out).toContain("LIVE NOW: ");
  });

  it("does not say it worked when the new version is still live", () => {
    const r = undo({ answers: [BROKEN, BROKEN], input: "UNDO\n", env: { FAKE_DEPLOY: "1" } });
    expect(r.out).toContain("The undo is not showing");
    expect(r.code).toBe(1);
  });
});

// We use one address (HQ 8582): the check reads the deploy setup a build made.
describe("check-address.mjs", () => {
  const off = { workersDev: false, previewUrls: false };
  /** Runs the check in an empty folder holding these made-up Workers; null is one with no file. */
  function check(workers: (string | object | null)[]) {
    const root = mkdtempSync(path.join(tmpdir(), "dfs-address-"));
    temp.push(root);
    workers.forEach((made, i) => {
      const folder = path.join(root, `.cloudflare/output/v1/workers/w${i}`);
      mkdirSync(folder, { recursive: true });
      if (made !== null)
        writeFileSync(
          path.join(folder, "worker.config.json"),
          typeof made === "string" ? made : JSON.stringify(made),
        );
    });
    return spawnSync("node", [path.join(SOURCE, "check-address.mjs")], { cwd: root }).status;
  }

  it("passes when both settings are exactly false", () => {
    expect(check([off])).toBe(0);
  });

  it.each([
    ["one is true", [{ ...off, previewUrls: true }]],
    ["one is missing", [{ workersDev: false }]],
    ["one is the text false", [{ ...off, workersDev: "false" }]],
    ["a second Worker has it on", [off, { ...off, workersDev: true }]],
    ["there is no file", [null]],
    ["there is no Worker", []],
    ["the file is unreadable", ["{"]],
  ])("fails when %s", (_name, workers) => {
    expect(check(workers)).toBe(1);
  });
});

const hasSqlite = spawnSync("sqlite3", ["--version"]).status === 0;

describe.skipIf(!hasSqlite)("backup.sh", () => {
  const receipt = "made-up receipt";
  const sum = createHash("sha256").update(receipt).digest("hex");
  const sql = [
    `INSERT INTO "users" ("source_id","email","raw_json") VALUES ('user-1','demo@example.com','{}');`,
    `INSERT INTO "files" ("source_id","local_path","sha256","storage_status","raw_json") VALUES ('f1','uploads/a.txt','${sum}','stored','{}');`,
    "",
  ].join("\n");

  function withDownload(text: string | null, stored: string | null = receipt) {
    const box = sandbox();
    mkdirSync(path.join(box.root, "downloads"));
    mkdirSync(path.join(box.root, "drive"));
    mkdirSync(path.join(box.root, "repo/node_modules"));
    mkdirSync(path.join(box.root, "bucket/uploads"), { recursive: true });
    if (stored !== null) writeFileSync(path.join(box.root, "bucket/uploads/a.txt"), stored);
    const download = path.join(box.root, "downloads/freshbos-backup-2026-12-21.sql");
    if (text !== null) writeFileSync(download, text);
    return { ...box, download, result: box.run("backup.sh", []) };
  }

  it("keeps the database and the files, and reads them back", () => {
    const box = withDownload(sql);
    const { root, download, result } = box;
    expect(result.out).toContain("BACKUP OK");
    expect(result.out).toContain("Uploaded files: 1");
    const kept = path.join(root, "drive/backups/client");
    const [folder] = readdirSync(kept);
    expect(readFileSync(path.join(kept, folder!, "database.sql"), "utf-8")).toBe(sql);
    expect(readFileSync(path.join(kept, folder!, "files/uploads/a.txt"), "utf-8")).toBe(receipt);
    expect(existsSync(download)).toBe(false);
    expect(existsSync(path.join(kept, folder!, "finished"))).toBe(true);
    // The update accepts what backup.sh really made.
    const update = box.run("live.sh", ["update", SHA], { answers: [OLD, NEW], input: "UPDATE\n" });
    expect(update.out).toContain("DONE.");
  });

  it.each([
    ["there is no download", null, receipt, "no backup downloaded"],
    ["the file is cut off", sql.slice(0, 90), receipt, "does not load"],
    ["the file is empty", "", receipt, "no users"],
    ["a web page was saved instead", "<html>Sign in</html>", receipt, "does not load"],
    ["an uploaded file is missing", sql, null, "could not download the file"],
    ["an uploaded file is damaged", sql, "something else", "came down damaged"],
  ])("says there is no backup when %s", (_name, text, stored, why) => {
    const { root, download, result } = withDownload(text, stored);
    expect(result.out).toContain(why);
    expect(result.out).not.toContain("BACKUP OK");
    expect(existsSync(download)).toBe(text !== null);
    expect(result.out).toContain("delete any freshbos-backup file");
    const made = path.join(root, "drive/backups/client");
    for (const folder of existsSync(made) ? readdirSync(made) : [])
      expect(existsSync(path.join(made, folder, "finished"))).toBe(false);
    expect(result.code).toBe(1);
  });
});
