-- Complex analytics query over HASH-distributed fact table in Synapse dedicated SQL pool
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
