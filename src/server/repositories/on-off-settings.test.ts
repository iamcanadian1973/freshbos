/**
 * API and MCP callers can send an on/off setting as text. "false" must never turn on anything that
 * emails a client or takes their money (HQ 6640).
 */
import { afterEach, describe, expect, it } from "vite-plus/test";
import { readSettings, writeSettingsSection } from "../settings-store";
import { createTestApp } from "../test-utils";
import { createTypedResource, updateTypedResource } from "./resources";
import type { ResourceName } from "./resources";

let apps: Array<ReturnType<typeof createTestApp>> = [];
afterEach(() => {
  for (const a of apps) a.close();
  apps = [];
});

type Rec = Record<string, any>;
const OFF = ["false", false, 0, undefined];
const ON = [true, "true"];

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

  it("online payments on a recurring invoice stay off", () => {
    const { make } = setup();
    const made = make("recurringProfiles", {
      clientSourceId: "c-acme",
      nextDate: "2999-01-01",
      lines: [{ name: "Hosting", qty: 1, unitCost: 100 }],
      onlinePaymentsEnabled: "false",
    });
    expect(made.rawJson.onlinePaymentsEnabled).toBe(false);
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
    for (const value of ["false", false, 0]) expect([value, stripe(value)]).toEqual([value, false]);
    for (const value of ON) expect([value, stripe(value)]).toEqual([value, true]);
  });
});
