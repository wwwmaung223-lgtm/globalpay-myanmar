# GlobalPay Myanmar

Repository for the GlobalPay Myanmar payment-platform project.

## Branch model
- `main`: production application source baseline; unchanged in this security pass.
- `development`: integration and application development.
- `security`: security hardening and review work.

## Environments
- Production Neon branch: tenant-isolation policy baseline applied on 2026-12-01.
- Neon development branch: `development-security`; same policy baseline applied.
- Both branches have the `globalpay_runtime` database role, limited to read/write access within `globalpay`, with no superuser or BYPASSRLS capability.
- Vercel Production environment variables and deployment were not changed.

## Security status
- FORCE ROW LEVEL SECURITY is enabled on all 15 GlobalPay tables on both Neon branches.
- 18 tenant policies are installed across 14 tables on both branches.
- `system_settings` intentionally has no runtime RLS policy.
- API integration is still required: after JWT verification, the API must set `app.user_id` transaction-locally and execute each tenant query in the same transaction.
- The current deployed API still uses the database-owner connection, which has BYPASSRLS. Therefore the deployed application is not yet protected by the new tenant policies.
- A two-real-user cross-tenant test is still required before switching application traffic to the runtime role.

## Repository visibility
The repository is currently public. Do not commit application source files, environment files, credentials, customer data, or private operational details until repository visibility is changed to private. The current GitHub connection does not expose a repository-visibility update action.

## Payment status
A deployment being READY does not prove that live payment processing is enabled. Provider integrations and settlement flows must be independently verified before any live-payment claim.
