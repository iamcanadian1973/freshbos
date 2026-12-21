import { readFile } from "node:fs/promises";
import { api, create, createClient, createInvoice, expect, test, uniq } from "./helpers";

// HQ 6602: TelPay is a payment type that can be recorded, shown and exported.
test("a TelPay payment is recorded, shown and exported", async ({ page }) => {
  const client = await createClient(page);
  const invoice = await createInvoice(page, client.sourceId, 80);

  await page.goto(`/invoices/${invoice.sourceId}`);
  await page.getByRole("button", { name: "Add a Payment" }).first().click();
  const dialog = page.getByRole("dialog", { name: "Add a Payment" });
  await dialog.getByRole("button", { name: /^Payment Method/ }).click();
  await page.getByRole("option", { name: "TelPay" }).click();
  await dialog.getByRole("button", { name: "Add Payment" }).click();
  await expect(dialog).toBeHidden();
  await expect(page.getByRole("main")).toContainText("TelPay");

  const { data } = await api(page, "GET", "/api/payments/list?method=TelPay&all=1");
  expect(data.rows).toContainEqual(
    expect.objectContaining({ invoiceSourceId: invoice.sourceId, type: "TelPay" }),
  );

  await page.goto("/payments");
  await expect(page.getByRole("row").filter({ hasText: client.organization })).toContainText(
    "TelPay",
  );
  await page.getByRole("button", { name: "More Actions" }).first().click();
  const download = page.waitForEvent("download");
  await page.getByRole("menuitem", { name: "Export Invoice Payments (CSV)" }).click();
  const csv = await readFile(await (await download).path(), "utf-8");
  expect(csv.split("\n").find((line) => line.includes(client.organization))).toContain("TelPay");
});

test("a supplier bill can be paid by TelPay", async ({ page }) => {
  const supplier = uniq("Bolt Supply");
  const vendor = await create(page, "billVendors", { name: supplier, currencyCode: "USD" });
  const bill = await create(page, "bills", {
    vendorSourceId: vendor.sourceId,
    lines: [{ description: "Shelving", quantity: 1, unitCost: 40 }],
  });

  await page.goto("/bills");
  await page.getByRole("row").filter({ hasText: supplier }).click();
  await page.getByLabel("Payment Method").selectOption("TelPay");
  await page.getByRole("button", { name: "Record Payment" }).click();
  await expect(page.getByText("Recorded $40.00 payment on bill")).toBeVisible();

  const { data } = await api(page, "GET", "/api/resources/billPayments");
  expect(data).toContainEqual(
    expect.objectContaining({ billSourceId: bill.sourceId, type: "TelPay" }),
  );
});
