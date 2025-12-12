USE DemoLakeDB;
GO

-- Spark table (saved by saveAsTable) is physically stored here in ADLS:
-- synapse/workspaces/synapse-demo-buddhima-ws/warehouse/demo_spark_db.db/spark_sales_by_product/

WITH SparkAgg AS
(
    SELECT
        s.ProductId,
        s.ProductName,
        s.Category,
        CAST(s.SparkRevenue AS DECIMAL(18,2)) AS SparkRevenue
    FROM OPENROWSET(
        BULK 'synapsefs/synapse/workspaces/synapse-demo-buddhima-ws/warehouse/demo_spark_db.db/spark_sales_by_product/*',
        DATA_SOURCE = 'SynapseLake',
        FORMAT = 'PARQUET'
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
    sa.ProductId,
    sa.ProductName,
    sa.Category,
    sa.SparkRevenue,
    ls.LakeRevenue
FROM SparkAgg sa
JOIN LakeSales ls
    ON sa.ProductId = ls.ProductId
ORDER BY ls.LakeRevenue DESC;
GO
