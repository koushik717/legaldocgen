class SigningRequest < ApplicationRecord
  belongs_to :document

  STATUSES = %w[pending signed declined].freeze

  before_create :generate_token

  validates :signer_name, presence: true
  validates :signer_email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :status, inclusion: { in: STATUSES }
  validates :signer_email, uniqueness: { scope: :document_id }

  scope :pending, -> { where(status: "pending") }
  scope :signed, -> { where(status: "signed") }

  def sign!
    update!(status: "signed", signed_at: Time.current)
  end

  def decline!
    update!(status: "declined")
  end

  def pending?  = status == "pending"
  def signed?   = status == "signed"
  def declined? = status == "declined"

  private

  def generate_token
    self.token = SecureRandom.urlsafe_base64(32)
  end
end
