CREATE TEMP TABLE pilot_orders (
    order_id integer PRIMARY KEY,
    customer_id integer NOT NULL,
    order_day date NOT NULL,
    net_amount numeric(10,2)
);

INSERT INTO pilot_orders VALUES
    (101, 10, '2025-01-01', 40),
    (102, 10, '2025-01-03', 60),
    (103, 10, '2025-01-03', 60),
    (104, 10, '2025-01-09', 20),
    (105, 10, '2025-01-12', NULL),
    (201, 20, '2025-01-02', 50),
    (202, 20, '2025-01-06', 50),
    (203, 20, '2025-01-07', -10),
    (301, 30, '2025-01-05', 25);
