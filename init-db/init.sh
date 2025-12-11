#!/bin/bash

# Configurações
DB_USER="SA"
DB_PASSWORD="hyperion"
DB_NAME="hyperion"
SQL_SCRIPT="/usr/src/app/init-db/init.sql"

echo "Aguardando SQL Server ficar online..."

# Loop para aguardar que o MSSQL aceite conexões
# O teste de conexão usa uma query simples (SELECT 1)
/opt/mssql-tools/bin/sqlcmd -S localhost -U $DB_USER -P $DB_PASSWORD -Q "SELECT 1"
while [ $? -ne 0 ]
do
  sleep 1
  /opt/mssql-tools/bin/sqlcmd -S localhost -U $DB_USER -P $DB_PASSWORD -Q "SELECT 1"
done

echo "SQL Server está online. Executando script de inicialização do DB..."

# Executa o script SQL para criar o DB e a tabela 'receita'
/opt/mssql-tools/bin/sqlcmd -S localhost -U $DB_USER -P $DB_PASSWORD -i $SQL_SCRIPT

echo "Banco de dados e tabelas inicializados com sucesso."

# O script 'init.sh' deve terminar aqui. O 'docker-compose.yml' cuidará de manter o SQL Server rodando.