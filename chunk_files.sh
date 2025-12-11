#!/bin/bash

# Define o nome do arquivo de saída
OUTPUT_FILE="contexto_total.txt"

# Arquivos/Padrões para IGNORAR (para evitar ler binários, logs, e pasta git)
# Você pode adicionar mais pastas ou extensões aqui (ex: *.log, node_modules)
IGNORE_PATTERNS="-not -path '*/.git/*' -not -path '*/node_modules/*' -not -name '*.png' -not -name '*.jpg' -not -name '*.gif' -not -name '*.svg'"

# 1. Limpa o arquivo de saída anterior e adiciona cabeçalho
echo "Gerando o arquivo de contexto TOTAL: $OUTPUT_FILE"
echo "--- Contexto TOTAL para IA Gerado em $(date) ---" > $OUTPUT_FILE
echo "" >> $OUTPUT_FILE

# 2. Mapeamento da Estrutura de Pastas e Arquivos (Árvore)
echo "### 1. ESTRUTURA COMPLETA DE ARQUIVOS E PASTAS ###" >> $OUTPUT_FILE
# O comando 'tree' é ideal, mas nem sempre está instalado. Se não funcionar, ele usará 'find'.
if command -v tree &> /dev/null; then
    tree -a -I '.git|node_modules|__pycache__' >> $OUTPUT_FILE
else
    # Alternativa mais robusta se 'tree' não estiver disponível
    find . -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g' >> $OUTPUT_FILE
fi
echo "" >> $OUTPUT_FILE
echo "----------------------------------------------------" >> $OUTPUT_FILE

# 3. Leitura de Conteúdo de TODOS os Arquivos
echo "### 2. CONTEÚDO DE TODOS OS ARQUIVOS (TEXTO/CÓDIGO) ###" >> $OUTPUT_FILE

# Usa find para listar todos os arquivos (-type f)
# O eval adiciona os padrões de ignorar (IGNORE_PATTERNS)
eval find . -type f $IGNORE_PATTERNS -print0 | while IFS= read -r -d $'\0' file; do
    # Verifica se o arquivo não é um diretório (evita duplicação de erro)
    if [ -f "$file" ]; then
        echo "" >> $OUTPUT_FILE
        echo "--- ARQUIVO: $file ---" >> $OUTPUT_FILE
        # Lê o conteúdo. O 'head -c 5000' limita o tamanho para não inchar o arquivo com binários acidentalmente
        head -c 5000 "$file" >> $OUTPUT_FILE
    fi
done

echo "" >> $OUTPUT_FILE
echo "----------------------------------------------------" >> $OUTPUT_FILE
echo "### ✅ Geração de Contexto TOTAL Concluída. Arquivo $OUTPUT_FILE pronto. ###" >> $OUTPUT_FILE

echo "Processo finalizado. Verifique o arquivo $OUTPUT_FILE."