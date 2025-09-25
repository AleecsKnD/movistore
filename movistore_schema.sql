-- Esquema de la base de datos movistore_db

-- Tabla de usuarios
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(200) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'customer',
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de tiendas/sucursales
CREATE TABLE stores (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    address TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de categorías de productos
CREATE TABLE categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de productos
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    price NUMERIC(10,2) NOT NULL,
    sku VARCHAR(80) UNIQUE,
    category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de órdenes
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    store_id INTEGER REFERENCES stores(id),
    total NUMERIC(12,2) NOT NULL DEFAULT 0,
    status VARCHAR(30) NOT NULL DEFAULT 'pending',
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de ítems de la orden
CREATE TABLE order_items (
    id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(id),
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(10,2) NOT NULL
);

-- Tabla de stock de productos por tienda
CREATE TABLE product_stock (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id) ON DELETE CASCADE,
    store_id INTEGER REFERENCES stores(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL DEFAULT 0,
    updated_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW(),
    UNIQUE (product_id, store_id)
);

-- Tabla de movimientos de stock
CREATE TABLE stock_movements (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id),
    store_id INTEGER REFERENCES stores(id),
    change INTEGER NOT NULL,
    reason TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Tabla de imágenes de productos
CREATE TABLE product_images (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id) ON DELETE CASCADE,
    filename VARCHAR(300) NOT NULL,
    is_thumbnail BOOLEAN DEFAULT FALSE
);

-- Función para crear orden y decrementar stock
CREATE OR REPLACE FUNCTION create_order(p_user INT, p_store INT, p_items JSON)
RETURNS INTEGER AS $$
DECLARE
 v_order_id INTEGER;
 v_item JSON;
 v_pid INTEGER;
 v_qty INTEGER;
 v_price NUMERIC(10,2);
 v_stock INTEGER;
BEGIN
 -- Crear orden
 INSERT INTO orders(user_id, store_id, status, created_at) VALUES (p_user, p_store,
'pending', NOW()) RETURNING id INTO v_order_id;

 -- Loop items
 FOR v_item IN SELECT * FROM json_array_elements(p_items)
 LOOP
 v_pid := (v_item->>'product_id')::INT;
 v_qty := (v_item->>'quantity')::INT;
 SELECT price INTO v_price FROM products WHERE id = v_pid;
 -- verificar stock
 SELECT quantity INTO v_stock FROM product_stock WHERE product_id = v_pid AND
store_id = p_store FOR UPDATE;
 IF v_stock IS NULL OR v_stock < v_qty THEN
 RAISE EXCEPTION 'No hay stock suficiente para el producto %', v_pid;
 END IF;
 
 -- insertar order_item
 INSERT INTO order_items(order_id, product_id, quantity, unit_price) VALUES
(v_order_id, v_pid, v_qty, v_price);
 -- decrementar stock
 UPDATE product_stock SET quantity = quantity - v_qty, updated_at = NOW() WHERE
product_id = v_pid AND store_id = p_store;
 -- registrar movimiento
 INSERT INTO stock_movements(product_id, store_id, change, reason) VALUES (v_pid,
p_store, -v_qty, 'Venta - Order ' || v_order_id);
 END LOOP;
 
 -- actualizar total
 UPDATE orders SET total = (SELECT COALESCE(SUM(quantity*unit_price),0) FROM
order_items WHERE order_id = v_order_id) WHERE id = v_order_id;
 RETURN v_order_id;
END;
$$ LANGUAGE plpgsql;