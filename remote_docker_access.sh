docker exec -it hyperion_app iex --sname debug --cookie hyperion_secret --remsh hyperion@hyperion_host


docker exec -it hyperion_mssql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "Hyperion@123" -C -i /tmp/init.sql


docker exec hyperion_kafka kafka-topics --bootstrap-server localhost:9092 --create --topic hyperion_output_eventos --partitions 1 --replication-factor 1