module Reports
  # Gera o PDF do relatório mensal a partir do template `home/month_report`
  # (renderizado com o layout de impressão `pdf`) usando `Grover`.
  class MonthReportPdf
    DEFAULT_OPTIONS = {
      format: 'A4',
      margin: { top: '10mm', bottom: '10mm' }
    }.freeze

    def initialize(user, date = Time.zone.today)
      @user = user
      @date = date.to_date
    end

    def self.call(user, date = Time.zone.today)
      new(user, date).call
    end

    def call
      report_data = Reports::MonthlyReport.call(user, date)

      {
        data: render_pdf(report_data),
        filename: "Resumo_#{report_data[:metadata][:filename]}.pdf"
      }
    end

    private

    attr_reader :user, :date

    def render_pdf(report_data)
      Grover.new(render_html(report_data), **DEFAULT_OPTIONS).to_pdf
    end

    # A aplicação é API-only, portanto não existe controller renderizando as
    # views do relatório: o contexto de renderização é montado manualmente e
    # recebe o `ApplicationHelper` (usado por `format_currency`).
    def render_html(report_data)
      view_context = ActionView::Base.with_empty_template_cache.with_view_paths(
        [Rails.root.join('app/views')], { report_data: report_data }
      )
      view_context.extend(ApplicationHelper)
      view_context.render(template: 'home/month_report', layout: 'layouts/pdf')
    end
  end
end
