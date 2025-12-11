defmodule HyperionEx.Application do
  use Application

  @impl true
  def start(_type, _args) do
    redis_url = Application.get_env(:hyperion_ex, :redis_url) || "redis://localhost:6379/0"
    kafka_brokers = [{"hyperion_kafka", 9092}]

    children = [
      # 1. Inicia o Repositório Ecto (SQL Server)
      HyperionEx.SQLRepo,

      # 2. Inicia o Pool Redix configurado (nome: :redix_pool de config.exs)
      %{
        id: Redix,
        start: {Redix, :start_link, [redis_url, [name: :redix_pool]]}
      },
      # %{
      #   id: :brod_client_producer,
      #   start: {:brod, :start_client, [kafka_brokers, :brod_client_producer, _client_config = []]}
      # },

      # 3. Inicia o Consumer Broadway/Kafka (configurado em config.exs)
      HyperionEx.KafkaConsumer
    ]

    opts = [strategy: :one_for_one, name: HyperionEx.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
