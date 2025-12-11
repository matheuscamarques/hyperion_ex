-- Garante que estamos no contexto do master
USE master;
GO

-- 1. Cria o banco de dados 'hyperion' se ele não existir
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'hyperion')
BEGIN
    CREATE DATABASE hyperion;
END
GO

-- 2. Altera o contexto para o novo banco de dados
USE hyperion;
GO

----------------------------------------------------------------------
-- CONFIGURAÇÃO DE MULTI-TENANCY BASEADA EM ESQUEMAS
----------------------------------------------------------------------

-- Lista de tenants que queremos provisionar no startup (opcional)
DECLARE @Tenants TABLE (SchemaName NVARCHAR(128));
INSERT INTO @Tenants (SchemaName) VALUES 
('hyperion'), 
('tenant_a'), 
('tenant_b'), -- CORRIGIDO: Vírgula adicionada aqui
('tenant_c')
;

DECLARE @SchemaName NVARCHAR(128);
DECLARE @SQL NVARCHAR(MAX);

-- Itera sobre cada nome de esquema (tenant)
DECLARE tenant_cursor CURSOR FOR SELECT SchemaName FROM @Tenants;
OPEN tenant_cursor;
FETCH NEXT FROM tenant_cursor INTO @SchemaName;

WHILE @@FETCH_STATUS = 0
BEGIN
    -- A. CRIA O ESQUEMA (Tenant)
    IF NOT EXISTS (SELECT schema_name FROM information_schema.schemata WHERE schema_name = @SchemaName)
    BEGIN
        SET @SQL = 'CREATE SCHEMA ' + QUOTENAME(@SchemaName) + ';';
        EXEC sp_executesql @SQL;
        PRINT 'Esquema ' + @SchemaName + ' criado.';
    END
    ELSE
    BEGIN
        PRINT 'Esquema ' + @SchemaName + ' já existe.';
    END

    -- B. CRIA A TABELA 'receita' DENTRO DO NOVO ESQUEMA
    SET @SQL = '
    -- CORRIGIDO: Usa OBJECT_ID para verificar a existência da tabela em um esquema específico
    IF OBJECT_ID(QUOTENAME(''' + @SchemaName + ''') + ''.'' + QUOTENAME(''receita''), ''U'') IS NULL
    BEGIN
        CREATE TABLE ' + QUOTENAME(@SchemaName) + '.receita (
            id INT PRIMARY KEY NOT NULL, 
            dados NVARCHAR(MAX) NOT NULL, 
            data DATETIME DEFAULT GETDATE(), 
            status BIT DEFAULT 0 
        );
        PRINT ''Tabela ' + @SchemaName + '.receita criada.'';
    END
    ';
    EXEC sp_executesql @SQL;

    FETCH NEXT FROM tenant_cursor INTO @SchemaName;
END

CLOSE tenant_cursor;
DEALLOCATE tenant_cursor;
GO

-- 4. Exemplo de inserção para fins de teste no tenant_a
USE hyperion;
GO