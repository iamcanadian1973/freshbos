#!/usr/bin/env node
// DFS (HQ 8582): we use one address. Reads the deploy setup the build made (run it in the folder
// that was built) and passes only if every Worker there has both settings exactly false.
import { readdirSync, readFileSync } from "node:fs";

const WORKERS = ".cloudflare/output/v1/workers";
try {
  const names = readdirSync(WORKERS, { withFileTypes: true }).filter((entry) =>
    entry.isDirectory(),
  );
  if (names.length === 0) throw new Error(`no Worker in ${WORKERS}`);
  for (const { name } of names) {
    const made = JSON.parse(readFileSync(`${WORKERS}/${name}/worker.config.json`, "utf-8"));
    for (const setting of ["workersDev", "previewUrls"])
      if (made[setting] !== false) throw new Error(`${name}: ${setting} is not false`);
  }
  console.log("Address check passed.");
} catch (error) {
  console.error(`Address check failed: ${error.message}`);
  process.exit(1);
}
