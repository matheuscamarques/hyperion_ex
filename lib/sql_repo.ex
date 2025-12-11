defmodule HyperionEx.SQLRepo do
  use Ecto.Repo,
    otp_app: :hyperion_ex,
    adapter: Ecto.Adapters.Tds

  import Ecto.Query
  require Logger

  @doc "Executa um SELECT massivo em uma tabela de um schema/tenant específico."
  @spec batch_select_by_ids(list(any), String.t(), String.t()) :: {:ok, list(map)} | {:error, any}
  def batch_select_by_ids(ids, tenant_name, table_name)
      when is_list(ids) and length(ids) > 0 do
    # CORREÇÃO: Não concatenamos mais. Usamos a tabela crua na query.
    query =
      from(r in table_name,
        where: field(r, :id) in ^ids,
        select: %{
          "id" => field(r, :id),
          "dados" => field(r, :dados),
          "status" => field(r, :status),
          "data" => field(r, :data)
        }
      )

    # CORREÇÃO: Passamos 'prefix: tenant_name' para o Repo.all
    # Isso gera [tenant].[tabela] corretamente no SQL Server
    case HyperionEx.SQLRepo.all(query, prefix: tenant_name) do
      records when is_list(records) ->
        {:ok, records}

      error ->
        {:error, error}
    end
  rescue
    e ->
      Logger.error(
        "Falha na query (Schema: #{tenant_name}, Tabela: #{table_name}): #{inspect(e)}"
      )

      {:error, e}
  end

  def batch_select_by_ids([], _, _), do: {:ok, []}

  # --- API PÚBLICA ---

  # import Ecto.Query

def test() do
    # MUDANÇA: Adicionado order_by para garantir que pegamos SEMPRE OS MESMOS IDs
    query =
      from(r in "receita",
        select: field(r, :id),
        order_by: [asc: field(r, :id)], # <--- ISSO RESOLVE O PROBLEMA
        limit: 10000 # Reduzi para 1000 para facilitar visualização
      )

    real_ids = HyperionEx.SQLRepo.all(query, prefix: "tenant_a")
    HyperionEx.MassiveProducer.process_ids("tenant_a", real_ids)
  end
end
