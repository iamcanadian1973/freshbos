---
title: "HQ 6602: recurring invoices start as drafts, and add TelPay"
type: feature
created: "2026-12-21"
status: built
baseline_revision: "89a7a4d2"
risk: low
---

## Intent

A new recurring invoice can never email anyone unless the user picks it. TelPay is a payment type.

## Acceptance

- AC-6602-1: a new recurring invoice saved without touching the choice makes a draft and emails nobody (screen and server).
- AC-6602-2: a TelPay payment can be recorded, shown and exported.
- AC-6602-3: nothing else changes. Existing recurring invoices keep their choice.

## Decisions

- TelPay is on both lists that record a payment: client payments (`PAYMENT_METHODS`, also used by other income, bulk payments and the document inbox) and supplier bill payments.
- The refund method list on client credits is left as it was: a refund is not recording a payment, and that list already differs (no ACH).
- API and MCP callers that leave out `sendEmail` on a new template now get drafts.
