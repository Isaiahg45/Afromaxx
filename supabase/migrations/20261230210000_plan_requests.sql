-- One row per generated plan, used to cap how many each account can make a day.
CREATE TABLE IF NOT EXISTS public.plan_requests (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS plan_requests_user_day ON public.plan_requests (user_id, created_at);

-- Only the server touches this table.
ALTER TABLE public.plan_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plan_requests FROM anon, authenticated;
