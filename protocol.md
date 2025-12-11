## Project Hyperion: Stream Aggregation and Cache Resolution

The **Hyperion Project** is an Elixir-based data processing pipeline designed to efficiently consume event streams (from Kafka), aggregate related database lookups, and ensure a high-speed cache layer (Redis) is always up-to-date.

-----

### 1\. The Name: Why Hyperion?

The name "Hyperion" is derived from Greek mythology (a Titan god) and astronomy (one of Saturn's moons). In the context of this system, the name is a metaphor for **Aggregation, Efficiency, and Observation**:

  * **Massive Scale:** Hyperion, the Titan, represents *greatness* and *power*, fitting for a system designed to handle high volumes of real-time data from a Kafka stream.
  * **Centralized Observation:** Hyperion is also known as the father of the Sun, Moon, and Dawn, often associated with the act of *observing*. This aligns with the system's role in **observing** the event stream and accurately **resolving** the required data state in the primary database.
  * **Elixir/OTP Heritage:** The name implies a powerful, top-level system, much like an **OTP Application** overseeing several specialized processes.

-----

### 2\. The Core Optimization: N+1 Query Reduction

The primary optimization implemented in Project Hyperion is the reduction of the **N+1 Query Problem** during database lookups, using **Batching** and **Multi-tenancy awareness**.

#### The Problem:

If $N$ messages arrive from Kafka, each containing an ID requiring a database lookup, a naive consumer would execute $N$ separate `SELECT` queries:

$$\text{SELECT } * \text{ FROM table WHERE id} = 1$$
$$\text{SELECT } * \text{ FROM table WHERE id} = 2$$
$$\ldots$$
$$\text{SELECT } * \text{ FROM table WHERE id} = N$$

This leads to significant latency and high load on the SQL Server.

#### Hyperion's Solution: Aggregation

Hyperion uses Elixir's **Broadway** library to automatically group $N$ individual messages into a single **batch** (e.g., up to 500 messages, as configured by `batch_size: 500`).

The code then executes a single, highly efficient query to fetch all required records at once:

$$\text{SELECT } * \text{ FROM } \mathbf{TENANT\_SCHEMA}.\text{table } \text{WHERE id IN } (1, 2, \ldots, N)$$

This reduces $N$ I/O operations down to **one** I/O operation, achieving substantial performance gains, especially in high-throughput scenarios.

-----

### 3\. Code Deep Dive: How the Optimization Works

The optimization is implemented across the `Hyperion.KafkaConsumer` and `Hyperion.SQLRepo` modules.

#### A. `Hyperion.KafkaConsumer.handle_batch/3`

This function is the orchestration layer:

1.  **Metadata Extraction:** It extracts the critical multi-tenant identifiers (`tenant_name` and `table_name`) from the first message in the batch.
2.  **ID Aggregation:** It maps all messages in the batch to extract their `id` values and uses `Enum.uniq()` to ensure the resulting list of IDs for the `IN` clause is clean.
3.  **Single Query Execution:** It calls `Hyperion.SQLRepo.batch_select_by_ids/3` with the aggregated IDs and the dynamic tenant/table names.
4.  **Cache Update:** Upon success (`{:ok, resolved_data}`), it pushes the fetched, complete records to the `Hyperion.CacheUpdater` to populate Redis.

#### B. `Hyperion.SQLRepo.batch_select_by_ids/3`

This module is responsible for secure, dynamic SQL generation:

```elixir
# ...
  def batch_select_by_ids(ids, tenant_name, table_name) do
    # 1. Combines tenant and table for the full source name (e.g., "client_a.users")
    full_table_name = "#{tenant_name}.#{table_name}" 

    # 2. Creates a temporary Ecto schema structure
    schema = %{
      __struct__: Ecto.Schema,
      source: full_table_name, # Critical for multi-tenancy by schema
      # ...
    }

    # 3. Builds the single SELECT IN query using the dynamic source and field access
    query = from r in schema,
            where: field(r, :id) in ^ids,
            select: map(r) # Returns data as maps, ideal for JSON/Redis
    # ...
  end
```

By setting the `source: full_table_name` dynamically, the Ecto adapter (`Ecto.Adapters.SQL.TDS` for SQL Server) generates a correctly qualified SQL query, fully adhering to the multi-tenant schema isolation requirement.


```mermaid
graph TD
    A["Kafka Stream"] --> B{"Kafka Consumer (Broadway)"}
  
    B --> C["Batcher: Agrupa IDs"]
    
    C --> D["SQL Repo: SELECT IN"]
    
    D --> E[("SQL Server")]
    E --> D
    
    D --> F["Cache Updater (GenServer)"]
    
    F --> G(("Redis Cache"))
    
    F --> H["ACK Mensagem"]
    
    style D fill:#003D5B,stroke:#001F3F,color:#fff
    style G fill:#B60000,stroke:#800000,color:#fff
    
    D --- NOTE["N+1 Query Reduction: 1 I/O por Batch"]
```