defmodule HyperionEx.CacheUpdater do
  require Logger

  def update_many([], _tenant_id, _table_name), do: :ok

  def update_many(records, tenant_id, table_name) do
    # Monta os comandos para o Pipeline do Redis
    # Formato: [ ["SET", key, value, "EX", ttl], ["SET", ...], ... ]
    commands = Enum.map(records, fn record ->
      # IMPORTANTE: Garanta que "id" venha como String ou converta para string
      id = record["id"] || record[:id]

      # Chave padronizada: hyperion:tenant_a:receita:123
      key = "hyperion:#{tenant_id}:#{table_name}:#{id}"

      # O valor deve ser uma string (JSON)
      value = Jason.encode!(record)

      # Comando SET com expiração de 1 hora (3600s)
      ["SET", key, value, "EX", "3600"]
    end)

    # Envia tudo de uma vez para o Redis
    case Redix.pipeline(:redix_pool, commands) do
      {:ok, _results} ->
        Logger.debug("💾 Cache Redis atualizado com sucesso para #{length(records)} registros.")
        :ok

      {:error, reason} ->
        Logger.error("❌ Falha ao gravar no Redis: #{inspect(reason)}")
        :error
    end
  end

  @doc """
  Limpa apenas as chaves da aplicação (hyperion:*).
  Seguro para usar se você compartilha o Redis com outras apps.
  """
  def clear_app_cache do
    Logger.info("🧹 Buscando chaves 'hyperion:*' para deletar...")

    # 1. Busca todas as chaves do padrão
    case Redix.command(:redix_pool, ["KEYS", "hyperion:*"]) do
      {:ok, []} ->
        Logger.info("✨ O cache já está vazio.")
        :ok

      {:ok, keys} ->
        # 2. Deleta todas de uma vez (DEL key1 key2 key3...)
        case Redix.command(:redix_pool, ["DEL" | keys]) do
          {:ok, count} ->
            Logger.info("🧹 Limpeza concluída! #{count} registros removidos.")
            :ok
          {:error, reason} ->
            Logger.error("❌ Erro ao deletar chaves: #{inspect(reason)}")
        end

      {:error, reason} ->
        Logger.error("❌ Erro ao listar chaves: #{inspect(reason)}")
    end
  end

  @doc """
  ⚠️ CUIDADO: Apaga TUDO no banco de dados atual do Redis.
  Útil para resetar o ambiente de dev completamente.
  """
  def flush_redis do
    case Redix.command(:redix_pool, ["FLUSHDB"]) do
      {:ok, "OK"} ->
        Logger.warning("💥 KABOOM! Redis completamente zerado (FLUSHDB).")
        :ok
      error ->
        Logger.error("Erro ao flushar: #{inspect(error)}")
    end
  end
end
