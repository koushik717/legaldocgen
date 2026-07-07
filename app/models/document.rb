class Document < ApplicationRecord
  belongs_to :company
  belongs_to :document_template
  belongs_to :user
  has_many :signing_requests, dependent: :destroy

  STATUSES = %w[pending generating completed failed].freeze

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }

  scope :for_company, ->(company) { where(company: company) }
  scope :completed, -> { where(status: "completed") }
  scope :pending, -> { where(status: "pending") }

  def pending?   = status == "pending"
  def generating? = status == "generating"
  def completed? = status == "completed"
  def failed?    = status == "failed"

  def mark_generating!
    update!(status: "generating")
  end

  def mark_completed!(content:, pdf_path: nil)
    update!(
      status: "completed",
      rendered_content: content,
      pdf_path: pdf_path,
      generation_error: nil
    )
  end

  def mark_failed!(error)
    update!(status: "failed", generation_error: error.to_s)
  end

  def pdf_filename
    "#{title.parameterize}-v#{version}.pdf"
  end

  def document_type
    document_template.document_type
  end
end
