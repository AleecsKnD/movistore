-- Datos de ejemplo para la base de datos movistore_db

-- Insertar usuarios de ejemplo (necesario para la tabla orders)
INSERT INTO users (name, email, password_hash, role) VALUES
('Juan Perez', 'juan.perez@example.com', 'hashed_password_1', 'customer'),
('Maria Garcia', 'maria.garcia@example.com', 'hashed_password_2', 'customer');

-- Insertar tiendas
INSERT INTO stores (name, address) VALUES
('MoviStore Centro', 'Av. Principal 123, Tapachula'),
('MoviStore Norte', 'Calle 55 No. 10');

-- Insertar categorías
INSERT INTO categories (name) VALUES
('Celulares'),
('Accesorios'),
('Smartwatches');

-- Insertar productos de ejemplo
INSERT INTO products (name, description, price, sku, category_id)
VALUES
('XPhone 12', 'Smartphone XPhone 12 - 64GB', 8999.00, 'XP12-64', 1),
('Cargador Rápido 30W', 'Cargador USB-C 30W', 299.00, 'CH30', 2),
('SmartWatch Pro', 'Reloj inteligente con GPS', 1500.00, 'SWP-001', 3),
('Audífonos Bluetooth', 'Audífonos inalámbricos con cancelación de ruido', 750.00, 'ABT-002', 2);

-- Insertar stock por sucursal
INSERT INTO product_stock (product_id, store_id, quantity)
SELECT p.id, s.id,
       CASE
           WHEN p.name LIKE '%XPhone%' THEN 10
           WHEN p.name LIKE '%SmartWatch%' THEN 8
           WHEN p.name LIKE '%Audífonos%' THEN 20
           ELSE 50
       END
FROM products p CROSS JOIN stores s;

-- Insertar imágenes de productos (ejemplo)
INSERT INTO product_images (product_id, filename, is_thumbnail) VALUES
(1, 'xphone12_front.jpg', TRUE),
(1, 'xphone12_back.jpg', FALSE),
(2, 'charger30w.jpg', TRUE),
(3, 'smartwatch_pro.jpg', TRUE);