# Adiciona a classificação especial (`kind`) às categorias. Categorias comuns
# permanecem com `kind` nulo; cada usuário pode ter no máximo uma categoria por
# kind (earning/salary/cashback).
class AddKindToCategories < ActiveRecord::Migration[7.0]
  KIND_BY_NORMALIZED_NAME = {
    'proventos' => 'earning',
    'rendimentos' => 'earning',
    'dividendos' => 'earning',
    'juros sobre capital proprio' => 'earning',
    'salario' => 'salary',
    'cashback' => 'cashback'
  }.freeze

  def up
    add_column :categories, :kind, :string unless column_exists?(:categories, :kind)

    unless index_exists?(:categories, %i[user_id kind], name: 'index_categories_on_user_id_and_kind')
      add_index :categories, %i[user_id kind], unique: true, where: 'kind IS NOT NULL',
                                               name: 'index_categories_on_user_id_and_kind'
    end

    backfill_kinds
  end

  def down
    if index_exists?(:categories, %i[user_id kind], name: 'index_categories_on_user_id_and_kind')
      remove_index :categories, name: 'index_categories_on_user_id_and_kind'
    end

    remove_column :categories, :kind if column_exists?(:categories, :kind)
  end

  private

  def backfill_kinds
    assigned = Hash.new { |hash, user_id| hash[user_id] = [] }
    connection.select_rows('SELECT user_id, kind FROM categories WHERE kind IS NOT NULL')
              .each { |user_id, kind| assigned[user_id] << kind }

    connection.select_rows('SELECT id, user_id, name FROM categories WHERE kind IS NULL ORDER BY id')
              .each do |id, user_id, name|
      kind = KIND_BY_NORMALIZED_NAME[normalize(name)]
      next if kind.nil? || assigned[user_id].include?(kind)

      connection.execute("UPDATE categories SET kind = #{connection.quote(kind)} WHERE id = #{connection.quote(id)}")
      assigned[user_id] << kind
    end
  end

  def normalize(name)
    ActiveSupport::Inflector.transliterate(name.to_s).downcase.gsub(/\s+/, ' ').strip
  end
end
