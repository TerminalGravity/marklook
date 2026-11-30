-- Orders placed through the web store.
CREATE TABLE orders (
  id          BIGSERIAL PRIMARY KEY,
  customer_id BIGINT NOT NULL REFERENCES customers (id),
  placed_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  total_cents INTEGER NOT NULL CHECK (total_cents >= 0),
  status      TEXT NOT NULL DEFAULT 'processing'
);

/* Daily revenue for the last 30 days. */
SELECT date_trunc('day', placed_at) AS day,
       count(*)                      AS orders,
       sum(total_cents) / 100.0      AS revenue
FROM orders
WHERE status <> 'cancelled'
  AND placed_at > now() - INTERVAL '30 days'
GROUP BY 1
ORDER BY 1 DESC
LIMIT 30;
