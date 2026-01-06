
create materialized view ganesh_gold.customers_active as 
select * except(`__START_AT`,`__END_AT`) from lakehouse.ganesh_silver.customers_scd2 where `__END_AT` is null;


create view ganesh_gold.customers_inactive as 
select * except(`__START_AT`,`__END_AT`)  from lakehouse.ganesh_silver.customers_scd2 where `__END_AT` is not null;


create materialized view ganesh_gold.top3_customer as 
SELECT
  c.customer_id,
  c.customer_name,
  c.customer_email,
  c.customer_city,
  c.customer_state,
  ROUND(SUM(s.total_amount)) AS total_amount
FROM
  lakehouse.ganesh_silver.sales_cleaned s
JOIN
  lakehouse.ganesh_gold.customers_active c
ON
  s.customer_id = c.customer_id
GROUP BY
  c.customer_id,
  c.customer_name,
  c.customer_email,
  c.customer_city,
  c.customer_state
ORDER BY
  total_amount DESC
LIMIT 3
;


create materialized view ganesh_gold.top3_customers_by_product as
WITH aggregated_sales AS (
  SELECT
    product_scd1.product_name,
    --customers_active.customer_id,
    customers_active.customer_name,
    customers_active.customer_email,
    customers_active.customer_city,
    customers_active.customer_state,
    round(SUM(sales_cleaned.total_amount)) AS total_amount
  FROM
    lakehouse.ganesh_gold.customers_active
  LEFT JOIN lakehouse.ganesh_silver.sales_cleaned
    ON customers_active.customer_id = sales_cleaned.customer_id
  LEFT JOIN lakehouse.ganesh_silver.product_scd1
    ON sales_cleaned.product_id = product_scd1.product_id
  GROUP BY
    product_scd1.product_name,
    --customers_active.customer_id,
    customers_active.customer_name,
    customers_active.customer_email,
    customers_active.customer_city,
    customers_active.customer_state
)
SELECT
  product_name,
  --customer_id,
  customer_email,
  customer_city,
  customer_state,
  customer_name,
  total_amount
FROM aggregated_sales
where product_name IS NOT NULL
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY product_name
  ORDER BY total_amount DESC
) <= 3