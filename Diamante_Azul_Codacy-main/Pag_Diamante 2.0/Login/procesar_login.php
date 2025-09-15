<?php
/**
 * Utilidades de seguridad para el sistema Diamante Azul
 * Funciones para migrar contraseñas y gestionar seguridad
 */

require_once '../CONEXION/Conexion.php';

/**
 * Migrar contraseñas existentes de texto plano a hash
 * EJECUTAR UNA SOLA VEZ para migrar la base de datos existente
 */
function migrarContrasenas() {
    $conectar = new CONECTAR();
    $conexion = $conectar->conexion();
    
    if (!$conexion) {
        die("Error de conexión");
    }
    
    echo "<h3>Iniciando migración de contraseñas...</h3>";
    
    // Migrar empleados (desde tabla cargo a empleados)
    $sql_cargo = "SELECT * FROM cargo WHERE contra IS NOT NULL AND contra != ''";
    $resultado_cargo = mysqli_query($conexion, $sql_cargo);
    
    $empleados_migrados = 0;
    
    if ($resultado_cargo) {
        while ($fila = mysqli_fetch_assoc($resultado_cargo)) {
            $password_hash = password_hash($fila['contra'], PASSWORD_DEFAULT);
            
            // Buscar o crear empleado correspondiente
            $sql_empleado = "SELECT id_empleado FROM empleados WHERE email = ? OR usuario = ?";
            $stmt = mysqli_prepare($conexion, $sql_empleado);
            mysqli_stmt_bind_param($stmt, "ss", $fila['correousu'], $fila['nombreusu']);
            mysqli_stmt_execute($stmt);
            $resultado_emp = mysqli_stmt_get_result($stmt);
            
            if ($empleado = mysqli_fetch_assoc($resultado_emp)) {
                // Actualizar empleado existente
                $sql_update = "UPDATE empleados SET usuario = ?, password_hash = ?, id_rol = ? WHERE id_empleado = ?";
                $stmt_update = mysqli_prepare($conexion, $sql_update);
                mysqli_stmt_bind_param($stmt_update, "ssii", $fila['nombreusu'], $password_hash, $fila['rol'], $empleado['id_empleado']);
                
                if (mysqli_stmt_execute($stmt_update)) {
                    echo "Empleado actualizado: " . $fila['nombreusu'] . "<br>";
                    $empleados_migrados++;
                }
            } else {
                // Crear nuevo empleado
                $sql_insert = "INSERT INTO empleados (nombre_completo, email, usuario, password_hash, id_rol, fecha_ingreso) 
                              VALUES (?, ?, ?, ?, ?, CURDATE())";
                $stmt_insert = mysqli_prepare($conexion, $sql_insert);
                mysqli_stmt_bind_param($stmt_insert, "ssssi", $fila['nombreusu'], $fila['correousu'], $fila['nombreusu'], $password_hash, $fila['rol']);
                
                if (mysqli_stmt_execute($stmt_insert)) {
                    echo "Empleado creado: " . $fila['nombreusu'] . "<br>";
                    $empleados_migrados++;
                }
            }
        }
    }
    
    echo "<p><strong>Empleados migrados: $empleados_migrados</strong></p>";
    
    mysqli_close($conexion);
}

/**
 * Crear usuario de acceso para un cliente específico
 */
function crearAccesoCliente($numero_documento, $email, $password) {
    $conectar = new CONECTAR();
    $conexion = $conectar->conexion();
    
    if (!$conexion) {
        return false;
    }
    
    // Buscar cliente por documento
    $sql = "SELECT id_cliente, nombre_completo FROM clientes WHERE numero_documento = ? AND activo = TRUE";
    $stmt = mysqli_prepare($conexion, $sql);
    mysqli_stmt_bind_param($stmt, "s", $numero_documento);
    mysqli_stmt_execute($stmt);
    $resultado = mysqli_stmt_get_result($stmt);
    
    if ($cliente = mysqli_fetch_assoc($resultado)) {
        $password_hash = password_hash($password, PASSWORD_DEFAULT);
        $usuario_cliente = strtolower(str_replace(' ', '.', $cliente['nombre_completo'])) . '.' . substr($numero_documento, -4);
        
        // Actualizar cliente con datos de acceso
        $sql_update = "UPDATE clientes SET email = ?, usuario_cliente = ?, password_hash = ? WHERE id_cliente = ?";
        $stmt_update = mysqli_prepare($conexion, $sql_update);
        mysqli_stmt_bind_param($stmt_update, "sssi", $email, $usuario_cliente, $password_hash, $cliente['id_cliente']);
        
        if (mysqli_stmt_execute($stmt_update)) {
            mysqli_close($conexion);
            return [
                'success' => true,
                'usuario' => $usuario_cliente,
                'mensaje' => 'Acceso creado exitosamente'
            ];
        }
    }
    
    mysqli_close($conexion);
    return [
        'success' => false,
        'mensaje' => 'Cliente no encontrado o error al crear acceso'
    ];
}

/**
 * Validar sesión activa
 */
function validarSesion() {
    if (!isset($_SESSION['loggedin']) || $_SESSION['loggedin'] !== true) {
        return false;
    }
    
    // Verificar timeout de sesión (30 minutos)
    if (isset($_SESSION['login_time']) && (time() - $_SESSION['login_time']) > 1800) {
        session_destroy();
        return false;
    }
    
    return true;
}

/**
 * Middleware de seguridad para empleados
 */
function verificarAccesoEmpleado($roles_permitidos = []) {
    if (!validarSesion() || $_SESSION['tipo_usuario'] !== 'empleado') {
        header("Location: ../Login/Login.php?error=acceso_denegado");
        exit();
    }
    
    if (!empty($roles_permitidos) && !in_array($_SESSION['usuario_rol'], $roles_permitidos)) {
        header("Location: ../Dashboard/sin_permisos.php");
        exit();
    }
}

/**
 * Middleware de seguridad para clientes
 */
function verificarAccesoCliente() {
    if (!validarSesion() || $_SESSION['tipo_usuario'] !== 'cliente') {
        header("Location: ../Login/Login.php?error=acceso_denegado");
        exit();
    }
}

/**
 * Generar token seguro
 */
function generarToken($longitud = 32) {
    return bin2hex(random_bytes($longitud));
}

/**
 * Limpiar datos de entrada
 */
function limpiarDatos($datos) {
    return htmlspecialchars(strip_tags(trim($datos)));
}

// Ejemplo de uso para migración (ejecutar una sola vez):
// migrarContrasenas();

// Ejemplo para crear acceso de cliente:
// $resultado = crearAccesoCliente('12345678', 'cliente@email.com', 'password123');
// print_r($resultado);
?>
