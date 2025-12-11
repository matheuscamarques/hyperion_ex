import Config

# --- Configuração do Kafka Consumer (Hyperion) ---

# Definição de variáveis com defaults para desenvolvimento local
kafka_brokers_str = System.get_env("KAFKA_BROKERS", "localhost:9092")
kafka_topics = System.get_env("KAFKA_TOPICS", "hyperion_stream_receita")
consumer_group = System.get_env("KAFKA_GROUP_ID", "hyperion_consumer_v1")

# Tuning de performance via variáveis de ambiente
processors_concurrency = String.to_integer(System.get_env("BW_PROCESSORS", "50"))
batch_concurrency = String.to_integer(System.get_env("BW_BATCHERS", "10"))
batch_size = String.to_integer(System.get_env("BW_BATCH_SIZE", "500"))
batch_timeout = String.to_integer(System.get_env("BW_BATCH_TIMEOUT", "2000")) # 2 segundos

# CORREÇÃO 1: Função para converter string "host:9092,host2:9092" em [localhost: 9092]
parse_brokers = fn brokers_str ->
  brokers_str
  |> String.split(",")
  |> Enum.map(fn broker ->
    case String.split(broker, ":") do
      [host, port] -> {String.to_atom(host), String.to_integer(port)} # Formato Keyword List [host: port]
      [host] -> {String.to_atom(host), 9092}
      _ -> {:localhost, 9092}
    end
  end)
end

# CORREÇÃO 2: Nome do módulo atualizado para HyperionEx.KafkaConsumer
config :hyperion_ex, HyperionEx.KafkaConsumer,
  producer: [
    module: {BroadwayKafka.Producer,
      [
        # CORREÇÃO 3: Usamos 'hosts' (que é o que o erro pedia) com a lista formatada corretamente
        hosts: parse_brokers.(kafka_brokers_str),

        topics: String.split(kafka_topics, ","),
        group_id: consumer_group,

        # Otimizações do driver Kafka (brod)
        fetch_bytes: 32_768,
        max_bytes: 1_048_576,
        offset_commit_on_ack: true
      ]
    }
  ],
  processors: [
    default: [
      concurrency: processors_concurrency
    ]
  ],
  batchers: [
    sql_batcher: [
      concurrency: batch_concurrency,
      batch_size: batch_size,
      batch_timeout: batch_timeout
    ]
  ]
