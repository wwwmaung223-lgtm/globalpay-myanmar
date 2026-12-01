-- GlobalPay Myanmar tenant-isolation baseline
-- Applied to Neon development-security and production main on 2026-12-01
-- Production application DB credentials remain unchanged until API transaction-context integration is verified.
-- API must set app.user_id transaction-locally after JWT verification.

BEGIN;
CREATE OR REPLACE FUNCTION globalpay.app_current_user_id()
RETURNS uuid LANGUAGE sql STABLE SET search_path=pg_catalog
AS $$ SELECT NULLIF(current_setting('app.user_id',true),'')::uuid $$;
CREATE OR REPLACE FUNCTION globalpay.app_is_merchant_member(p_merchant_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,globalpay
AS $$ SELECT EXISTS(SELECT 1 FROM globalpay.merchant_memberships mm WHERE mm.merchant_id=p_merchant_id AND mm.user_id=globalpay.app_current_user_id() AND mm.status='active') $$;
CREATE OR REPLACE FUNCTION globalpay.app_can_bootstrap_membership(p_merchant_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,globalpay
AS $$ SELECT EXISTS(SELECT 1 FROM globalpay.merchants m WHERE m.id=p_merchant_id AND m.created_by=globalpay.app_current_user_id()) $$;
REVOKE ALL ON FUNCTION globalpay.app_current_user_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION globalpay.app_is_merchant_member(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION globalpay.app_can_bootstrap_membership(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION globalpay.app_current_user_id() TO globalpay_runtime;
GRANT EXECUTE ON FUNCTION globalpay.app_is_merchant_member(uuid) TO globalpay_runtime;
GRANT EXECUTE ON FUNCTION globalpay.app_can_bootstrap_membership(uuid) TO globalpay_runtime;
ALTER TABLE globalpay.api_keys FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.audit_logs FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.customers FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.idempotency_keys FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.kyc_cases FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.kyc_documents FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.merchant_memberships FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.merchants FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.payment_orders FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.payment_transactions FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.provider_connections FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.settlement_batches FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.settlement_items FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.system_settings FORCE ROW LEVEL SECURITY;
ALTER TABLE globalpay.webhook_events FORCE ROW LEVEL SECURITY;
CREATE POLICY api_keys_tenant ON globalpay.api_keys USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY audit_logs_read ON globalpay.audit_logs FOR SELECT USING(merchant_id IS NOT NULL AND globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY audit_logs_insert ON globalpay.audit_logs FOR INSERT WITH CHECK(merchant_id IS NOT NULL AND globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY customers_tenant ON globalpay.customers USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY idempotency_keys_tenant ON globalpay.idempotency_keys USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY kyc_cases_tenant ON globalpay.kyc_cases USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY kyc_documents_tenant ON globalpay.kyc_documents USING(EXISTS(SELECT 1 FROM globalpay.kyc_cases kc WHERE kc.id=kyc_case_id AND globalpay.app_is_merchant_member(kc.merchant_id))) WITH CHECK(EXISTS(SELECT 1 FROM globalpay.kyc_cases kc WHERE kc.id=kyc_case_id AND globalpay.app_is_merchant_member(kc.merchant_id)));
CREATE POLICY memberships_read ON globalpay.merchant_memberships FOR SELECT USING(user_id=globalpay.app_current_user_id() OR globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY memberships_bootstrap ON globalpay.merchant_memberships FOR INSERT WITH CHECK(user_id=globalpay.app_current_user_id() AND role='owner' AND status='active' AND globalpay.app_can_bootstrap_membership(merchant_id));
CREATE POLICY merchants_read ON globalpay.merchants FOR SELECT USING(globalpay.app_is_merchant_member(id));
CREATE POLICY merchants_bootstrap ON globalpay.merchants FOR INSERT WITH CHECK(created_by=globalpay.app_current_user_id());
CREATE POLICY merchants_update ON globalpay.merchants FOR UPDATE USING(globalpay.app_is_merchant_member(id)) WITH CHECK(globalpay.app_is_merchant_member(id));
CREATE POLICY payment_orders_tenant ON globalpay.payment_orders USING(globalpay.app_is_merchant_member(merchant_id) AND (customer_id IS NULL OR EXISTS(SELECT 1 FROM globalpay.customers c WHERE c.id=customer_id AND c.merchant_id=payment_orders.merchant_id))) WITH CHECK(globalpay.app_is_merchant_member(merchant_id) AND (customer_id IS NULL OR EXISTS(SELECT 1 FROM globalpay.customers c WHERE c.id=customer_id AND c.merchant_id=payment_orders.merchant_id)));
CREATE POLICY payment_transactions_tenant ON globalpay.payment_transactions USING(globalpay.app_is_merchant_member(merchant_id) AND EXISTS(SELECT 1 FROM globalpay.payment_orders po WHERE po.id=order_id AND po.merchant_id=payment_transactions.merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id) AND EXISTS(SELECT 1 FROM globalpay.payment_orders po WHERE po.id=order_id AND po.merchant_id=payment_transactions.merchant_id));
CREATE POLICY provider_connections_tenant ON globalpay.provider_connections USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY settlement_batches_tenant ON globalpay.settlement_batches USING(globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(globalpay.app_is_merchant_member(merchant_id));
CREATE POLICY settlement_items_tenant ON globalpay.settlement_items USING(EXISTS(SELECT 1 FROM globalpay.settlement_batches sb JOIN globalpay.payment_transactions pt ON pt.id=settlement_items.transaction_id AND pt.merchant_id=sb.merchant_id WHERE sb.id=settlement_batch_id AND globalpay.app_is_merchant_member(sb.merchant_id))) WITH CHECK(EXISTS(SELECT 1 FROM globalpay.settlement_batches sb JOIN globalpay.payment_transactions pt ON pt.id=settlement_items.transaction_id AND pt.merchant_id=sb.merchant_id WHERE sb.id=settlement_batch_id AND globalpay.app_is_merchant_member(sb.merchant_id)));
CREATE POLICY webhook_events_tenant ON globalpay.webhook_events USING(merchant_id IS NOT NULL AND globalpay.app_is_merchant_member(merchant_id)) WITH CHECK(merchant_id IS NOT NULL AND globalpay.app_is_merchant_member(merchant_id));
-- system_settings intentionally has no runtime policy.
COMMIT;
