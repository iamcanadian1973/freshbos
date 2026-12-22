/**
 * API and MCP callers can send an on/off setting as text. "false" must never turn on anything that
 * emails a client or takes their money (HQ 6640).
 */
import { afterEach, describe, expect, it } from "vite-plus/test";
import { inlineExpenseBody } from "../../client/pages/expense-inline-body";
import {
  deliverNotificationEmails,
  readNotificationSettings,
} from "../notifications/notification-emails";
import { autoApplyCreditsEnabled } from "../recurring/recurring";
import { configureEmailBinding } from "../services/email-service";
import { readSettings, writeSettingsSection } from "../settings-store";
import { createTestApp, TEST_BUSINESS, TEST_OWNER } from "../test-utils";
import { createTypedResource, updateTypedResource } from "./resources";
import type { ResourceName } from "./resources";

let apps: Array<ReturnType<typeof createTestApp>> = [];
afterEach(() => {
  for (const a of apps) a.close();
  apps = [];
  configureEmailBinding(null);
});

type Rec = Record<string, any>;
const OFF = ["false", false, 0, "0", undefined];
const ON = [true, "true", 1, "1"];

function setup() {
  const t = createTestApp();
  apps.push(t);
  const make = (resource: ResourceName, body: Rec) =>
    createTypedResource(t.db, resource, body) as Rec;
  const change = (resource: ResourceName, id: string, body: Rec) =>
    updateTypedResource(t.db, resource, id, body) as Rec;
  return { t, make, change };
}

describe('the text "false" never turns emailing or charging on (HQ 6640)', () => {
  it("recurring invoices: send by email and auto-bill, new and saved", () => {
    const { make, change } = setup();
    const template = (body: Rec) =>
      make("recurringProfiles", {
        clientSourceId: "c-acme",
        nextDate: "2999-01-01",
        lines: [{ name: "Hosting", qty: 1, unitCost: 100 }],
        ...body,
      });
    for (const value of OFF) {
      const made = template({ sendEmail: value, autoBill: value });
      expect([value, made.sendEmail, made.autoBill]).toEqual([value, false, false]);
      const saved = change("recurringProfiles", made.sourceId, {
        sendEmail: value,
        autoBill: value,
      });
      expect([value, saved.sendEmail, saved.autoBill]).toEqual([value, false, false]);
    }
    for (const value of ON) {
      const made = template({ sendEmail: value, autoBill: value });
      expect([value, made.sendEmail, made.autoBill]).toEqual([value, true, true]);
      const off = template({});
      const saved = change("recurringProfiles", off.sourceId, {
        sendEmail: value,
        autoBill: value,
      });
      expect([value, saved.sendEmail, saved.autoBill]).toEqual([value, true, true]);
    }
  });

  it("payments: the client notification email", () => {
    const { make } = setup();
    const invoice = make("invoices", {
      clientSourceId: "c-acme",
      lines: [{ name: "Hosting", qty: 1, unitCost: 100 }],
    });
    const notify = (value: unknown) =>
      make("payments", {
        invoiceSourceId: invoice.sourceId,
        amount: 1,
        sendClientNotification: value,
      }).sendClientNotification;
    for (const value of OFF) expect([value, notify(value)]).toEqual([value, false]);
    for (const value of ON) expect([value, notify(value)]).toEqual([value, true]);
  });

  // These three are on unless turned off, so a missing value (or null) leaves them on.
  it("client and team notification emails stay off once turned off", () => {
    const { t } = setup();
    const keys = [
      "clientPaymentReceipt",
      "clientPaymentFailed",
      "clientRefund",
      "enabled",
    ] as const;
    const save = (value: unknown) => {
      writeSettingsSection(t.db, "notifications", Object.fromEntries(keys.map((k) => [k, value])));
      const shown = readSettings(t.db).notifications as Rec;
      const used = readNotificationSettings(t.db);
      return keys.flatMap((k) => [shown[k] ?? true, used[k]]);
    };
    for (const value of ["false", false, 0, "0", "no"])
      expect([value, new Set(save(value))]).toEqual([value, new Set([false])]);
    for (const value of [...ON, null])
      expect([value, new Set(save(value))]).toEqual([value, new Set([true])]);
  });

  it("online payments turned off on a recurring invoice stay off", () => {
    const { make, change } = setup();
    const template = (body: Rec) =>
      make("recurringProfiles", {
        clientSourceId: "c-acme",
        nextDate: "2999-01-01",
        lines: [{ name: "Hosting", qty: 1, unitCost: 100 }],
        ...body,
      });
    const off = template({ onlinePaymentsEnabled: false });
    for (const value of ["false", false, 0, "0", "no", null, undefined]) {
      const saved = change("recurringProfiles", off.sourceId, { onlinePaymentsEnabled: value });
      expect([value, saved.rawJson.onlinePaymentsEnabled]).toEqual([value, false]);
    }
    for (const value of ON) {
      const made = template({ onlinePaymentsEnabled: value });
      expect([value, made.rawJson.onlinePaymentsEnabled]).toEqual([value, true]);
    }
    expect(template({ onlinePaymentsEnabled: null }).rawJson.onlinePaymentsEnabled).not.toBe(false);
  });

  it("client credit is not applied automatically once turned off", () => {
    const { t } = setup();
    const applies = (value: unknown) => {
      writeSettingsSection(t.db, "recurring-templates", { autoApplyCredits: value });
      return autoApplyCreditsEnabled(t.db);
    };
    for (const value of ["false", false, 0, "0"])
      expect([value, applies(value)]).toEqual([value, false]);
    for (const value of [...ON, null]) expect([value, applies(value)]).toEqual([value, true]);
  });

  it("unbilled time and expenses are not added to a recurring invoice", () => {
    const { make } = setup();
    const unbilled = (value: unknown) =>
      make("recurringProfiles", {
        clientSourceId: "c-acme",
        nextDate: "2999-01-01",
        lines: [{ name: "Hosting", qty: 1, unitCost: 100 }],
        unbilled: { time: value, expenses: value },
      }).rawJson.unbilled;
    for (const value of OFF) expect([value, unbilled(value)]).toEqual([value, null]);
    for (const value of ON) expect(unbilled(value)).toMatchObject({ time: true, expenses: true });
  });

  it("checkout links: off stays off, new and saved", () => {
    const { make, change } = setup();
    const link = (body: Rec) => make("checkoutLinks", { name: "Setup fee", amount: 50, ...body });
    expect(link({ active: "false" }).active).toBe(false);
    expect(link({}).active).toBe(true);
    const on = link({ active: "true" });
    expect(on.active).toBe(true);
    expect(change("checkoutLinks", on.sourceId, { active: "false" }).active).toBe(false);
  });

  it("Stripe payments setting", () => {
    const { t } = setup();
    const stripe = (value: unknown) => {
      writeSettingsSection(t.db, "payments", { stripe: value });
      return (readSettings(t.db).payments as Rec).stripe;
    };
    for (const value of ["false", false, 0, "0"])
      expect([value, stripe(value)]).toEqual([value, false]);
    for (const value of ON) expect([value, stripe(value)]).toEqual([value, true]);
  });

  // Client Access emails the client about the team's posts in the project.
  it.each(["create", "update"] as const)(
    "project Client Access sent as off on %s: the client gets no email about a post",
    async (when) => {
      const { t } = setup();
      await t.request("POST", "/api/setup", { business: TEST_BUSINESS, owner: TEST_OWNER });
      const sends: string[] = [];
      configureEmailBinding({
        send: async (m) => {
          sends.push(m.to.join(","));
          return { messageId: "<m@example.com>" };
        },
      });
      writeSettingsSection(t.db, "emails", {
        provider: "cloudflare",
        smtpFrom: "billing@example.com",
      });
      const client = await t.request("POST", "/api/resources/clients", {
        organization: "Globex",
        email: "ap@example.com",
      });
      const clientSourceId = client.json.data.sourceId as string;
      /** Whether a team post on a project saved with `clientAccess: value` reaches the client. */
      const emailed = async (value: unknown) => {
        const made = await t.request("POST", "/api/resources/projects", {
          title: "Website",
          clientSourceId,
          ...(when === "create" ? { clientAccess: value } : {}),
        });
        const id = made.json.data.sourceId as string;
        if (when === "update")
          await t.request("PUT", `/api/resources/projects/${id}`, { clientAccess: value });
        sends.length = 0;
        const post = await t.request("POST", `/api/projects/${id}/comments`, { body: "News" });
        expect(post.status, JSON.stringify(post.json)).toBeLessThan(300);
        await deliverNotificationEmails({ db: t.db, sqlite: t.sqlite }, {});
        return sends.includes("ap@example.com");
      };
      for (const value of ["false", false, 0, "0", "no"])
        expect([value, await emailed(value)]).toEqual([value, false]);
      for (const value of ON) expect([value, await emailed(value)]).toEqual([value, true]);
    },
  );

  it("time kept off a retainer does not use up the client's hours", () => {
    const { make, change } = setup();
    make("retainers", {
      clientSourceId: "c-acme",
      startDate: "2026-01-01",
      amount: 1000,
      hours: 10,
    });
    const entry = (body: Rec) =>
      make("timeEntries", {
        clientSourceId: "c-acme",
        date: "2026-06-01",
        duration: 3600,
        ...body,
      });
    for (const value of ["false", false, 0, "0", "no"]) {
      const made = entry({ applyToRetainer: value });
      expect([value, made.billed]).toEqual([value, false]);
      const saved = change("timeEntries", made.sourceId, {
        applyToRetainer: value,
        duration: 7200,
      });
      expect([value, saved.billed]).toEqual([value, false]);
      // Non-billable time never draws a retainer down.
      const free = entry({ billable: value });
      expect([value, free.billable, free.billed]).toEqual([value, false, false]);
    }
    for (const value of [...ON, null, undefined])
      expect([value, entry({ applyToRetainer: value }).billed]).toEqual([value, true]);
  });

  it("the quick New Expense box keeps Billable as ticked", async () => {
    const { t } = setup();
    await t.request("POST", "/api/setup", { business: TEST_BUSINESS, owner: TEST_OWNER });
    for (const billable of [true, false]) {
      const body = inlineExpenseBody({
        vendor: "Paper Co.",
        category: null,
        date: "2026-06-01",
        clientId: "c-acme",
        projectId: "",
        notes: "",
        amount: billable ? 10 : 20,
        currency: "USD",
        billable,
        tax: null,
        taxAmount: 0,
        taxInclusive: true,
      });
      const made = await t.request("POST", "/api/resources/expenses", body);
      expect(made.status, JSON.stringify(made.json)).toBeLessThan(300);
      const read = await t.request("GET", `/api/resources/expenses/${made.json.data.sourceId}`);
      expect([billable, read.json.data.billable]).toEqual([billable, billable]);
    }
  });

  it('"false" never makes an expense, service or task billable', () => {
    const { make, change } = setup();
    const bodies: Array<[ResourceName, Rec]> = [
      ["expenses", { amount: 10, clientSourceId: "c-acme" }],
      ["services", { name: "Design" }],
      ["tasks", { name: "Review" }],
    ];
    for (const [resource, body] of bodies) {
      const made = make(resource, { ...body, name: `${resource} off`, billable: "false" });
      expect([resource, made.billable]).toEqual([resource, false]);
      const saved = change(resource, made.sourceId, { billable: "false" });
      expect([resource, saved.billable]).toEqual([resource, false]);
      expect([resource, change(resource, made.sourceId, { billable: "true" }).billable]).toEqual([
        resource,
        true,
      ]);
    }
  });

  it('"false" never compounds a tax, which would charge the client more', () => {
    const { make, change } = setup();
    const tax = make("taxes", { name: "PST", amount: "7", compound: "false" });
    expect(tax.compound).toBe(false);
    expect(change("taxes", tax.sourceId, { compound: "false" }).compound).toBe(false);
    const total = (compoundedTax: unknown) =>
      make("invoices", {
        clientSourceId: "c-acme",
        lines: [
          {
            name: "Hosting",
            qty: 1,
            unitCost: 100,
            taxName1: "GST",
            taxPercent1: 5,
            taxName2: "QST",
            taxPercent2: 10,
            compoundedTax,
          },
        ],
      }).amount;
    expect(total("false")).toBe(total(false));
    expect(total("true")).toBe(total(true));
    expect(total(true)).not.toBe(total(false));
  });
});
