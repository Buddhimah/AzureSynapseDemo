USE DemoLakeDB;
GO

WITH SparkAgg AS
(
    SELECT
        s.ProductId,
        s.ProductName,
        s.Category,
        CAST(s.SparkRevenue AS DECIMAL(18,2)) AS SparkRevenue
    FROM OPENROWSET(
            BULK 'synapsefs/parquet-dump/spark_sales_by_product_delta/',
            DATA_SOURCE = 'SynapseLake',
            FORMAT = 'DELTA'
        ) AS s
),
LakeSales AS
(
    SELECT
        l.ProductId,
        SUM(CAST(l.Quantity AS BIGINT) * CAST(l.UnitPrice AS DECIMAL(18,2))) AS LakeRevenue
    FROM OPENROWSET(
            BULK 'synapsefs/parquet-dump/SalesFact_*.parquet',
            DATA_SOURCE = 'SynapseLake',
            FORMAT = 'PARQUET'
        ) AS l
    GROUP BY l.ProductId
)
SELECT
    s.ProductId,
    s.ProductName,
    s.Category,
    s.SparkRevenue,
    l.LakeRevenue
FROM SparkAgg AS s
JOIN LakeSales AS l
    ON s.ProductId = l.ProductId
ORDER BY l.LakeRevenue DESC;
GO
