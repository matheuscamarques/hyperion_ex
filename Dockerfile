# ==============================================================================
# ARGUMENTOS GLOBAIS
# ==============================================================================
ARG ELIXIR_VERSION=1.19.4
ARG OTP_VERSION=28
ARG ALPINE_VERSION=3.19

# ==============================================================================
# STAGE 1: Base (Dependências do SO e Ferramentas)
# ==============================================================================
FROM elixir:${ELIXIR_VERSION}-otp-${OTP_VERSION}-alpine AS base

# Dependências do SO
# Nota: 'cmake' é vital para compilar deps do Kafka (crc32cer)
# 'inotify-tools' é vital para o LiveReload
RUN apk add --no-cache \
    build-base \
    git \
    unixodbc-dev \
    inotify-tools \
    ncurses-libs \
    cmake

WORKDIR /app

# Instala Hex e Rebar
RUN mix local.hex --force && \
    mix local.rebar --force

# ==============================================================================
# STAGE 2: Development (Rodar localmente)
# ==============================================================================
FROM base AS dev

ENV MIX_ENV=dev

# 1. Copia e baixa dependências (Cache Layer)
COPY mix.exs mix.lock ./
RUN mix deps.get

# 2. Copia o código fonte
COPY . .

# Expõe as portas: 4000 (Web) e 4369 (EPMD/Cluster)
EXPOSE 4000 4369

# Comando padrão (Geralmente sobrescrito pelo docker-compose, mas seguro ter aqui)
# Atualizado para usar --sname para consistência
CMD ["elixir", "--sname", "hyperion", "--cookie", "hyperion_secret", "-S", "mix", "run", "--no-halt"]