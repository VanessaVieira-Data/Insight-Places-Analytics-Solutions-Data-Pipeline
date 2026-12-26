-- =========================================================================================================================
-- Guest Satisfaction, Ratings & Experience Proxy (NPS) -- 
-- =========================================================================================================================
/*
# 1. EN: What is the overall rating distribution and review volume per score level, 
and how do ratings break down into satisfaction/NPS-proxy tiers (Promoters, Neutrals, Detractors) across the platform?

Interview rigor note: Since the reviews scale is 1 to 5 stars, these tiers are treated as an NPS proxy / rating sentiment buckets, 
not canonical 0–10 NPS.

# PT: Qual é a distribuição geral de notas e o volume de avaliações por nível de pontuação, 
e como as notas se dividem em faixas de satisfação/proxy de NPS (Promotores, Neutros, Detratores) na plataforma?

(Nota de rigor para entrevista: como a escala de reviews é de 1 a 5 estrelas, tratamos esses cortes como proxy de NPS / rating sentiment buckets, 
não como NPS canônico 0–10.)

*/

WITH rating_buckets AS (
SELECT
	rating,
    COUNT(review_id) AS total_reviews,
    CASE 
		WHEN rating = 5 THEN 'Promoter (5)'
        WHEN rating = 4 THEN 'Neutral / Passive (4)'
        ELSE 'Detractor (<=3)'
	END AS sentiment_tier 
FROM reviews
WHERE rating IS NOT NULL 
GROUP BY 
	rating,
	CASE 
		WHEN rating = 5 THEN 'Promoter (5)'
        WHEN rating = 4 THEN 'Neutral / Passive (4)'
        ELSE 'Detractor (<=3)'
	END 
)

SELECT
	rating,
    total_reviews,
    sentiment_tier,
    ROUND(total_reviews * 100.0 / NULLIF(SUM(total_reviews) OVER (), 0), 2) AS share_pct,
    ROUND(SUM(total_reviews) OVER(ORDER BY rating DESC) * 100.00 / 
    NULLIF(SUM(total_reviews) OVER (), 0), 2) AS cumulative_share_from_5_pct
FROM rating_buckets
ORDER BY rating DESC ; 

-- =========================================================================================================================
/*
# 2. EN: Which listings have critically low average ratings (for example, below 3.50) 
while maintaining a minimum review volume (e.g., at least 10 reviews) to avoid small-sample noise, 
and how do they compare in review count and low-rating share?

# PT: Quais imóveis apresentam nota média criticamente baixa (por exemplo, abaixo de 3,50) 
mantendo um volume mínimo de avaliações (ex.: pelo menos 10 avaliações) 
para evitar ruído de amostra pequena, e como eles se comparam em quantidade de avaliações e proporção de notas críticas?


*/

-- Interview rigor note: Minimum review threshold (HAVING) filters out small-sample noise before flagging critical listings.

SELECT
	r.listing_id,
    l.property_type,
    COUNT(r.review_id) AS total_reviews, 
    ROUND(AVG(r.rating), 2) AS avg_rating,
    SUM(CASE WHEN r.rating <= 2 THEN 1 ELSE 0 END) AS critical_reviews_1_2, 
    ROUND(SUM(CASE WHEN r.rating <= 2 THEN 1 ELSE 0 END) * 100.00 /
    NULLIF(COUNT(r.review_id), 0), 2) AS critical_share_pct 
FROM reviews r 
LEFT JOIN listings l ON r.listing_id = l.listing_id 
WHERE r.rating IS NOT NULL 
GROUP BY 
	r.listing_id,
    l.property_type
HAVING COUNT(r.review_id) >= 10 AND AVG(r.rating) < 3.50
ORDER BY avg_rating ASC, total_reviews DESC; 


-- =========================================================================================================================
/*
# 3. EN: How do hosts compare against the platform's global average rating (using a minimum review threshold, e.g., 
at least 10 reviews), and which hosts show the widest positive or negative gap?

# PT: Como os anfitriões se comparam à média global da plataforma (considerando um corte mínimo de volume, ex.: pelo menos 10 avaliações), 
e quais apresentam os maiores desvios positivos ou negativos?

*/

-- Interview rigor note: Compares each host's average rating against the global review average using a scalar subquery and minimum volume filter.
WITH host_rating AS (
SELECT 
	o.owner_id,
    o.owner_name,
    COUNT(r.review_id) AS total_reviews,
    ROUND(AVG(r.rating), 2) AS host_avg_rating
FROM reviews r 
LEFT JOIN listings l ON r.listing_id = l.listing_id 
LEFT JOIN owners o ON l.owner_id = o.owner_id 
WHERE r.rating IS NOT NULL 
GROUP BY o.owner_id, o.owner_name
HAVING COUNT(r.review_id) >= 10 

),
global_benchmark AS (
SELECT
	ROUND(AVG(rating), 2) AS global_avg_rating 
FROM reviews
WHERE rating IS NOT NULL 

)
SELECT
	hr.owner_id,
    hr.owner_name,
    hr.total_reviews,
    hr.host_avg_rating,
    ROUND(hr.host_avg_rating - gb.global_avg_rating, 2) AS rating_gap_vs_global,
    -- Operational threshold (±0.30 stars) chosen to separate meaningful gaps from minor noise; easily adjustable.
    CASE
		WHEN hr.host_avg_rating - gb.global_avg_rating >= 0.30 THEN 'Above Benchmark'
        WHEN hr.host_avg_rating - gb.global_avg_rating <= -0.30 THEN 'Below Benchmark'
        ELSE 'Near Average'
	END AS benchmark_status, 
    RANK() OVER(ORDER BY hr.host_avg_rating DESC, hr.total_reviews DESC) AS rank_pos
FROM host_rating hr 
CROSS JOIN global_benchmark gb
ORDER BY 
	rating_gap_vs_global ASC, 
    hr.total_reviews DESC ;


-- =========================================================================================================================
/*
# 4. EN: How are listings distributed across engagement tiers based on review volume (including listings with zero reviews), 
and what is the average rating for each tier?

# PT: Como os imóveis se distribuem entre faixas de engajamento com base no volume de avaliações (incluindo imóveis com zero avaliações), 
e qual é a nota média de cada faixa?

*/

WITH listing_reviews AS (
SELECT
	l.listing_id,
    COALESCE(COUNT(r.review_id), 0) AS total_reviews, 
	AVG(r.rating) AS listing_avg_rating
FROM listings l
LEFT JOIN reviews r ON l.listing_id = r.listing_id AND r.rating IS NOT NULL 
GROUP BY l.listing_id  
) 
SELECT
	CASE 
		WHEN total_reviews = 0 THEN '0 - No Reviews'
        WHEN total_reviews BETWEEN 1 AND 4 THEN '1 - Low (1-4)'
        WHEN total_reviews BETWEEN 5 AND 9 THEN '2 - Medium (5-9)'
        ELSE '3 - High (10+)'
	END AS engagement_tier, 
    COUNT(listing_id) AS total_listings,
    ROUND(COUNT(listing_id) * 100.0 /
    NULLIF(SUM(COUNT(listing_id)) OVER(), 0), 2) AS listings_share_pct, 
    ROUND(AVG(listing_avg_rating), 2) AS avg_listing_rating 
FROM listing_reviews
GROUP BY engagement_tier
ORDER BY engagement_tier ASC ; 


-- ================================================================================================================================================
/*
# 5. EN: Create the consolidated analytical view vw_guest_satisfaction_quality at the listing level, combining review volume, 
average rating, critical-rating share (<= 2), comparison against the global platform average, benchmark status (±0.30), 
and engagement tier — with no fixed ORDER BY in the definition and ready for BI tools and stored procedures.

# PT: Crie a view analítica consolidada vw_guest_satisfaction_quality no nível do imóvel, reunindo volume de avaliações, 
nota média, proporção de notas críticas (<= 2), comparação com a média global da plataforma, classificação em relação ao benchmark (±0,30) 
e faixa de engajamento — sem ORDER BY fixo na definição e pronta para consumo por BI e procedures.

*/

CREATE OR REPLACE VIEW vw_guest_satisfaction_quality AS
WITH global_benchmark AS (
	SELECT
		AVG(rating) AS global_avg_rating 
	FROM reviews
    WHERE rating IS NOT NULL 

),
listing_metrics AS (
	SELECT
		l.listing_id,
        l.owner_id,
        l.property_type,
        COUNT(r.review_id) AS total_reviews, 
        AVG(r.rating) AS avg_rating, 
        COALESCE(SUM(CASE WHEN r.rating <= 2 THEN 1 ELSE 0 END), 0) AS critical_reviews_1_2
	FROM listings l 
    LEFT JOIN reviews r ON l.listing_id = r.listing_id AND r.rating IS NOT NULL
    GROUP BY l.listing_id, l.owner_id, l.property_type

)
SELECT 
	lm.listing_id,
    lm.owner_id,
    lm.property_type,
    lm.total_reviews,
    ROUND(lm.avg_rating, 2) AS avg_rating, 
    lm.critical_reviews_1_2,
    ROUND(critical_reviews_1_2 * 100.0 /
    NULLIF(lm.total_reviews, 0), 2) AS critical_share_pct,
    ROUND(gb.global_avg_rating, 2) AS global_avg_rating,
    ROUND(lm.avg_rating - gb.global_avg_rating, 2) AS rating_gap_vs_global, 
    -- Operational threshold (±0.30 stars) chosen to separate meaningful gaps from minor noise; easily adjustable.
    CASE
		WHEN lm.avg_rating IS NULL THEN 'No Rating'
        WHEN lm.avg_rating - gb.global_avg_rating >= 0.30 THEN 'Above Benchmark'
        WHEN lm.avg_rating - gb.global_avg_rating <= -0.30 THEN 'Below Benchmark'
        ELSE 'Near Average'
	END AS benchmark_status, 
    CASE 
		WHEN lm.total_reviews = 0 THEN '0 - No Reviews'
        WHEN lm.total_reviews BETWEEN 1 AND 4 THEN '1 - Low (1-4)'
        WHEN lm.total_reviews BETWEEN 5 AND 9 THEN '2 - Medium (5-9)'
        ELSE '3 - High (10+)'
	END AS engagement_tier 
FROM listing_metrics lm 
CROSS JOIN global_benchmark gb ;

/*
-- Investigative check (View usage example): validates whether low review volume comes from 
few bookings or low post-stay review conversion.
-- Uses booking_status = 'completed' inside LEFT JOIN to count only review-eligible stays 
while preserving listings with zero bookings.
*/ 

SELECT
	gs.listing_id,
    gs.property_type, 
    gs.total_reviews, 
    COUNT(b.booking_id) AS total_bookings,
    gs.avg_rating,
    gs.engagement_tier 
FROM vw_guest_satisfaction_quality gs
LEFT JOIN bookings b ON gs.listing_id = b.listing_id AND b.booking_status = 'completed'
GROUP BY 
	gs.listing_id,
    gs.property_type, 
    gs.total_reviews, 
    gs.avg_rating,
    gs.engagement_tier ;


-- Global validation: 79.74% of completed bookings (34,460 / 43,216) receive a review with a non-null rating.
-- Takeaway: Low per-listing review counts are more likely tied to completed-booking volume (demand/discovery) than to guests skipping reviews after completed stays.
    
SELECT
    COUNT(b.booking_id) AS total_completed_bookings,
    COUNT(r.review_id) AS total_reviews,
    ROUND(COUNT(r.review_id) * 100.0 / NULLIF(COUNT(b.booking_id), 0), 2) AS overall_review_conversion_pct
FROM bookings b
LEFT JOIN reviews r
    ON b.booking_id = r.booking_id
    AND r.rating IS NOT NULL
WHERE b.booking_status = 'completed';