class CompaniesController < ApplicationController
  before_action :set_company

  def show
    authorize @company
  end

  def edit
    authorize @company
  end

  def update
    authorize @company
    if @company.update(company_params)
      redirect_to @company, notice: "Company updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_company
    @company = Company.find(params[:id])
  end

  def company_params
    params.require(:company).permit(
      :name, :state_of_incorporation, :ein, :registered_agent,
      :registered_agent_address, :principal_office_address, :description,
      :authorized_shares, :par_value_per_share,
      founder_names: []
    )
  end
end
