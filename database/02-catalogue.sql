-- 02-catalogue.sql: siete categorias y dieciocho operaciones con IDs estables.
-- Requiere 01-schema.sql. Inserta solo ausentes; no actualiza ni elimina filas.
-- Los nombres de distribucion aprobados para operaciones 10/16 son I.R.9 y Sarna.
-- Completar ambos valores en una copia de ejecucion; NULL aborta antes de escribir.
-- ExpectedServer es el valor canonico de SERVERPROPERTY('ServerName'), no un alias.
DECLARE @ExpectedServer nvarchar(128) = NULL;
DECLARE @ExpectedDatabase sysname = NULL;
DECLARE @ActualServer nvarchar(128) = CONVERT(nvarchar(128), SERVERPROPERTY('ServerName'));
DECLARE @ActualDatabase sysname = DB_NAME();

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF @ExpectedServer IS NULL OR LEN(LTRIM(RTRIM(@ExpectedServer))) = 0
 OR @ExpectedDatabase IS NULL OR LEN(LTRIM(RTRIM(@ExpectedDatabase))) = 0
 THROW 51000, 'Es obligatorio indicar servidor y base de destino.', 1;
IF DB_ID() <= 4 OR @ActualServer IS NULL
 OR @ActualServer COLLATE Latin1_General_100_BIN2 <> @ExpectedServer COLLATE Latin1_General_100_BIN2
 OR DATALENGTH(@ActualServer) <> DATALENGTH(@ExpectedServer)
 OR @ActualDatabase COLLATE Latin1_General_100_BIN2 <> @ExpectedDatabase COLLATE Latin1_General_100_BIN2
 OR DATALENGTH(@ActualDatabase) <> DATALENGTH(@ExpectedDatabase)
 THROW 51001, 'La conexion no corresponde al destino explicito o es una base del sistema.', 1;
IF @@TRANCOUNT <> 0
 THROW 51002, 'Ejecutar sin una transaccion exterior.', 1;
IF ISNULL(HAS_PERMS_BY_NAME(@ActualDatabase, 'DATABASE', 'VIEW DEFINITION'), 0) <> 1
 THROW 51003, 'Se requiere VIEW DEFINITION para comprobar todos los objetos del destino.', 1;

IF OBJECT_ID(N'dbo.Categories',N'U') IS NULL OR OBJECT_ID(N'dbo.Operations',N'U') IS NULL
 THROW 51106, 'Falta esquema aprovisionado: Categories/Operations.', 1;
-- El DDL de 01-schema.sql exige identidad int, nombres nvarchar(max) no nulos y Heads int nullable.
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Categories') AND name=N'Id' AND system_type_id=56 AND is_identity=1)
 OR NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Operations') AND name=N'Id' AND system_type_id=56 AND is_identity=1)
 OR NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Categories') AND name=N'CategoryName' AND system_type_id=231 AND max_length=-1 AND is_nullable=0)
 OR NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Operations') AND name=N'OperationName' AND system_type_id=231 AND max_length=-1 AND is_nullable=0)
 OR NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Categories') AND name=N'Heads' AND system_type_id=56 AND is_nullable=1)
 THROW 51107, 'Columnas incompatibles con el DDL de 01-schema.sql; no adaptar automaticamente.', 1;
DECLARE @C TABLE(Id int PRIMARY KEY, CategoryName nvarchar(max) NOT NULL);
INSERT @C VALUES
 (1,N'Novillos engorde'),(2,N'Terneros'),(3,N'Toros'),(4,N'Vacas cría'),
 (5,N'Vaquillonas cría'),(6,N'Vaquillonas engorde'),(8,N'Vacas engorde');
DECLARE @O TABLE(Id int PRIMARY KEY, OperationName nvarchar(max) NOT NULL);
INSERT @O VALUES
 (1,N'Aftosa'),(2,N'Antiparasitario'),(3,N'Brucelosis'),(4,N'Castración'),
 (5,N'Conteo'),(6,N'Destete'),(7,N'Ecografía'),(8,N'Entrada'),(9,N'Inseminación'),
 (10,N'I.R.9'),(11,N'Muerte'),(12,N'Nacimiento'),(13,N'Reproductiva'),
 (14,N'Salida'),(15,N'Queratoconjuntivitis'),(16,N'Sarna'),
 (17,N'Antidiarreico'),(18,N'Carbunclo');
DECLARE @InsertedCategories int=0,@InsertedOperations int=0;
DECLARE @CatIdentityOn bit=0,@OpIdentityOn bit=0,@LockRows bigint;
BEGIN TRY
 BEGIN TRANSACTION;
 -- Serializa comprobacion e insercion entre ejecuciones de este aprovisionamiento.
 SELECT @LockRows=COUNT_BIG(*) FROM dbo.Categories WITH(TABLOCKX,HOLDLOCK);
 SELECT @LockRows=COUNT_BIG(*) FROM dbo.Operations WITH(TABLOCKX,HOLDLOCK);
 IF EXISTS(SELECT Id FROM dbo.Categories GROUP BY Id HAVING COUNT_BIG(*)>1)
  OR EXISTS(SELECT Id FROM dbo.Operations GROUP BY Id HAVING COUNT_BIG(*)>1)
  THROW 51108, 'IDs duplicados; no insertar ni corregir.', 1;
 -- Alcance estricto de base nueva: IDs adicionales se revisan, no se eliminan ni se asumen.
 IF EXISTS(SELECT 1 FROM dbo.Categories c WHERE NOT EXISTS(SELECT 1 FROM @C e WHERE e.Id=c.Id))
  OR EXISTS(SELECT 1 FROM dbo.Operations o WHERE NOT EXISTS(SELECT 1 FROM @O e WHERE e.Id=o.Id))
  THROW 51109, 'Hay IDs fuera del catalogo aprobado; revisar antes de continuar.', 1;
 -- Comparacion exacta de acentos, mayusculas y longitud; no normaliza ni acepta aliases.
 IF EXISTS(SELECT 1 FROM dbo.Categories c JOIN @C e ON e.Id=c.Id
   WHERE c.CategoryName IS NULL OR c.CategoryName COLLATE Latin1_General_100_BIN2 <> e.CategoryName COLLATE Latin1_General_100_BIN2
    OR DATALENGTH(c.CategoryName)<>DATALENGTH(e.CategoryName) OR c.Heads IS NOT NULL)
  OR EXISTS(SELECT 1 FROM dbo.Operations o JOIN @O e ON e.Id=o.Id
   WHERE o.OperationName IS NULL OR o.OperationName COLLATE Latin1_General_100_BIN2 <> e.OperationName COLLATE Latin1_General_100_BIN2
    OR DATALENGTH(o.OperationName)<>DATALENGTH(e.OperationName))
  THROW 51110, 'ID existente con valor incompatible; no se actualiza ninguna fila.', 1;
 -- Todas las incompatibilidades se comprobaron antes de cualquier INSERT persistente.
 IF EXISTS(SELECT 1 FROM @C e WHERE NOT EXISTS(SELECT 1 FROM dbo.Categories c WHERE c.Id=e.Id))
 BEGIN
  SET IDENTITY_INSERT dbo.Categories ON; SET @CatIdentityOn=1;
  INSERT dbo.Categories(Id,CategoryName,Heads)
   SELECT e.Id,e.CategoryName,NULL FROM @C e WHERE NOT EXISTS(SELECT 1 FROM dbo.Categories c WHERE c.Id=e.Id);
  SET @InsertedCategories=@@ROWCOUNT;
  SET IDENTITY_INSERT dbo.Categories OFF; SET @CatIdentityOn=0;
 END;
 IF EXISTS(SELECT 1 FROM @O e WHERE NOT EXISTS(SELECT 1 FROM dbo.Operations o WHERE o.Id=e.Id))
 BEGIN
  SET IDENTITY_INSERT dbo.Operations ON; SET @OpIdentityOn=1;
  INSERT dbo.Operations(Id,OperationName)
   SELECT e.Id,e.OperationName FROM @O e WHERE NOT EXISTS(SELECT 1 FROM dbo.Operations o WHERE o.Id=e.Id);
  SET @InsertedOperations=@@ROWCOUNT;
  SET IDENTITY_INSERT dbo.Operations OFF; SET @OpIdentityOn=0;
 END;
 COMMIT TRANSACTION;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF @CatIdentityOn=1 SET IDENTITY_INSERT dbo.Categories OFF;
 IF @OpIdentityOn=1 SET IDENTITY_INSERT dbo.Operations OFF;
 THROW;
END CATCH;
SELECT Id,CategoryName,Heads FROM dbo.Categories ORDER BY Id;
SELECT Id,OperationName FROM dbo.Operations ORDER BY Id;
-- Repetir el mismo catalogo no inserta filas adicionales.
-- Un nombre distinto para un ID existente aborta sin actualizarlo.

SELECT @InsertedCategories AS InsertedCategories,@InsertedOperations AS InsertedOperations;
