BEGIN;

CREATE TEMP TABLE order_state_demo (
    order_id integer PRIMARY KEY,
    ingest_id integer NOT NULL,
    received_at timestamptz NOT NULL,
    ordered_at timestamptz NOT NULL,
    status text NOT NULL
) ON COMMIT DROP;

DO $$
DECLARE
    pass integer;
    affected integer;
BEGIN
    FOR pass IN 1..3 LOOP
        WITH eligible AS (
            SELECT s.*
            FROM staging_orders AS s
            JOIN customers AS c USING (customer_id)
            WHERE s.order_id > 0
              AND s.ordered_at IS NOT NULL
              AND s.status IN ('complete', 'cancelled')
              AND (pass < 3 OR s.ingest_id = 1)
        ), winners AS (
            SELECT DISTINCT ON (order_id)
                   order_id, ingest_id, received_at, ordered_at, status
            FROM eligible
            ORDER BY order_id, received_at DESC, ingest_id DESC
        )
        INSERT INTO order_state_demo AS target
            (order_id, ingest_id, received_at, ordered_at, status)
        SELECT order_id, ingest_id, received_at, ordered_at, status
        FROM winners
        ON CONFLICT (order_id) DO UPDATE
        SET ingest_id = excluded.ingest_id,
            received_at = excluded.received_at,
            ordered_at = excluded.ordered_at,
            status = excluded.status
        WHERE (excluded.received_at, excluded.ingest_id)
            > (target.received_at, target.ingest_id);

        GET DIAGNOSTICS affected = ROW_COUNT;
        IF (pass = 1 AND affected <> 2) OR (pass > 1 AND affected <> 0) THEN
            RAISE EXCEPTION 'Unexpected write count for pass %: %', pass, affected;
        END IF;
    END LOOP;
    IF (SELECT array_agg(ingest_id ORDER BY order_id) FROM order_state_demo)
        IS DISTINCT FROM ARRAY[2, 3] THEN
        RAISE EXCEPTION 'Unexpected final source winners';
    END IF;
END
$$;

SELECT order_id, ingest_id
FROM order_state_demo
ORDER BY order_id;

ROLLBACK;
