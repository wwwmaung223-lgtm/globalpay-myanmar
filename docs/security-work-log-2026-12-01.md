# GlobalPay Myanmar — Security Work Log
Date: 2026-12-01

## Scope and authorization
The project owner explicitly authorized Production changes on 2026-12-01 when required. Production changes below are limited to the GlobalPay schema's tenant-isolation security baseline. Application connection strings, live payment configuration, customer records, and deployment aliases have not been changed.

## Repository
- Repository: https://github.com/wwwmaung223-lgtm/globalpay-myanmar
- Branches present: `main`, `development`, `security`.
- `main` and `development` application source branches were not changed in this security pass.
- Repository visibility is PUBLIC. Do not commit credentials, environment files, customer data, or connection strings.
- GitHub branch protection is not enabled. Neon branch protection was not available because the plan's protected-branch quota was reached.
- The `main` Git tree currently contains only `README.md`; the application source is not present in the repository.

## Neon schema baseline
- Development branch: `development-security` (`br-small-haze-bc55itqi`).
- Production main branch: `br-square-smoke-bc8160vz`.
- Both branches have the same GlobalPay schema signature: 15 tables and 157 columns.
- Created a least-privilege `globalpay_runtime` role on both branches with read/write access limited to schema `globalpay`.
- Verified the runtime role has `rolsuper=false` and `rolbypassrls=false` on both branches.
- Enabled FORCE ROW LEVEL SECURITY on all 15 GlobalPay tables on both branches.
- Installed 18 tenant policies across 14 tables on both branches. `system_settings` intentionally has no runtime policy and remains inaccessible to the runtime role.
- Policies cover merchant-owned records, memberships, KYC documents, orders, transactions, settlements, API keys, audit logs, provider connections, and webhook events.
- Cross-merchant relationship checks cover order/customer, transaction/order, and settlement-item/batch+transaction references.

## Tests completed
- On Development, created two isolated Neon Auth test identities and two synthetic merchant/customer/order fixtures. No real customer data was used.
- Under User A's runtime identity, A's merchant and customer were visible; B's merchant and customer were hidden.
- Under User B's runtime identity, B's merchant and customer were visible; A's merchant and customer were hidden.
- Cross-tenant customer INSERT attempts were rejected for both users. A cross-tenant UPDATE probe for User A was filtered to zero affected rows.
- Cross-merchant order/customer INSERT was rejected.
- Cross-merchant payment_transaction/order INSERT using an existing other-tenant order was rejected.
- Valid same-tenant test order and transaction INSERTs succeeded.
- On Development, the runtime role accepted transaction-local `app.user_id`; `globalpay.app_current_user_id()` returned the expected identity.
- A separate query after the test transaction showed the transaction-local identity had reset to NULL.
- On Development, an unmatched synthetic identity saw zero rows across all 15 GlobalPay tables.
- On Production, the runtime role accepted transaction-local identity and the helper returned it correctly.
- On Production, an unmatched synthetic identity saw zero rows across all 15 GlobalPay tables; a separate query without context returned NULL and zero visible merchants.
- On Production, verified 15/15 tables have RLS and FORCE RLS, with 18 policies on 14 tables.
- These are database-level tests. Full API-level tests of signup, merchant bootstrap, dashboard, and all API write paths remain required.

## Critical remaining issue: application integration
The currently inspected Vercel API source verifies JWTs in `requireUser()`, but its `db()` helper still uses `DATABASE_URL` / `POSTGRES_URL` directly. The inspected handlers issue ordinary queries without first setting transaction-local `app.user_id`. Vercel's current database role is `neondb_owner`, which has `BYPASSRLS=true`; therefore the deployed app is not yet protected by the newly installed RLS policies.

Required before switching application traffic:
1. Recover or reconstruct the complete application source from the original authoring source; do not use truncated deployment output as a replacement.
2. Ensure tenant-facing API queries use `globalpay_runtime` and execute the identity-setting query plus tenant query in one `sql.transaction([...])`.
3. Use a branch-scoped runtime connection string in Vercel Preview first; never put the Development connection string in Production.
4. Test signup, merchant bootstrap, dashboard, reads, permitted writes, denial of cross-merchant reads/writes, and transaction-context reset with two authenticated test users.
5. Only then set the Production runtime connection and deploy.

## Vercel/source retrieval status
- Production deployment and Preview deployments are READY; READY does not mean live payment processing is enabled.
- The Vercel project is not linked to the GitHub repository in the current project metadata.
- The Vercel deployment file endpoint returns complete small files such as `auth.js`, `dashboard.js`, and `health.js`, but truncates larger files such as `data.js`, `App.jsx`, and `style.css`. Complete app source has not been imported or rewritten; no incomplete application files were committed.
- No Vercel environment variables, aliases, or deployments were changed in this pass.

## Payment status
Do not represent GlobalPay as processing live payments. The tenant-isolation baseline is installed, but API integration and payment-provider integration remain incomplete.
