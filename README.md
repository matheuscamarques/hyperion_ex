<img width="1024" height="1024" alt="Gemini_Generated_Image_2d5sbs2d5sbs2d5s" src="https://github.com/user-attachments/assets/12a64c4c-f557-43ac-a0d7-891ad531b033" />

## Project Hyperion: Stream Aggregation and Cache Resolution

**Hyperion** é um *data processing pipeline* construído em **Elixir/OTP** que visa otimizar o consumo de *event streams* (Kafka), realizar *lookups* eficientes no banco de dados e garantir a alta disponibilidade e frescor dos dados em um cache (Redis). Sua principal inovação é a **redução do problema N+1 Query** através do *batching* inteligente de consultas.

-----

### Funcionalidades Principais

  * **Processamento em Tempo Real:** Consumo e processamento de eventos via Kafka utilizando a biblioteca **Broadway**.
  * **Otimização de Banco de Dados (N+1 Reduction):** Agregação de IDs em *batches* para executar uma única consulta `SELECT IN (...)` por lote, reduzindo drasticamente as operações de I/O no SQL Server.
  * **Multi-tenancy Suportada:** O *lookup* no banco de dados é dinâmico, suportando isolamento de *schema* por *tenant*.
  * **Cache Resolution:** Atualização garantida do Redis Cache com os dados mais recentes após o *lookup* bem-sucedido no banco de dados.
  * **Arquitetura OTP:** Robustez e tolerância a falhas inerentes ao Elixir/OTP.

-----

### Configuração e Instalação

#### Pré-requisitos

Certifique-se de ter os seguintes serviços e ferramentas instalados e rodando:

1.  **Elixir** (versão 1.14+) e **Erlang/OTP** (versão 25+).
2.  **PostgreSQL** ou **SQL Server** (adaptador `Ecto.Adapters.SQL.TDS` é usado no exemplo, mas pode ser adaptado).
3.  **Kafka** (ou um *broker* compatível).
4.  **Redis Server**.

#### Passos para Iniciar o Projeto

1.  **Clonar o Repositório:**

    ```bash
    git clone https://docs.github.com/pt/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github
    cd project_hyperion
    ```

2.  **Instalar Dependências:**

    ```bash
    mix deps.get
    ```

3.  **Configurar o Banco de Dados e Serviços:**
    Edite o arquivo `config/config.exs` e `config/runtime.exs` (se aplicável) para definir as credenciais de acesso ao:

      * **PostgreSQL/SQL Server:** Configurações do `Hyperion.Repo`.
      * **Kafka:** Endereços do *broker* e nome do *topic* de consumo.
      * **Redis:** Endereço e porta.

    Exemplo de `config/config.exs`:

    ```elixir
    # Configuração Ecto
    config :hyperion, Hyperion.Repo,
      url: "ecto://user:pass@localhost/hyperion_db",
      pool_size: 10

    # Configuração Kafka/Broadway
    config :hyperion, Hyperion.KafkaConsumer,
      kafka_hosts: ["localhost:9092"],
      topic: "eventos_do_sistema"

    # Configuração Redis
    config :hyperion, Hyperion.CacheUpdater,
      redis_url: "redis://localhost:6379"
    ```

4.  **Compilar e Iniciar a Aplicação:**

    ```bash
    mix phx.server
    # ou para iniciar em produção
    mix release
    _build/prod/rel/hyperion/bin/hyperion start
    ```

O `Hyperion.KafkaConsumer` deve iniciar automaticamente, conectar-se ao Kafka e começar a processar os *batches* de mensagens.

-----

### Como Testar

O projeto utiliza o **ExUnit** para testes unitários e de integração.

#### 1\. Testes de Unidade

Focam em módulos isolados, como a lógica de *batching* e a construção dinâmica de *queries* no `Hyperion.SQLRepo`.

```bash
# Executa todos os testes
mix test

# Executa testes de um arquivo específico
mix test test/hyperion/sql_repo_test.exs
```

#### 2\. Testes de Carga e Otimização

Para validar a otimização N+1, você pode simular o envio de mensagens:

1.  **Simule o envio de 1000 mensagens:** Publique 1000 eventos no *topic* do Kafka configurado, cada um contendo um ID único.
2.  **Observe o Log:** Monitore os logs do `Hyperion.KafkaConsumer`. O log deve mostrar que, em vez de 1000 consultas individuais, apenas **2** (se o *batch\_size* for 500) ou **3** consultas `SELECT IN (...)` foram executadas no banco de dados.

> **Dica:** Utilize ferramentas como `Observer` do Erlang ou o monitor de *queries* do seu banco de dados para confirmar a redução do número de transações de leitura.

-----

### Estrutura do Código

| Pasta/Arquivo | Descrição |
| :--- | :--- |
| `lib/hyperion.ex` | O principal módulo OTP Application que supervisiona os processos. |
| `lib/hyperion/kafka_consumer.ex` | O *pipeline* **Broadway** que consome eventos. Contém a lógica de agregação `handle_batch/3`. |
| `lib/hyperion/sql_repo.ex` | Módulo Ecto que lida com a conexão ao banco. Implementa `batch_select_by_ids/3` para a otimização N+1. |
| `lib/hyperion/cache_updater.ex` | Processo GenServer responsável por interagir com o Redis, garantindo a atualização do cache. |
| `test/` | Arquivos de teste do ExUnit. |
| `config/config.exs` | Configurações estáticas do ambiente. |

Você gostaria de adicionar alguma seção específica ao README, como um guia de contribuição ou licença?# hyperion_ex
