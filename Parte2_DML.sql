USE techstore;
SET NAMES utf8mb4;


-- =====================================================================
-- PARTE B: DML (MANIPULACIÓN DE DATOS)
-- =====================================================================

-- ---------------------------------------------------------------------
-- B1. Insertar los datos. Se respeta el orden indicado para que los id
-- autoincrementales queden exactamente como en el enunciado.
-- ---------------------------------------------------------------------

-- Categorías (id 1 a 4)
INSERT INTO categoria (nombre) VALUES
    ('Portátiles'),
    ('Celulares'),
    ('Accesorios'),
    ('Drones');

-- Clientes (id 1 a 5). María y Sofía no tienen teléfono: se guarda NULL.
INSERT INTO cliente (nombre, email, telefono, ciudad, fecha_registro) VALUES
    ('Ana Gómez',    'ana@mail.com',    '3001112233', 'Bucaramanga', '2026-01-10'),
    ('Luis Pérez',   'luis@mail.com',   '3104445566', 'Bogotá',      '2026-02-05'),
    ('María Rojas',  'maria@mail.com',  NULL,         'Bucaramanga', '2026-03-12'),
    ('Carlos Díaz',  'carlos@mail.com', '3157778899', 'Medellín',    '2026-04-20'),
    ('Sofía Torres', 'sofia@mail.com',  NULL,         'Bogotá',      '2026-05-02');

-- Productos (id 1 a 7). El Cable HDMI queda sin categoría (NULL).
INSERT INTO producto (nombre, descripcion, precio, stock, id_categoria) VALUES
    ('Laptop Lenovo IdeaPad', 'Portátil liviano para estudiantes con 16GB RAM', 2800000.00,  10, 1),
    ('MacBook Air M3',        'Portátil Apple ultradelgado con gran batería',   5900000.00,   5, 1),
    ('Samsung Galaxy A55',    'Celular gama media con cámara de 50MP',          1600000.00,  20, 2),
    ('iPhone 15',             'Celular Apple con cámara avanzada',              4200000.00,   8, 2),
    ('Mouse inalámbrico',     'Mouse ergonómico inalámbrico recargable',          85000.00,  50, 3),
    ('Teclado mecánico',      'Teclado mecánico RGB para programadores',         320000.00,  15, 3),
    ('Cable HDMI 2m',         'Cable HDMI de alta velocidad 4K',                  25000.00, 100, NULL);

-- Pedidos (id 1 a 6)
INSERT INTO pedido (id_cliente, fecha, estado) VALUES
    (1, '2026-06-01', 'ENTREGADO'),
    (2, '2026-06-03', 'ENTREGADO'),
    (1, '2026-07-15', 'ENVIADO'),
    (3, '2026-08-20', 'PENDIENTE'),
    (4, '2026-09-10', 'CANCELADO'),
    (2, '2026-10-05', 'PENDIENTE');

-- Detalle de cada pedido: (pedido, producto, cantidad, precio unitario)
INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, precio_unitario) VALUES
    (1, 1, 1, 2800000.00),
    (1, 5, 2,   85000.00),
    (2, 3, 1, 1600000.00),
    (2, 7, 3,   25000.00),
    (3, 4, 1, 4200000.00),
    (4, 5, 1,   85000.00),
    (4, 7, 1,   25000.00),
    (5, 2, 1, 5900000.00),
    (6, 3, 2, 1600000.00),
    (6, 5, 1,   85000.00);

-- Verificación de la carga
SELECT 'categoria' AS tabla, COUNT(*) AS filas FROM categoria
UNION ALL SELECT 'cliente',        COUNT(*) FROM cliente
UNION ALL SELECT 'producto',       COUNT(*) FROM producto
UNION ALL SELECT 'pedido',         COUNT(*) FROM pedido
UNION ALL SELECT 'detalle_pedido', COUNT(*) FROM detalle_pedido;

-- ---------------------------------------------------------------------
-- B2. UPDATE: el pedido 4 ya fue despachado -> estado ENVIADO.
-- El WHERE por la llave primaria asegura que solo cambie ese pedido.
-- ---------------------------------------------------------------------
UPDATE pedido
SET    estado = 'ENVIADO'
WHERE  id = 4;

SELECT id, id_cliente, fecha, estado FROM pedido WHERE id = 4;

-- ---------------------------------------------------------------------
-- B3. UPDATE con subconsulta: descontar del stock de cada producto las
-- unidades vendidas en pedidos que NO estén cancelados.
-- La subconsulta suma, para cada producto, las cantidades de sus líneas
-- de detalle cuyos pedidos no están en CANCELADO. COALESCE(...,0) evita
-- que un producto sin ventas quede con stock NULL.
-- El WHERE p.id > 0 usa la llave primaria, así la sentencia también
-- funciona con el "modo seguro" (safe updates) de MySQL Workbench.
-- ---------------------------------------------------------------------

-- Stock antes del descuento
SELECT id, nombre, stock AS stock_antes FROM producto;

UPDATE producto p
SET    p.stock = p.stock - (
           SELECT COALESCE(SUM(d.cantidad), 0)
           FROM   detalle_pedido d
           INNER JOIN pedido pe ON pe.id = d.id_pedido
           WHERE  d.id_producto = p.id
             AND  pe.estado <> 'CANCELADO'
       )
WHERE  p.id > 0;

-- Stock después del descuento (la MacBook no cambia: su único pedido
-- está cancelado; el Teclado no cambia: no tiene ventas)
SELECT id, nombre, stock AS stock_despues FROM producto;

-- ---------------------------------------------------------------------
-- B4. DELETE seguro: insertar un cliente de prueba y luego eliminarlo
-- usando su email (columna con índice único, por eso identifica a un
-- solo cliente). Nunca se ejecuta un DELETE sin WHERE.
-- ---------------------------------------------------------------------
INSERT INTO cliente (nombre, email, ciudad)
VALUES ('Cliente Prueba', 'test@mail.com', 'Cali');

-- Se comprueba que quedó insertado (fecha_registro = fecha de hoy)
SELECT * FROM cliente WHERE email = 'test@mail.com';

DELETE FROM cliente
WHERE  email = 'test@mail.com';

-- Se comprueba que ya no existe (0 filas) y que quedan los 5 clientes
SELECT * FROM cliente WHERE email = 'test@mail.com';
SELECT COUNT(*) AS total_clientes FROM cliente;
