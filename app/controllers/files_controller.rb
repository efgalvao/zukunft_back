# frozen_string_literal: true

class FilesController < ApplicationController
  require 'csv'

  ORIGINS = %w[nu_invoice nu_statement bb_statement ml_statement transference].freeze
  ACCOUNT_OPTIONAL_ORIGINS = %w[transference].freeze

  before_action :authenticate_user!
  before_action :validate_file
  before_action :validate_origin
  before_action :validate_account

  def upload
    return if performed?

    processed = ::Files::ProcessFile.call(process_params, current_user.id)

    render json: upload_summary(processed), status: :created
  rescue ::Files::ProcessFile::UnknownFileTypeError
    render json: { error: I18n.t('files.upload.invalid_origin') }, status: :unprocessable_entity
  rescue CSV::MalformedCSVError
    render json: { error: I18n.t('files.upload.malformed') }, status: :unprocessable_entity
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    render json: { error: I18n.t('files.upload.failure') }, status: :unprocessable_entity
  end

  private

  def upload_params
    @upload_params ||= params.permit(upload: %i[file origin account_id])
                             .fetch(:upload, ActionController::Parameters.new)
  end

  def validate_file
    return if upload_params[:file].present?

    render json: { error: I18n.t('files.upload.file_required') }, status: :unprocessable_entity
  end

  def validate_origin
    return if performed?
    return render_origin_required if origin.blank?
    return if ORIGINS.include?(origin)

    render json: { error: I18n.t('files.upload.invalid_origin') }, status: :unprocessable_entity
  end

  def validate_account
    return if performed?
    return render_account_required if upload_params[:account_id].blank? && account_required?
    return if upload_params[:account_id].blank?

    @account = ::AccountRepository.find_by(id: upload_params[:account_id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found unless @account
  end

  def origin
    @origin ||= upload_params[:origin].to_s
  end

  def account_required?
    !ACCOUNT_OPTIONAL_ORIGINS.include?(origin)
  end

  def render_origin_required
    render json: { error: I18n.t('files.upload.origin_required') }, status: :unprocessable_entity
  end

  def render_account_required
    render json: { error: I18n.t('files.upload.account_required') }, status: :unprocessable_entity
  end

  def process_params
    { file: upload_params[:file], origin: origin, account_id: @account&.id }
  end

  def upload_summary(processed)
    {
      status: 'success',
      message: I18n.t('files.upload.success'),
      upload: {
        origin: origin,
        account_id: @account&.id,
        processed_count: Array(processed).size
      }
    }
  end
end
