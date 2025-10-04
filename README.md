# Ejercicio Cajero PL/SQL

Este repositorio recopila los ejercicios de **Bases de Datos** realizados en el segundo trimestre del **Primer curso del Grado Superior en Desarrollo de Aplicaciones Multiplataforma (DAM).**

La práctica se centra en el uso de PL/SQL en Oracle Database.

## Objetivo

Simular la lógica de un cajero automático con las siguientes características:

- Crear y gestionar una tabla `CAJERO` que almacena las distintas denominaciones de moneda y su cantidad disponible.
- Implementar una función para descomponer un monto total en la menor cantidad de billetes y monedas posible, basándose en el efectivo disponible.
- Desarrollar un procedimiento principal `COBRAR` que recibe el dinero entregado por un cliente (en un formato de cadena específico) y el total a pagar.
- Calcular el cambio a devolver.
- Actualizar las cantidades de cada billete y moneda en la tabla `CAJERO` después de cada transacción (añadiendo el dinero recibido y restando el cambio entregado).
- Manejar posibles errores, como la falta de cambio, el uso de denominaciones de moneda no existentes o pagos insuficientes.

## Estructura del Repositorio

El proyecto se encuentra consolidado en un único fichero:

- `cajero.sql`: Este script contiene todo el código PL/SQL necesario para la práctica. Al ejecutarlo, se realizan las siguientes acciones:
  1. **Creación de Tablas**: Se crea la tabla `CAJERO` para almacenar las denominaciones y sus cantidades, y una copia de seguridad `CAJERO_BK`.
  2. **Carga de Datos Inicial**: Se insertan los datos iniciales en la tabla `CAJERO`, simulando un cajero con 100 unidades de cada tipo de billete/moneda.
  3. **Funciones Auxiliares**:
     - `chequear_moneda`: Verifica si una denominación de moneda existe en el cajero.
     - `DESCOMPONER_MONTO`: Recibe un valor numérico y devuelve una cadena con el desglose óptimo de billetes y monedas para ese monto.
  4. **Procedimiento Principal**:
     - `COBRAR`: Orquesta toda la lógica. Procesa el pago del cliente, calcula el vuelto usando `DESCOMPONER_MONTO`, y actualiza la tabla `CAJERO` restando el vuelto y sumando el dinero recibido.
  5. **Procedimiento de Mantenimiento**:
  6. **Bloques Anónimos**:
     - `RESET_CAJA`: Restaura las cantidades de todas las monedas a su valor inicial (100).
  7. **Bloques de Prueba**: Se incluyen bloques anónimos para probar las funciones y procedimientos.

## Requisitos

- Oracle Database (o un entorno compatible con PL/SQL).
- Extensión de SQL Developer en VSCode (o cualquier cliente SQL similar).
- Acceso a un esquema de base de datos donde ejecutar los scripts.

## Nota

La estructura del ejercicio ha sido establecida por el profesor de la asignatura, dando la libertad de abordarlo según criterio personal. Este repositorio tiene fines educativos y refleja el progreso en el aprendizaje de PL/SQL durante el primer curso de DAM.

## Reflexión sobre el Aprendizaje Adquirido

Este proyecto ha sido una experiencia de aprendizaje muy valiosa para mí. Me ha permitido aplicar de forma práctica los conceptos teóricos de PL/SQL a un problema realista y complejo.

A lo largo del desarrollo, he podido profundizar en la creación de procedimientos y funciones para organizar mejor el código. También he aprendido a usar cursores para procesar datos fila a fila y, sobre todo, a definir y utilizar mis propios **tipos de datos (`TYPE`)**. Esto fue clave para gestionar de forma temporal el dinero recibido y el cambio a devolver. Implementar un sistema de excepciones personalizadas fue un reto que me enseñó la importancia de anticipar errores y construir un código funcional.

En definitiva, esta práctica ha fortalecido mi capacidad para analizar un problema, diseñar una solución y traducirla a código PL/SQL que interactúa directamente con la base de datos.
