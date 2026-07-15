-- ============================================================================
-- DISPARADORES (TRIGGERS) - PIZZERÍA DON PICCOLO
-- ============================================================================

USE pizzeria_don_piccolo;

-- Eliminar triggers existentes para evitar errores de duplicación
DROP TRIGGER IF EXISTS trg_actualizar_stock_ingredientes;
DROP TRIGGER IF EXISTS trg_auditoria_precio_pizza;
DROP TRIGGER IF EXISTS trg_actualizar_repartidor_disponible;
DROP TRIGGER IF EXISTS trg_calcular_total_pedido_insert;
DROP TRIGGER IF EXISTS trg_calcular_total_pedido_update;
DROP TRIGGER IF EXISTS trg_calcular_total_pedido_delete;
DROP TRIGGER IF EXISTS trg_calcular_total_domicilio_insert;
DROP TRIGGER IF EXISTS trg_calcular_total_domicilio_update;

DELIMITER //

-- ============================================================================
-- 1. TRIGGER: trg_actualizar_stock_ingredientes
-- ============================================================================
-- Descuenta automáticamente del stock de ingredientes la cantidad requerida
-- por la pizza cuando se inserta una línea en el pedido.
-- ============================================================================
CREATE TRIGGER trg_actualizar_stock_ingredientes
AFTER INSERT ON pedido_pizzas
FOR EACH ROW
BEGIN
    -- Actualizar stock restando (cantidad_requerida_ingrediente * cantidad_pizzas_pedidas)
    UPDATE ingredientes i
    JOIN pizza_ingredientes pi ON i.id = pi.ingrediente_id
    SET i.stock = i.stock - (pi.cantidad_requerida * NEW.cantidad)
    WHERE pi.pizza_id = NEW.pizza_id;
END //

-- ============================================================================
-- 2. TRIGGER: trg_auditoria_precio_pizza
-- ============================================================================
-- Registra en la tabla historial_precios cualquier cambio en el precio base de
-- una pizza, guardando el precio anterior, el nuevo, la fecha y el usuario.
-- ============================================================================
CREATE TRIGGER trg_auditoria_precio_pizza
AFTER UPDATE ON pizzas
FOR EACH ROW
BEGIN
    IF OLD.precio_base <> NEW.precio_base THEN
        INSERT INTO historial_precios (pizza_id, precio_anterior, precio_nuevo, usuario)
        VALUES (NEW.id, OLD.precio_base, NEW.precio_base, CURRENT_USER());
    END IF;
END //

-- ============================================================================
-- 3. TRIGGER: trg_actualizar_repartidor_disponible
-- ============================================================================
-- Cambia automáticamente el estado del repartidor asignado a "disponible" cuando
-- se registra la hora de entrega en el domicilio.
-- ============================================================================
CREATE TRIGGER trg_actualizar_repartidor_disponible
AFTER UPDATE ON domicilios
FOR EACH ROW
BEGIN
    -- Verificar que se haya registrado la hora de entrega (antes nula)
    IF NEW.hora_entrega IS NOT NULL AND OLD.hora_entrega IS NULL THEN
        UPDATE repartidores
        SET estado = 'disponible'
        WHERE id = NEW.repartidor_id;
    END IF;
END //

-- ============================================================================
-- 4. TRIGGERS ADICIONALES PARA CALCULAR AUTOMÁTICAMENTE EL TOTAL DEL PEDIDO
-- ============================================================================
-- Mantienen actualizada la columna "total" en la tabla pedidos mediante la
-- función fn_calcular_total_pedido cuando se insertan, actualizan o eliminan
-- pizzas de un pedido, o cuando se agrega/modifica el domicilio.
-- ============================================================================

CREATE TRIGGER trg_calcular_total_pedido_insert
AFTER INSERT ON pedido_pizzas
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET total = fn_calcular_total_pedido(NEW.pedido_id)
    WHERE id = NEW.pedido_id;
END //

CREATE TRIGGER trg_calcular_total_pedido_update
AFTER UPDATE ON pedido_pizzas
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET total = fn_calcular_total_pedido(NEW.pedido_id)
    WHERE id = NEW.pedido_id;
END //

CREATE TRIGGER trg_calcular_total_pedido_delete
AFTER DELETE ON pedido_pizzas
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET total = fn_calcular_total_pedido(OLD.pedido_id)
    WHERE id = OLD.pedido_id;
END //

CREATE TRIGGER trg_calcular_total_domicilio_insert
AFTER INSERT ON domicilios
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET total = fn_calcular_total_pedido(NEW.pedido_id)
    WHERE id = NEW.pedido_id;
END //

CREATE TRIGGER trg_calcular_total_domicilio_update
AFTER UPDATE ON domicilios
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET total = fn_calcular_total_pedido(NEW.pedido_id)
    WHERE id = NEW.pedido_id;
END //

DELIMITER ;
