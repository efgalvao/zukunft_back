class CategoriesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_category, only: %i[show update destroy]

  def index
    categories = CategoryRepository.all(current_user.id)
    render json: CategorySerializer.new(categories).serializable_hash[:data], status: :ok
  end

  def show
    render json: CategorySerializer.new(@category).serializable_hash[:data], status: :ok
  end

  def create
    category = CategoryRepository.create!(category_params)
    render json: CategorySerializer.new(category).serializable_hash[:data], status: :created
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: "Name can't be blank" }, status: :unprocessable_entity
  end

  def update
    updated = CategoryRepository.update!(@category, category_params)
    render json: CategorySerializer.new(updated).serializable_hash[:data], status: :ok
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: "Name can't be blank" }, status: :unprocessable_entity
  end

  def destroy
    CategoryRepository.destroy(@category.id)
    head :no_content
  end

  private

  def set_category
    @category = Category.where(user_id: current_user.id).find_by(id: params[:id])
    render json: { error: 'Not Found' }, status: :not_found unless @category
  end

  def category_params
    params.require(:category).permit(:name).merge(user_id: current_user.id)
  end
end
