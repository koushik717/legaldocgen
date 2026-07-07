class Company < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :documents, dependent: :destroy

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :state_of_incorporation, presence: true
  validates :authorized_shares, numericality: { only_integer: true, greater_than: 0 }
  validates :par_value_per_share, numericality: { greater_than: 0 }

  # founder_names stored as PostgreSQL array
  validates :founder_names, presence: true

  def founder_names_sentence
    Array(founder_names).join(", ")
  end

  def incorporation_date
    created_at&.strftime("%B %d, %Y")
  end
end
