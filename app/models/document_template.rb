class DocumentTemplate < ApplicationRecord
  has_many :documents, dependent: :restrict_with_error

  DOCUMENT_TYPES = %w[incorporation nda stock_option_grant].freeze

  validates :name, presence: true
  validates :document_type, presence: true, inclusion: { in: DOCUMENT_TYPES }
  validates :body_template, presence: true
  validates :version, numericality: { only_integer: true, greater_than: 0 }
  validates :version, uniqueness: { scope: :document_type }

  scope :active, -> { where(active: true) }
  scope :for_type, ->(type) { where(document_type: type) }
  scope :latest, -> { order(version: :desc) }

  # Returns the latest active template for a given document type.
  def self.current(document_type)
    active.for_type(document_type).latest.first
  end

  # Extract variable names from the ERB template ({{variable}} syntax).
  def variable_names
    body_template.scan(/\{\{(\w+)\}\}/).flatten.uniq
  end

  # Render the ERB template with the provided variables hash.
  # Variables use {{name}} placeholder syntax which we convert to ERB.
  def render(variables = {})
    erb_source = body_template.gsub(/\{\{(\w+)\}\}/) { "<%= variables['#{$1}'] %>" }
    ERB.new(erb_source).result(binding)
  rescue => e
    raise "Template rendering failed: #{e.message}"
  end

  def document_type_label
    document_type.humanize.titleize
  end
end
