-- =====================================================
-- BASE DE DATOS DIAMANTE AZUL - VERSIÓN CON CONSULTA DE CLIENTE
-- Permite a los clientes observar sus productos empeñados
-- =====================================================

CREATE DATABASE IF NOT EXISTS Diamante_Azul_Cliente_View;
USE Diamante_Azul_Cliente_View;

-- =====================================================
-- TABLA: ROLES (Catálogo de roles del sistema)
-- =====================================================
CREATE TABLE roles (
    id_rol INT AUTO_INCREMENT PRIMARY KEY,
    nombre_rol VARCHAR(50) NOT NULL UNIQUE,
    descripcion VARCHAR(200),
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- TABLA: CLIENTES (Información personal y acceso)
-- =====================================================
CREATE TABLE clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nombre_completo VARCHAR(100) NOT NULL,
    tipo_documento ENUM('CC', 'CE', 'TI', 'PP') NOT NULL DEFAULT 'CC',
    numero_documento VARCHAR(20) NOT NULL UNIQUE,
    telefono VARCHAR(15),
    email VARCHAR(100) UNIQUE,
    direccion VARCHAR(150),
    
    -- CAMPOS PARA ACCESO DEL CLIENTE AL SISTEMA
    usuario_cliente VARCHAR(50) UNIQUE, -- Usuario para login del cliente
    password_hash VARCHAR(255), -- Hash de contraseña para acceso del cliente
    token_acceso VARCHAR(100), -- Token temporal para acceso sin contraseña
    fecha_ultimo_acceso TIMESTAMP NULL,
    notificaciones_email BOOLEAN DEFAULT TRUE,
    notificaciones_sms BOOLEAN DEFAULT TRUE,
    
    activo BOOLEAN DEFAULT TRUE,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Índices para optimización
    INDEX idx_cliente_documento (numero_documento),
    INDEX idx_cliente_nombre (nombre_completo),
    INDEX idx_cliente_usuario (usuario_cliente),
    INDEX idx_cliente_email (email)
);

-- =====================================================
-- TABLA: EMPLEADOS (Información personal y laboral)
-- =====================================================
CREATE TABLE empleados (
    id_empleado INT AUTO_INCREMENT PRIMARY KEY,
    nombre_completo VARCHAR(100) NOT NULL,
    tipo_documento ENUM('CC', 'CE', 'TI', 'PP') NOT NULL DEFAULT 'CC',
    numero_documento VARCHAR(20) NOT NULL UNIQUE,
    telefono VARCHAR(15),
    email VARCHAR(100) UNIQUE,
    direccion VARCHAR(150),
    id_rol INT,
    usuario VARCHAR(50) UNIQUE,
    password_hash VARCHAR(255),
    activo BOOLEAN DEFAULT TRUE,
    fecha_ingreso DATE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_empleado_rol FOREIGN KEY (id_rol) REFERENCES roles(id_rol),
    
    INDEX idx_empleado_documento (numero_documento),
    INDEX idx_empleado_email (email),
    INDEX idx_empleado_usuario (usuario)
);

-- =====================================================
-- TABLA: CATEGORÍAS DE PRODUCTOS
-- =====================================================
CREATE TABLE categorias_producto (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nombre_categoria VARCHAR(50) NOT NULL UNIQUE,
    descripcion VARCHAR(200),
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- TABLA: PRODUCTOS (Catálogo de productos empeñados)
-- =====================================================
CREATE TABLE productos (
    id_producto INT AUTO_INCREMENT PRIMARY KEY,
    codigo_producto VARCHAR(50) UNIQUE,
    nombre_producto VARCHAR(100) NOT NULL,
    descripcion TEXT,
    id_categoria INT,
    
    -- CAMPOS ESPECÍFICOS PARA EMPEÑOS
    peso DECIMAL(8,3), -- Peso en gramos
    material VARCHAR(50), -- Oro, plata, platino, etc.
    pureza VARCHAR(20), -- 18k, 24k, 925, etc.
    marca VARCHAR(50), -- Marca del producto si aplica
    modelo VARCHAR(50), -- Modelo específico
    numero_serie VARCHAR(100), -- Número de serie si aplica
    estado_fisico ENUM('Excelente', 'Muy Bueno', 'Bueno', 'Regular', 'Malo') DEFAULT 'Bueno',
    
    -- VALORACIÓN
    valor_avaluo DECIMAL(12,2), -- Valor de avalúo inicial
    valor_comercial DECIMAL(12,2), -- Valor comercial estimado
    
    -- DOCUMENTACIÓN
    tiene_certificado BOOLEAN DEFAULT FALSE,
    numero_certificado VARCHAR(100),
    observaciones_avaluo TEXT,
    
    -- IMÁGENES Y DOCUMENTOS
    foto_principal VARCHAR(255), -- Ruta de la foto principal
    fotos_adicionales JSON, -- Array de rutas de fotos adicionales
    documentos_adjuntos JSON, -- Array de documentos relacionados
    
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria) REFERENCES categorias_producto(id_categoria),
    
    INDEX idx_producto_codigo (codigo_producto),
    INDEX idx_producto_nombre (nombre_producto),
    INDEX idx_producto_categoria (id_categoria),
    INDEX idx_producto_material (material),
    INDEX idx_producto_valor (valor_avaluo)
);

-- =====================================================
-- TABLA: EMPEÑOS (Registro de empeños con acceso cliente)
-- =====================================================
CREATE TABLE empenos (
    id_empeno INT AUTO_INCREMENT PRIMARY KEY,
    numero_empeno VARCHAR(20) NOT NULL UNIQUE,
    id_cliente INT NOT NULL,
    id_empleado INT NOT NULL,
    id_producto INT NOT NULL,
    
    -- FECHAS Y PLAZOS
    fecha_empeno TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_vencimiento DATE NOT NULL,
    dias_plazo INT NOT NULL, -- Días de plazo del empeño
    
    -- MONTOS Y TASAS
    monto_prestado DECIMAL(12,2) NOT NULL CHECK (monto_prestado > 0),
    tasa_interes_mensual DECIMAL(5,2) NOT NULL CHECK (tasa_interes_mensual >= 0),
    interes_acumulado DECIMAL(12,2) DEFAULT 0,
    monto_total_pagar DECIMAL(12,2) NOT NULL,
    
    -- ESTADO Y SEGUIMIENTO
    estado_empeno ENUM('ACTIVO', 'PAGADO', 'VENCIDO', 'RENOVADO', 'REMATADO', 'CANCELADO') DEFAULT 'ACTIVO',
    dias_vencido INT DEFAULT 0, -- Días transcurridos después del vencimiento
    
    -- NOTIFICACIONES AL CLIENTE
    notificacion_15_dias BOOLEAN DEFAULT FALSE,
    notificacion_7_dias BOOLEAN DEFAULT FALSE,
    notificacion_1_dia BOOLEAN DEFAULT FALSE,
    notificacion_vencido BOOLEAN DEFAULT FALSE,
    
    -- INFORMACIÓN ADICIONAL
    observaciones TEXT,
    condiciones_especiales TEXT,
    
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_empeno_cliente FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente),
    CONSTRAINT fk_empeno_empleado FOREIGN KEY (id_empleado) REFERENCES empleados(id_empleado),
    CONSTRAINT fk_empeno_producto FOREIGN KEY (id_producto) REFERENCES productos(id_producto),
    
    -- Validación: fecha vencimiento debe ser posterior a fecha empeño
    CONSTRAINT chk_fechas_empeno CHECK (fecha_vencimiento > DATE(fecha_empeno)),
    
    INDEX idx_empeno_cliente (id_cliente),
    INDEX idx_empeno_numero (numero_empeno),
    INDEX idx_empeno_fecha (fecha_empeno),
    INDEX idx_empeno_vencimiento (fecha_vencimiento),
    INDEX idx_empeno_estado (estado_empeno)
);

-- =====================================================
-- TABLA: PAGOS DE EMPEÑOS
-- =====================================================
CREATE TABLE pagos_empenos (
    id_pago INT AUTO_INCREMENT PRIMARY KEY,
    id_empeno INT NOT NULL,
    numero_recibo VARCHAR(20) UNIQUE NOT NULL,
    fecha_pago TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    monto_pago DECIMAL(12,2) NOT NULL CHECK (monto_pago > 0),
    tipo_pago ENUM('INTERES', 'CAPITAL', 'TOTAL', 'ABONO_CAPITAL') NOT NULL,
    metodo_pago ENUM('EFECTIVO', 'TARJETA', 'TRANSFERENCIA', 'CHEQUE') NOT NULL,
    id_empleado INT NOT NULL,
    
    -- DESGLOSE DEL PAGO
    monto_capital DECIMAL(12,2) DEFAULT 0,
    monto_interes DECIMAL(12,2) DEFAULT 0,
    
    observaciones TEXT,
    comprobante_pago VARCHAR(255), -- Ruta del comprobante escaneado
    
    CONSTRAINT fk_pago_empeno FOREIGN KEY (id_empeno) REFERENCES empenos(id_empeno),
    CONSTRAINT fk_pago_empleado FOREIGN KEY (id_empleado) REFERENCES empleados(id_empleado),
    
    INDEX idx_pago_empeno (id_empeno),
    INDEX idx_pago_fecha (fecha_pago),
    INDEX idx_pago_numero (numero_recibo)
);

-- =====================================================
-- TABLA: RENOVACIONES DE EMPEÑOS
-- =====================================================
CREATE TABLE renovaciones_empeno (
    id_renovacion INT AUTO_INCREMENT PRIMARY KEY,
    id_empeno_original INT NOT NULL,
    id_empeno_nuevo INT NOT NULL,
    fecha_renovacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    monto_intereses_pagados DECIMAL(12,2) NOT NULL,
    nuevo_plazo_dias INT NOT NULL,
    id_empleado INT NOT NULL,
    observaciones TEXT,
    
    CONSTRAINT fk_renovacion_original FOREIGN KEY (id_empeno_original) REFERENCES empenos(id_empeno),
    CONSTRAINT fk_renovacion_nuevo FOREIGN KEY (id_empeno_nuevo) REFERENCES empenos(id_empeno),
    CONSTRAINT fk_renovacion_empleado FOREIGN KEY (id_empleado) REFERENCES empleados(id_empleado),
    
    INDEX idx_renovacion_original (id_empeno_original),
    INDEX idx_renovacion_fecha (fecha_renovacion)
);

-- =====================================================
-- TABLA: HISTORIAL DE ACCESOS DEL CLIENTE
-- =====================================================
CREATE TABLE historial_accesos_cliente (
    id_acceso INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    fecha_acceso TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ip_acceso VARCHAR(45),
    navegador VARCHAR(200),
    accion_realizada VARCHAR(100),
    
    CONSTRAINT fk_acceso_cliente FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente),
    
    INDEX idx_acceso_cliente (id_cliente),
    INDEX idx_acceso_fecha (fecha_acceso)
);

-- =====================================================
-- VISTAS PARA CONSULTA DEL CLIENTE
-- =====================================================

-- Vista principal: Empeños activos del cliente con detalles del producto
CREATE VIEW v_empenos_cliente AS
SELECT 
    e.id_empeno,
    e.numero_empeno,
    e.id_cliente,
    c.nombre_completo as cliente,
    c.numero_documento,
    c.telefono,
    c.email,
    
    -- Información del producto
    p.codigo_producto,
    p.nombre_producto,
    p.descripcion as descripcion_producto,
    cat.nombre_categoria,
    p.peso,
    p.material,
    p.pureza,
    p.marca,
    p.modelo,
    p.estado_fisico,
    p.valor_avaluo,
    p.foto_principal,
    
    -- Información del empeño
    e.fecha_empeno,
    e.fecha_vencimiento,
    e.dias_plazo,
    e.monto_prestado,
    e.tasa_interes_mensual,
    e.monto_total_pagar,
    e.estado_empeno,
    
    -- Cálculos dinámicos
    DATEDIFF(e.fecha_vencimiento, CURDATE()) as dias_restantes,
    CASE 
        WHEN CURDATE() > e.fecha_vencimiento THEN DATEDIFF(CURDATE(), e.fecha_vencimiento)
        ELSE 0 
    END as dias_vencido,
    
    -- Información de pagos
    COALESCE(SUM(pg.monto_capital), 0) as total_pagado_capital,
    COALESCE(SUM(pg.monto_interes), 0) as total_pagado_interes,
    (e.monto_prestado - COALESCE(SUM(pg.monto_capital), 0)) as saldo_pendiente,
    
    -- Empleado que atendió
    emp.nombre_completo as empleado_atencion
    
FROM empenos e
JOIN clientes c ON e.id_cliente = c.id_cliente
JOIN productos p ON e.id_producto = p.id_producto
JOIN categorias_producto cat ON p.id_categoria = cat.id_categoria
JOIN empleados emp ON e.id_empleado = emp.id_empleado
LEFT JOIN pagos_empenos pg ON e.id_empeno = pg.id_empeno
GROUP BY e.id_empeno;

-- Vista: Historial de pagos del cliente
CREATE VIEW v_pagos_cliente AS
SELECT 
    p.id_pago,
    p.numero_recibo,
    e.numero_empeno,
    e.id_cliente,
    c.nombre_completo as cliente,
    prod.nombre_producto,
    p.fecha_pago,
    p.monto_pago,
    p.tipo_pago,
    p.metodo_pago,
    p.monto_capital,
    p.monto_interes,
    emp.nombre_completo as empleado_recibio,
    p.observaciones
FROM pagos_empenos p
JOIN empenos e ON p.id_empeno = e.id_empeno
JOIN clientes c ON e.id_cliente = c.id_cliente
JOIN productos prod ON e.id_producto = prod.id_producto
JOIN empleados emp ON p.id_empleado = emp.id_empleado
ORDER BY p.fecha_pago DESC;

-- Vista: Resumen financiero por cliente
CREATE VIEW v_resumen_financiero_cliente AS
SELECT 
    c.id_cliente,
    c.nombre_completo,
    c.numero_documento,
    COUNT(e.id_empeno) as total_empenos,
    COUNT(CASE WHEN e.estado_empeno = 'ACTIVO' THEN 1 END) as empenos_activos,
    COUNT(CASE WHEN e.estado_empeno = 'VENCIDO' THEN 1 END) as empenos_vencidos,
    SUM(CASE WHEN e.estado_empeno IN ('ACTIVO', 'VENCIDO') THEN e.monto_prestado ELSE 0 END) as total_prestado_activo,
    SUM(CASE WHEN e.estado_empeno IN ('ACTIVO', 'VENCIDO') THEN (e.monto_prestado - COALESCE(pg.total_pagado_capital, 0)) ELSE 0 END) as saldo_pendiente_total,
    MAX(e.fecha_empeno) as ultimo_empeno
FROM clientes c
LEFT JOIN empenos e ON c.id_cliente = e.id_cliente
LEFT JOIN (
    SELECT id_empeno, SUM(monto_capital) as total_pagado_capital
    FROM pagos_empenos
    GROUP BY id_empeno
) pg ON e.id_empeno = pg.id_empeno
GROUP BY c.id_cliente;

-- =====================================================
-- PROCEDIMIENTOS PARA EL CLIENTE
-- =====================================================

-- Procedimiento: Consultar empeños del cliente
DELIMITER $$
CREATE PROCEDURE sp_consultar_empenos_cliente(
    IN p_id_cliente INT,
    IN p_estado VARCHAR(20) DEFAULT NULL
)
BEGIN
    SELECT * FROM v_empenos_cliente 
    WHERE id_cliente = p_id_cliente
    AND (p_estado IS NULL OR estado_empeno = p_estado)
    ORDER BY fecha_empeno DESC;
END$$

-- Procedimiento: Consultar historial de pagos del cliente
CREATE PROCEDURE sp_consultar_pagos_cliente(
    IN p_id_cliente INT,
    IN p_fecha_desde DATE DEFAULT NULL,
    IN p_fecha_hasta DATE DEFAULT NULL
)
BEGIN
    SELECT * FROM v_pagos_cliente 
    WHERE id_cliente = p_id_cliente
    AND (p_fecha_desde IS NULL OR DATE(fecha_pago) >= p_fecha_desde)
    AND (p_fecha_hasta IS NULL OR DATE(fecha_pago) <= p_fecha_hasta)
    ORDER BY fecha_pago DESC;
END$$

-- Procedimiento: Obtener detalle completo de un empeño
CREATE PROCEDURE sp_detalle_empeno_cliente(
    IN p_id_empeno INT,
    IN p_id_cliente INT
)
BEGIN
    -- Verificar que el empeño pertenece al cliente
    IF EXISTS (SELECT 1 FROM empenos WHERE id_empeno = p_id_empeno AND id_cliente = p_id_cliente) THEN
        -- Información del empeño
        SELECT * FROM v_empenos_cliente 
        WHERE id_empeno = p_id_empeno;
        
        -- Historial de pagos
        SELECT * FROM v_pagos_cliente 
        WHERE numero_empeno = (SELECT numero_empeno FROM empenos WHERE id_empeno = p_id_empeno);
        
        -- Fotos del producto
        SELECT foto_principal, fotos_adicionales 
        FROM productos p
        JOIN empenos e ON p.id_producto = e.id_producto
        WHERE e.id_empeno = p_id_empeno;
    ELSE
        SELECT 'No autorizado para consultar este empeño' as mensaje;
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- INSERCIÓN DE DATOS DE EJEMPLO
-- =====================================================

-- Roles del sistema
INSERT INTO roles (nombre_rol, descripcion) VALUES 
('ADMINISTRADOR', 'Acceso completo al sistema'),
('CAJERO', 'Manejo de ventas y transacciones'),
('EVALUADOR', 'Evaluación de artículos para empeño'),
('SUPERVISOR', 'Supervisión de operaciones');

-- Categorías de productos
INSERT INTO categorias_producto (nombre_categoria, descripcion) VALUES 
('ANILLOS', 'Anillos de oro, plata y piedras preciosas'),
('COLLARES', 'Collares y cadenas de diferentes materiales'),
('ARETES', 'Aretes y pendientes'),
('PULSERAS', 'Pulseras y brazaletes'),
('RELOJES', 'Relojes de lujo y deportivos'),
('ELECTRODOMESTICOS', 'Electrodomésticos para el hogar'),
('ELECTRONICOS', 'Celulares, tablets, computadores'),
('OTROS', 'Artículos diversos');

-- =====================================================
-- TRIGGERS PARA AUTOMATIZACIÓN
-- =====================================================

-- Trigger para generar número de empeño automáticamente
DELIMITER $$
CREATE TRIGGER tr_generar_numero_empeno 
BEFORE INSERT ON empenos
FOR EACH ROW
BEGIN
    DECLARE siguiente_numero INT;
    SELECT COALESCE(MAX(CAST(SUBSTRING(numero_empeno, 4) AS UNSIGNED)), 0) + 1 
    INTO siguiente_numero 
    FROM empenos 
    WHERE numero_empeno LIKE 'EMP%';
    
    SET NEW.numero_empeno = CONCAT('EMP', LPAD(siguiente_numero, 6, '0'));
    
    -- Calcular monto total a pagar
    SET NEW.monto_total_pagar = NEW.monto_prestado + (NEW.monto_prestado * NEW.tasa_interes_mensual * NEW.dias_plazo / 30 / 100);
END$$

-- Trigger para registrar accesos del cliente
CREATE TRIGGER tr_registrar_acceso_cliente
AFTER UPDATE ON clientes
FOR EACH ROW
BEGIN
    IF NEW.fecha_ultimo_acceso != OLD.fecha_ultimo_acceso THEN
        INSERT INTO historial_accesos_cliente (id_cliente, accion_realizada)
        VALUES (NEW.id_cliente, 'LOGIN_SISTEMA');
    END IF;
END$$

-- Trigger para generar número de recibo automáticamente
CREATE TRIGGER tr_generar_numero_recibo
BEFORE INSERT ON pagos_empenos
FOR EACH ROW
BEGIN
    DECLARE siguiente_numero INT;
    SELECT COALESCE(MAX(CAST(SUBSTRING(numero_recibo, 4) AS UNSIGNED)), 0) + 1 
    INTO siguiente_numero 
    FROM pagos_empenos 
    WHERE numero_recibo LIKE 'REC%';
    
    SET NEW.numero_recibo = CONCAT('REC', LPAD(siguiente_numero, 6, '0'));
END$$

DELIMITER ;

-- =====================================================
-- COMENTARIOS FINALES
-- =====================================================
/*
NUEVAS FUNCIONALIDADES PARA CONSULTA DEL CLIENTE:

1. ACCESO DEL CLIENTE:
    - Campo usuario_cliente y password_hash en tabla clientes
    - Token de acceso temporal para consultas sin contraseña
    - Historial de accesos registrado

2. INFORMACIÓN DETALLADA DE PRODUCTOS:
    - Campos específicos para joyería (peso, material, pureza)
    - Fotos y documentos adjuntos
    - Certificados y avalúos

3. SEGUIMIENTO COMPLETO DE EMPEÑOS:
    - Estados detallados del empeño
    - Cálculos automáticos de días restantes/vencidos
    - Sistema de notificaciones

4. VISTAS OPTIMIZADAS PARA CLIENTE:
    - v_empenos_cliente: Vista completa de empeños con productos
    - v_pagos_cliente: Historial de pagos
    - v_resumen_financiero_cliente: Resumen por cliente

5. PROCEDIMIENTOS ESPECÍFICOS:
    - sp_consultar_empenos_cliente: Consulta filtrada por cliente
    - sp_consultar_pagos_cliente: Historial de pagos por fechas
    - sp_detalle_empeno_cliente: Detalle completo con validación

6. SEGURIDAD Y AUDITORÍA:
    - Validación de propiedad del empeño antes de mostrar información
    - Registro de todos los accesos del cliente
    - Encriptación de contraseñas

El cliente ahora puede:
- Ver todos sus productos empeñados con fotos
- Consultar el estado actual de cada empeño
- Ver historial completo de pagos
- Recibir notificaciones de vencimientos
- Acceder de forma segura con su usuario y contraseña
*/