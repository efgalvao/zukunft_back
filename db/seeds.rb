# frozen_string_literal: true

# Seed de desenvolvimento do Zukunft.
#
# Apaga os dados do ambiente atual e recria um usuário demo com 6 meses de
# histórico financeiro completo (contas, categorias, transações, transferências,
# cartão/fatura, investimentos, proventos, financiamento e relatórios).
#
# Uso: bin/rails db:seed
#
# A implementação fica em db/seeds/demo.rb para manter este arquivo enxuto.
require_relative 'seeds/demo'

DemoSeed.new.run
