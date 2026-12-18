module Transactions
  class BuildParcels
    TRANSACTION_TYPES = {
      0 => 'Transaction::Income',
      1 => 'Transaction::Expense',
      2 => 'Transaction::Transference',
      3 => 'Transaction::Investment',
      4 => 'Transaction::InvoicePayment',
      5 => 'Transaction::Redeem'
    }.freeze

    def initialize(params)
      @params = params
      parsed_parcels = params[:parcels].to_i
      @parcels = parsed_parcels <= 0 ? 1 : parsed_parcels
      @amount_per_parcel = calculate_amount_per_parcel
      @base_date = (params[:date].presence || Date.current).to_date
      @title = params.fetch(:title)
      @group = params.fetch(:group)
      @type = resolve_transaction_type(params.fetch(:type))
      @recurrence = params.fetch(:recurrence)
      @kind = params.fetch(:kind)

      @account_id = params[:account_id] || resolve_account_id(params[:account])
      @category_id = params[:category_id] || resolve_category_id(params[:category])
    end

    def self.call(params)
      new(params).call
    end

    def call
      return [] if @parcels <= 0

      Array.new(@parcels) { |i| build_transaction(i + 1) }
    end

    private

    attr_reader :params

    def calculate_amount_per_parcel
      return BigDecimal('0') if @parcels <= 0

      BigDecimal(params[:amount].to_s) / @parcels
    end

    def build_transaction(parcel)
      {
        title: title_with_parcel(parcel),
        category_id: @category_id,
        account_id: @account_id,
        type: @type,
        amount: @amount_per_parcel,
        date: (@base_date + (parcel - 1).months).strftime('%Y-%m-%d'),
        group: @group,
        recurrence: @recurrence,
        kind: @kind
      }
    end

    def title_with_parcel(parcel)
      return @title if @parcels == 1

      "#{@title} - #{I18n.t('parcel')} #{parcel}/#{@parcels}"
    end

    def resolve_account_id(account_name)
      return nil if account_name.blank?

      downcased = account_name.to_s.downcase.strip
      AccountRepository.find_by('LOWER(name) = ?', downcased)&.id
    end

    def resolve_user_id
      return params[:user_id] if params[:user_id].present?
      return nil if @account_id.blank?

      AccountRepository.find_by(id: @account_id)&.user_id
    end

    def resolve_category_id(category_name)
      return nil if category_name.blank?

      user_id = resolve_user_id
      return nil if user_id.blank?

      Categories::Resolve.by_name(user_id: user_id, name: category_name)&.id
    end

    def resolve_transaction_type(type)
      return type if type.to_s.start_with?('Transaction::')

      TRANSACTION_TYPES.fetch(type.to_i, Transaction)
    end
  end
end
