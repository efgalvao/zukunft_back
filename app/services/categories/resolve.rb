module Categories
  # Resolve categorias especiais (`kind`) e categorias por nome para um usuário.
  # Nunca reaproveita categorias de outro usuário.
  class Resolve
    KINDS_BY_SYNONYM = {
      'proventos' => 'earning',
      'rendimentos' => 'earning',
      'dividendos' => 'earning',
      'juros sobre capital proprio' => 'earning',
      'salario' => 'salary',
      'cashback' => 'cashback'
    }.freeze

    def initialize(user_id:)
      @user_id = user_id
    end

    def self.call(user_id:, kind:)
      new(user_id: user_id).by_kind(kind)
    end

    def self.by_name(user_id:, name:)
      new(user_id: user_id).by_name(name)
    end

    def self.normalize(name)
      ActiveSupport::Inflector.transliterate(name.to_s).downcase.gsub(/\s+/, ' ').strip
    end

    def by_kind(kind)
      kind = kind.to_s
      raise ArgumentError, "Unknown kind: #{kind}" unless Category::KINDS.include?(kind)

      existing = CategoryRepository.find_by(user_id: user_id, kind: kind)
      return existing if existing

      legacy = categories.find { |category| category.kind.blank? && synonym_kind(category.name) == kind }
      return adopt(legacy, kind) if legacy

      create(name: Category::DEFAULT_NAMES.fetch(kind), kind: kind)
    end

    def by_name(name)
      normalized = self.class.normalize(name)
      return nil if normalized.blank?

      kind = KINDS_BY_SYNONYM[normalized]
      return by_kind(kind) if kind

      existing = categories.find { |category| self.class.normalize(category.name) == normalized }
      return existing if existing

      create(name: name.to_s.strip, kind: nil)
    end

    private

    attr_reader :user_id

    def categories
      @categories ||= CategoryRepository.all(user_id).to_a
    end

    def synonym_kind(name)
      KINDS_BY_SYNONYM[self.class.normalize(name)]
    end

    def adopt(category, kind)
      CategoryRepository.update!(category, kind: kind)
    end

    def create(name:, kind:)
      CategoryRepository.create!(user_id: user_id, name: name, kind: kind)
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      reload_categories.find do |category|
        kind.present? ? category.kind == kind : self.class.normalize(category.name) == self.class.normalize(name)
      end
    end

    def reload_categories
      @categories = CategoryRepository.all(user_id).to_a
    end
  end
end
