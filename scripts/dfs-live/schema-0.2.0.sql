-- Tables of the live version (0.2.0, fdc4684), no data. Used by backup.sh to prove a backup file loads.
CREATE TABLE __miniflare_do_name (id INTEGER PRIMARY KEY, name TEXT);
CREATE TABLE accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  business_source_id TEXT,
  account_id TEXT,
  role TEXT,
  name TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE ai_category_suggestions (
          expense_source_id TEXT PRIMARY KEY,
          category_source_id TEXT,
          probability REAL NOT NULL DEFAULT 0,
          provider TEXT NOT NULL,
          model TEXT,
          status TEXT NOT NULL,
          error TEXT,
          created_at TEXT NOT NULL,
          decided_at TEXT
        );
CREATE TABLE app_events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  type TEXT NOT NULL,
  source TEXT NOT NULL,
  payload_json TEXT NOT NULL,
  received_at TEXT NOT NULL
);
CREATE TABLE app_meta (
    key TEXT PRIMARY KEY,
    value TEXT
  );
CREATE TABLE auth_account (
          id TEXT PRIMARY KEY,
          account_id TEXT NOT NULL,
          provider_id TEXT NOT NULL,
          user_id TEXT NOT NULL REFERENCES auth_user(id) ON DELETE CASCADE,
          access_token TEXT,
          refresh_token TEXT,
          id_token TEXT,
          access_token_expires_at INTEGER,
          refresh_token_expires_at INTEGER,
          scope TEXT,
          password TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
CREATE TABLE auth_api_tokens (
    id TEXT PRIMARY KEY,
    token_hash TEXT NOT NULL UNIQUE,
    token_prefix TEXT NOT NULL,
    user_source_id TEXT NOT NULL,
    name TEXT NOT NULL,
    read_only INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    last_used_at TEXT,
    expires_at TEXT,
    revoked_at TEXT
  );
CREATE TABLE auth_credentials (
    user_source_id TEXT PRIMARY KEY,
    password_hash TEXT NOT NULL,
    updated_at TEXT NOT NULL
  );
CREATE TABLE auth_jwks (
          id TEXT PRIMARY KEY,
          public_key TEXT NOT NULL,
          private_key TEXT NOT NULL,
          alg TEXT,
          crv TEXT,
          created_at INTEGER NOT NULL,
          expires_at INTEGER
        );
CREATE TABLE auth_session (
          id TEXT PRIMARY KEY,
          token TEXT NOT NULL UNIQUE,
          user_id TEXT NOT NULL REFERENCES auth_user(id) ON DELETE CASCADE,
          expires_at INTEGER NOT NULL,
          ip_address TEXT,
          user_agent TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
CREATE TABLE auth_sessions (
    id_hash TEXT PRIMARY KEY,
    user_source_id TEXT NOT NULL,
    created_at TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    last_seen_at TEXT,
    revoked_at TEXT,
    user_agent TEXT
  );
CREATE TABLE auth_tokens (
    token_hash TEXT PRIMARY KEY,
    user_source_id TEXT NOT NULL,
    purpose TEXT NOT NULL,
    created_at TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    used_at TEXT
  );
CREATE TABLE auth_two_factor (
          id TEXT PRIMARY KEY,
          secret TEXT NOT NULL,
          backup_codes TEXT NOT NULL,
          user_id TEXT NOT NULL REFERENCES auth_user(id) ON DELETE CASCADE,
          verified INTEGER DEFAULT 1,
          failed_verification_count INTEGER DEFAULT 0,
          locked_until INTEGER
        );
CREATE TABLE auth_user (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          email_verified INTEGER NOT NULL DEFAULT 0,
          image TEXT,
          two_factor_enabled INTEGER DEFAULT 0,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
CREATE TABLE auth_verification (
          id TEXT PRIMARY KEY,
          identifier TEXT NOT NULL,
          value TEXT NOT NULL,
          expires_at INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
CREATE TABLE bank_connection_credentials (
          connection_source_id TEXT PRIMARY KEY,
          provider TEXT NOT NULL,
          encryption TEXT NOT NULL,
          payload TEXT NOT NULL,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
CREATE TABLE bank_connections (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  institution_name TEXT,
  account_name TEXT,
  account_mask TEXT,
  account_type TEXT,
  currency_code TEXT,
  balance TEXT,
  status TEXT,
  last_synced_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE bank_reconciliation_items (
          reconciliation_source_id TEXT NOT NULL,
          bank_transaction_source_id TEXT NOT NULL,
          amount_minor INTEGER NOT NULL,
          PRIMARY KEY (reconciliation_source_id, bank_transaction_source_id)
        );
CREATE TABLE bank_reconciliations (
          source_id TEXT PRIMARY KEY,
          bank_connection_source_id TEXT NOT NULL,
          statement_start_date TEXT,
          statement_end_date TEXT NOT NULL,
          opening_balance_minor INTEGER NOT NULL,
          ending_balance_minor INTEGER NOT NULL,
          currency_code TEXT NOT NULL,
          status TEXT NOT NULL,
          created_at TEXT NOT NULL,
          created_by TEXT,
          completed_at TEXT,
          completed_by TEXT,
          updated_at TEXT NOT NULL
        );
CREATE TABLE bank_transaction_matches (
          bank_transaction_source_id TEXT PRIMARY KEY,
          match_type TEXT NOT NULL,
          match_source_id TEXT,
          created_at TEXT NOT NULL
        );
CREATE TABLE bank_transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  bank_connection_source_id TEXT,
  date TEXT,
  description TEXT,
  merchant TEXT,
  amount TEXT,
  currency_code TEXT,
  status TEXT,
  matched_expense_source_id TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE bill_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  bill_source_id TEXT NOT NULL,
  source_id TEXT,
  description TEXT,
  amount TEXT,
  currency_code TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE bill_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  bill_source_id TEXT,
  vendor_source_id TEXT,
  amount TEXT,
  currency_code TEXT,
  date TEXT,
  type TEXT,
  note TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE bill_vendors (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  name TEXT,
  email TEXT,
  phone TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE bills (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  vendor_source_id TEXT,
  bill_number TEXT,
  issue_date TEXT,
  due_date TEXT,
  amount TEXT,
  paid_amount TEXT,
  outstanding_amount TEXT,
  currency_code TEXT,
  status TEXT,
  notes TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE business_resources (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  endpoint_id TEXT NOT NULL,
  source_id TEXT NOT NULL,
  source_number TEXT,
  title TEXT,
  client_source_id TEXT,
  project_source_id TEXT,
  invoice_source_id TEXT,
  parent_source_id TEXT,
  status TEXT,
  type TEXT,
  currency_code TEXT,
  amount TEXT,
  balance TEXT,
  start_date TEXT,
  end_date TEXT,
  issue_date TEXT,
  due_date TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE business_settings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  business_source_id TEXT UNIQUE,
  company_name TEXT,
  owner_name TEXT,
  email TEXT,
  phone TEXT,
  street TEXT,
  street2 TEXT,
  city TEXT,
  province TEXT,
  postal_code TEXT,
  country TEXT,
  fiscal_year_end TEXT,
  base_currency TEXT,
  tax_name TEXT,
  tax_number TEXT,
  default_tax_rate TEXT,
  theme_template TEXT,
  theme_primary_color TEXT,
  theme_font_name TEXT,
  logo_file_source_id TEXT,
  default_terms TEXT,
  default_notes TEXT,
  invoice_email_subject TEXT,
  invoice_email_body TEXT,
  estimate_email_subject TEXT,
  estimate_email_body TEXT,
  reminder_email_subject TEXT,
  reminder_email_body TEXT,
  enable_late_reminders INTEGER,
  enable_late_fees INTEGER,
  late_fee_percent TEXT,
  late_fee_days INTEGER,
  stripe_enabled INTEGER,
  stripe_account_id TEXT,
  paypal_enabled INTEGER,
  ach_enabled INTEGER,
  advanced_accounting_enabled INTEGER,
  smtp_host TEXT,
  smtp_port INTEGER,
  smtp_user TEXT,
  smtp_from TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE businesses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  business_uuid TEXT,
  account_id TEXT,
  accounting_systemid TEXT,
  name TEXT,
  default_currency_code TEXT,
  timezone TEXT,
  country TEXT,
  address_street TEXT,
  address_city TEXT,
  address_province TEXT,
  address_postal_code TEXT,
  address_country TEXT,
  phone_number TEXT,
  business_type TEXT,
  date_format TEXT,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE checkout_links (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  name TEXT,
  description TEXT,
  amount TEXT,
  currency_code TEXT,
  tax_source_id TEXT,
  active INTEGER,
  url_slug TEXT,
  payments_count INTEGER,
  total_collected TEXT,
  created_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE client_contacts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  client_source_id TEXT NOT NULL,
  source_id TEXT,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  phone TEXT,
  mobile_phone TEXT,
  is_primary INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE client_payment_methods (
          client_source_id TEXT PRIMARY KEY,
          provider TEXT NOT NULL,
          customer_id TEXT NOT NULL,
          payment_method_id TEXT NOT NULL,
          brand TEXT,
          last4 TEXT,
          exp_month INTEGER,
          exp_year INTEGER,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
CREATE TABLE client_portal_sessions (
    id_hash TEXT PRIMARY KEY,
    client_source_id TEXT NOT NULL,
    email TEXT NOT NULL,
    created_at TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    last_seen_at TEXT,
    revoked_at TEXT,
    user_agent TEXT
  );
CREATE TABLE client_portal_tokens (
    token_hash TEXT PRIMARY KEY,
    client_source_id TEXT NOT NULL,
    email TEXT NOT NULL,
    created_at TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    used_at TEXT
  );
CREATE TABLE clients (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  organization TEXT,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  phone TEXT,
  p_street TEXT,
  p_street2 TEXT,
  p_city TEXT,
  p_province TEXT,
  p_code TEXT,
  p_country TEXT,
  s_street TEXT,
  s_street2 TEXT,
  s_city TEXT,
  s_province TEXT,
  s_code TEXT,
  s_country TEXT,
  bus_phone TEXT,
  mob_phone TEXT,
  home_phone TEXT,
  fax TEXT,
  vat_name TEXT,
  vat_number TEXT,
  note TEXT,
  language TEXT,
  allow_late_fees INTEGER,
  allow_late_notifications INTEGER,
  outstanding_balance_json TEXT,
  overdue_balance_json TEXT,
  credit_balance_json TEXT,
  draft_balance_json TEXT,
  grand_total_balance_json TEXT,
  late_fee_json TEXT,
  late_reminders_json TEXT,
  last_activity TEXT,
  signup_date TEXT,
  currency_code TEXT,
  visibility_state INTEGER,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE credit_note_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  credit_note_source_id TEXT NOT NULL,
  source_id TEXT,
  name TEXT,
  description TEXT,
  quantity TEXT,
  unit_cost_amount TEXT,
  amount TEXT,
  currency_code TEXT,
  tax_name_1 TEXT,
  tax_amount_1 TEXT,
  tax_name_2 TEXT,
  tax_amount_2 TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE credit_notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  client_source_id TEXT,
  credit_number TEXT,
  credit_type TEXT,
  description TEXT,
  notes TEXT,
  terms TEXT,
  amount TEXT,
  paid_amount TEXT,
  remaining_amount TEXT,
  currency_code TEXT,
  date TEXT,
  status TEXT,
  display_status TEXT,
  v3_status TEXT,
  last_order_status TEXT,
  ext_archive INTEGER,
  lines_json TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE document_comments (
          source_id TEXT PRIMARY KEY,
          entity_type TEXT NOT NULL,
          entity_source_id TEXT NOT NULL,
          client_source_id TEXT,
          author_type TEXT NOT NULL,
          author_name TEXT NOT NULL,
          author_email TEXT,
          user_source_id TEXT,
          body TEXT NOT NULL,
          created_at TEXT NOT NULL
        );
CREATE TABLE estimate_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  estimate_source_id TEXT NOT NULL,
  source_id TEXT,
  position INTEGER,
  line_type TEXT,
  name TEXT,
  description TEXT,
  quantity TEXT,
  unit_cost_amount TEXT,
  unit_cost_currency_code TEXT,
  amount TEXT,
  currency_code TEXT,
  tax_name_1 TEXT,
  tax_rate_1 TEXT,
  tax_amount_1 TEXT,
  tax_name_2 TEXT,
  tax_rate_2 TEXT,
  tax_amount_2 TEXT,
  compounded_tax INTEGER,
  item_source_id TEXT,
  task_source_id TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE estimates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  client_source_id TEXT,
  estimate_number TEXT,
  status TEXT,
  ui_status TEXT,
  display_status TEXT,
  v3_status TEXT,
  description TEXT,
  notes TEXT,
  terms TEXT,
  po_number TEXT,
  discount_value TEXT,
  discount_total TEXT,
  accepted INTEGER,
  invoiced INTEGER,
  invoice_ids_json TEXT,
  is_proposal INTEGER,
  proposal_sections_json TEXT,
  currency_code TEXT,
  amount TEXT,
  create_date TEXT,
  street TEXT,
  street2 TEXT,
  city TEXT,
  province TEXT,
  code TEXT,
  country TEXT,
  organization TEXT,
  first_name TEXT,
  last_name TEXT,
  vat_name TEXT,
  vat_number TEXT,
  presentation_json TEXT,
  contacts_json TEXT,
  audit_logs_json TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE expense_attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  expense_source_id TEXT NOT NULL,
  file_source_id TEXT,
  media_type TEXT,
  jwt TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE expense_categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  category TEXT,
  parent_source_id TEXT,
  created_at TEXT,
  updated_at TEXT,
  is_cogs INTEGER,
  is_editable INTEGER,
  transaction_posted INTEGER,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE expense_taxes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  expense_source_id TEXT NOT NULL,
  slot INTEGER NOT NULL,
  tax_name TEXT,
  tax_percent TEXT,
  tax_amount TEXT,
  currency_code TEXT
);
CREATE TABLE expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  accounting_systemid TEXT,
  account_source_id TEXT,
  account_name TEXT,
  client_source_id TEXT,
  project_source_id TEXT,
  category_source_id TEXT,
  invoice_source_id TEXT,
  staff_source_id TEXT,
  profile_source_id TEXT,
  transaction_source_id TEXT,
  external_invoice_source_id TEXT,
  external_system_id TEXT,
  external_account_source_id TEXT,
  converse_project_source_id TEXT,
  modern_project_source_id TEXT,
  background_job_source_id TEXT,
  vendor TEXT,
  notes TEXT,
  currency_code TEXT,
  amount TEXT,
  date TEXT,
  bank_name TEXT,
  status INTEGER,
  markup_percent TEXT,
  compounded_tax INTEGER,
  from_bulk_import INTEGER,
  billable INTEGER,
  bill_matches_json TEXT,
  potential_bill_payment INTEGER,
  version INTEGER,
  has_receipt INTEGER,
  include_receipt INTEGER,
  is_cogs INTEGER,
  is_duplicate INTEGER,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE file_blobs (
          key TEXT NOT NULL,
          chunk INTEGER NOT NULL,
          data BLOB NOT NULL,
          content_type TEXT,
          size INTEGER NOT NULL,
          created_at TEXT NOT NULL,
          PRIMARY KEY (key, chunk)
        );
CREATE TABLE file_links (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  file_source_id TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_source_id TEXT NOT NULL,
  relation TEXT NOT NULL
);
CREATE TABLE files (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT UNIQUE,
  original_filename TEXT,
  local_path TEXT,
  media_type TEXT,
  byte_length INTEGER,
  sha256 TEXT,
  storage_status TEXT NOT NULL,
  source_jwt TEXT,
  source_bucket TEXT,
  source_key TEXT,
  source_filename TEXT,
  downloaded_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE freshbooks_connections (
          id INTEGER PRIMARY KEY,
          client_id TEXT NOT NULL,
          client_secret TEXT NOT NULL,
          redirect_uri TEXT NOT NULL,
          access_token TEXT,
          refresh_token TEXT,
          token_expires_at INTEGER,
          scope TEXT,
          identity_id TEXT,
          businesses_json TEXT NOT NULL DEFAULT '[]',
          selected_business_id TEXT,
          connected_by TEXT,
          connected_at TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
CREATE TABLE freshbooks_import_jobs (
          id TEXT PRIMARY KEY,
          status TEXT NOT NULL,
          mode TEXT NOT NULL,
          business_id TEXT NOT NULL,
          business_name TEXT,
          account_id TEXT,
          business_uuid TEXT,
          identity_json TEXT,
          step_index INTEGER NOT NULL DEFAULT 0,
          page INTEGER NOT NULL DEFAULT 1,
          cursor TEXT,
          attempts INTEGER NOT NULL DEFAULT 0,
          next_run_at INTEGER,
          progress_json TEXT NOT NULL,
          errors_json TEXT NOT NULL DEFAULT '[]',
          last_error TEXT,
          started_by TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          finished_at TEXT
        );
CREATE TABLE freshbooks_oauth_states (
          state_hash TEXT PRIMARY KEY,
          user_source_id TEXT NOT NULL,
          session_hash TEXT NOT NULL,
          expires_at INTEGER NOT NULL,
          created_at TEXT NOT NULL
        );
CREATE TABLE generic_resources (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  endpoint_id TEXT NOT NULL,
  source_id TEXT NOT NULL,
  title TEXT,
  status TEXT,
  amount TEXT,
  currency_code TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE invoice_automation_runs (
          invoice_source_id TEXT NOT NULL,
          kind TEXT NOT NULL,
          step INTEGER NOT NULL,
          due_date TEXT NOT NULL,
          scheduled_for TEXT NOT NULL,
          status TEXT NOT NULL,
          detail TEXT,
          created_at TEXT NOT NULL,
          PRIMARY KEY (invoice_source_id, kind, step, due_date)
        );
CREATE TABLE invoice_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_source_id TEXT NOT NULL,
  source_id TEXT,
  position INTEGER,
  line_type TEXT,
  name TEXT,
  description TEXT,
  quantity TEXT,
  unit_cost_amount TEXT,
  unit_cost_currency_code TEXT,
  amount TEXT,
  currency_code TEXT,
  tax_name_1 TEXT,
  tax_rate_1 TEXT,
  tax_amount_1 TEXT,
  tax_name_2 TEXT,
  tax_rate_2 TEXT,
  tax_amount_2 TEXT,
  compounded_tax INTEGER,
  modern_time_entries_json TEXT,
  expense_source_id TEXT,
  item_source_id TEXT,
  task_source_id TEXT,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE invoice_payment_options (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_source_id TEXT NOT NULL,
  gateway TEXT,
  gateway_name TEXT,
  enabled INTEGER,
  has_credit_card INTEGER,
  has_ach_transfer INTEGER,
  has_paypal_smart_checkout INTEGER,
  has_bacs_debit INTEGER,
  has_sepa_debit INTEGER,
  acss_debit INTEGER,
  stripe_account_id TEXT,
  entity_id TEXT,
  entity_type TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE invoices (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  client_source_id TEXT,
  invoice_number TEXT,
  status TEXT,
  display_status TEXT,
  v3_status TEXT,
  payment_status TEXT,
  description TEXT,
  notes TEXT,
  terms TEXT,
  po_number TEXT,
  discount_value TEXT,
  discount_total TEXT,
  deposit_amount TEXT,
  deposit_percentage TEXT,
  deposit_status TEXT,
  currency_code TEXT,
  amount TEXT,
  paid_amount TEXT,
  net_paid_amount TEXT,
  outstanding TEXT,
  create_date TEXT,
  due_date TEXT,
  date_paid TEXT,
  estimate_source_id TEXT,
  sent_id TEXT,
  parent_id TEXT,
  autobill_status TEXT,
  street TEXT,
  street2 TEXT,
  city TEXT,
  province TEXT,
  code TEXT,
  country TEXT,
  organization TEXT,
  first_name TEXT,
  last_name TEXT,
  vat_name TEXT,
  vat_number TEXT,
  presentation_json TEXT,
  late_fee_json TEXT,
  late_reminders_json TEXT,
  contacts_json TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  name TEXT,
  description TEXT,
  sku TEXT,
  inventory TEXT,
  quantity TEXT,
  unit_cost_amount TEXT,
  unit_cost_currency_code TEXT,
  tax_1_source_id TEXT,
  tax_2_source_id TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE journal_entry_accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  account_number TEXT,
  name TEXT,
  account_name TEXT,
  account_type TEXT,
  balance TEXT,
  currency_code TEXT,
  custom INTEGER,
  created_at TEXT,
  sub_accounts_json TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE journal_entry_details (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  detail_id TEXT,
  entry_id TEXT,
  account_source_id TEXT,
  account_name TEXT,
  account_number TEXT,
  account_type TEXT,
  sub_account_source_id TEXT,
  sub_account_name TEXT,
  sub_account_number TEXT,
  user_entered_date TEXT,
  name TEXT,
  description TEXT,
  detail_type TEXT,
  debit_amount TEXT,
  credit_amount TEXT,
  balance TEXT,
  currency_code TEXT,
  client_source_id TEXT,
  invoice_source_id TEXT,
  payment_source_id TEXT,
  expense_source_id TEXT,
  credit_note_source_id TEXT,
  entry_json TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE journal_entry_sub_accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  parent_account_source_id TEXT,
  sub_account_number TEXT,
  name TEXT,
  account_type TEXT,
  balance TEXT,
  currency_code TEXT,
  custom INTEGER,
  transaction_posted INTEGER,
  created_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE manual_journal_entries (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  name TEXT,
  description TEXT,
  user_entered_date TEXT,
  currency_code TEXT,
  total_debit TEXT,
  total_credit TEXT,
  lines_json TEXT,
  created_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE memberships (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_source_id TEXT NOT NULL,
  business_source_id TEXT NOT NULL,
  account_source_id TEXT,
  role TEXT,
  active INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE notification_emails (
          dedupe_key TEXT PRIMARY KEY,
          kind TEXT NOT NULL,
          recipient TEXT NOT NULL,
          to_email TEXT NOT NULL,
          client_source_id TEXT,
          entity_type TEXT,
          entity_source_id TEXT,
          subject TEXT NOT NULL,
          body TEXT NOT NULL,
          status TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          next_attempt_at TEXT,
          last_error TEXT,
          sent_email_source_id TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
CREATE TABLE notification_reads (
    user_source_id TEXT NOT NULL,
    event_id INTEGER NOT NULL,
    read_at TEXT NOT NULL,
    PRIMARY KEY (user_source_id, event_id)
  );
CREATE TABLE oauth_access_token (
          id TEXT PRIMARY KEY,
          token TEXT UNIQUE,
          client_id TEXT NOT NULL REFERENCES oauth_client(client_id),
          session_id TEXT REFERENCES auth_session(id) ON DELETE SET NULL,
          user_id TEXT REFERENCES auth_user(id),
          reference_id TEXT,
          authorization_code_id TEXT,
          resources TEXT,
          requested_user_info_claims TEXT,
          refresh_id TEXT REFERENCES oauth_refresh_token(id),
          expires_at INTEGER,
          created_at INTEGER,
          revoked INTEGER,
          confirmation TEXT,
          scopes TEXT NOT NULL
        );
CREATE TABLE oauth_client (
          id TEXT PRIMARY KEY,
          client_id TEXT NOT NULL UNIQUE,
          client_secret TEXT,
          client_discovery_id TEXT,
          disabled INTEGER DEFAULT 0,
          skip_consent INTEGER,
          enable_end_session INTEGER,
          subject_type TEXT,
          scopes TEXT,
          client_credentials_scopes TEXT,
          user_id TEXT REFERENCES auth_user(id),
          created_at INTEGER,
          updated_at INTEGER,
          name TEXT,
          uri TEXT,
          icon TEXT,
          contacts TEXT,
          tos TEXT,
          policy TEXT,
          software_id TEXT,
          software_version TEXT,
          software_statement TEXT,
          redirect_uris TEXT NOT NULL,
          post_logout_redirect_uris TEXT,
          backchannel_logout_uri TEXT,
          backchannel_logout_session_required INTEGER,
          token_endpoint_auth_method TEXT,
          application_type TEXT,
          jwks TEXT,
          jwks_uri TEXT,
          grant_types TEXT,
          response_types TEXT,
          require_pkce INTEGER,
          dpop_bound_access_tokens INTEGER DEFAULT 0,
          reference_id TEXT,
          metadata TEXT
        );
CREATE TABLE oauth_client_assertion (
          id TEXT PRIMARY KEY,
          expires_at INTEGER NOT NULL
        );
CREATE TABLE oauth_client_resource (
          id TEXT PRIMARY KEY,
          client_id TEXT NOT NULL REFERENCES oauth_client(client_id) ON DELETE CASCADE,
          resource_id TEXT NOT NULL REFERENCES oauth_resource(identifier) ON DELETE CASCADE,
          metadata TEXT,
          created_at INTEGER
        );
CREATE TABLE oauth_consent (
          id TEXT PRIMARY KEY,
          client_id TEXT NOT NULL REFERENCES oauth_client(client_id),
          user_id TEXT REFERENCES auth_user(id),
          reference_id TEXT,
          resources TEXT,
          requested_user_info_claims TEXT,
          scopes TEXT NOT NULL,
          created_at INTEGER,
          updated_at INTEGER
        );
CREATE TABLE oauth_refresh_token (
          id TEXT PRIMARY KEY,
          token TEXT NOT NULL UNIQUE,
          client_id TEXT NOT NULL REFERENCES oauth_client(client_id),
          session_id TEXT REFERENCES auth_session(id) ON DELETE SET NULL,
          user_id TEXT NOT NULL REFERENCES auth_user(id),
          reference_id TEXT,
          authorization_code_id TEXT,
          resources TEXT,
          requested_user_info_claims TEXT,
          expires_at INTEGER,
          created_at INTEGER,
          revoked INTEGER,
          rotated_at INTEGER,
          rotation_replay_response TEXT,
          rotation_replay_expires_at INTEGER,
          auth_time INTEGER,
          confirmation TEXT,
          scopes TEXT NOT NULL
        );
CREATE TABLE oauth_resource (
          id TEXT PRIMARY KEY,
          identifier TEXT NOT NULL UNIQUE,
          name TEXT NOT NULL,
          access_token_ttl INTEGER,
          refresh_token_ttl INTEGER,
          signing_algorithm TEXT,
          signing_key_id TEXT,
          allowed_scopes TEXT,
          custom_claims TEXT,
          dpop_bound_access_tokens_required INTEGER DEFAULT 0,
          disabled INTEGER DEFAULT 0,
          created_at INTEGER,
          updated_at INTEGER,
          policy_version INTEGER DEFAULT 1,
          metadata TEXT
        );
CREATE TABLE online_payment_orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  payment_source_id TEXT,
  invoice_source_id TEXT,
  client_source_id TEXT,
  gateway TEXT,
  charge_id TEXT,
  transaction_date TEXT,
  status TEXT,
  amount TEXT,
  fee_amount TEXT,
  net_amount TEXT,
  currency_code TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE other_incomes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  category_name TEXT,
  payment_type TEXT,
  source_name TEXT,
  date TEXT,
  amount TEXT,
  currency_code TEXT,
  note TEXT,
  taxes_json TEXT,
  visibility_state INTEGER,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  invoice_source_id TEXT,
  client_source_id TEXT,
  type TEXT,
  gateway TEXT,
  note TEXT,
  credit_note_source_id TEXT,
  from_credit INTEGER,
  order_id TEXT,
  transaction_id TEXT,
  bulk_payment_id TEXT,
  overpayment_id TEXT,
  send_client_notification INTEGER,
  order_json TEXT,
  currency_code TEXT,
  amount TEXT,
  date TEXT,
  updated_at TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE permissions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  account_id TEXT NOT NULL,
  key TEXT NOT NULL,
  value_json TEXT NOT NULL
);
CREATE TABLE project_services (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  project_source_id TEXT NOT NULL,
  service_source_id TEXT NOT NULL,
  name TEXT,
  billable INTEGER,
  vis_state INTEGER,
  raw_json TEXT
);
CREATE TABLE projects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  business_source_id TEXT,
  client_source_id TEXT,
  title TEXT,
  description TEXT,
  project_type TEXT,
  billing_method TEXT,
  fixed_price_amount TEXT,
  rate_amount TEXT,
  flat_rate TEXT,
  budget TEXT,
  due_date TEXT,
  internal INTEGER,
  project_manager_id TEXT,
  billed_amount TEXT,
  billed_status TEXT,
  retainer_id TEXT,
  group_id TEXT,
  complete INTEGER,
  active INTEGER,
  logged_duration INTEGER,
  services_json TEXT,
  created_at TEXT,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE public_tokens (
    token TEXT PRIMARY KEY,
    entity_type TEXT NOT NULL,
    entity_source_id TEXT NOT NULL,
    created_at TEXT NOT NULL
  );
CREATE TABLE recurring_expense_runs (
          profile_source_id TEXT NOT NULL,
          issue_date TEXT NOT NULL,
          expense_source_id TEXT,
          created_at TEXT NOT NULL,
          PRIMARY KEY (profile_source_id, issue_date)
        );
CREATE TABLE recurring_expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          source_id TEXT NOT NULL UNIQUE,
          status TEXT NOT NULL DEFAULT 'active',
          frequency TEXT NOT NULL,
          start_date TEXT,
          next_date TEXT,
          end_date TEXT,
          anchor_day INTEGER,
          occurrences INTEGER NOT NULL DEFAULT 0,
          total_occurrences INTEGER NOT NULL DEFAULT 0,
          staff_source_id TEXT,
          vendor TEXT,
          category_source_id TEXT,
          amount TEXT,
          currency_code TEXT,
          template_json TEXT NOT NULL,
          imported INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          raw_json TEXT
        );
CREATE TABLE recurring_profiles (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  client_source_id TEXT,
  profile_number TEXT,
  status TEXT,
  create_date TEXT,
  next_date TEXT,
  frequency TEXT,
  occurrences INTEGER,
  total_occurrences INTEGER,
  send_email INTEGER,
  include_pdf INTEGER,
  auto_bill INTEGER,
  description TEXT,
  notes TEXT,
  terms TEXT,
  po_number TEXT,
  discount_value TEXT,
  discount_total TEXT,
  amount TEXT,
  currency_code TEXT,
  presentation_json TEXT,
  lines_json TEXT,
  visibility_state INTEGER,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE recurring_runs (
          profile_source_id TEXT NOT NULL,
          issue_date TEXT NOT NULL,
          invoice_source_id TEXT,
          created_at TEXT NOT NULL,
          PRIMARY KEY (profile_source_id, issue_date)
        );
CREATE TABLE report_rows (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  report_run_source_id TEXT NOT NULL,
  row_path TEXT,
  label TEXT,
  amount TEXT,
  currency_code TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE report_runs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  report_type TEXT NOT NULL,
  started_at TEXT,
  filters_json TEXT NOT NULL,
  raw_json TEXT NOT NULL
);
CREATE TABLE restore_points (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  bookmark TEXT NOT NULL UNIQUE,
  kind TEXT NOT NULL,
  schema_from INTEGER,
  schema_to INTEGER,
  app_version TEXT,
  note TEXT,
  created_at TEXT NOT NULL
);
CREATE TABLE retainer_periods (
          retainer_source_id TEXT NOT NULL,
          period_start TEXT NOT NULL,
          period_end TEXT NOT NULL,
          fee TEXT,
          hours_budget TEXT,
          excess_rate TEXT,
          currency_code TEXT,
          invoice_source_id TEXT,
          excess_invoice_source_id TEXT,
          created_at TEXT NOT NULL,
          PRIMARY KEY (retainer_source_id, period_start)
        );
CREATE TABLE retainers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  client_source_id TEXT,
  title TEXT,
  status TEXT,
  frequency TEXT,
  start_date TEXT,
  next_issue_date TEXT,
  hours_budget TEXT,
  rate_amount TEXT,
  amount TEXT,
  currency_code TEXT,
  description TEXT,
  notes TEXT,
  terms TEXT,
  visibility_state INTEGER,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE schema_migrations (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  applied_at TEXT NOT NULL
);
CREATE TABLE sent_emails (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT UNIQUE,
  client_source_id TEXT,
  entity_type TEXT,
  entity_source_id TEXT,
  to_email TEXT,
  cc_email TEXT,
  subject TEXT,
  body TEXT,
  status TEXT,
  sent_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE service_rates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  service_source_id TEXT NOT NULL,
  amount TEXT,
  currency_code TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE services (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  business_source_id TEXT,
  name TEXT,
  billable INTEGER,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE source_exports (
  id TEXT PRIMARY KEY,
  created_at TEXT NOT NULL,
  account_id TEXT,
  business_id TEXT,
  manifest_json TEXT NOT NULL
);
CREATE TABLE source_records (
  id TEXT PRIMARY KEY,
  export_id TEXT NOT NULL REFERENCES source_exports(id) ON DELETE CASCADE,
  endpoint_id TEXT NOT NULL,
  source_id TEXT NOT NULL,
  source_number TEXT,
  display_name TEXT,
  status TEXT,
  currency_code TEXT,
  amount TEXT,
  updated_at TEXT,
  raw_json TEXT NOT NULL,
  imported_at TEXT NOT NULL
);
CREATE TABLE stripe_events (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL,
    processed_at TEXT NOT NULL
  );
CREATE TABLE tasks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  name TEXT,
  description TEXT,
  billable INTEGER,
  rate_amount TEXT,
  visibility_state INTEGER,
  raw_json TEXT NOT NULL
);
CREATE TABLE taxes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  accounting_systemid TEXT,
  name TEXT,
  number TEXT,
  amount TEXT,
  compound INTEGER,
  updated_at TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE time_entries (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  business_source_id TEXT,
  identity_source_id TEXT,
  client_source_id TEXT,
  project_source_id TEXT,
  service_source_id TEXT,
  task_source_id TEXT,
  invoice_source_id TEXT,
  started_at TEXT,
  local_started_at TEXT,
  created_at TEXT,
  duration INTEGER,
  note TEXT,
  billable INTEGER,
  billed INTEGER,
  is_logged INTEGER,
  active_timer INTEGER,
  pending_client TEXT,
  pending_project TEXT,
  pending_task TEXT,
  retainer_id TEXT,
  raw_json TEXT NOT NULL
);
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id TEXT NOT NULL UNIQUE,
  identity_uuid TEXT,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  language TEXT,
  timezone TEXT,
  setup_complete INTEGER,
  raw_json TEXT NOT NULL
);
CREATE INDEX ai_category_suggestions_status_idx ON ai_category_suggestions (status);
CREATE INDEX auth_account_user_idx ON auth_account (user_id);
CREATE INDEX auth_api_tokens_user_idx ON auth_api_tokens(user_source_id);
CREATE INDEX auth_session_user_idx ON auth_session (user_id);
CREATE INDEX auth_sessions_user_idx ON auth_sessions(user_source_id);
CREATE INDEX auth_tokens_user_idx ON auth_tokens(user_source_id);
CREATE INDEX auth_two_factor_secret_idx ON auth_two_factor (secret);
CREATE INDEX auth_two_factor_user_idx ON auth_two_factor (user_id);
CREATE INDEX auth_verification_identifier_idx ON auth_verification (identifier);
CREATE UNIQUE INDEX bank_reconciliation_items_tx_idx ON bank_reconciliation_items (bank_transaction_source_id);
CREATE INDEX bank_reconciliations_connection_idx ON bank_reconciliations (bank_connection_source_id, status);
CREATE INDEX bank_transaction_matches_record_idx ON bank_transaction_matches (match_type, match_source_id);
CREATE INDEX business_resources_client_idx ON business_resources(client_source_id);
CREATE INDEX business_resources_endpoint_idx ON business_resources(endpoint_id);
CREATE UNIQUE INDEX business_resources_endpoint_source_unique ON business_resources(endpoint_id, source_id);
CREATE INDEX business_resources_invoice_idx ON business_resources(invoice_source_id);
CREATE INDEX business_resources_project_idx ON business_resources(project_source_id);
CREATE UNIQUE INDEX client_contacts_client_source_unique ON client_contacts(client_source_id, source_id);
CREATE INDEX client_payment_methods_pm_idx ON client_payment_methods (payment_method_id);
CREATE INDEX client_portal_sessions_client_idx ON client_portal_sessions(client_source_id);
CREATE INDEX client_portal_tokens_client_idx ON client_portal_tokens(client_source_id, email);
CREATE INDEX credit_note_lines_credit_note_idx ON credit_note_lines (credit_note_source_id);
CREATE INDEX document_comments_entity_idx
          ON document_comments(entity_type, entity_source_id, created_at);
CREATE INDEX estimate_lines_estimate_idx ON estimate_lines (estimate_source_id);
CREATE INDEX expense_taxes_expense_idx ON expense_taxes (expense_source_id, slot);
CREATE INDEX expenses_profile_idx ON expenses (profile_source_id);
CREATE INDEX file_links_entity_idx ON file_links (entity_type, entity_source_id);
CREATE INDEX file_links_file_idx ON file_links (file_source_id);
CREATE INDEX freshbooks_import_jobs_created_idx ON freshbooks_import_jobs (created_at);
CREATE INDEX generic_resources_endpoint_idx ON generic_resources(endpoint_id);
CREATE UNIQUE INDEX generic_resources_endpoint_source_unique ON generic_resources(endpoint_id, source_id);
CREATE INDEX invoice_lines_invoice_idx ON invoice_lines (invoice_source_id);
CREATE INDEX invoice_payment_options_invoice_idx ON invoice_payment_options (invoice_source_id);
CREATE INDEX notification_emails_status_idx ON notification_emails (status, next_attempt_at);
CREATE INDEX oauth_access_token_client_idx ON oauth_access_token (client_id);
CREATE INDEX oauth_access_token_code_idx ON oauth_access_token (authorization_code_id);
CREATE INDEX oauth_access_token_refresh_idx ON oauth_access_token (refresh_id);
CREATE INDEX oauth_access_token_session_idx ON oauth_access_token (session_id);
CREATE INDEX oauth_access_token_user_idx ON oauth_access_token (user_id);
CREATE INDEX oauth_client_resource_client_idx ON oauth_client_resource (client_id);
CREATE INDEX oauth_client_resource_resource_idx ON oauth_client_resource (resource_id);
CREATE INDEX oauth_client_user_idx ON oauth_client (user_id);
CREATE INDEX oauth_consent_client_idx ON oauth_consent (client_id);
CREATE INDEX oauth_consent_user_idx ON oauth_consent (user_id);
CREATE INDEX oauth_refresh_token_client_idx ON oauth_refresh_token (client_id);
CREATE INDEX oauth_refresh_token_code_idx ON oauth_refresh_token (authorization_code_id);
CREATE INDEX oauth_refresh_token_session_idx ON oauth_refresh_token (session_id);
CREATE INDEX oauth_refresh_token_user_idx ON oauth_refresh_token (user_id);
CREATE INDEX project_services_project_idx ON project_services (project_source_id);
CREATE UNIQUE INDEX public_tokens_entity_unique ON public_tokens(entity_type, entity_source_id);
CREATE INDEX recurring_expenses_staff_idx ON recurring_expenses (staff_source_id);
CREATE INDEX report_rows_run_idx ON report_rows (report_run_source_id);
CREATE INDEX service_rates_service_idx ON service_rates (service_source_id);
CREATE INDEX source_records_endpoint_idx ON source_records(endpoint_id);
CREATE UNIQUE INDEX source_records_endpoint_source_unique ON source_records(endpoint_id, source_id);
CREATE INDEX source_records_export_idx ON source_records(export_id);
