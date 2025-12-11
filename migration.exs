# 1. Define a lista de tenants
tenants = ["tenant_a", "tenant_b", "tenant_c"]

# 2. Itera e cria as estruturas
Enum.each(tenants, fn t ->
  require Logger
  Logger.info("Criando estrutura para: #{t}")

  # Cria o Schema (se não existir)
  HyperionEx.SQLRepo.query("IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = '#{t}') EXEC('CREATE SCHEMA [#{t}]')")

  # Cria a Tabela (se não existir)
  # Nota: ID não é auto-incremento (IDENTITY), por isso passamos manualmente no seeder
  HyperionEx.SQLRepo.query("""
    IF OBJECT_ID('#{t}.receita', 'U') IS NULL
    BEGIN
        CREATE TABLE #{t}.receita (
            id INT PRIMARY KEY NOT NULL,
            dados NVARCHAR(MAX) NOT NULL,
            data DATETIME DEFAULT GETDATE(),
            status BIT DEFAULT 0
        )
    END
  """)
end)


:brod.start_client([{"hyperion_kafka", 9092}], :hyperion_producer_client, _client_config=[])
:brod.start_producer(:hyperion_producer_client, "hyperion_stream_receita", _producer_config=[])
