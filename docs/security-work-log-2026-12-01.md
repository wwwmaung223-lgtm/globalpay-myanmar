# GlobalPay Myanmar — Security Work Log
Date: 2026-12-01

## Scope and safety boundary
All database changes in this work log target Neon branch `development-security` (`br-small-haze-bc55itqi`) only. Production Neon branch, Vercel production environment variables, and live deployment were not changed.

## Repository
- Repository: https://github.com/wwwmaung223-lgtm/globalpay-myanmar
- Branches present: `main`, `development`, `security`.
- `main` was not changed.
- Repository visibility is currently PUBLIC. Keep credentials, source files containing secrets, customer data, and environment files out of it until visibility is changed to private.
- GitHub branch protection has not been enabled in this work. The Neon plan rejected protecting the development branch because the protected-branch quota was reached.

## Neon development branch changes
- Created runtime role `globalpay_runtime` with `read_write` access scoped to schema `globalpay`.
- Verified role flags: `rolsuper=false`, `rolbypassrls=false`.
- Enabled FORCE ROW LEVEL SECURITY on all 15 tables in `globalpay`.
- Added tenant policies for merchant-owned records, memberships, KYC documents, orders, transactions, settlements, API keys, audit logs, provider connections, and webhook events.
- Left `system_settings` without a runtime policy, so the runtime role cannot access it through RLS.
- Added cross-merchant relationship checks for order/customer, transaction/order, and settlement-item/batch+transaction references.

## Tests completed
- Runtime role can execute the identity and membership helper functions.
- Runtime role sees zero merchant rows when no identity is set.
- Runtime role sees zero merchant rows for an unmatched test identity.
- Runtime role sees zero `system_settings` rows.
- Confirmed all 15 application tables have both RLS and FORCE RLS enabled.
- A two-real-user cross-tenant fixture test has not yet been completed because the test requires valid Neon Auth user identities and test data.

## Critical integration still required
The current Vercel API source verifies JWTs in `requireUser()`, but the inspected database helper uses `DATABASE_URL` / `POSTGRES_URL` directly and does not establish transaction-local `app.user_id` context. Therefore:
1. API queries must run with `globalpay_runtime`, not a BYPASSRLS database-owner role.
2. After JWT verification, each tenant query must execute in a transaction that first sets `app.user_id` with transaction-local scope.
3. The Neon runtime connection string must be installed only in a non-production Preview environment after code changes are reviewed.
4. Verify two authenticated users cannot read or write each other's merchant data before any production rollout.

The current production/runtime configuration has not been changed. RLS is not yet considered fully integrated into the deployed application.

## Source import limitation
The deployment source inventory contains 10 source files. The Vercel file-content endpoint returned truncated content for the larger files, so the complete application source has not been imported into this repository. No partial or broken application files were committed.
