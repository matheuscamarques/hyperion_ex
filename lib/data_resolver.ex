defmodule HyperionEx.DataResolver do
  @spec resolve(map) :: map
  def resolve(raw_data) do
    operation = Map.get(raw_data, "event_type")

    resolved_data = raw_data
    |> Map.take(["id"])

    resolved_data
    |> Map.put(:operation, String.downcase(operation))
  end
end
