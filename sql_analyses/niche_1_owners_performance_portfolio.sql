-- =========================================================================================================================
-- Owners Performance & Portfolio -- 
-- =========================================================================================================================
/*
# 1. EN: Which owners have at least one active property categorized as 'House', and what is their contact email?

# PT: Quais proprietários têm pelo menos um imóvel ativo categorizado como 'House', e qual é o e-mail de contato de cada um?
*/

SELECT
	o.owner_id,
    o.owner_name,
    o.email,
    l.property_type,
    l.is_active,
    COUNT(l.listing_id) AS active_houses_count
FROM listings l 
LEFT JOIN owners o ON l.owner_id = o.owner_id 
WHERE l.property_type = 'House' AND l.is_active = 1
GROUP BY 
	o.owner_id, 
	o.owner_name, 
	o.email, 
	l.property_type, 
	l.is_active 
ORDER BY active_houses_count  DESC;

-- ===========================================================================================================================================================================================================================================================================
/*
# 2. EN: List all owners (including those with zero listings) along with their total number of listings and a portfolio_tier column: 
	- 'Multi-Property' if they have more than 1 listing, 
    - 'Single-Property' if they have exactly 1, and 
    - 'No Listings' if they have 0.

# PT: Liste todos os proprietários (inclusive os que não têm imóveis) com o total de hospedagens e uma coluna portfolio_tier: 
	- 'Multi-Property' se tiverem mais de 1 imóvel, 
    - 'Single-Property' se tiverem exatamente 1, e 
    - 'No Listings' se tiverem 0.
*/


WITH owner_counts AS (
SELECT
	o.owner_id,
    o.owner_name,
    COALESCE(COUNT(l.listing_id), 0) AS total_listings 
FROM owners o 
LEFT JOIN listings l ON o.owner_id = l.owner_id
GROUP BY o.owner_id, o.owner_name

)
SELECT
	owner_id,
    owner_name,
    total_listings,
	CASE 
		WHEN total_listings > 1 THEN 'Multi-Property'
		WHEN total_listings = 1 THEN 'Single-Property'
		ELSE 'No Listings'
	END AS portfolio_tier
FROM owner_counts
ORDER BY total_listings DESC; 

-- ======================================================================================================================================================================
/*
# 3. EN: What is the complete financial and operational performance of every owner across all their listings including:
	- total bookings, 
    - completed bookings, 
    - canceled bookings, and 
    - total gross revenue (0.00 when there are no bookings)?

# PT: Qual é o desempenho financeiro e operacional completo de cada proprietário em todos os seus imóveis incluindo:
	- total de reservas, 
    - reservas concluídas (Completed), 
    - reservas canceladas (Canceled) e 
    - receita bruta total (0.00 quando não houver reservas)?
*/ 


SELECT 
    o.owner_id,
    o.owner_name,
    COALESCE(COUNT(b.booking_id), 0) AS total_bookings,
	COALESCE(COUNT(CASE WHEN b.booking_status = 'confirmed' THEN 1 END),0) AS total_confirmed,
	COALESCE(COUNT(CASE WHEN b.booking_status = 'canceled' THEN 1 END), 0) AS total_canceled,
	COALESCE(COUNT(CASE WHEN b.booking_status = 'completed'THEN 1 END), 0) AS total_completed,  
	COALESCE(SUM(b.total_price), 0) AS total_revenue
FROM owners o
LEFT JOIN listings l  ON o.owner_id = l.owner_id 
LEFT JOIN bookings b ON l.listing_id = b.listing_id
GROUP BY o.owner_id, o.owner_name
ORDER BY total_revenue DESC;


-- ======================================================================================================================================================================
/*
# 4. EN: Which owners generated total booking revenue above the average revenue per owner across all revenue-generating owners? 
Return their owner_id, owner_name, is_superhost, total_revenue, and the platform's average owner revenue alongside each row.

# PT: Quais proprietários geraram receita total de reservas acima da média de receita por proprietário entre aqueles que já faturaram? 
Retorne owner_id, owner_name, is_superhost, total_revenue e também a média da plataforma ao lado de cada linha.

*/ 

WITH owners_total_revenue AS (
SELECT
	o.owner_id,
    o.owner_name,
    o.is_superhost,
    SUM(b.total_price) AS total_revenue 
FROM owners o 
LEFT JOIN listings l ON o.owner_id = l.owner_id 
LEFT JOIN bookings b ON l.listing_id = b.listing_id 
GROUP BY o.owner_id , o.owner_name, o.is_superhost
HAVING total_revenue > 0


)

SELECT 
	owner_id, 
    owner_name, 
    is_superhost,
    total_revenue ,
	ROUND((SELECT AVG(total_revenue) FROM owners_total_revenue), 2) AS avg_owner_revenue
FROM owners_total_revenue
WHERE total_revenue > (SELECT AVG(total_revenue) FROM owners_total_revenue)
GROUP BY owner_id, owner_name, is_superhost , total_revenue 
ORDER BY total_revenue DESC; 

-- ======================================================================================================================================================================
/*
# 5. EN: Rank all revenue-generating owners from highest to lowest total_revenue using DENSE_RANK(), and also show the difference (revenue_gap_to_leader) 
between each owner's revenue and the #1 top-earning owner.

# PT: Ranqueie todos os proprietários com receita do maior para o menor total_revenue usando DENSE_RANK(), e mostre também a diferença (revenue_gap_to_leader) 
entre a receita de cada proprietário e a do proprietário em 1º lugar.
*/

WITH owners_revenue AS ( 

SELECT 
	o.owner_id,
    o.owner_name,
    SUM(b.total_price) AS total_revenue 
FROM owners o
LEFT JOIN listings l ON o.owner_id = l.owner_id 
LEFT JOIN bookings b ON l.listing_id = b.listing_id 
GROUP BY o.owner_id,
		 o.owner_name
HAVING total_revenue > 0 

)

SELECT 
	owner_id,
    owner_name, 
    total_revenue,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank, 
    ROUND(MAX(total_revenue) OVER () - total_revenue, 2) AS revenue_gap_to_leader 
FROM owners_revenue 
ORDER BY revenue_rank ASC, total_revenue DESC;

 -- ======================================================================================================================================================================
/*       

# 6. EN: Create a reusable view named vw_owners_performance that consolidates each owner's profile 
	      (owner_id, owner_name, email, total_listings, host_since, is_superhost), 
          total listings in listings, total bookings, completed bookings, and total revenue (COALESCE to 0.00), 
          without ORDER BY inside the view definition.

# PT: Crie uma view reutilizável chamada vw_owners_performance que consolide o perfil de cada proprietário 
          (owner_id, owner_name, email, total_listings, host_since, is_superhost), 
		  total de imóveis na tabela listings, total de reservas, reservas concluídas e receita total (COALESCE para 0.00), 
          sem ORDER BY dentro da definição da view.

*/ 

CREATE VIEW vw_owners_performance AS

SELECT 
	o.owner_id,
    o.owner_name,
    o.email,
    o.total_listings,
    o.host_since,
    o.is_superhost,
    COUNT(DISTINCT l.listing_id) AS actual_listings,
    COUNT(b.booking_id) AS total_bookings,
    COUNT(CASE WHEN b.booking_status = 'completed' THEN 1 END) AS completed_bookings,
    COALESCE(SUM(b.total_price), 0.00) AS total_revenue 
FROM owners o 
LEFT JOIN listings l ON o.owner_id = l.owner_id 
LEFT JOIN bookings b ON l.listing_id = b.listing_id 
GROUP BY o.owner_id,
		 o.owner_name,
		 o.email,
         o.total_listings,
		 o.host_since,
         o.is_superhost ;

 -- ======================================================================================================================================================================






