# Insight Places: Analytics Solutions & Data Pipeline 🏠📊
---

### 🌐 Select Language / Selecione o Idioma
[![Language: English](https://img.shields.io/badge/Language-English-blue.svg)](#-english-version)
[![Idioma: Português](https://img.shields.io/badge/Idioma-Portugu%C3%Aas-green.svg)](#-vers%C3%A3o-em-portugu%C3%Aas)

---

## 🇬🇧 English Version


### 📋 Project Overview
This project simulates an end-to-end data engineering and analytics ecosystem for **Insight Places**, a fictitious vacation rental and property management platform. The primary objective is to build a robust data pipeline integrating **MySQL, Python, and Power BI**, transforming raw transactional records into an enriched relational database engineered for high-level business intelligence and strategic decision-making.

---

### 📌 Project Management & Methodology
This initiative followed the **Kanban methodology** to structure data engineering tasks, schema modifications, Python data wrangling workflows, and analytical queries.

* 📋 **Interactive Kanban Board:** [View Trello Board](https://trello.com/b/OJvRZc8H)

![Kanban Board Progress](docs/kanban_in_progress.png)

---

### 🛠️ Data Pipeline Architecture & Completed Stages

#### 🛢️ MySQL Architecture & Data Ingestion
* **Physical Modeling & Database Structure (DDL):** Configured the core relational database (`insight_places`) using `utf8mb4` character set and `utf8mb4_unicode_ci` collation for global character support. Enforced strict Primary Keys (PKs), Foreign Keys (FKs), and schema constraints (`NOT NULL`, `DEFAULT`, `UNIQUE`) to guarantee structural integrity.
* **Initial Data Ingestion (DML):** Bulk loaded approximately 10,000 raw records per entity across 6 relational tables (`addresses`, `bookings`, `customers`, `listings`, `owners`, `reviews`). Applied `INSERT IGNORE` logic for data idempotency and standardized all column attributes from Portuguese into business English.

#### 🐍 Python ETL & Data Wrangling
* **Data Enrichment & Synthetic Engineering:** Developed Python scripts utilizing `SQLAlchemy` and `PyMySQL` to transform and enrich raw entities with market-realistic operational metrics:
  * **`addresses`:** Added `location_type` attribute to classify property environments (e.g., Urban, Coastal, Rural).
  * **`listings`:** Added financial and physical metrics (`base_daily_rate`, `bedrooms`, `bathrooms`, `max_guests`, `description`) enabling real estate yield analytics.
  * **`bookings`:** Added behavioral fields (`booking_status`, `guests_count`, `payment_method`, `created_at`) to simulate reservation lifecycles and cancellation trends.
  * **`customers`:** Added demographic profile data (`gender`, `birth_date`, `travel_profile`, `is_identity_verified`) for customer segmentation and cohort modeling.
  * **`owners`:** Added historical profile metrics (`host_since`, `email`, `phone_number`) for host lifecycle tracking and Superhost eligibility logic.
  * **`reviews`:** Integrated relational `booking_id` FK and timestamp (`created_at`) to link feedback directly to completed stays, standardizing qualitative fields (`review_text`, `host_review`) in English for future NLP analytics.
* **ETL Pipeline & Data Governance:** Implemented automated integrity checks ($1:N$ cardinality validation, null key auditing) and secured database credentials using environment variables (`.env` via `python-dotenv`).

#### 📊 MySQL Analytical & Governance Layer (Completed)
* **Niche 1 — Owners Performance & Portfolio (`niche_1_owners_performance_portfolio.sql`):** Active `'House'` host lookup, portfolio tiering (`Multi-Property`, `Single-Property`, `No Listings`), financial/operational booking breakdowns, above-average revenue filtering, `DENSE_RANK()` leader-gap analysis, and the `vw_owners_performance` view.
* **Niche 2 — Customer Behavior & CLV (`niche_2_customer_behavior_clv.sql`):** Above-global-average spender identification, `vw_customer_lifetime_value` view, stay/ticket metrics by `travel_profile`, recurrence segmentation (`One-time`, `Repeat`, `VIP/Loyal`), `ROW_NUMBER()` onboarding-to-retention sequencing, preferred vs. actual payment method gap analysis, and a unified `UNION ALL` contact directory.
* **Niche 3 — Listings Performance & Asset Analytics (`niche_3_listings_performance_asset_analytics.sql`):** Geographic activation rates, base daily rate distributions by `property_type`, unbooked listing audits (overall and by `is_active`), completed revenue benchmarks, `vw_listings_performance` view, per-listing variance via `AVG() OVER (PARTITION BY ...)`, and rating/sample reliability queries.
* **Niche 4 — Financials & Seasonality Performance (`niche_4_financials_seasonality_performance.sql`):** Monthly `MoM` growth with `LAG()`, running-total revenue with a status-audit query proving the necessity of filtering `'Completed'`, Southern Hemisphere seasonality regimes, expected-vs-actual pricing audits, and payment-method completion/cancellation leakage analysis.
* **Niche 5 — Guest Satisfaction & Experience Proxy (`niche_5_guest_satisfaction_experience_proxy.sql`):** 1–5 star NPS-proxy buckets, critical-rating alerts (`HAVING COUNT >= 10` and `AVG < 3.50`), host gap benchmarking (`±0.30` stars with `RANK()`), review engagement tiers, `vw_guest_satisfaction_quality` view, and completed-booking review conversion checks.
* **Niche 6 — Operational Governance & Safe Simulation (`niche_6_operational_governance_stored_procedures.sql`):**
  * **`sp_simulate_price_adjustment_by_quality`:** Enforces input bounds (`[-50.00, +50.00]`) via `SIGNAL SQLSTATE '45000'` and applies a read-only quality gate blocking price increases on under-threshold or unreviewed listings while allowing discounts.
  * **`sp_get_customer_summary`:** Uses `IN`/`OUT` parameters, single-pass `SELECT ... INTO` aggregation, and `COALESCE` null-guarding validated against active (`'1000'`) and non-existent/no-booking (`'999999'`) customers.

---

### 🔍 Future Roadmap & Upcoming Phases

#### 📈 Power BI (Executive Insights & Visualizations)
- [ ] **Direct View / Analytical Layer Connection:** Connect Power BI to `vw_owners_performance`, `vw_customer_lifetime_value`, `vw_listings_performance`, and `vw_guest_satisfaction_quality` (plus base tables as needed).
- [ ] **Multidimensional Modeling (Star Schema):** Build dimension and fact tables, including a native calendar table (`dData`).
- [ ] **Advanced DAX Measures:** Formulate measures for total revenue, rolling occupancy rates, average daily rate (ADR), revenue per available room (RevPAR), and Yield Management.
- [ ] **Executive Dashboard Design:** Deliver interactive visual dashboards tailored for C-level executive decision-making.

---

<br>

---

## 🇧🇷 Versão em Português

[![Idioma: Português](https://img.shields.io/badge/Idioma-Portugu%C3%Aas-green.svg)](#-vers%C3%A3o-em-portugu%C3%Aas) | [![Language: English](https://img.shields.io/badge/Language-English-blue.svg)](#-english-version)

### 📋 Visão Geral do Projeto
Este projeto simula um ecossistema real de engenharia e análise de dados para a **Insight Places**, uma empresa fictícia de hospedagens e aluguel por temporada. O objetivo principal foi construir um pipeline de dados ponta a ponta integrando **MySQL, Python e Power BI**, transformando dados brutos transacionais em um banco de dados relacional enriquecido e preparado para inteligência de negócios estratégica.

---

### 📌 Gestão de Projeto & Metodologia
Esta iniciativa seguiu a **metodologia Kanban** para estruturar as tarefas de engenharia de dados, modificações de schema, rotinas de tratamento de dados em Python e consultas analíticas avançadas.

* 📋 **Quadro Kanban Interativo:** [Acessar Quadro no Trello](https://trello.com/b/OJvRZc8H)

![Progresso do Quadro Kanban](docs/kanban_in_progress.png)

---

### 🛠️ Arquitetura do Pipeline de Dados & Etapas Concluídas

#### 🛢️ Arquitetura MySQL & Ingestão de Dados
* **Modelagem Física e Estrutura de Banco (DDL):** Criação e configuração do banco relacional (`insight_places`) utilizando codificação `utf8mb4` e collation `utf8mb4_unicode_ci` para suporte completo a caracteres internacionais. Definição rigorosa de Chaves Primárias (PKs), Chaves Estrangeiras (FKs) e restrições de schema (`NOT NULL`, `DEFAULT`, `UNIQUE`), garantindo a integridade dos relacionamentos.
* **Carga Inicial de Dados (DML):** Ingestão massiva de aproximadamente 10 mil registros brutos por entidade em 6 tabelas relacionais (`addresses`, `bookings`, `customers`, `listings`, `owners`, `reviews`). A carga utilizou a estratégia `INSERT IGNORE` para garantir não duplicidade (idempotência), acompanhada da tradução dos atributos do português para o padrão corporativo em inglês.

#### 🐍 Python ETL & Data Wrangling
* **Enriquecimento de Dados & Engenharia Sintética:** Desenvolvimento de scripts em Python utilizando `SQLAlchemy` e `PyMySQL` para refatorar e enriquecer as entidades brutas com métricas operacionais realistas de mercado:
  * **`addresses`:** Adição do atributo `location_type` para categorizar o ambiente do imóvel (ex: Urbano, Litoral, Rural).
  * **`listings`:** Adição de atributos financeiros e físicos (`base_daily_rate`, `bedrooms`, `bathrooms`, `max_guests`, `description`) para possibilitar análises de rentabilidade imobiliária.
  * **`bookings`:** Adição de métricas comportamentais (`booking_status`, `guests_count`, `payment_method`, `created_at`) para simular o ciclo de vida das reservas e taxas de cancelamento.
  * **`customers`:** Adição de dados demográficos (`gender`, `birth_date`, `travel_profile`, `is_identity_verified`) para segmentação de clientes e análise de perfil.
  * **`owners`:** Adição de dados de histórico (`host_since`, `email`, `phone_number`) para acompanhar o tempo de casa do anfitrião e critérios de elegibilidade para Superhost.
  * **`reviews`:** Conexão relacional com a chave estrangeira `booking_id` e data (`created_at`) para vincular avaliações a estadias concluídas, padronizando os comentários (`review_text`, `host_review`) para o inglês.
* **Pipeline ETL & Governança de Dados:** Implementação de validações automatizadas de integridade (relacionamentos $1:N$, auditoria de chaves nulas) e proteção de credenciais de acesso através de variáveis de ambiente (`.env` via `python-dotenv`).

#### 📊 Camada Analítica & Governança em MySQL (Concluída)
* **Nicho 1 — Desempenho de Proprietários e Portfólio (`niche_1_owners_performance_portfolio.sql`):** Consulta de anfitriões com `'House'` ativa, faixas de portfólio (`Multi-Property`, `Single-Property`, `No Listings`), detalhamento financeiro/operacional de reservas, filtro acima da média de receita, ranking com `DENSE_RANK()` e *gap* para o líder, além da *view* `vw_owners_performance`.
* **Nicho 2 — Comportamento de Clientes e CLV (`niche_2_customer_behavior_clv.sql`):** Identificação de clientes acima da média global, *view* `vw_customer_lifetime_value`, ticket e estadia por `travel_profile`, segmentação de recorrência (`One-time`, `Repeat`, `VIP/Loyal`), sequência de jornada com `ROW_NUMBER()`, comparação entre meio de pagamento preferido e efetivo e diretório unificado com `UNION ALL`.
* **Nicho 3 — Desempenho de Imóveis e Ativos (`niche_3_listings_performance_asset_analytics.sql`):** Taxa de ativação geográfica, distribuição da diária base por `property_type`, auditoria de imóveis sem reservas (geral e por `is_active`), receita de reservas concluídas, *view* `vw_listings_performance`, variação frente à média do imóvel (`AVG() OVER (PARTITION BY ...)`) e confiabilidade de avaliações.
* **Nicho 4 — Financeiro e Sazonalidade (`niche_4_financials_seasonality_performance.sql`):** Evolução mensal e `MoM` com `LAG()`, acumulado progressivo com auditoria de status (evidenciando o impacto do filtro `'Completed'`), regimes de sazonalidade do Hemisfério Sul, comparação entre diária base e preço praticado e análise de conclusão/cancelamento por pagamento.
* **Nicho 5 — Satisfação do Hóspede e Proxy de NPS (`niche_5_guest_satisfaction_experience_proxy.sql`):** Distribuição 1–5 estrelas em faixas de sentimento, alertas críticos (`HAVING COUNT >= 10` e `AVG < 3.50`), *gap* frente ao benchmark global (`±0,30` com `RANK()`), faixas de engajamento, *view* `vw_guest_satisfaction_quality` e conversão de *reviews* sobre estadias concluídas.
* **Nicho 6 — Governança Operacional e Simulação Segura (`niche_6_operational_governance_stored_procedures.sql`):**
  * **`sp_simulate_price_adjustment_by_quality`:** Valida a faixa de ajuste (`[-50.00, +50.00]`) via `SIGNAL SQLSTATE '45000'` e aplica *quality gate* somente leitura bloqueando aumentos em imóveis abaixo do piso ou sem avaliações, sem impedir descontos.
  * **`sp_get_customer_summary`:** Utiliza parâmetros `IN`/`OUT`, agregação única com `SELECT ... INTO` e blindagem `COALESCE`, validada para cliente ativo (`'1000'`) e cliente sem histórico/inexistente (`'999999'`).

---

### 🔍 Próximos Passos & Roadmap Futuro

#### 📈 Power BI (Insights Estratégicos & Visualização)
- [ ] **Conexão Direta / Camada Analítica:** Conectar o Power BI às *views* `vw_owners_performance`, `vw_customer_lifetime_value`, `vw_listings_performance` e `vw_guest_satisfaction_quality` (e tabelas base quando necessário).
- [ ] **Modelagem Multidimensional (Star Schema):** Estruturação do modelo relacional (tabelas fato e dimensão) e criação de tabela de calendário nativa (`dData`).
- [ ] **Cálculos Avançados em DAX:** Desenvolvimento de medidas para faturamento total, taxa de ocupação móvel, ticket médio por reserva e *Yield Management*.
- [ ] **Executive Dashboard Design:** Construção de relatórios interativos e dinâmicos focados na tomada de decisão executiva da **Insight Places**.
```[cite: 6, 7, 8, 9, 10, 11, 12]


