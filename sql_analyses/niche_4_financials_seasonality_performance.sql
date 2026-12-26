-- =========================================================================================================================
-- Financials & Seasonality Performance -- 
-- =========================================================================================================================
/*
# 1. EN: How do completed booking volume, total realized revenue, average booking value, 
and month-over-month (MoM) revenue change evolve over time on a monthly basis?

# PT: Como evoluem mês a mês o volume de reservas concluídas, a receita total realizada, 
o ticket médio por reserva e a variação percentual de receita em relação ao mês anterior (MoM)?
*/

WITH monthly_metrics AS (
SELECT
	YEAR(start_date) AS booking_year, 
    MONTH(start_date) AS booking_month,
    COUNT(booking_id) AS completed_bookings,
	ROUND(SUM(total_price), 2) AS monthly_revenue,
    ROUND(AVG(total_price), 2) AS avg_booking_ticket 
FROM bookings 
WHERE booking_status = 'completed'
GROUP BY  
	YEAR(start_date), 
    MONTH(start_date)
    
)

SELECT
	booking_year,
    booking_month,
    completed_bookings,
    monthly_revenue,
    avg_booking_ticket,
    LAG(monthly_revenue) OVER (ORDER BY booking_year, booking_month) AS prev_month_revenue, 
    ROUND((monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY booking_year, booking_month)) * 100 / 
    NULLIF((LAG(monthly_revenue) OVER(ORDER BY booking_year, booking_month)), 2), 0) AS mom_revenue_growth_pct
FROM monthly_metrics
ORDER BY 
    booking_year DESC,
    booking_month DESC;


-- =========================================================================================================================
/*
# 2. EN: How does the cumulative realized revenue (running total) from completed bookings evolve chronologically over time, 
and how does the result behave if we audit booking statuses alongside it?

# PT: Como evolui cronologicamente o faturamento acumulado progressivo (running total) das reservas concluídas, 
e como o resultado se comporta quando auditamos os status das reservas junto?
*/
WITH monthly_completed AS(
SELECT
	YEAR(start_date) AS booking_year,
    MONTH(start_date) AS booking_month,
    COUNT(booking_id) AS completed_bookings, 
    ROUND(SUM(total_price), 2) AS monthly_revenue 
FROM bookings 
WHERE booking_status = 'completed'
GROUP BY 
	YEAR(start_date),
    MONTH(start_date) 
    
)

SELECT
	booking_year,
    booking_month,
    completed_bookings,
    monthly_revenue,
    ROUND(SUM(monthly_revenue) OVER(ORDER BY booking_year, booking_month
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ), 2) AS running_total_revenue
FROM monthly_completed
ORDER BY booking_year, booking_month ;

-- ============================================================================
-- DATA QUALITY & STATUS AUDIT (Auxiliar / Não faz parte do SELECT principal)
-- PT-BR: Auditoria rápida para comprovar o impacto do filtro 'Completed'.
--        Sem esse filtro, R$ 122,70M (40,10% do bruto: R$ 61,68M em 'Canceled'
--        e R$ 61,02M em 'Confirmed') seriam misturados à receita realizada.
-- EN:    Quick audit proving why filtering by 'Completed' is mandatory.
--        Without it, R$ 122.70M (40.10% of gross: R$ 61.68M 'Canceled' and
--        R$ 61.02M 'Confirmed') would distort realized revenue.
-- ============================================================================
/*
SELECT
	booking_status,
    COUNT(booking_id) AS total_bookings,
    ROUND(SUM(total_price), 2) AS gross_amount, 
    ROUND(SUM(total_price) * 100 /
    NULLIF(SUM(SUM(total_price)) OVER (), 0), 2) AS share_pct
FROM bookings
GROUP BY booking_status
ORDER BY gross_amount DESC ; 

*/ 


-- =========================================================================================================================
/*
# 3. EN: How do completed booking volume, total realized revenue, revenue share, and average booking ticket compare 
across Southern Hemisphere seasonality regimes (Summer High Season, Winter High Season, and Regular Season)?

# PT: Como se comparam o volume de reservas concluídas, a receita total realizada, a participação percentual na receita 
e o ticket médio entre os regimes de sazonalidade do Hemisfério Sul (Alta Temporada de Verão, Alta Temporada de Inverno e Temporada Regular)?
*/

WITH seasonal_bookings AS(
SELECT
	booking_id,
    total_price, 
    CASE 
		WHEN MONTH(start_date) IN (12, 1, 2) THEN 'Summer High Season (Dec - Feb)'
        WHEN MONTH(start_date) IN (6, 7) THEN 'Winter High Season (Jun - Jul)'
        ELSE 'Regular / Shoulder Season'
	END AS seasonality_period
FROM bookings
WHERE booking_status = 'completed' 
)
    
SELECT 
	seasonality_period,
    COUNT(booking_id) AS completed_bookings,
    ROUND(SUM(total_price), 2) AS total_revenue,
    ROUND(AVG(total_price), 2) AS avg_booking_ticket,
    ROUND(SUM(total_price) * 100 / 
    NULLIF(SUM(SUM(total_price)) OVER(), 0), 2) AS revenue_share_pct
FROM seasonal_bookings
GROUP BY seasonality_period
ORDER BY total_revenue DESC ; 


-- =========================================================================================================================
/*
# 4. EN:  How does the actual booking price (total_price) compare against the expected base price (base_daily_rate × nights), 
and what share of completed bookings show discounts, surcharges/dynamic pricing premiums, or exact base-rate matches?

# PT: Como o preço real da reserva (total_price) se compara ao preço base esperado (base_daily_rate × noites), 
e qual a participação de reservas concluídas com desconto, adicional/tarifa dinâmica ou valor exato da diária base?


*/


WITH price_audit AS (
SELECT
	b.booking_id,
    DATEDIFF(b.end_date, b.start_date) AS nights,
    l.base_daily_rate,
    b.total_price, 
    ROUND(DATEDIFF(b.end_date, b.start_date) * l.base_daily_rate, 2) AS expected_base_price, 
    ROUND(b.total_price - (DATEDIFF(b.end_date, b.start_date) * l.base_daily_rate), 2) AS price_diff,
    ROUND(
		(b.total_price - (DATEDIFF(b.end_date, b.start_date) * l.base_daily_rate)) * 100.0 /
    NULLIF(DATEDIFF(b.end_date, b.start_date) * l.base_daily_rate, 0) , 2) AS price_diff_pct
FROM bookings b
INNER JOIN listings l ON b.listing_id = l.listing_id 
WHERE b.booking_status = 'completed' AND DATEDIFF(b.end_date, b.start_date) > 0 
)
SELECT 
	CASE
		WHEN ABS(price_diff) < 0.01 THEN 'Exact Base Rate'
        WHEN price_diff < 0 THEN 'Discounted (Below Base)'
        ELSE 'Surcharge / Dynamic Premium (Above Base)'
	END AS pricing_category,
    COUNT(booking_id) AS completed_bookings,
    ROUND(COUNT(booking_id) * 100.0 / 
    NULLIF(SUM(COUNT(booking_id) ) OVER(),0), 2) AS booking_share_pct, 
    ROUND(SUM(expected_base_price), 2) AS total_expected_base,
    ROUND(SUM(total_price), 2) AS total_actual_revenue,
	ROUND(SUM(price_diff), 2) AS total_price_diff,
    ROUND(AVG(price_diff_pct), 2) AS avg_diff_pct
FROM price_audit
GROUP BY pricing_category
ORDER BY completed_bookings DESC ;


-- =========================================================================================================================
/*
# 5. EN: How do booking volume, gross/realized revenue, average ticket, 
and completion/cancellation rates behave across payment methods and booking statuses, 
and where are the biggest conversion or leakage opportunities?  

# PT: Como se comportam o volume de reservas, a receita bruta/realizada, 
o ticket médio e as taxas de conclusão/cancelamento entre os métodos de pagamento e status de reserva, 
e onde estão as maiores oportunidades de conversão ou vazamento?


*/

WITH payment_summary AS (
SELECT
	COALESCE(NULLIF(TRIM(payment_method), ''), 'Unspecified') AS payment_method, 
    COUNT(booking_id) AS total_bookings, 
    SUM(CASE WHEN booking_status = 'completed' THEN 1 ELSE 0 END) AS completed_bookings,
    SUM(CASE WHEN booking_status = 'confirmed' THEN 1 ELSE 0 END) AS confirmed_bookings, 
    SUM(CASE WHEN booking_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_bookings, 
    ROUND(SUM(total_price), 2) AS gross_amount,
    ROUND(SUM(CASE WHEN booking_status = 'completed' THEN total_price ELSE 0 END), 2) AS realized_revenue,
    ROUND(SUM(CASE WHEN booking_status = 'canceled' THEN total_price ELSE 0 END), 2) AS canceled_amount,
    ROUND(AVG(CASE WHEN booking_status = 'completed' THEN total_price ELSE 0 END), 2) AS avg_completed_ticket 
       
FROM bookings
GROUP BY COALESCE(NULLIF(TRIM(payment_method), ''), 'Unspecified') 

)

SELECT 
	payment_method,
    total_bookings,
    completed_bookings,
    confirmed_bookings,
    canceled_bookings,
    ROUND(completed_bookings * 100.0 / NULLIF(total_bookings,0), 2) AS completion_rate_pct, 
    ROUND(canceled_bookings * 100.0 / NULLIf(total_bookings, 0), 2) AS canceled_rate_pct,
    gross_amount,
    realized_revenue,
    canceled_amount,
    avg_completed_ticket,
    ROUND(realized_revenue * 100.0 / NULLIF(SUM(realized_revenue) OVER() ,0), 2) AS realized_revenue_share_pct 
    
FROM payment_summary
ORDER BY realized_revenue DESC; 


