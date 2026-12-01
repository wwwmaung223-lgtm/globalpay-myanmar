# GlobalPay Myanmar

Repository for the GlobalPay Myanmar payment-platform project.

## Branch model
- `main`: production baseline. Do not push operational/security changes here without separate approval.
- `development`: integration and application development.
- `security`: security hardening and review work.

## Environments
- Production Neon branch: unchanged.
- Neon development branch: `development-security` (isolated from production).
- Runtime database role: `globalpay_runtime` (least-privilege read/write role; does not have BYPASSRLS).

## Security status
- Tenant-isolation migration is prepared in `database/migrations/0001_tenant_rls.sql`.
- The migration is not yet applied. The API must first set `app.user_id` transaction-locally after JWT verification and all endpoint queries must execute within that transaction context.
- No production database, environment variables, or live deployment have been changed.
- Do not store credentials, tokens, private keys, or raw payment secrets in this repository.

## Payment status
This repository does not establish that live payment processing is enabled. Provider integrations and settlement flows must be independently verified before any live-payment claim.
