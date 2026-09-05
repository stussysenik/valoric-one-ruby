class UsersController < ApplicationController
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      @user.api_keys.create!(name: 'default')
      session[:user_id] = @user.id
      redirect_to dashboard_path, notice: 'Welcome! Your API key has been created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end
end
