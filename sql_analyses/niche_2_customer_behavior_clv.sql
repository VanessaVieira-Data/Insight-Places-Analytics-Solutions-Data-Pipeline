-- =========================================================================================================================
-- Customer Behavior & CLV (Customer Lifetime Value) -- 
-- =========================================================================================================================
/*
# 1. EN: Which high-value customers have accumulated spending above the platform's global customer average?

# PT: Quais clientes de alto valor possuem faturamento acumulado superior à média global de gastos por cliente da plataforma?
*/

WITH customers_spent AS (

SELECT 
	customer_id,
    SUM(total_price) AS total_spent,
    AVG(SUM(total_price)) OVER() AS global_avg_spent
FROM bookings 
WHERE booking_status ='completed'
GROUP BY customer_id

)

SELECT 
	cs.customer_id, 
    c.customer_name,
    c.email, 
    c.travel_profile,
    ROUND(cs.total_spent, 2) AS total_spent, 
    ROUND(cs.global_avg_spent, 2) AS global_avg_spent    
FROM customers_spent cs 
INNER JOIN customers c ON cs.customer_id = c.customer_id
WHERE cs.total_spent > cs.global_avg_spent
ORDER BY cs.total_spent DESC;

-- =========================================================================================================================
/*
# 2. EN: Creating a consolidated Customer Lifetime Value (CLV) VIEW to drive marketing strategies and customer retention.

# PT: Criação de uma VIEW consolidada de Valor do Ciclo de Vida do Cliente (CLV) para estratégias e retenção de clientes.
*/

CREATE VIEW vw_customer_lifetime_value AS 
WITH booking_metrics AS (
SELECT 
	customer_id,
    SUM(CASE WHEN booking_status = 'completed'THEN 1 ELSE 0 END) AS completed_bookings,
    SUM(CASE WHEN booking_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_bookings,
    SUM(CASE WHEN booking_status = 'confirmed' THEN 1 ELSE 0 END) AS confirmed_bookings,
    COUNT(booking_id) AS total_bookings,
    ROUND(COALESCE(SUM(total_price), 0.00),2) AS total_spent,
    ROUND(COALESCE(AVG(total_price), 0.00),2) AS avg_ticket,
    MAX(start_date) AS last_booking
FROM bookings 
GROUP BY customer_id

)

SELECT 
	c.customer_id,
    c.customer_name,
    c.email,
    c.preferred_language,
    c.preferred_currency,
    c.travel_profile,
    COALESCE(bm.completed_bookings, 0) AS completed_bookings, 
    COALESCE(bm.canceled_bookings, 0) AS canceled_bookings,
    COALESCE(bm.confirmed_bookings, 0) AS confirmed_bookings, 
    COALESCE(bm.total_bookings, 0) AS total_bookings,
    COALESCE(bm.total_spent, 0) AS total_spent,  
    COALESCE(bm.avg_ticket, 0) AS avg_ticket,
    COALESCE(bm.last_booking, 0) AS last_booking
FROM customers c
LEFT JOIN booking_metrics bm ON c.customer_id = bm.customer_id
; 

-- =========================================================================================================================
/*
# 3. EN: What is the average ticket and average length of stay per customer profile?

# PT: Qual é o ticket médio e a duração média da estadia por perfil de viagem do cliente?
*/

SELECT 
	c.travel_profile,
    COUNT(b.booking_id) AS total_bookings , 
    ROUND(SUM(b.total_price), 2) AS total_spent,
    ROUND(AVG(b.total_price), 2) AS avg_ticket, 
    ROUND(AVG(DATEDIFF(b.end_date, b.start_date)), 0) AS avg_stay
    
FROM customers c 
INNER JOIN bookings b ON c.customer_id = b.customer_id
WHERE b.booking_status = 'completed'
GROUP BY c.travel_profile 
ORDER BY avg_ticket DESC;

-- =========================================================================================================================
/*
# 4. EN: Customer Retention & Recurrence Segmentation: How are active customers distributed across recurrence tiers 
(One-time: 1 completed booking, Repeat: 2–4 completed bookings, and VIP / Loyal: 5+ completed bookings), 
and what share of the total customer base, total revenue, and average spend does each tier represent?

# PT: Segmentação de Retenção e Recorrência de Clientes: Como os clientes ativos estão distribuídos entre as faixas de recorrência 
(One-time: 1 reserva concluída, Repeat: 2 a 4 reservas concluídas e VIP / Loyal: 5 ou mais reservas concluídas), 
e qual é a participação de cada faixa no total da base ativa, na receita total e no gasto médio por cliente?
*/

WITH customer_orders AS (
SELECT
	customer_id,
    COUNT(booking_id) AS completed_count,
    SUM(total_price) AS customer_spent
FROM bookings
WHERE booking_status = 'completed' 
GROUP BY customer_id

),

segmented_customers AS (

SELECT
	customer_id,
    completed_count,
    customer_spent,
	CASE 
		WHEN completed_count = 1 THEN 'One-time' 
		WHEN completed_count BETWEEN 2 AND 4 THEN 'Repeat' 
		WHEN completed_count >= 5 THEN 'VIP/Loyal'
	END AS recurrence_tier
FROM customer_orders 

)

SELECT
	recurrence_tier,
    COUNT(customer_id) AS total_customers,
    ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER(), 2) AS customer_share_pct, 
	ROUND(SUM(customer_spent), 2) AS total_revenue,
    ROUND(SUM(customer_spent) * 100.0 / SUM(SUM(customer_spent)) OVER(), 2) AS revenue_share_pct,
    ROUND(AVG(customer_spent), 2) AS avg_spend_per_customer
FROM segmented_customers 
GROUP BY recurrence_tier
ORDER BY
	CASE recurrence_tier
		WHEN 'One-time'THEN 1
        WHEN 'Repeat'THEN 2
        WHEN 'VIP/Loyal'THEN 3 
	END ; 

-- =========================================================================================================================
/*
# 5. EN: Chronological sequencing of customer bookings using Window Functions to identify initial conversion 
and retention patterns.

# PT: Sequenciamento cronológico das reservas de cada cliente utilizando Window Functions para identificar 
a primeira conversão e padrões de retenção.
*/

WITH ranked_bookings AS (
SELECT 
	customer_id, 
    booking_id,
    start_date,
    total_price,
    ROW_NUMBER() OVER(
    PARTITION BY customer_id
    ORDER BY start_date ASC, booking_id ASC
	) AS booking_sequence 
FROM bookings 
WHERE booking_status = 'completed'

) 

SELECT 
	CASE
		WHEN booking_sequence = 1 THEN '1. First Booking (Onboarding)'
        WHEN booking_sequence = 2 THEN  '2. Second Bookings (First Retention)'
        ELSE '3. 3rd+ Bookings (Consolidation)'
	END AS journey_stage, 
    COUNT(booking_id) AS total_bookings,
	COUNT(DISTINCT customer_id) AS unique_customers,
    ROUND(SUM(total_price), 2) AS total_revenue, 
    ROUND(SUM(total_price) * 100.0 / SUM(SUM(total_price)) OVER(), 2) AS revenue_share_pct,
    ROUND(AVG(total_price), 2) AS avg_ticket_per_booking
FROM ranked_bookings
GROUP BY journey_stage
ORDER BY journey_stage ; 


-- =========================================================================================================================
/*
# 6. EN: What is the distribution of preferred payment methods chosen by customers versus the actual payment methods used in bookings?

# PT: Qual é a distribuição dos métodos de pagamento preferidos dos clientes versus os métodos de pagamento efetivamente utilizados nas reservas?
*/


WITH customer_preferences AS (
    SELECT
        preferred_payment_method AS payment_method,
        COUNT(customer_id) AS total_customers_preferring,
        ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER(), 2) AS preferred_share_pct
    FROM customers
    GROUP BY preferred_payment_method
),
booking_payments AS (
    SELECT
        payment_method,
        COUNT(booking_id) AS total_bookings_used,
        ROUND(COUNT(booking_id) * 100.00 / SUM(COUNT(booking_id)) OVER(), 2) AS actual_usage_share_pct,
        ROUND(SUM(total_price), 2) AS total_revenue
    FROM bookings
    WHERE booking_status = 'completed'
    GROUP BY payment_method
),
all_methods AS (
    SELECT payment_method
    FROM customer_preferences
    UNION
    SELECT payment_method
    FROM booking_payments
)
SELECT
    am.payment_method,
    COALESCE(cp.total_customers_preferring, 0) AS customers_preferring,
    COALESCE(cp.preferred_share_pct, 0.00) AS preferred_share_pct,
    COALESCE(bp.total_bookings_used, 0) AS bookings_used,
    COALESCE(bp.actual_usage_share_pct, 0.00) AS actual_usage_share_pct,
    ROUND(COALESCE(bp.actual_usage_share_pct, 0) - COALESCE(cp.preferred_share_pct, 0), 2) AS gap_pp,
    COALESCE(bp.total_revenue, 0.00) AS total_revenue
FROM all_methods am
LEFT JOIN customer_preferences cp
    ON am.payment_method = cp.payment_method
LEFT JOIN booking_payments bp
    ON am.payment_method = bp.payment_method
ORDER BY bookings_used DESC;

-- =========================================================================================================================
/*
# 7. EN: Unified contact directory of all platform users (Owners and Customers) using UNION ALL for global communications.

# PT: Diretório unificado de contatos de todos os usuários da plataforma (Proprietários e Clientes) utilizando UNION ALL para comunicações globais.
*/

SELECT
	'Owner' AS user_role,
    owner_id AS user_id,
    owner_name AS full_name, 
    email,
    phone_number
FROM owners 

UNION ALL

SELECT
	'Customers' AS user_role,
    customer_id AS user_id, 
    customer_name AS full_name,
    email,
    phone_number
FROM customers 
ORDER BY user_role, full_name; 



