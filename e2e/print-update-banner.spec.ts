import { readFileSync } from "node:fs";
import { create, createClient, expect, test } from "./helpers";

// The running version has to be the real one: the banner compares it with the front end's (his #1212).
const running = (
  JSON.parse(readFileSync(new URL("../package.json", import.meta.url), "utf-8")) as {
    version: string;
  }
).version;

// DFS (HQ 6452): a copy behind the latest release shows the update banner on every page. It must
// not print on an invoice. The release check is faked here, so the test never depends on GitHub.
test("the update banner shows on screen but not on a printed invoice", async ({ page }) => {
  await page.route("**/api/system/update", (route) =>
    route.fulfill({
      json: {
        current: { version: running, commit: "test" },
        latest: {
          version: "99.0.0",
          url: "https://example.com/release",
          publishedAt: null,
          name: null,
        },
        updateAvailable: true,
        security: true,
        updateLinks: null,
      },
    }),
  );
  const client = await createClient(page);
  const invoice = await create(page, "invoices", {
    clientSourceId: client.sourceId,
    lines: [{ name: "Consulting", qty: 1, unitCost: 10 }],
  });
  await page.goto(`/invoices/${invoice.sourceId}`);
  const banner = page.locator(".update-banner");
  await expect(banner).toContainText("99.0.0");
  await page.emulateMedia({ media: "print" });
  await expect(page.locator(".ui-paper-sheet")).toBeVisible();
  await expect(banner).toBeHidden();
});
