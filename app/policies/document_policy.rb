class DocumentPolicy < ApplicationPolicy
  # index? is called with a Relation — just check the user has a company
  def index?   = user.company_id.present?
  def show?    = record.company_id == user.company_id
  def create?  = user.company_id.present?
  def new?     = create?
  def destroy? = show? && user.owner?
end
