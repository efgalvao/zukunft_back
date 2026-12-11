# Opções globais do Grover (geração do PDF do relatório mensal).
#
# Em produção o Chromium vem da imagem Docker (PUPPETEER_EXECUTABLE_PATH);
# em desenvolvimento usamos o Chromium baixado pelo próprio puppeteer, por isso
# `executable_path` fica nil fora do container.
#
# As opções passadas em Grover.new(html, **opcoes) sobrescrevem estas
# (ver Grover::OptionsBuilder#initialize), portanto o `format`/`margin` usados
# em Reports::MonthReportPdf continuam valendo.
#
# `--no-sandbox`/`--disable-dev-shm-usage` são necessários para rodar como root
# dentro de container (sem eles o Chromium morre com "No usable sandbox!" ou
# por /dev/shm pequeno).
Grover.configure do |config|
  config.options = {
    executable_path: ENV['PUPPETEER_EXECUTABLE_PATH'].presence,
    launch_args: %w[
      --no-sandbox
      --disable-setuid-sandbox
      --disable-dev-shm-usage
      --disable-gpu
    ],
    timeout: 30_000
  }.compact
end
