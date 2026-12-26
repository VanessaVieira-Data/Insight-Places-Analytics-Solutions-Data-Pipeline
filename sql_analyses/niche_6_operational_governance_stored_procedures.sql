-- =========================================================================================================================
-- Operational Governance & Safe Simulation (Stored Procedures) -- 
-- =========================================================================================================================
/*
# 1. EN: 
-- Procedure 1: Simulates nightly price adjustments gated by guest satisfaction (vw_guest_satisfaction_quality).
-- Read-only by design: validates input bounds and flags ineligible listings without mutating production data.

# PT: 
-- Procedure 1: Simula reajustes no valor da diária condicionados à satisfação dos hóspedes (vw_guest_satisfaction_quality).
-- Somente leitura (read-only) por padrão: valida os limites de entrada e sinaliza imóveis inelegíveis sem alterar os dados de produção.

*/

DELIMITER $$
CREATE PROCEDURE sp_simulate_price_adjustment_by_quality (
	IN p_property_type VARCHAR(50),
    IN p_adjustment_pct DECIMAL (5,2), 
    IN p_min_rating_for_hike DECIMAL (3,2) 

)
BEGIN 
	IF p_adjustment_pct < -50.00 OR p_adjustment_pct > 50.00 THEN SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Adjustment percentage must be between - 50.00 and +50.00. '; 
    END IF ; 

	SELECT 
		l.listing_id,
        l.owner_id,
        l.property_type,
        q.total_reviews,
        q.avg_rating,
        q.benchmark_status,
        l.base_daily_rate AS current_price, 
        CASE 
			WHEN p_adjustment_pct > 0 
				AND (q.avg_rating IS NULL OR q.avg_rating < p_min_rating_for_hike OR q.benchmark_status = 'Below Benchmark') 
				THEN 'Blocked - Quality Gate'
            ELSE 'Eligible'
		END AS simulation_status, 
        
        CASE
			WHEN p_adjustment_pct > 0
				AND (q.avg_rating IS NULL OR q.avg_rating < p_min_rating_for_hike OR q.benchmark_status = 'Below Benchmark')
                THEN l.base_daily_rate
			ELSE ROUND(l.base_daily_rate * (1 + p_adjustment_pct / 100.0), 2)
		END AS simulated_price, 
        
        CASE
			WHEN p_adjustment_pct > 0
				AND (q.avg_rating IS NULL OR q.avg_rating < p_min_rating_for_hike OR q.benchmark_status = 'Below Benchmark')
				THEN 0.00 
			ELSE ROUND(l.base_daily_rate * (p_adjustment_pct / 100.0), 2)
		END AS price_diff     
    FROM listings l 
    LEFT JOIN vw_guest_satisfaction_quality q ON l.listing_id = q.listing_id
    WHERE l.property_type = p_property_type 
    ORDER BY simulation_status ASC, l.listing_id ASC ; 

END $$
DELIMITER ;

CALL sp_simulate_price_adjustment_by_quality('Apartment', 60.00, 3.80) ; 

-- =========================================================================================================================
/*
# 2. EN: 
-- Procedure 2: Returns a single-customer summary using IN/OUT parameters.
-- Read-only by design: uses COALESCE to prevent NULL propagation when a customer has no bookings.

# PT: 
-- Procedure 2: Retorna um resumo de um único cliente usando parâmetros IN/OUT.
-- Somente leitura (read-only) por padrão: utiliza COALESCE para evitar a propagação de valores NULL quando um cliente não possui reservas.

*/

DROP PROCEDURE IF EXISTS sp_get_customer_summary ;
DELIMITER $$
CREATE PROCEDURE sp_get_customer_summary (
	IN p_customer_id VARCHAR(50), 
    OUT p_total_bookings INT, 
    OUT p_total_spent DECIMAL (12,2),
    OUT p_avg_ticket DECIMAL (10,2) 
)
BEGIN
	SELECT
		COUNT(b.booking_id),
        COALESCE(SUM(b.total_price), 0.00),
        COALESCE(ROUND(AVG(b.total_price),2), 0.00)
	INTO
		p_total_bookings,
        p_total_spent,
        p_avg_ticket
	FROM bookings b 
    WHERE b.customer_id = p_customer_id ; 

	SET p_total_bookings = COALESCE(p_total_bookings, 0);
    SET p_total_spent    = COALESCE(p_total_spent, 0.00);
    SET p_avg_ticket     = COALESCE(p_avg_ticket, 0.00);
END $$
DELIMITER ; 

/*
EN: -- Test 1: customer with bookings (e.g., ID '1000' — replace with a real ID from your bookings table)

PT:-- Teste 1: cliente com reservas (ex.: ID '1000' — troque por um ID real da sua tabela bookings)
*/ 
CALL sp_get_custome_summary ('1000', @total_bookings, @p_total_spent, @p_avg_ticket);

SELECT
	'1000' AS customer_id, 
	@total_bookings AS total_bookings,
    @p_total_spent AS total_spent,
    @p_avg_ticket AS avg_ticket ; 
    
/*
EN: -- Test 2: customer without bookings (validates COALESCE)

PT:-- Teste 2: cliente sem reservas (valida COALESCE)

*/ 

SET @total_bookings = NULL, @total_spent = NULL, @avg_ticket = NULL;
CALL sp_get_customer_summary('999999', @total_bookings, @total_spent, @avg_ticket);

SELECT
    '999999'          AS customer_id,
    @total_bookings AS total_bookings,
    @total_spent    AS total_spent,
    @avg_ticket     AS avg_ticket;


