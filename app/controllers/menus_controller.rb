class MenusController < ApplicationController
  def index
    @menu = RehabMenu.new(intensity: "light")
    load_menus
  end

  def create
    @menu = current_user.rehab_menus.new(menu_params)
    if save_menu
      redirect_to menus_path, notice: "メニューを追加しました", status: :see_other
    else
      load_menus
      render :index, status: :unprocessable_content
    end
  end

  def destroy
    current_user.rehab_menus.where(id: params[:id]).destroy_all
    redirect_to menus_path, notice: "メニューを削除しました", status: :see_other
  end

  private

  def load_menus
    @menus = RehabMenu.where(user: current_user).order(:id)
  end

  def save_menu
    @menu.save
  rescue ActiveRecord::RecordNotUnique
    @menu.errors.add(:name, :taken)
    false
  end

  def menu_params
    params.expect(rehab_menu: %i[name description intensity duration])
  end
end
