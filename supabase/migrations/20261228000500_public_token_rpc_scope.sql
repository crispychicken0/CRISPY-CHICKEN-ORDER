-- Crispy Chicken: restrict capability-token RPCs to anonymous customer requests.
-- The token is a bearer capability; authenticated admin tools do not use this RPC.
begin;
revoke execute on function public.track_order(text) from authenticated;
revoke execute on function public.loyalty_by_token(text) from authenticated;
commit;
