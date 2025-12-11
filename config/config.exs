import Config  # <--- ESSA LINHA É OBRIGATÓRIA E ESTAVA FALTANDO/FALHANDO

# --- 1. Configuração da Aplicação Core ---
config :hyperion_ex,
  ecto_repos: [HyperionEx.SQLRepo],
  redis_url: System.get_env("REDIS_URL") || "redis://localhost:6379/0"

# --- 2. Configuração do Repositório Ecto ---
config :hyperion_ex, HyperionEx.SQLRepo,
  adapter: Ecto.Adapters.SQL.TDS,
  # ATENÇÃO: Garanta que sua URL aqui (ou no .env) use %40 para o arroba da senha
  # Ex: "ecto://sa:Hyperion%40123@hyperion_mssql:1433/hyperion"
  url: System.get_env("DATABASE_URL"),
  pool_size: 15,
  show_sensitive_data_on_connection_error: true

# --- 3. Configuração do Redix ---
config :redix,
  pools: [
    redix_pool: [
      url: {:system, "REDIS_URL"}
    ]
  ]

# --- 4. Configuração do Kafka (Broadway) ---
# Nota: Muitas configs do Kafka você já colocou no runtime.exs,
# mas se houver algo estático, fica aqui.
config :hyperion_ex, HyperionEx.KafkaConsumer,
  producer: [
    module: {BroadwayKafka.Producer, []} # Configuração base vazia, preenchida no runtime
  ]

# --- 5. Configuração do Jason ---
config :jason,
  library: :jason

# Importa configuração específica do ambiente (dev.exs, prod.exs, test.exs)
# Se esses arquivos não existirem, comente a linha abaixo para evitar erro
# import_config "#{config_env()}.exs"
