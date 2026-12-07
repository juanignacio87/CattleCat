# CattleCat

Sistema de escritorio para la gestión de rodeos y operaciones ganaderas, desarrollado con C#, WPF, Entity Framework 6 y SQL Server.

CattleCat permite administrar establecimientos y lotes, registrar movimientos y tareas sanitarias, consultar la composición del rodeo y conservar un historial de operaciones. El proyecto combina conocimientos de gestión ganadera con una arquitectura de software por capas.

## Funcionalidades

- Registro de operaciones ganaderas y sanitarias.
- Consulta del rodeo total y por categoría.
- Filtrado de lotes según el establecimiento seleccionado.
- Alta, modificación y desactivación lógica de establecimientos y lotes.
- Alta, modificación y desactivación lógica de usuarios.
- Edición y eliminación lógica de registros.
- Búsqueda incremental en el historial de operaciones.
- Exportación de la grilla a CSV.
- Validación de stock antes de registrar o modificar movimientos.
- Conservación del historial asociado a entidades desactivadas.

## Operaciones contempladas

Entre otras, la aplicación permite registrar:

- Entrada
- Salida
- Nacimiento
- Muerte
- Conteo
- Aftosa
- Antiparasitario
- Brucelosis
- Castración
- Destete
- Ecografía
- Inseminación
- IR9
- Reproductiva
- Queratoconjuntivitis
- Sarna/Garrapata

## Reglas de stock

El stock se calcula cronológicamente por establecimiento, lote y categoría:

```text
Stock = Entradas + Nacimientos - Salidas - Muertes
```

La aplicación impide operaciones que producirían stock negativo. Esta validación también se aplica al editar o eliminar registros históricos, porque una modificación anterior puede afectar el stock disponible en fechas posteriores.

Las eliminaciones de registros, usuarios, establecimientos y lotes son lógicas. De esta manera se preserva la trazabilidad del historial.

## Tecnologías

- C#
- WPF
- .NET Framework 4.7.2 y .NET 10 (WPF: `net10.0-windows`)
- Entity Framework 6.5.2
- LINQ
- SQL Server / SQL Server Express
- XAML
- Arquitectura por capas

## Arquitectura

La solución separa responsabilidades en proyectos o capas:

- **Presentation:** interfaz de usuario WPF, ventanas, controles y estilos XAML.
- **Logic:** reglas de negocio y validaciones.
- **Dalc:** acceso y persistencia de datos.
- **Entities:** modelo de entidades y contexto de Entity Framework.

## Requisitos

- Windows x64 para la publicación autocontenida de .NET 10; incluye su runtime de escritorio.
- Para compilar: SDK .NET 10, .NET Framework 4.7.2 Developer Pack y un IDE compatible con el destino elegido.
- Una instancia SQL Server o SQL Server Express accesible. El esquema se ha probado en SQL Server Express 2019; no se certifican aquí otras versiones.
- SQL Server Management Studio u otro cliente que ejecute T-SQL conservando Unicode.
- Una cuenta de aprovisionamiento con permisos para crear la base, crear tablas y relaciones en `dbo`, consultar metadatos (`VIEW DEFINITION`) e insertar el catálogo. `db_owner` sobre la base nueva sirve para aprovisionar; no es un requisito para la cuenta de la aplicación.
- La cuenta de la aplicación debe poder leer las seis tablas e insertar/actualizar `Farms`, `Lots`, `Users` y `Records`. No necesita permisos de administración del servidor ni para crear o alterar el esquema.

## Primera instalación: base SQL Server nueva

Este recorrido crea un esquema nuevo. No es una migración de datos ni un mecanismo de reparación de una base existente. No requiere MDF/LDF, restauraciones, comandos EF, migraciones ni seeders. El instalador de la aplicación no instala SQL Server ni aprovisiona la base.

1. Mantener cerrada CattleCat. Elegir la instancia y el nombre de una base nueva; comprobar en el administrador SQL que no exista y crearla vacía. La creación es una operación administrativa separada: los scripts siguientes nunca crean ni eliminan bases.
2. Abrir una conexión directamente a esa base con la cuenta de aprovisionamiento. Comprobar su identidad con esta consulta de solo lectura:

   ```sql
   SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) AS ServerName,
          DB_NAME() AS DatabaseName;
   ```

3. Copiar [database/01-schema.sql](database/01-schema.sql) y [database/02-catalogue.sql](database/02-catalogue.sql) a la carpeta de ejecución. En **ambas copias**, sustituir los `NULL` de `@ExpectedServer` y `@ExpectedDatabase` por los valores exactos comprobados en el paso anterior. Guardar como Unicode. No modificar los valores versionados para cada instalación ni guardar credenciales en los scripts.
4. Ejecutar `01-schema.sql` completo y sin transacción exterior. Comprueba el destino, rechaza bases del sistema y exige una base sin objetos de usuario visibles con `VIEW DEFINITION`. Crea seis tablas y cinco claves foráneas en una única transacción. Una segunda ejecución sobre ese esquema debe rechazarse; no borra ni reemplaza objetos.
5. Ejecutar `02-catalogue.sql` completo, en la misma base. Deben quedar **7 categorías y 18 operaciones** con los IDs que utiliza el código. Devuelve el catálogo y los contadores de filas insertadas. La repetición del catálogo inserta cero filas y conserva las existentes. Un ID con nombre incompatible, un `Heads` preexistente distinto de `NULL`, IDs duplicados o adicionales provoca rechazo sin cambios parciales. No aceptar aliases ni corregir nombres automáticamente.
6. Configurar `ModelConfig` en el anfitrión WPF con esa misma instancia/base y `providerName="System.Data.SqlClient"`. Mantener EF6 y su proveedor SQL Server. Ejemplo con marcadores que deben reemplazarse:

   ```xml
   <add name="ModelConfig"
        connectionString="Data Source=SERVIDOR\INSTANCIA;Initial Catalog=BASE_NUEVA;Integrated Security=True;MultipleActiveResultSets=True;Encrypt=True;TrustServerCertificate=False"
        providerName="System.Data.SqlClient" />
   ```

   La cuenta de Windows que inicia CattleCat debe tener acceso a esa base. El cifrado requiere un certificado del servidor confiable cuyo nombre coincida con el nombre de conexión; resolverlo antes de abrir la aplicación. No introducir contraseñas ni desactivar la validación del certificado como parte del aprovisionamiento.

   Al compilar, editar `Presentation/App.config` y volver a compilar. En una publicación, configurar la copia desplegada: `Presentation.exe.config` para `net472` o `Presentation.dll.config` para .NET 10. No modificar el paquete original ni las bibliotecas de otras capas. Antes del primer arranque, dentro de la sección `entityFramework` existente, agregar la configuración siguiente para que EF6 no intente inicializar automáticamente la base aprovisionada:

   ```xml
   <contexts>
     <context type="Entities.Model, Entities" disableDatabaseInitialization="true" />
   </contexts>
   ```

   Conservar la declaración de la sección EF6, los proveedores y las demás opciones existentes. Si ya hay `contexts`, agregar la entrada sin duplicar el elemento.
7. Abrir CattleCat y entrar en **Establecimientos**: la lista debe estar vacía. Crear el establecimiento y un lote dentro de él. Abrir **Administrar usuarios** y crear un usuario activo; estos datos se crean desde la UI, no se precargan en los scripts.
8. En **Operaciones**, seleccionar establecimiento, lote, usuario y **Terneros (ID 2)**; marcar solo **Entrada (ID 8)**, indicar cantidad **20** y una fecha válida no futura. Guardar una sola vez. Comprobar el mensaje de éxito, una fila en **Total** y saldo **20** en **Rodeo**.
9. Cerrar mediante el botón normal, volver a abrir y comprobar que persisten el mismo movimiento y el saldo. La prueba de primera instalación debe verificar también desde una conexión independiente que existe exactamente un registro activo y que se conserva su ID.

### Catálogos aprobados y nombres históricos

Las categorías iniciales son: **1 Novillos engorde; 2 Terneros; 3 Toros; 4 Vacas cría; 5 Vaquillonas cría; 6 Vaquillonas engorde; 8 Vacas engorde**. El conjunto es `{1, 2, 3, 4, 5, 6, 8}`: no se asigna significado ni se agrega la categoría 7. `Heads` se inicializa a `NULL`; las existencias se calculan a partir de movimientos, no de un stock precargado.

Las dieciocho operaciones y sus IDs figuran explícitamente en `02-catalogue.sql` y coinciden con `LegacyStockOperationCatalog`. Los nombres no cambian el comportamiento por ID. Se conservan estas diferencias existentes:

| ID | Nombre para bases nuevas | Rótulo WPF existente | Nombre observado en catálogo local auditado |
|---:|---|---|---|
| 10 | `I.R.9` | `IR9` | `IRN9` |
| 16 | `Sarna` | `Sarna/Garrapata` | `Sarna/Garrapata` |

No son aliases aceptados por el script ni se actualizan bases existentes. Cargar el catálogo nuevo no cambia los rótulos de WPF; los mensajes actuales usan `I.R.9` y `Sarna`.

### Plan de verificación del aprovisionamiento

La adaptación versionada requiere una nueva validación conjunta en una base desechable autorizada por separado:

1. Verificar instancia y ausencia de una base nueva; crearla y marcar su propiedad con un identificador único desde el arnés externo de prueba. Los scripts versionados no incluyen nombres ni marcadores de laboratorio.
2. Con las copias de ejecución, comprobar primero que destino sin completar, destino distinto, base del sistema y esquema no vacío se rechazan antes de escribir. Para la comprobación de vacío se considera cualquier objeto de usuario, incluido el marcador si se implementara como tabla: el arnés debe usar una propiedad extendida.
3. Aplicar ambos scripts en orden; cotejar las seis tablas, tipos, nulabilidad, claves primarias y cinco relaciones contra el DDL, y todos los pares del catálogo con 7/18 filas. Las otras cuatro tablas deben seguir vacías.
4. Repetir solo el catálogo: contadores 0/0 y ambas tablas completas idénticas antes y después. Repetir el esquema debe fallar conservando esquema y datos.
5. Crear una fixture incompatible en un ID previsto y dejar otro ID esperado ausente; capturar ambas tablas, ejecutar el catálogo y exigir rechazo, igualdad total antes/después y que el ID ausente siga sin insertarse. La fixture queda fuera de los scripts de distribución.
6. Tras autorizar también la ejecución de WPF, recorrer los pasos 7 a 9 con datos propios de la prueba, guardas externas y el inicializador desactivado. No convertir esta comprobación pendiente en una afirmación de validación de los nuevos archivos.
7. Cerrar procesos y conexiones. Eliminar solo la base creada por el arnés, después de comprobar instancia, nombre e identificador de propiedad; confirmar su ausencia y no forzar desconexiones. La decisión de confianza TLS para esa ejecución debe resolverse por separado y no copiarse al repositorio.

## Ejecución local desde fuentes

1. Clonar el repositorio y abrir la solución en un entorno compatible con el destino WPF elegido.
2. Restaurar paquetes y compilar `Presentation` en `net472` o `net10.0-windows`.
3. Seguir **Primera instalación** para aprovisionar una base nueva y configurar el anfitrión antes de iniciarlo. Para una base existente, revisar su compatibilidad por separado; no aplicar este esquema inicial encima.
4. Establecer `Presentation` como proyecto de inicio o ejecutar su publicación conservando todos los archivos de salida.

## Flujo principal

1. Crear un establecimiento.
2. Crear uno o más lotes asociados.
3. Crear o seleccionar un usuario.
4. Registrar entradas o nacimientos para generar stock.
5. Registrar operaciones productivas, reproductivas o sanitarias.
6. Consultar la composición del rodeo.
7. Buscar, editar, eliminar lógicamente o exportar registros desde la grilla.

## Estado del proyecto

El MVP de escritorio se encuentra funcional. Se verificaron correctamente los siguientes flujos:

- Creación, edición y eliminación lógica de registros.
- Creación, cambio de nombre y desactivación de establecimientos y lotes.
- Creación, edición y desactivación de usuarios.
- Validaciones de stock.
- Búsqueda y exportación CSV.
- Cierre normal de la aplicación.

## Mejoras futuras

- Inventario de vacunas e insumos veterinarios.
- Alertas de vacunaciones próximas y vencimientos.
- Soporte para PostgreSQL y una base de datos centralizada.
- Variante local con SQLite.
- API para acceso desde varios equipos.
- Versión móvil o adaptada para tablet.
- Internacionalización de la interfaz.
- Mapa de establecimientos y lotes.
- Impresión o exportación avanzada de informes.

## Autor

**Juan Ignacio Bastonero**  
Técnico en Agronegocios y desarrollador C#/.NET, orientado a soluciones AgTech y digitalización agropecuaria.

## Licencia

Este proyecto se presenta con fines educativos y de portfolio. La incorporación de una licencia de uso queda pendiente antes de su distribución pública.


## Capturas de pantalla

### Inicio

![Pantalla de inicio de CattleCat](docs/screenshots/01-inicio.png)

### Registro de operaciones

![Registro de operaciones ganaderas](docs/screenshots/02-operaciones.png)

### Consulta de stock

![Stock ganadero filtrado por establecimiento y lote](docs/screenshots/03-rodeo.png)

### Historial de operaciones

![Grilla con el historial de operaciones](docs/screenshots/04-grilla.png)

### Establecimientos y lotes

![Administración de establecimientos y lotes](docs/screenshots/05-establecimientos.png)

### Usuarios

![Administración de usuarios](docs/screenshots/06-usuarios.png)

### Validación de stock

![Advertencia al intentar realizar una operación sin stock](docs/screenshots/07-validacion-stock.png)