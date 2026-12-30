/**
 * A mail password or API key that is only spaces is no new one: changing the server or provider
 * still drops the saved secret. Made-up data only.
 */
import { afterEach, beforeEach, describe, expect, it } from "vite-plus/test";
import { readSettings, writeSettingsSection } from "./settings-store";
import { createTestApp } from "./test-utils";

let t: ReturnType<typeof createTestApp>;
beforeEach(() => {
  t = createTestApp();
});
afterEach(() => t.close());

const emails = () => readSettings(t.db).emails as Record<string, unknown>;

describe("a secret of only spaces", () => {
  it("does not keep the SMTP password when the server changes", () => {
    writeSettingsSection(t.db, "emails", {
      smtpHost: "smtp.one.example.com",
      smtpPass: "made-up-password",
    });
    writeSettingsSection(t.db, "emails", { smtpHost: "smtp.two.example.com", smtpPass: "   " });
    expect(emails().smtpPass).toBeFalsy();
  });

  it("does not keep the API key when the provider changes", () => {
    writeSettingsSection(t.db, "emails", { provider: "resend", apiKey: "made-up-key" });
    writeSettingsSection(t.db, "emails", { provider: "postmark", apiKey: "   " });
    expect(emails().apiKey).toBeFalsy();
  });
});
