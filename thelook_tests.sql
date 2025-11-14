---For each user, find the date of their first order.
WITH date_ex AS(
SELECT
user_id
, order_id
, EXTRACT(DATE FROM created_at) AS `date`
FROM pragmatic-armor-465909-h9.thelook_project.orders AS orders)
, order_num AS(
SELECT
user_id
, order_id
, `date`
, ROW_NUMBER()OVER(PARTITION BY user_id ORDER BY `date`) AS order_number
FROM date_ex
ORDER BY user_id)
SELECT
user_id
, `date`
FROM order_num
WHERE order_number = 1;
----Find the top 5 spenders across all users.
SELECT
oi.user_id
, ROUND(SUM(p.retail_price),2) AS total_spend
, COUNT(oi.order_id) AS num_completed_orders
FROM pragmatic-armor-465909-h9.thelook_project.order_items AS oi
LEFT JOIN pragmatic-armor-465909-h9.thelook_project.products AS p
ON p.id = oi.product_id
WHERE status = 'Complete'
GROUP BY oi.user_id
ORDER BY total_spend DESC
LIMIT 5;

-----Find users who made more than one purchase
SELECT
user_id
, SUM(num_of_item) AS nb_items
, COUNT(order_id) AS nb_orders
FROM pragmatic-armor-465909-h9.thelook_project.orders AS o
GROUP BY user_id
HAVING nb_orders > 1
ORDER BY nb_orders DESC;

-----For each user, Max step they reached in the funnel (visit, view_product, add_to_cart, purchase).
WITH event_stage AS(
SELECT 
user_id
, CASE WHEN event_type IN('home', 'department', 'product') THEN 1
  WHEN event_type = 'cart' THEN 2
  WHEN event_type = 'purchase' THEN 3
  END AS funnel_stage
FROM pragmatic-armor-465909-h9.thelook_project.events AS events
WHERE event_type NOT IN('home', 'department', 'product', 'cart', 'purchase')
ORDER BY funnel_stage DESC)
SELECT
user_id
, MAX(funnel_stage) AS max_funnel_stage
FROM event_stage
GROUP BY user_id

------Average Order Value by Country
---spend/user with country details 
WITH order_value AS(
SELECT
users.country
, COUNT(DISTINCT oi.user_id) AS nb_users
, COUNT(order_id) AS nb_orders
, ROUND(SUM(sale_price),2) AS total_spend
FROM pragmatic-armor-465909-h9.thelook_project.order_items AS oi
LEFT JOIN pragmatic-armor-465909-h9.thelook_project.users AS users
ON users.id = oi.user_id
WHERE oi.status = 'Complete'
GROUP BY users.country)
SELECT
order_value.country
, ROUND(SUM(total_spend)/SUM(nb_orders),2) AS avg_order_value
FROM order_value
GROUP BY order_value.country
------Compare monthly revenue with the previous month. (LAG)
----- get monthly breakdown of revenue

WITH revenue AS(
SELECT
FORMAT_DATE('%Y-%m', created_at) AS month_year
, COUNT(order_id) AS nb_orders
, ROUND(SUM(sale_price), 2) AS revenue_month
FROM pragmatic-armor-465909-h9.thelook_project.order_items AS oi
WHERE status = 'Complete'
GROUP BY month_year
ORDER BY month_year DESC)
SELECT
month_year
, nb_orders
, revenue_month
, LAG(revenue_month)OVER(ORDER BY month_year) AS revenue_prev
, ROUND((revenue_month - LAG(revenue_month)OVER(ORDER BY month_year))/LAG(revenue_month)OVER(ORDER BY month_year),2) AS growth_rate
FROM revenue
ORDER BY month_year DESC

-----percentage of users who made a purchase among those who had a session (event) that month.
----extract the month, total users who had a session in that month, total users who made a purchase

WITH status AS(
SELECT
FORMAT_DATE('%Y-%m', oi.created_at) AS month
, COUNT(DISTINCT oi.user_id) AS user_purchase
FROM pragmatic-armor-465909-h9.thelook_project.order_items AS oi 
WHERE oi.status = 'Complete'
GROUP BY month)
, users AS(
SELECT
FORMAT_DATE('%Y-%m', events.created_at) AS month
, COUNT(DISTINCT events.user_id) AS user_sessions
FROM pragmatic-armor-465909-h9.thelook_project.events AS events
GROUP BY month)
SELECT
month
, user_sessions
, user_purchase
, ROUND((user_purchase/user_sessions * 100),2) AS cr
FROM status
FULL OUTER JOIN users
USING(month)
ORDER BY month DESC
----percentage of users who added something to the cart but didn’t complete a purchase.
-----one column = add to cart, one column = purchase
WITH event_types AS(
SELECT
user_id
----segment cart & purchase
, CASE 
    WHEN event_type = 'cart' THEN 1
    WHEN event_type = 'purchase' THEN 2
    END AS funnel_stage
FROM pragmatic-armor-465909-h9.thelook_project.events AS events
WHERE user_id IS NOT NULL
)
, fs AS(
SELECT
 IF(funnel_stage = 1, 1, 0) AS cart
 , IF (funnel_stage = 2, 1, 0) AS purchase
 FROM event_types)
 SELECT
 SUM(cart) AS users_cart
 , SUM(purchase) AS users_purchase
 , ROUND((SUM(cart) - SUM(purchase))/SUM(cart),2) AS users_no_purchase
 , ROUND((SUM(purchase)/SUM(cart)),2) AS cr
 FROM fs
----






