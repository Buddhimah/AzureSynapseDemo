-- Create logical schemas for multi-app / subject separation
CREATE SCHEMA app_sales;
GO

CREATE SCHEMA app_bi;
GO

-- Large fact table (HASH distributed) – main MPP workload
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
    DISTRIBUTION = HASH (CustomerId),         -- 🔹 evenly spread data across nodes
    CLUSTERED COLUMNSTORE INDEX               -- 🔹 columnstore for analytics compression
);
GO

-- Small dimension tables (REPLICATE to all nodes to avoid shuffles)
CREATE TABLE app_sales.Customers
(
    CustomerId   INT           NOT NULL,
    CustomerName VARCHAR(100),
    Segment      VARCHAR(50),      -- 'Enterprise', 'SMB'
    Country      VARCHAR(50),
    CONSTRAINT PK_Customers PRIMARY KEY NONCLUSTERED (CustomerId)
)
WITH
(
    DISTRIBUTION = REPLICATE,
    HEAP
);
GO

CREATE TABLE app_sales.Products
(
    ProductId   INT          NOT NULL,
    ProductName VARCHAR(100),
    Category    VARCHAR(50),
    CONSTRAINT PK_Products PRIMARY KEY NONCLUSTERED (ProductId)
)
WITH
(
    DISTRIBUTION = REPLICATE,
    HEAP
);
GO
