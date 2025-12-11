defmodule HyperionEx.DataSeeder do
  require Logger

  def tenants do
    ["tenant_a", "tenant_b", "tenant_c"]
  end

  def insert_random() do
    tenant = Enum.random(tenants())
    # Aumentei o range do ID para 10 Milhões para evitar colisão em testes massivos
    random_start_id = :rand.uniform(10_000_000)
    insert_one_million_records(tenant, 1000, random_start_id)
  end

  # --- NOVO: Roda X vezes sequencialmente ---
  def populate_sequencial(n \\ 100) do
    Logger.info("Iniciando carga sequencial de #{n} lotes...")

    1..n
    |> Enum.each(fn i ->
      Logger.info("--- Lote #{i}/#{n} ---")
      insert_random()
    end)
  end

  # --- NOVO: Roda X vezes EM PARALELO (Cuidado: Alto consumo de CPU/DB) ---
  def populate_parallel(n \\ 50) do
    Logger.info("Iniciando carga PARALELA de #{n} lotes...")

    # Task.async_stream roda processos simultâneos (limitado pelo número de cores ou max_concurrency)
    1..n
    |> Task.async_stream(fn _ ->
      insert_random()
    end, max_concurrency: 10, timeout: :infinity)
    |> Stream.run() # Executa o stream

    Logger.info("Carga paralela finalizada.")
  end

  @spec insert_one_million_records(String.t(), non_neg_integer(), non_neg_integer()) :: :ok
  def insert_one_million_records(tenant_name, count \\ 1000, start_id \\ 1) do
    # ... (MANTENHA O RESTO DA FUNÇÃO IGUAL AO QUE JÁ ESTAVA FUNCIONANDO) ...
    # Lembre-se que aqui dentro você já corrigiu o table_name="receita" e prefix: tenant_name

    Logger.info("Iniciando seeder para #{tenant_name}. IDs: #{start_id} até #{start_id + count - 1}")
    table_name = "receita"
    batch_size = 500

    start_id..(start_id + count - 1)
    |> Stream.map(fn i ->
      %{
        id: i,
        dados: Jason.encode!(%{tenant: tenant_name, id_interno: i, random: :rand.uniform()}),
        status: rem(i, 2) == 0
      }
    end)
    |> Stream.chunk_every(batch_size)
    |> Enum.each(fn chunk ->
      try do
        case HyperionEx.SQLRepo.insert_all(table_name, chunk, prefix: tenant_name) do
          {inserted_count, _} ->
            Logger.debug("Inseriu #{inserted_count} registros em #{tenant_name}.#{table_name}.")
          {:error, reason} ->
            Logger.error("Erro no lote: #{inspect(reason)}")
        end
      rescue
        e ->
          Logger.error("Erro SQL em #{tenant_name}: #{inspect(e)}")
      end
    end)
    :ok
  end
end
