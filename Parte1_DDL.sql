SET NAMES utf8mb4;


-- =====================================================================
-- PARTE A: DDL (DEFINICIÓN DE LA ESTRUCTURA)
-- =====================================================================

-- ---------------------------------------------------------------------
-- A1. Crear la base de datos techstore con juego de caracteres utf8mb4.
-- DROP DATABASE IF EXISTS permite ejecutar el script varias veces sin
-- que falle porque la base ya exista. utf8mb4 guarda bien las tildes,
-- la ñ y cualquier carácter especial.
-- ---------------------------------------------------------------------
DROP DATABASE IF EXISTS techstore;
CREATE DATABASE techstore
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE techstore;

-- ---------------------------------------------------------------------
-- A2. Crear las cinco tablas.
-- Se crean primero las tablas "padre" (categoria, cliente) y después las
-- que dependen de ellas (producto, pedido, detalle_pedido), porque una
-- llave foránea solo puede apuntar a una tabla que ya existe.
-- ---------------------------------------------------------------------

-- Tabla categoria: id autoincremental y nombre obligatorio y único.
CREATE TABLE categoria (
    id     INT          NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(50)  NOT NULL,
    CONSTRAINT pk_categoria PRIMARY KEY (id),
    CONSTRAINT uq_categoria_nombre UNIQUE (nombre)
);

-- Tabla cliente: nombre, email y ciudad son obligatorios.
-- fecha_registro toma la fecha actual si no se envía ningún valor.
-- (La unicidad del email se garantiza con el índice único del punto A4,
--  y la columna telefono se agrega después con ALTER TABLE en el A3.)
CREATE TABLE cliente (
    id             INT           NOT NULL AUTO_INCREMENT,
    nombre         VARCHAR(100)  NOT NULL,
    email          VARCHAR(120)  NOT NULL,
    ciudad         VARCHAR(60)   NOT NULL,
    fecha_registro DATE          NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_cliente PRIMARY KEY (id)
);

-- Tabla producto: el precio debe ser mayor que 0 (CHECK), el stock
-- empieza en 0 por defecto y la categoría es opcional (admite NULL).
-- ON DELETE SET NULL: si se borra una categoría, sus productos no se
-- pierden, solo quedan sin categoría.
CREATE TABLE producto (
    id           INT            NOT NULL AUTO_INCREMENT,
    nombre       VARCHAR(100)   NOT NULL,
    descripcion  TEXT,
    precio       DECIMAL(10,2)  NOT NULL,
    stock        INT            NOT NULL DEFAULT 0,
    id_categoria INT            NULL,
    CONSTRAINT pk_producto PRIMARY KEY (id),
    CONSTRAINT ck_producto_precio CHECK (precio > 0),
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
        REFERENCES categoria (id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- Tabla pedido: todo pedido pertenece obligatoriamente a un cliente.
-- El estado solo acepta cuatro valores (ENUM) y empieza en PENDIENTE.
CREATE TABLE pedido (
    id         INT   NOT NULL AUTO_INCREMENT,
    id_cliente INT   NOT NULL,
    fecha      DATE  NOT NULL,
    estado     ENUM('PENDIENTE','ENVIADO','ENTREGADO','CANCELADO')
               NOT NULL DEFAULT 'PENDIENTE',
    CONSTRAINT pk_pedido PRIMARY KEY (id),
    CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente)
        REFERENCES cliente (id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- Tabla detalle_pedido: resuelve la relación muchos a muchos entre
-- pedido y producto. La llave primaria es compuesta (id_pedido +
-- id_producto), así un mismo producto no se repite dentro de un pedido.
-- La cantidad debe ser mayor que 0. ON DELETE CASCADE: si se borra un
-- pedido, sus líneas de detalle se borran con él.
CREATE TABLE detalle_pedido (
    id_pedido       INT            NOT NULL,
    id_producto     INT            NOT NULL,
    cantidad        INT            NOT NULL,
    precio_unitario DECIMAL(10,2)  NOT NULL,
    CONSTRAINT pk_detalle_pedido PRIMARY KEY (id_pedido, id_producto),
    CONSTRAINT ck_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (id_pedido)
        REFERENCES pedido (id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (id_producto)
        REFERENCES producto (id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- A3. ALTER TABLE: agregar a cliente la columna telefono VARCHAR(20),
-- opcional (NULL), ubicada justo después de email.
-- ---------------------------------------------------------------------
ALTER TABLE cliente
    ADD COLUMN telefono VARCHAR(20) NULL AFTER email;

-- Verificación de la estructura final de cliente
DESCRIBE cliente;

-- ---------------------------------------------------------------------
-- A4. Índices.
-- ---------------------------------------------------------------------

-- Índice simple: el negocio busca y agrupa clientes por ciudad
-- (ej. "clientes de Bucaramanga"). Sin índice MySQL tendría que revisar
-- toda la tabla; con él va directo a las filas de esa ciudad.
CREATE INDEX idx_cliente_ciudad ON cliente (ciudad);

-- Índice único: además de acelerar la búsqueda por correo (por ejemplo
-- al iniciar sesión), impide que dos clientes queden con el mismo email.
CREATE UNIQUE INDEX idx_cliente_email ON cliente (email);

-- Índice compuesto: los reportes filtran pedidos por rango de fechas y
-- luego por estado. La fecha va primero porque es la columna más
-- selectiva y la que se usa en los rangos (BETWEEN); el estado completa
-- el filtro dentro de ese rango.
CREATE INDEX idx_pedido_fecha_estado ON pedido (fecha, estado);

-- Índice de texto completo: permite buscar palabras dentro de la
-- descripción con MATCH ... AGAINST, mucho más eficiente que LIKE '%...%'
-- que no puede usar índices normales.
CREATE FULLTEXT INDEX idx_producto_descripcion ON producto (descripcion);

-- Verificación de los índices creados
SHOW INDEX FROM cliente;
SHOW INDEX FROM pedido;
SHOW INDEX FROM producto;

-- ---------------------------------------------------------------------
-- A5. ¿Por qué NO conviene crear un índice solo sobre pedido.estado?
--
-- Respuesta: porque estado tiene muy baja cardinalidad: solo puede tomar
-- 4 valores (PENDIENTE, ENVIADO, ENTREGADO, CANCELADO). Cada valor se
-- repite en una gran parte de la tabla, así que el índice casi no
-- reduce las filas que hay que leer y el optimizador normalmente lo
-- ignora y prefiere recorrer la tabla completa. Aun así, ese índice
-- ocuparía espacio y haría más lentos los INSERT y UPDATE (cada cambio
-- de estado obligaría a actualizarlo). Es mejor usar estado como segunda
-- columna de un índice compuesto, como idx_pedido_fecha_estado, donde la
-- fecha filtra primero y el estado afina el resultado.
-- ---------------------------------------------------------------------
