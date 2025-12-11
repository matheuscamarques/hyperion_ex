defmodule HyperionEx.MassiveProducer do
  require Logger

  # Configurações do Kafka
  @kafka_client_id :hyperion_producer_client
  @kafka_topic "hyperion_stream_receita"
  @kafka_hosts [{"hyperion_kafka", 9092}]

  @doc """
  Executa o fluxo Read-Only no Producer:
  1. Busca no Redis (MGET)
  2. Busca falhas no SQL Server (apenas leitura)
  3. Envia para o Kafka
  (A atualização do Cache fica por conta do Consumer)
  """
  def process_ids(tenant_id, ids) when is_list(ids) do
    ensure_kafka_client()

    total_count = length(ids)
    Logger.info("🚀 Iniciando processamento Massivo: #{total_count} IDs para '#{tenant_id}'")

    batch_size = 500

    ids
    |> Stream.chunk_every(batch_size)
    |> Enum.with_index(1)
    |> Enum.each(fn {batch_ids, index} ->
      process_batch(tenant_id, batch_ids, index)
    end)

    Logger.info("🏁 Processamento finalizado para #{total_count} registros.")
  end

  # --- LÓGICA DO BATCH ---

  defp process_batch(tenant_id, ids, batch_index) do
    table_name = "receita"

    {_time_us, _result} = :timer.tc(fn ->
      # 1. Busca no Redis
      {cached_data, missing_ids} = fetch_from_cache(tenant_id, table_name, ids)

      hits = length(cached_data)
      misses = length(missing_ids)

      # 2. Busca no SQL (apenas o que faltou, SEM atualizar cache)
      db_data =
        if misses == 0 do
          []
        else
          Logger.info("   🔍 Lote #{batch_index}: Cache Miss em #{misses} itens. Buscando no SQL...")
          # MUDANÇA: Chamamos a função que só lê, não grava
          fetch_from_db(tenant_id, table_name, missing_ids)
        end

      # 3. Junta tudo para enviar ao Kafka
      all_data = cached_data ++ db_data
      total_found = length(all_data)

      # 4. Envia para o Kafka
      if total_found > 0 do
        send_to_kafka(tenant_id, all_data)

        Logger.info(
          "✅ Lote #{batch_index} | " <>
          "Total: #{total_found} | " <>
          "📦 Cache Hits: #{hits} | " <>
          "🗄️ SQL: #{misses} | " <>
          "🚀 Kafka: Enviado"
        )
      else
        Logger.warning("⚠️ Lote #{batch_index}: Nenhum dado encontrado (nem Cache, nem SQL).")
      end
    end)
  end

  # --- CAMADA DE CACHE (REDIS) ---

  defp fetch_from_cache(tenant_id, table_name, ids) do
    keys = Enum.map(ids, fn id -> "hyperion:#{tenant_id}:#{table_name}:#{id}" end)

    case Redix.command(:redix_pool, ["MGET" | keys]) do
      {:ok, results} ->
        zipped = Enum.zip(ids, results)

        found =
          zipped
          |> Enum.filter(fn {_, val} -> val != nil end)
          |> Enum.map(fn {_, json} -> Jason.decode!(json) end)

        missing_ids =
          zipped
          |> Enum.filter(fn {_, val} -> val == nil end)
          |> Enum.map(fn {id, _} -> id end)

        {found, missing_ids}

      {:error, reason} ->
        Logger.error("❌ Erro no Redis: #{inspect(reason)}. Assumindo tudo como Miss.")
        {[], ids}
    end
  end

  # --- CAMADA DE BANCO (SQL SERVER) ---

  # MUDANÇA: Renomeado para refletir que NÃO atualiza cache
  defp fetch_from_db(tenant_id, table_name, ids) do
    case HyperionEx.SQLRepo.batch_select_by_ids(ids, tenant_id, table_name) do
      {:ok, records} ->
        # MUDANÇA: Removemos a chamada ao CacheUpdater.
        # O Producer agora é passivo em relação ao cache.
        records

      {:error, reason} ->
        Logger.error("❌ Erro no SQL: #{inspect(reason)}")
        []
    end
  end

  # --- CAMADA DE MENSAGERIA (KAFKA) ---

  defp ensure_kafka_client do
    if Process.whereis(@kafka_client_id) == nil do
      Logger.info("🔌 Iniciando cliente Kafka sob demanda...")
      :brod.start_client(@kafka_hosts, @kafka_client_id, _client_config = [])
    end

    case :brod.start_producer(@kafka_client_id, @kafka_topic, _producer_config = []) do
      :ok -> :ok
      {:error, {:already_started, _}} -> :ok
      error -> throw error
    end
    :ok
  end

  defp send_to_kafka(tenant_id, data_list) do
    batch =
      Enum.map(data_list, fn item ->
        key = "#{tenant_id}_#{item["id"]}"

        payload = Jason.encode!(%{
          "tenant_id" => tenant_id,
          "id" => item["id"],
          "table_name" => "receita",
          # "payload_original" => item
        })

        %{key: key, value: payload, headers: []}
      end)

    case :brod.produce_sync(@kafka_client_id, @kafka_topic, 0, "", batch) do
      :ok -> :ok
      {:error, reason} -> Logger.error("❌ Falha no envio Kafka: #{inspect(reason)}")
    end
  end
end
