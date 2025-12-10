/* -------------------------------------------
   1. Create schemas if not exists
--------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'app_sales')
BEGIN
    EXEC ('CREATE SCHEMA app_sales;');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'app_bi')
BEGIN
    EXEC ('CREATE SCHEMA app_bi;');
END
GO


/* -------------------------------------------
   2. Create tables if not exists
--------------------------------------------*/

-- Large fact table (HASH distributed) – main MPP workload
IF NOT EXISTS (
    SELECT 1
    FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE t.name = 'SalesFact' AND s.name = 'app_sales'
)
BEGIN
    CREATE TABLE app_sales.SalesFact
    (
        SalesId        INT IDENTITY(1,1) NOT NULL,
        CustomerId     INT               NOT NULL,
        ProductId      INT               NOT NULL,
        OrderDate      DATE              NOT NULL,
        Quantity       INT               NOT NULL,
        UnitPrice      DECIMAL(18,2)     NOT NULL,
        Channel        VARCHAR(20)       NOT NULL,  -- 'Online', 'Broker', 'Retail'
        Region         VARCHAR(20)       NOT NULL
    )
    WITH
    (
        DISTRIBUTION = HASH (CustomerId),         -- evenly spreads data across nodes
        CLUSTERED COLUMNSTORE INDEX               -- columnstore for analytics compression
    );
END
GO

-- Small dimension table Customers – REPLICATE to all nodes
IF NOT EXISTS (
    SELECT 1
    FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE t.name = 'Customers' AND s.name = 'app_sales'
)
BEGIN
    CREATE TABLE app_sales.Customers
    (
        CustomerId   INT           NOT NULL,
        CustomerName VARCHAR(100),
        Segment      VARCHAR(50),      -- 'Enterprise', 'SMB'
        Country      VARCHAR(50),
        CONSTRAINT PK_Customers 
            PRIMARY KEY NONCLUSTERED (CustomerId) NOT ENFORCED
    )
    WITH
    (
        DISTRIBUTION = REPLICATE,
        HEAP
    );
END
GO

-- Small dimension table Products – REPLICATE to all nodes
IF NOT EXISTS (
    SELECT 1
    FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE t.name = 'Products' AND s.name = 'app_sales'
)
BEGIN
    CREATE TABLE app_sales.Products
    (
        ProductId   INT          NOT NULL,
        ProductName VARCHAR(100),
        Category    VARCHAR(50),
        CONSTRAINT PK_Products 
            PRIMARY KEY NONCLUSTERED (ProductId) NOT ENFORCED
    )
    WITH
    (
        DISTRIBUTION = REPLICATE,
        HEAP
    );
END
GO


/* -------------------------------------------
   3. Seed sample data (only if table is empty)
--------------------------------------------*/

/* -------------------------------------------
   3. Seed sample data (only if table is empty)
--------------------------------------------*/

-- Seed Customers
IF NOT EXISTS (SELECT 1 FROM app_sales.Customers)
BEGIN
    INSERT INTO app_sales.Customers (CustomerId, CustomerName, Segment, Country)
    VALUES (1, 'Acme Corp',      'Enterprise', 'Germany');

    INSERT INTO app_sales.Customers (CustomerId, CustomerName, Segment, Country)
    VALUES (2, 'Blue Ocean Ltd', 'SMB',        'Spain');

    INSERT INTO app_sales.Customers (CustomerId, CustomerName, Segment, Country)
    VALUES (3, 'Sunrise GmbH',   'SMB',        'Germany');

    INSERT INTO app_sales.Customers (CustomerId, CustomerName, Segment, Country)
    VALUES (4, 'Nova Retail',    'Enterprise', 'Italy');
END
GO

-- Seed Products
IF NOT EXISTS (SELECT 1 FROM app_sales.Products)
BEGIN
    INSERT INTO app_sales.Products (ProductId, ProductName, Category)
    VALUES (10, 'Insurance Basic Plan',    'Insurance');

    INSERT INTO app_sales.Products (ProductId, ProductName, Category)
    VALUES (11, 'Insurance Plus Plan',     'Insurance');

    INSERT INTO app_sales.Products (ProductId, ProductName, Category)
    VALUES (20, 'Home Protection Package', 'Home');

    INSERT INTO app_sales.Products (ProductId, ProductName, Category)
    VALUES (30, 'Car Protection Package',  'Auto');
END
GO

-- Seed SalesFact
IF NOT EXISTS (SELECT 1 FROM app_sales.SalesFact)
BEGIN
    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (1, 10, '2025-01-05', 5, 100.00, 'Online', 'EMEA');

    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (1, 11, '2025-01-15', 3, 150.00, 'Broker', 'EMEA');

    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (2, 20, '2025-02-01', 2, 250.00, 'Online', 'EMEA');

    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (3, 30, '2025-02-10', 1, 400.00, 'Retail', 'EMEA');

    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (4, 10, '2025-03-03', 7,  90.00, 'Online', 'EMEA');

    INSERT INTO app_sales.SalesFact
        (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
    VALUES (2, 11, '2025-03-10', 4, 160.00, 'Broker', 'EMEA');
END
GO



/* -------------------------------------------
   4. Complex analytics query (Task 1)
--------------------------------------------*/

WITH SalesEnriched AS
(
    SELECT
        f.SalesId,
        f.OrderDate,
        YEAR(f.OrderDate)              AS OrderYear,
        f.Region,
        f.Channel,
        f.CustomerId,
        c.CustomerName,
        c.Segment,
        c.Country,
        p.ProductName,
        p.Category,
        f.Quantity,
        f.UnitPrice,
        CAST(f.Quantity * f.UnitPrice AS DECIMAL(18,2)) AS Revenue
    FROM app_sales.SalesFact   AS f
    JOIN app_sales.Customers   AS c ON f.CustomerId = c.CustomerId
    JOIN app_sales.Products    AS p ON f.ProductId  = p.ProductId
)
, RegionChannelAgg AS
(
    SELECT
        Region,
        OrderYear,
        Channel,
        Segment,
        COUNT(*)                               AS NumOrders,
        SUM(Quantity)                          AS TotalQuantity,
        SUM(Revenue)                           AS TotalRevenue,
        AVG(CAST(Revenue AS FLOAT))            AS AvgOrderValue
    FROM SalesEnriched
    GROUP BY
        Region,
        OrderYear,
        Channel,
        Segment
)
SELECT
    Region,
    OrderYear,
    Channel,
    Segment,
    NumOrders,
    TotalQuantity,
    TotalRevenue,
    AvgOrderValue,
    -- Window function: rank channels within a region/year by revenue
    RANK() OVER (
        PARTITION BY Region, OrderYear
        ORDER BY TotalRevenue DESC
    ) AS RevenueRankInRegionYear,
    -- Running total of revenue by region/year
    SUM(TotalRevenue) OVER (
        PARTITION BY Region, OrderYear
        ORDER BY TotalRevenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS RunningRevenueInRegionYear
FROM RegionChannelAgg
ORDER BY
    Region,
    OrderYear,
    RevenueRankInRegionYear
OPTION (LABEL = 'Synapse_Dedicated_ComplexQuery');
GO
