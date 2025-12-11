defmodule HyperionEx.KafkaConsumer do
  use Broadway

  require Logger
  alias Broadway.Message

  # --- 1. Inicialização e Configuração ---

  def start_link(_opts) do
    config = Application.get_env(:hyperion_ex, __MODULE__)

    if is_nil(config) do
      raise "ERRO CRÍTICO: Configuração para #{__MODULE__} não encontrada."
    end

    # [LOGGER ADICIONADO] Confirma que o processo subiu
    Logger.info("🚀 Iniciando KafkaConsumer (Broadway)...")

    Broadway.start_link(__MODULE__, Keyword.put(config, :name, __MODULE__))
  end

  # --- 2. Processamento Individual (Router) ---

  @impl true
  def handle_message(_processor_name, message, _context) do
    case Jason.decode(message.data) do
      {:ok, payload} when is_map(payload) ->
        tenant_id = Map.get(payload, "tenant_id")
        table_name = Map.get(payload, "table_name") || "receita"
        id = Map.get(payload, "id")

        if valid_metadata?(tenant_id, id) do
          # [LOGGER ADICIONADO] Debug para rastrear mensagens individuais chegando (útil para dev)
          # Use Logger.debug para não poluir produção, ou mude para info se o tráfego for baixo
          Logger.debug("📩 Mensagem Recebida: [#{tenant_id}.#{table_name}] ID: #{id}")

          message
          |> Message.update_data(fn _ -> Map.put(payload, "table_name", table_name) end)
          |> Message.put_batcher(:sql_batcher)
          |> Message.put_batch_key({tenant_id, table_name})
        else
          Logger.warning("⚠️ Mensagem ignorada: Falta tenant_id ou id. Payload: #{inspect(payload)}")
          Message.failed(message, "missing_metadata")
        end

      {:error, _reason} ->
        Logger.error("❌ Mensagem ignorada: JSON inválido.")
        Message.failed(message, "invalid_json")

      _ ->
        Message.failed(message, "unknown_payload_format")
    end
  end

  # --- 3. Processamento em Lote (Worker) ---

  @impl true
  def handle_batch(:sql_batcher, messages, batch_info, _context) do
    {tenant_id, table_name} = batch_info.batch_key
    entity_ids = Enum.map(messages, fn msg -> msg.data["id"] end)
    batch_size = length(messages)

    # [LOGGER EXISTENTE] Início do processamento
    Logger.info("🔄 Processando lote de #{batch_size} itens. Tenant: #{tenant_id}, Tabela: #{table_name}")

    # Medindo tempo para fins de performance (Opcional, mas útil)
    {time_us, result} = :timer.tc(fn ->
      with {:ok, db_data} <- HyperionEx.SQLRepo.batch_select_by_ids(entity_ids, tenant_id, table_name),
           :ok <- HyperionEx.CacheUpdater.update_many(db_data, tenant_id, table_name) do
        :ok
      else
        {:error, reason} -> {:error, reason}
      end
    end)

    case result do
      :ok ->
        # [LOGGER ADICIONADO] Sucesso e tempo de execução
        Logger.info("✅ Lote finalizado com sucesso em #{div(time_us, 1000)}ms. #{batch_size} mensagens confirmadas (ACK).")
        messages

      {:error, reason} ->
        # [LOGGER EXISTENTE] Erro
        Logger.error("🔥 Falha no lote [#{tenant_id}/#{table_name}]: #{inspect(reason)}")

        Enum.map(messages, fn msg ->
          Message.failed(msg, reason)
        end)
    end
  end

  # --- Funções Auxiliares ---

  defp valid_metadata?(tenant_id, id) do
    is_binary(tenant_id) and tenant_id != "" and not is_nil(id)
  end
end
