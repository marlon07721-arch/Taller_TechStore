USE techstore;
SET NAMES utf8mb4;


-- =====================================================================
-- PARTE C: DQL (CONSULTAS)
-- =====================================================================

-- ---------------------------- JOINs ----------------------------------

-- ---------------------------------------------------------------------
-- C1. INNER JOIN: cada producto con el nombre de su categoría y precio.
-- Se usa INNER JOIN porque solo interesan los productos que SÍ tienen
-- una categoría asociada.
-- ¿Por qué no aparece el Cable HDMI? Porque su id_categoria es NULL:
-- no coincide con ninguna fila de categoria y el INNER JOIN solo
-- devuelve las filas que tienen pareja en ambas tablas. Por lo mismo
-- tampoco aparece Drones, que no tiene productos.
-- Resultado esperado: 6 filas.
-- ---------------------------------------------------------------------
SELECT p.id,
       p.nombre  AS producto,
       c.nombre  AS categoria,
       p.precio
FROM   producto p
INNER JOIN categoria c ON c.id = p.id_categoria
ORDER BY p.id;

-- ---------------------------------------------------------------------
-- C2. LEFT JOIN: todos los clientes con sus pedidos (id y fecha),
-- incluso los que nunca han comprado.
-- LEFT JOIN conserva TODAS las filas de la tabla izquierda (cliente);
-- si un cliente no tiene pedidos, las columnas del pedido salen NULL.
-- Resultado esperado: 7 filas; Sofía Torres con pedido NULL.
-- ---------------------------------------------------------------------
SELECT c.id      AS id_cliente,
       c.nombre  AS cliente,
       pe.id     AS id_pedido,
       pe.fecha
FROM   cliente c
LEFT JOIN pedido pe ON pe.id_cliente = c.id
ORDER BY c.id, pe.id;

-- ---------------------------------------------------------------------
-- C3. LEFT JOIN + IS NULL: solo los clientes que nunca han hecho un
-- pedido. Se parte del LEFT JOIN anterior y se dejan únicamente las
-- filas donde no hubo pareja en pedido (pe.id IS NULL). Es la forma
-- clásica de encontrar "registros sin movimiento".
-- Resultado esperado: Sofía Torres.
-- ---------------------------------------------------------------------
SELECT c.id, c.nombre, c.email, c.ciudad
FROM   cliente c
LEFT JOIN pedido pe ON pe.id_cliente = c.id
WHERE  pe.id IS NULL;

-- ---------------------------------------------------------------------
-- C4. RIGHT JOIN: todas las categorías con sus productos, incluso las
-- que no tienen productos. categoria queda a la DERECHA del JOIN, por eso
-- RIGHT JOIN conserva todas sus filas.
-- Resultado esperado: 7 filas; Drones con producto NULL.
-- ---------------------------------------------------------------------
SELECT c.id      AS id_categoria,
       c.nombre  AS categoria,
       p.nombre  AS producto
FROM   producto p
RIGHT JOIN categoria c ON c.id = p.id_categoria
ORDER BY c.id, p.id;

-- ---------------------------------------------------------------------
-- C5. FULL OUTER JOIN simulado con UNION.
-- MySQL no tiene FULL OUTER JOIN, así que se unen dos consultas:
--   1) LEFT JOIN  -> todos los productos (incluye Cable HDMI sin categoría)
--   2) RIGHT JOIN -> todas las categorías (incluye Drones sin productos)
-- UNION (sin ALL) elimina las filas repetidas que salen en ambas partes.
-- Resultado esperado: 8 filas.
-- ---------------------------------------------------------------------
SELECT p.nombre AS producto, c.nombre AS categoria
FROM   producto p
LEFT JOIN categoria c ON c.id = p.id_categoria
UNION
SELECT p.nombre AS producto, c.nombre AS categoria
FROM   producto p
RIGHT JOIN categoria c ON c.id = p.id_categoria;

-- ---------------------------------------------------------------------
-- C6. JOIN de 4 tablas: detalle de cada pedido con cliente, producto,
-- cantidad, precio unitario y subtotal (cantidad x precio unitario).
-- Se usa INNER JOIN en todos los casos porque cada línea de detalle
-- siempre tiene pedido, cliente y producto (las FK lo garantizan).
-- ---------------------------------------------------------------------
SELECT pe.id                           AS id_pedido,
       pe.fecha,
       pe.estado,
       c.nombre                        AS cliente,
       p.nombre                        AS producto,
       d.cantidad,
       d.precio_unitario,
       d.cantidad * d.precio_unitario  AS subtotal
FROM   detalle_pedido d
INNER JOIN pedido   pe ON pe.id = d.id_pedido
INNER JOIN cliente  c  ON c.id  = pe.id_cliente
INNER JOIN producto p  ON p.id  = d.id_producto
ORDER BY pe.id, p.id;

-- -------------------------- Subconsultas -----------------------------

-- ---------------------------------------------------------------------
-- C7. Subconsulta en WHERE: productos con precio mayor que el precio
-- promedio de todos los productos. La subconsulta devuelve un solo valor
-- (el promedio, unos 2.132.857) y se compara contra cada producto.
-- Resultado esperado: Laptop Lenovo, MacBook Air M3, iPhone 15.
-- ---------------------------------------------------------------------
SELECT nombre, precio
FROM   producto
WHERE  precio > (SELECT AVG(precio) FROM producto)
ORDER BY id;

-- ---------------------------------------------------------------------
-- C8. Subconsulta con IN: clientes que han comprado al menos un producto
-- de la categoría Celulares. La subconsulta devuelve la LISTA de id de
-- clientes que tienen detalles con productos de Celulares; IN comprueba
-- si cada cliente está en esa lista (y no repite clientes).
-- Resultado esperado: Ana Gómez y Luis Pérez.
-- ---------------------------------------------------------------------
SELECT id, nombre
FROM   cliente
WHERE  id IN (
           SELECT pe.id_cliente
           FROM   pedido pe
           INNER JOIN detalle_pedido d ON d.id_pedido = pe.id
           INNER JOIN producto p       ON p.id = d.id_producto
           INNER JOIN categoria cat    ON cat.id = p.id_categoria
           WHERE  cat.nombre = 'Celulares'
       )
ORDER BY id;

-- ---------------------------------------------------------------------
-- C9. Subconsulta en FROM (tabla derivada): valor promedio de un pedido.
-- Primero la subconsulta calcula el total de cada pedido (una fila por
-- pedido) y luego la consulta externa saca el promedio de esos totales.
-- Hace falta la tabla derivada porque no se puede escribir AVG(SUM(...)).
-- Resultado esperado: 3.023.333,33
-- ---------------------------------------------------------------------
SELECT ROUND(AVG(t.total_pedido), 2) AS promedio_por_pedido
FROM  (
          SELECT d.id_pedido,
                 SUM(d.cantidad * d.precio_unitario) AS total_pedido
          FROM   detalle_pedido d
          GROUP BY d.id_pedido
      ) AS t;

-- ---------------------------------------------------------------------
-- C10. Subconsulta en SELECT: nombre de cada cliente y su número de
-- pedidos. La subconsulta se ejecuta por cada cliente; COUNT devuelve 0
-- cuando no hay pedidos, así Sofía aparece con 0.
-- ---------------------------------------------------------------------
SELECT c.nombre,
       (SELECT COUNT(*)
        FROM   pedido pe
        WHERE  pe.id_cliente = c.id) AS numero_pedidos
FROM   cliente c
ORDER BY c.id;

-- ---------------------------------------------------------------------
-- C11. Subconsulta correlacionada: productos más caros que el promedio
-- de SU PROPIA categoría. Es correlacionada porque la subconsulta usa
-- p.id_categoria de la consulta externa: se recalcula para cada
-- producto con el promedio de su categoría.
-- (El Cable HDMI no entra porque no tiene categoría.)
-- Resultado esperado: MacBook Air M3, iPhone 15, Teclado mecánico.
-- ---------------------------------------------------------------------
SELECT p.nombre, p.precio, p.id_categoria
FROM   producto p
WHERE  p.precio > (
           SELECT AVG(p2.precio)
           FROM   producto p2
           WHERE  p2.id_categoria = p.id_categoria
       )
ORDER BY p.id;

-- ---------------------------------------------------------------------
-- C12. Subconsulta en HAVING: clientes cuyo total comprado supera el
-- promedio de compra por cliente.
-- La consulta externa agrupa por cliente y suma sus compras; en HAVING
-- (que filtra grupos, no filas) se compara cada total con el promedio
-- de los totales por cliente, calculado en una subconsulta con tabla
-- derivada (promedio = 4.535.000).
-- Resultado esperado: Ana Gómez, Luis Pérez y Carlos Díaz.
-- ---------------------------------------------------------------------
SELECT c.nombre,
       SUM(d.cantidad * d.precio_unitario) AS total_comprado
FROM   cliente c
INNER JOIN pedido pe        ON pe.id_cliente = c.id
INNER JOIN detalle_pedido d ON d.id_pedido   = pe.id
GROUP BY c.id, c.nombre
HAVING total_comprado > (
           SELECT AVG(tc.total_cliente)
           FROM  (
                     SELECT pe2.id_cliente,
                            SUM(d2.cantidad * d2.precio_unitario) AS total_cliente
                     FROM   pedido pe2
                     INNER JOIN detalle_pedido d2 ON d2.id_pedido = pe2.id
                     GROUP BY pe2.id_cliente
                 ) AS tc
       )
ORDER BY c.id;

-- ---------------------------------------------------------------------
-- C13. JOIN + subconsulta: clientes que compraron el producto más
-- barato del catálogo. La subconsulta halla el precio mínimo; los JOIN
-- conectan cliente -> pedido -> detalle -> producto. DISTINCT evita
-- repetir un cliente si compró ese producto en varios pedidos.
-- Resultado esperado: Luis Pérez y María Rojas (Cable HDMI).
-- ---------------------------------------------------------------------
SELECT DISTINCT c.nombre AS cliente,
       p.nombre          AS producto,
       p.precio
FROM   cliente c
INNER JOIN pedido pe        ON pe.id_cliente = c.id
INNER JOIN detalle_pedido d ON d.id_pedido   = pe.id
INNER JOIN producto p       ON p.id          = d.id_producto
WHERE  p.precio = (SELECT MIN(precio) FROM producto)
ORDER BY c.nombre;

-- ---------------------------- Índices --------------------------------

-- ---------------------------------------------------------------------
-- C14. EXPLAIN en una búsqueda de clientes de Bucaramanga.
-- Se usa FORMAT=TRADITIONAL para ver el plan en forma de tabla (con las
-- columnas type, key y rows) en cualquier versión de MySQL 8 o superior.
-- En la columna "key" aparece idx_cliente_ciudad y en "type" aparece
-- ref: MySQL usa el índice simple del punto A4 para ir directo a las
-- filas de esa ciudad (rows = 2) en lugar de recorrer toda la tabla.
-- ---------------------------------------------------------------------
EXPLAIN FORMAT=TRADITIONAL
SELECT id, nombre, ciudad
FROM   cliente
WHERE  ciudad = 'Bucaramanga';

-- ---------------------------------------------------------------------
-- C15. EXPLAIN en pedidos entre 2026-06-01 y 2026-07-31.
-- ¿Se usa el índice compuesto? SÍ. En "key" aparece
-- idx_pedido_fecha_estado y en "type" aparece range (búsqueda por
-- rango), con rows = 3 (solo lee los 3 pedidos de junio y julio).
-- ¿Por qué? Porque fecha es la PRIMERA columna del índice compuesto
-- (regla del prefijo izquierdo): MySQL puede usar el índice aunque la
-- consulta no filtre por estado. Por eso key_len = 3 (los 3 bytes de
-- una columna DATE): solo se aprovecha la parte "fecha" del índice.
-- Si el índice fuera (estado, fecha), esta consulta NO podría usarlo
-- porque no filtra por la primera columna.
-- ---------------------------------------------------------------------
EXPLAIN FORMAT=TRADITIONAL
SELECT id, id_cliente, fecha, estado
FROM   pedido
WHERE  fecha BETWEEN '2026-06-01' AND '2026-07-31';

-- ---------------------------------------------------------------------
-- C16. Búsqueda de texto completo con MATCH ... AGAINST: productos cuya
-- descripción contiene la palabra "portátil". Usa el índice FULLTEXT
-- idx_producto_descripcion. Se muestra también la relevancia que
-- calcula MySQL para cada coincidencia.
-- Resultado esperado: Laptop Lenovo IdeaPad y MacBook Air M3.
-- ---------------------------------------------------------------------
SELECT nombre,
       descripcion,
       MATCH(descripcion) AGAINST ('portátil') AS relevancia
FROM   producto
WHERE  MATCH(descripcion) AGAINST ('portátil' IN NATURAL LANGUAGE MODE);

-- ----------------------------- Vistas --------------------------------

-- ---------------------------------------------------------------------
-- C17. vista_detalle_ventas: reúne en una sola "tabla virtual" el
-- pedido, el cliente, el producto, la categoría, la cantidad y el
-- subtotal. Con categoria se usa LEFT JOIN para no perder el Cable
-- HDMI, y COALESCE muestra "Sin categoría" cuando es NULL.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vista_detalle_ventas;
CREATE VIEW vista_detalle_ventas AS
SELECT pe.id                                AS id_pedido,
       pe.fecha,
       pe.estado,
       c.id                                 AS id_cliente,
       c.nombre                             AS cliente,
       c.ciudad,
       p.nombre                             AS producto,
       COALESCE(cat.nombre, 'Sin categoría') AS categoria,
       d.cantidad,
       d.cantidad * d.precio_unitario       AS subtotal
FROM   detalle_pedido d
INNER JOIN pedido    pe  ON pe.id  = d.id_pedido
INNER JOIN cliente   c   ON c.id   = pe.id_cliente
INNER JOIN producto  p   ON p.id   = d.id_producto
LEFT  JOIN categoria cat ON cat.id = p.id_categoria;

-- ---------------------------------------------------------------------
-- C18. vista_clientes_publicos: solo id, nombre y ciudad.
-- Ventaja de seguridad: se puede dar permiso a otros usuarios o áreas
-- (por ejemplo, mercadeo o un reporte público) SOLO sobre la vista y no
-- sobre la tabla cliente. Así consultan lo que necesitan sin ver datos
-- personales de contacto (email y teléfono), lo que protege la
-- privacidad de los clientes (Ley 1581 de 2012 de protección de datos).
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vista_clientes_publicos;
CREATE VIEW vista_clientes_publicos AS
SELECT id, nombre, ciudad
FROM   cliente;

-- ---------------------------------------------------------------------
-- C19. vista_ventas_por_categoria: construida SOBRE la vista C17.
-- Suma unidades y total vendido por categoría, sin contar pedidos
-- cancelados. Reutilizar la vista evita repetir los cuatro JOIN.
-- Resultado esperado: Celulares 9.000.000; Portátiles 2.800.000;
-- Accesorios 340.000; Sin categoría 100.000.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vista_ventas_por_categoria;
CREATE VIEW vista_ventas_por_categoria AS
SELECT categoria,
       SUM(cantidad) AS unidades_vendidas,
       SUM(subtotal) AS total_vendido
FROM   vista_detalle_ventas
WHERE  estado <> 'CANCELADO'
GROUP BY categoria;

-- ---------------------------------------------------------------------
-- C20. Consultar las tres vistas y combinarlas.
-- ---------------------------------------------------------------------
SELECT * FROM vista_detalle_ventas ORDER BY id_pedido;

SELECT * FROM vista_clientes_publicos ORDER BY id;

SELECT * FROM vista_ventas_por_categoria ORDER BY total_vendido DESC;

-- Total vendido a cada cliente (0 si no tiene ventas válidas).
-- LEFT JOIN desde la vista de clientes para que aparezcan todos; la
-- condición "no cancelado" va en el ON (y no en el WHERE) para no
-- eliminar a los clientes sin ventas válidas: Carlos (solo tiene un
-- pedido cancelado) y Sofía (sin pedidos) salen con 0.
SELECT vc.id,
       vc.nombre,
       vc.ciudad,
       COALESCE(SUM(vd.subtotal), 0) AS total_vendido
FROM   vista_clientes_publicos vc
LEFT JOIN vista_detalle_ventas vd
       ON vd.id_cliente = vc.id
      AND vd.estado <> 'CANCELADO'
GROUP BY vc.id, vc.nombre, vc.ciudad
ORDER BY total_vendido DESC;

-- ---------------------------------------------------------------------
-- C21. Modificar, listar y eliminar.
-- ---------------------------------------------------------------------

-- 1) ALTER VIEW: se agrega el teléfono; si es NULL muestra "No registra".
ALTER VIEW vista_clientes_publicos AS
SELECT id,
       nombre,
       ciudad,
       COALESCE(telefono, 'No registra') AS telefono
FROM   cliente;

SELECT * FROM vista_clientes_publicos ORDER BY id;

-- 2) Listar las vistas existentes en la base de datos
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- 3) Eliminar la vista vista_clientes_publicos
DROP VIEW vista_clientes_publicos;

-- 4) Eliminar el índice idx_cliente_ciudad
DROP INDEX idx_cliente_ciudad ON cliente;

-- Verificación final: ya no aparece la vista ni el índice
SHOW FULL TABLES WHERE Table_type = 'VIEW';
SHOW INDEX FROM cliente;
