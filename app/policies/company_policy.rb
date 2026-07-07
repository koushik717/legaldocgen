class CompanyPolicy < ApplicationPolicy
  # Users can only access their own company's data
  def show?   = same_company?
  def update? = same_company? && user.owner?
  def edit?   = update?

  private

  def same_company?
    user.company_id == record.id
  end
end
