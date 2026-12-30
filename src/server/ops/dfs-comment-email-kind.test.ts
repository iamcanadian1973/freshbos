/**
 * Sent Emails: the notice about a client's comment follows the kind of document the comment was
 * left on, also when another kind of document has the same number. Made-up data only.
 */
import { afterEach, beforeEach, describe, expect, it, vi } from "vite-plus/test";
import * as schema from "../../db/schema";
import { deliverNotificationEmails } from "../notifications/notification-emails";
import { createTeamMemberRecord } from "../services/auth-service";
import { getOrCreatePublicToken } from "../services/auth-store";
import {
  CLIENT_PORTAL_COOKIE_NAME,
  createClientPortalSession,
} from "../services/client-portal-store";
import { configureEmailBinding } from "../services/email-service";
import { writeSettingsSection } from "../settings-store";
import { createTestApp, TEST_BUSINESS, TEST_OWNER } from "../test-utils";

let t: ReturnType<typeof createTestApp>;
let ownerCookie: string;
let ip = 0;
const nextIp = () => `10.88.0.${++ip}`;

beforeEach(async () => {
  t = createTestApp();
  const setup = await t.request(
    "POST",
    "/api/setup",
    { business: TEST_BUSINESS, owner: TEST_OWNER },
    { "CF-Connecting-IP": nextIp() },
  );
  expect(setup.status).toBe(200);
  ownerCookie = t.getCookie();
  configureEmailBinding({ send: vi.fn(async () => ({ messageId: "<m@example.com>" })) });
  writeSettingsSection(t.db, "emails", { provider: "cloudflare", smtpFrom: "billing@example.com" });
  t.db
    .insert(schema.clients)
    .values({
      sourceId: "c-acme",
      organization: "Acme Inc.",
      email: "ap@acme.example.com",
      currencyCode: "USD",
      rawJson: {},
    })
    .run();
  // An invoice, an estimate and a project that all have the number 77.
  const doc = { sourceId: "77", clientSourceId: "c-acme", rawJson: {} };
  t.db
    .insert(schema.invoices)
    .values({ ...doc, invoiceNumber: "77", status: "sent", amount: "100.00", currencyCode: "USD" })
    .run();
  t.db
    .insert(schema.estimates)
    .values({ ...doc, estimateNumber: "77", status: "sent", amount: "100.00" })
    .run();
  t.db
    .insert(schema.projects)
    .values({ ...doc, title: "Website", active: true, clientAccess: true })
    .run();
});
afterEach(() => {
  configureEmailBinding(null);
  t.close();
});

async function call(cookie: string, method: string, path: string, body?: unknown) {
  const res = await t.app.request(`https://books.example.com${path}`, {
    method,
    headers: {
      "CF-Connecting-IP": nextIp(),
      "Content-Type": "application/json",
      ...(cookie ? { Cookie: cookie } : {}),
    },
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, json: (await res.json().catch(() => ({}))) as any };
}

function member(role: string, modules: Record<string, boolean> = {}) {
  const m = createTeamMemberRecord(
    t.db,
    {
      email: `${role}-${crypto.randomUUID().slice(0, 8)}@example.com`,
      firstName: role,
      role,
      customPermissions: { modules },
    },
    { status: "Active" },
  );
  return t.sessionCookie(m.userSourceId);
}

/** The subjects of the comment notices this member sees in Sent Emails. */
async function seen(cookie: string) {
  const res = await call(cookie, "GET", "/api/emails");
  expect(res.status, JSON.stringify(res.json)).toBe(200);
  return (res.json.data as Array<{ entityType: string; subject: string }>)
    .filter((e) => e.entityType === "notification")
    .map((e) => e.subject)
    .sort();
}

describe("comment notices and documents that share a number", () => {
  it("follows the document the comment was left on", async () => {
    const token = getOrCreatePublicToken(t.sqlite, "invoice", "77");
    const posted = await call("", "POST", `/api/public/invoices/${token}/comments`, { body: "Hi" });
    expect(posted.status, JSON.stringify(posted.json)).toBeLessThan(300);
    const acme = createClientPortalSession(t.sqlite, "c-acme", "ap@acme.example.com").token;
    const inProject = await call(
      `${CLIENT_PORTAL_COOKIE_NAME}=${encodeURIComponent(acme)}`,
      "POST",
      "/api/portal/projects/77/comments",
      { body: "Hello" },
    );
    expect(inProject.status, JSON.stringify(inProject.json)).toBeLessThan(300);
    await deliverNotificationEmails({ db: t.db, sqlite: t.sqlite });

    const invoiceNotice = "Acme Inc. commented on invoice 77";
    const projectNotice = "Acme Inc. posted in project Website";
    // Invoices, but not projects.
    expect(await seen(member("accountant"))).toEqual([invoiceNotice]);
    // Estimates and projects, but not invoices.
    expect(await seen(member("manager", { invoices: false }))).toEqual([projectNotice]);
  });

  it("hides a notice saved without its kind unless the member may see every kind that fits", async () => {
    t.db
      .insert(schema.sentEmails)
      .values({
        sourceId: "old-1",
        entityType: "notification",
        entitySourceId: "77",
        toEmail: TEST_OWNER.email,
        subject: "Old notice",
        body: "Body",
        status: "sent",
        sentAt: "2026-03-02T10:00:00.000Z",
        rawJson: { type: "client_comment" },
      })
      .run();

    expect(await seen(member("accountant"))).toEqual([]);
    expect(await seen(member("manager", { invoices: false }))).toEqual([]);
    expect(await seen(member("manager"))).toEqual(["Old notice"]);
    expect(await seen(ownerCookie)).toEqual(["Old notice"]);
  });
});
