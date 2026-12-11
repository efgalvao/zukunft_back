# Imagem de producao da API (Rails 7.0 / Ruby 3.2.10).
#
# Base Debian (glibc) e nao Alpine (musl): o Gemfile.lock declara apenas a
# plataforma x86_64-linux, portanto as gems nativas vem pre-compiladas para
# glibc. Em Alpine o bundle install quebraria (ou exigiria force_ruby_platform).
#
# Chromium + node: o Grover (relatorio mensal em PDF) executa `node` a partir do
# diretorio da aplicacao e depende de um Chromium disponivel no sistema.
FROM ruby:3.2.10-slim-bookworm

ENV RAILS_ENV=production \
    NODE_ENV=production \
    BUNDLE_WITHOUT=development:test \
    RAILS_LOG_TO_STDOUT=true \
    PORT=3000 \
    PUPPETEER_SKIP_DOWNLOAD=true \
    PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium

# Dependencias de sistema. `nodejs`/`npm` do Debian 12 = Node 18, que e o
# minimo exigido pelo puppeteer 24 (engines: node >= 18).
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      chromium \
      curl \
      fonts-liberation \
      git \
      libpq-dev \
      nodejs \
      npm \
      postgresql-client \
      tzdata \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# 1) Gems (camada cacheavel)
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3

# 2) Dependencias JS de runtime (puppeteer sem baixar o proprio Chromium)
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# 3) Codigo da aplicacao
COPY . .

COPY entrypoint.sh /usr/bin/entrypoint.sh
RUN chmod +x /usr/bin/entrypoint.sh

EXPOSE 3000

ENTRYPOINT ["/usr/bin/entrypoint.sh"]
# Puma le a porta de ENV['PORT'] (config/puma.rb).
CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0"]
