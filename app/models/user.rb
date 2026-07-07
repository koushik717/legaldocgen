class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  belongs_to :company, optional: true

  ROLES = %w[owner member].freeze

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :role, inclusion: { in: ROLES }

  def full_name
    "#{first_name} #{last_name}"
  end

  def owner?
    role == "owner"
  end
end
