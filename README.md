# GlobalPay Myanmar

Repository for the GlobalPay Myanmar payment-platform project.

## Branch model
- `main`: production baseline; do not change without separate approval.
- `development`: integration and application development.
- `security`: security hardening and review work.

## Environments
- Production Neon branch: unchanged.
- Neon development branch: `development-security` (isolated from production).
- Runtime database role: `globalpay_runtime` (read/write within `globalpay`, no superuser or BYPASSRLS).

## Security status
- Tenant RLS policies and FORCE ROW LEVEL SECURITY have been applied to all 15 application tables on Neon `development-security`.
- `database/migrations/0001_tenant_rls.sql` records the baseline migration.
- API integration is still required: after JWT verification, the API must set `app.user_id` transaction-locally and execute each tenant query in the same transaction.
- `system_settings` intentionally has no runtime RLS policy.
- Production database, environment variables, and live deployment have not been changed.
- Do not store credentials, tokens, private keys, or raw payment secrets in this repository.

## Repository visibility
The repository is currently public. Do not commit source code, environment files, credentials, customer data, or private operational details until repository visibility is changed to private.

## Payment status
A deployment being READY does not prove that live payment processing is enabled. Provider integrations and settlement flows must be independently verified before any live-payment claim.
