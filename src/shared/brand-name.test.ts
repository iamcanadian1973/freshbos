/**
 * The name people see comes from one setting, APP_NAME in src/shared/app-info.ts (HQ 6366).
 *
 * Reads every source file with the TypeScript parser and looks at the text people can see: string
 * literals, template text and JSX text. Code comments, SQL comments inside query strings and
 * console.* log lines are not shown to anyone, so they are skipped. A few internal names keep the
 * upstream word on purpose (request and webhook headers, embedded PDF font names): they are
 * identifiers other code or webhook receivers rely on, not the shown name.
 *
 * The installed-app manifest and the service worker are static files that can't import APP_NAME,
 * so they type the name once and this test pins it to APP_NAME.
 */
import { readdirSync, readFileSync } from "node:fs";
import path from "node:path";
import ts from "typescript";
import { describe, expect, it } from "vite-plus/test";
import { APP_NAME } from "./app-info";

const OLD_NAME = "Freshbos";

/** Internal identifiers that keep the upstream word. Not shown as the product's name. */
const INTERNAL = [
  /X-Freshbos-[\w-]+/g, // request/response headers between the app and its API
  /Freshbos-(Signature|Event-Id|Event|Delivery)/g, // outgoing webhook headers receivers verify
  /FreshbosPDF[\w-]+/g, // font names baked into the embedded PDF fonts
  /Freshbos(Database|Directory)DO/g, // Durable Object class names
];

const root = path.resolve(__dirname, "../..");

function sourceFiles(dir: string): string[] {
  const out: string[] = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...sourceFiles(full));
    else if (/\.(ts|tsx)$/.test(entry.name) && !/\.(test|spec)\.tsx?$/.test(entry.name)) {
      out.push(full);
    }
  }
  return out;
}

function isConsoleCall(node: ts.Node): boolean {
  return (
    ts.isCallExpression(node) &&
    ts.isPropertyAccessExpression(node.expression) &&
    ts.isIdentifier(node.expression.expression) &&
    node.expression.expression.text === "console"
  );
}

/** The calls that take a SQL query as their first argument (SQLite `prepare`, DO storage `exec`). */
const SQL_CALLS = new Set(["prepare", "exec"]);

/** True when the string is a SQL query: a sql`…` template, or the query passed to prepare/exec. */
function isSqlQuery(node: ts.Node): boolean {
  let literal = node;
  if (ts.isTemplateHead(node)) literal = node.parent;
  else if (ts.isTemplateMiddle(node) || ts.isTemplateTail(node)) literal = node.parent.parent;
  const parent = literal.parent;
  if (ts.isTaggedTemplateExpression(parent)) {
    return ts.isIdentifier(parent.tag) && parent.tag.text === "sql";
  }
  return (
    ts.isCallExpression(parent) &&
    parent.arguments[0] === literal &&
    ts.isPropertyAccessExpression(parent.expression) &&
    SQL_CALLS.has(parent.expression.name.text)
  );
}

/** The shown text in one file that still says the old name, as "file:line: text". */
function visibleOldName(fileName: string, code: string): string[] {
  const kind = fileName.endsWith(".tsx")
    ? ts.ScriptKind.TSX
    : fileName.endsWith(".js")
      ? ts.ScriptKind.JS
      : ts.ScriptKind.TS;
  const file = ts.createSourceFile(fileName, code, ts.ScriptTarget.Latest, true, kind);
  const hits: string[] = [];
  const check = (node: ts.Node, text: string) => {
    // SQL comments inside a query. Only in a query: a shown "-- Sent by …" line still counts.
    const shown = isSqlQuery(node)
      ? text
          .split("\n")
          .filter((line) => !line.trim().startsWith("--"))
          .join("\n")
      : text;
    const left = INTERNAL.reduce((t, re) => t.replace(re, ""), shown);
    if (left.includes(OLD_NAME)) {
      const { line } = file.getLineAndCharacterOfPosition(node.getStart(file));
      hits.push(`${fileName}:${line + 1}: ${text.trim().slice(0, 100)}`);
    }
  };
  const visit = (node: ts.Node) => {
    if (isConsoleCall(node)) return;
    if (
      ts.isStringLiteral(node) ||
      ts.isNoSubstitutionTemplateLiteral(node) ||
      ts.isTemplateHead(node) ||
      ts.isTemplateMiddle(node) ||
      ts.isTemplateTail(node)
    ) {
      check(node, node.text);
    } else if (ts.isJsxText(node)) {
      check(node, node.text);
    }
    ts.forEachChild(node, visit);
  };
  visit(file);
  return hits;
}

describe("the shown name comes from APP_NAME", () => {
  it("is not the old name", () => {
    expect(APP_NAME).not.toBe(OLD_NAME);
  });

  it("no string or JSX text people can see says the old name", () => {
    const files = [...sourceFiles(path.join(root, "src")), path.join(root, "public/sw.js")];
    // Parsing all ~900 files took over 5 s on CI's Node 22. Only a file that has the old name
    // anywhere in it can show it, so parse just those (about one in nine).
    const hits = files.flatMap((f) => {
      const code = readFileSync(f, "utf-8");
      return code.includes(OLD_NAME) ? visibleOldName(path.relative(root, f), code) : [];
    });
    expect(hits).toEqual([]);
  });

  it("finds a planted message, and skips comments, logs and internal names", () => {
    const planted = [
      `// ${OLD_NAME} in a comment`,
      `console.error("[${OLD_NAME}] a log line");`,
      `const h = { "X-${OLD_NAME}-Business": "1", "${OLD_NAME}-Signature": "s" };`,
      `db.prepare(\`\n  -- kept by ${OLD_NAME}\n  SELECT 1\`);`,
      `sql.exec(\`SELECT \${a}\n  -- kept by ${OLD_NAME}\n  FROM t\`);`,
      `const q = sql\`\n  -- kept by ${OLD_NAME}\n  1\`;`,
      `throw new Error("Sign in to ${OLD_NAME} first.");`,
      `const t = \`Open \${x} in ${OLD_NAME}\`;`,
      `const sig = \`Thanks\n-- Sent by ${OLD_NAME}\`;`,
      `const note = \`UPDATE your card\n-- The ${OLD_NAME} team\`;`,
    ].join("\n");
    expect(visibleOldName("a.ts", planted)).toEqual([
      `a.ts:13: Sign in to ${OLD_NAME} first.`,
      `a.ts:14: in ${OLD_NAME}`,
      `a.ts:15: Thanks\n-- Sent by ${OLD_NAME}`,
      `a.ts:17: UPDATE your card\n-- The ${OLD_NAME} team`,
    ]);
    expect(visibleOldName("b.tsx", `const x = <p>Choose how ${OLD_NAME} looks</p>;`)).toEqual([
      `b.tsx:1: Choose how ${OLD_NAME} looks`,
    ]);
  });

  it("the installed-app manifest and the service worker use APP_NAME", () => {
    const manifest = JSON.parse(
      readFileSync(path.join(root, "public/manifest.webmanifest"), "utf-8"),
    ) as { name: string; short_name: string };
    expect(manifest.name).toBe(APP_NAME);
    expect(manifest.short_name).toBe(APP_NAME);
    const sw = readFileSync(path.join(root, "public/sw.js"), "utf-8");
    expect(sw).toContain(`data.title : ${JSON.stringify(APP_NAME)}`);
  });
});
