-- =========================================================================================================================
-- Listings Performance & Asset Analytics -- 
-- =========================================================================================================================
/*
# 1. EN: What is the geographic distribution of listings by state (and city), including the total number of listings, 
the count of active listings, and the activation rate percentage?

# PT: Qual é a distribuição geográfica dos imóveis por estado (e cidade), incluindo o total de imóveis, 
a quantidade de imóveis ativos e o percentual de taxa de ativação?
*/

SELECT
	a.state,
    a.city,
    COUNT(l.listing_id) AS total_listings,
    SUM(CASE WHEN l.is_active = 1 THEN 1 ELSE 0 END) AS active_listings_count,
    ROUND(SUM(CASE WHEN l.is_active = 1 THEN 1 ELSE 0 END) *100.00 / NULLIF(COUNT(l.listing_id), 0), 2) AS activation_rate_pct
FROM listings l 
INNER JOIN addresses a ON l.address_id = a.address_id 
GROUP BY a.state, a.city
ORDER BY 
		active_listings_count DESC,
        total_listings DESC; 

-- =========================================================================================================================
/*
# 2. EN: What is the portfolio breakdown and base daily rate distribution by property type, 
including the total number of listings, average base daily rate, minimum base daily rate, and maximum base daily rate?

# PT: Qual é a composição do portfólio e a distribuição da diária base por tipo de propriedade, 
incluindo o total de imóveis, a diária base média, a diária base mínima e a diária base máxima?
*/

SELECT
	property_type,
    COUNT(listing_id) AS total_properties,
    ROUND(AVG(base_daily_rate), 2) AS avg_base_daily_rate,
    MAX(base_daily_rate) AS max_daily_rate,
    MIN(base_daily_rate) AS min_daily_rate
FROM listings 
GROUP BY property_type
ORDER BY total_properties DESC; 

-- =========================================================================================================================
/*
# 3. EN: Which listings have never received any bookings, and what are their key attributes 
(such as property type, base daily rate, activation status, and creation date) 
to support commercial activation, pricing review, or listing quality improvements?

# PT: Quais imóveis nunca receberam nenhuma reserva e quais são seus principais atributos 
(como tipo de propriedade, diária base, status de ativação e data de criação) 
para apoiar ações de ativação comercial, revisão de preço ou melhoria da qualidade do anúncio?
*/

SELECT 
	l.listing_id,
    l.property_type,
    l.base_daily_rate,
    l.is_active,
    l.created_at
FROM listings l 
WHERE NOT EXISTS (
	SELECT 1
    FROM bookings b
    WHERE b.listing_id = l.listing_id 
)
ORDER BY 
	l.is_active DESC,
    l.base_daily_rate DESC; 


/*
# 3.1 EN: How are unbooked listings distributed across property types and activation statuses (is_active), to identify whether idleness is driven 
by inactive listings or active properties failing to convert?

# PT: Como os imóveis sem nenhuma reserva estão distribuídos por tipo de propriedade e status de ativação (is_active), para identificar se a ociosidade
decorre de anúncios inativos ou de imóveis ativos sem conversão?
*/

SELECT 
	l.property_type,
    l.is_active,
    COUNT(*) AS unbooked_listings
FROM listings l 
WHERE NOT EXISTS (
	SELECT 1 
    FROM bookings b
    WHERE b.listing_id = l.listing_id
)
GROUP BY l.property_type, l.is_active
ORDER BY l.property_type, l.is_active DESC ; 

-- ============================================================================================================================================
/*
# 4 EN: What is the revenue performance and actual average ticket (average booking value) by property type across completed bookings, 
including total completed bookings, total revenue generated, and average booking value? 

# PT: Qual é o desempenho de receita e o ticket médio real (valor médio por reserva) por tipo de propriedade considerando reservas concluídas, 
incluindo o total de reservas concluídas, a receita total gerada e o valor médio da reserva?
*/

SELECT 
	l.property_type,
    COUNT(b.booking_id) AS completed_bookings,
    ROUND(SUM(b.total_price), 2) AS total_revenue, 
    ROUND(AVG(b.total_price), 2) AS avg_booking
FROM listings l 
INNER JOIN bookings b ON l.listing_id = b.listing_id  
WHERE b.booking_status = 'completed'
GROUP BY l.property_type
ORDER BY total_revenue DESC, avg_booking DESC ; 

-- =========================================================================================================================
/*
# 5 EN: How can we create a reusable BI view (vw_listings_performance) 
that consolidates each listing's core details, location, host/owner information, 
completed bookings count, total accumulated revenue, and average booking value?  

# PT: Como podemos criar uma VIEW reutilizável para BI (vw_listings_performance) 
que consolide os dados principais de cada imóvel, localização, informações do proprietário/anfitrião, 
total de reservas concluídas, receita total acumulada e valor médio por reserva?
*/
CREATE OR REPLACE VIEW vw_listings_performance AS
SELECT 
	l.listing_id,
    l.property_type,
    l.base_daily_rate,
    l.bedrooms,
    l.max_guests,
    l.is_active,
    l.description,
    a.city,
    a.state,
    a.location_type,
    o.owner_id,
    o.owner_name,
    o.is_superhost,
    COUNT(b.booking_id) AS completed_bookings, 
    COALESCE(ROUND(SUM(b.total_price), 2), 0.00) AS total_revenue, 
	COALESCE(ROUND(AVG(b.total_price), 2), 0.00) AS avg_booking_ticket 
FROM listings l 
INNER JOIN addresses a ON l.address_id = a.address_id 
INNER JOIN owners o ON l.owner_id = o.owner_id
LEFT JOIN bookings b ON l.listing_id = b.listing_id AND b.booking_status = 'completed'
GROUP BY
	l.listing_id,
    l.property_type,
    l.base_daily_rate,
    l.bedrooms,
    l.max_guests,
    l.is_active,
    l.description,
    a.city,
    a.state,
    a.location_type,
    o.owner_id,
    o.owner_name,
    o.is_superhost ;


SELECT *
FROM vw_listings_performance
LIMIT 10; 

-- =========================================================================================================================
/*
# 6 EN: How does each completed booking's total value compare to the historical average booking value of the same listing, 
and what is the monetary difference (variance) between each booking and its listing's average?

# PT: Como o valor total de cada reserva concluída se compara à média histórica de reservas do próprio imóvel e 
qual é a diferença em valores (variação em reais) entre cada reserva e a média daquele imóvel?
*/

SELECT
	b.listing_id,
    l.property_type,
    b.booking_id,
    b.start_date,
    b.total_price AS booking_value,
    ROUND(AVG(b.total_price) OVER (partition by b.listing_id), 2) AS listing_avg_value,
    ROUND(b.total_price - AVG(b.total_price) OVER (partition by b.listing_id), 2) AS diff_from_listing_avg 
FROM bookings b 
INNER JOIN listings l ON b.listing_id = l.listing_id 
WHERE b.booking_status = 'completed'
ORDER BY b.listing_id , b.start_date ; 

-- =========================================================================================================================
/*
# 7 EN: Which listings have an average rating of 4.0 stars or higher, alongside their owner details, property type, 
and total review count, so we can evaluate both rating quality and sample reliability?

# PT: Quais imóveis possuem avaliação média igual ou superior a 4,0 estrelas, juntamente com os dados do proprietário, 
tipo de propriedade e total de avaliações, permitindo interpretar tanto a qualidade da nota quanto a confiabilidade da amostra? 
*/

SELECT 
	l.listing_id,
    l.property_type,
    o.owner_id,
    o.owner_name,
    o.is_superhost,
    COUNT(r.review_id) AS total_reviews,
    COALESCE(ROUND(AVG(r.rating), 2), 0) AS avg_rating
FROM listings l 
INNER JOIN owners o ON l.owner_id = o.owner_id 
INNER JOIN reviews r ON l.listing_id = r.listing_id 
GROUP BY 
	l.listing_id,
    l.property_type,
    o.owner_id,
    o.owner_name,
    o.is_superhost
HAVING COALESCE(ROUND(AVG(r.rating), 2), 0) >= 4
ORDER BY avg_rating ASC, total_reviews ASC ; 