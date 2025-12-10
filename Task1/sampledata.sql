INSERT INTO app_sales.Customers (CustomerId, CustomerName, Segment, Country)
VALUES
(1, 'Acme Corp',      'Enterprise', 'Germany'),
(2, 'Blue Ocean Ltd', 'SMB',        'Spain'),
(3, 'Sunrise GmbH',   'SMB',        'Germany'),
(4, 'Nova Retail',    'Enterprise', 'Italy');
GO

INSERT INTO app_sales.Products (ProductId, ProductName, Category)
VALUES
(10, 'Insurance Basic Plan',    'Insurance'),
(11, 'Insurance Plus Plan',     'Insurance'),
(20, 'Home Protection Package', 'Home'),
(30, 'Car Protection Package',  'Auto');
GO

INSERT INTO app_sales.SalesFact
    (CustomerId, ProductId, OrderDate, Quantity, UnitPrice, Channel, Region)
VALUES
(1, 10, '2025-01-05', 5, 100.00, 'Online', 'EMEA'),
(1, 11, '2025-01-15', 3, 150.00, 'Broker', 'EMEA'),
(2, 20, '2025-02-01', 2, 250.00, 'Online', 'EMEA'),
(3, 30, '2025-02-10', 1, 400.00, 'Retail', 'EMEA'),
(4, 10, '2025-03-03', 7,  90.00, 'Online', 'EMEA'),
(2, 11, '2025-03-10', 4, 160.00, 'Broker', 'EMEA');
GO
