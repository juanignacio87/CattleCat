-- 01-schema.sql: esquema inicial de CattleCat para una base nueva ya creada.
-- No crea bases, no adjunta archivos y no transforma esquemas existentes.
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

BEGIN TRY
 BEGIN TRANSACTION;
 IF EXISTS (SELECT 1 FROM sys.objects WHERE is_ms_shipped = 0)
  THROW 51004, 'El esquema requiere una base vacia, sin objetos de usuario.', 1;

create table [dbo].[Categories] (
    [Id] [int] not null identity,
    [CategoryName] [nvarchar](max) not null,
    [Heads] [int] null,
    primary key ([Id])
);
create table [dbo].[Farms] (
    [Id] [int] not null identity,
    [FarmName] [nvarchar](max) not null,
    [Activo] [int] not null,
    primary key ([Id])
);
create table [dbo].[Lots] (
    [Id] [int] not null identity,
    [LotName] [nvarchar](max) not null,
    [FarmId] [int] not null,
    [Active] [int] not null,
    primary key ([Id])
);
create table [dbo].[Operations] (
    [Id] [int] not null identity,
    [OperationName] [nvarchar](max) not null,
    primary key ([Id])
);
create table [dbo].[Records] (
    [Id] [int] not null identity,
    [Date] [datetime] not null,
    [Total] [int] not null,
    [UserId] [int] not null,
    [LotId] [int] not null,
    [CategoryId] [int] not null,
    [OperationId] [int] not null,
    [Activo] [int] not null,
    primary key ([Id])
);
create table [dbo].[Users] (
    [Id] [int] not null identity,
    [UserName] [nvarchar](max) not null,
    [LastName] [varchar](50) null,
    [CellPhone] [nchar](10) null,
    [Activo] [int] not null,
    primary key ([Id])
);
alter table [dbo].[Records] add constraint [Category_Records] foreign key ([CategoryId]) references [dbo].[Categories]([Id]) on delete cascade;
alter table [dbo].[Lots] add constraint [Farm_Lots] foreign key ([FarmId]) references [dbo].[Farms]([Id]);
alter table [dbo].[Records] add constraint [Lot_Records] foreign key ([LotId]) references [dbo].[Lots]([Id]) on delete cascade;
alter table [dbo].[Records] add constraint [Operation_Records] foreign key ([OperationId]) references [dbo].[Operations]([Id]) on delete cascade;
alter table [dbo].[Records] add constraint [User_Records] foreign key ([UserId]) references [dbo].[Users]([Id]) on delete cascade;

 COMMIT TRANSACTION;
END TRY
BEGIN CATCH
 IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
