require "prawn"
require "prawn/table"

class PdfRenderJob < ApplicationJob
  queue_as :pdfs

  # Renders the document's text content as a PDF using Prawn.
  # Prawn is pure Ruby — no wkhtmltopdf system dependency required.
  def perform(document_id)
    document = Document.find(document_id)
    return unless document.rendered_content.present?

    pdf_dir = Rails.root.join("storage", "pdfs", document.company_id.to_s)
    FileUtils.mkdir_p(pdf_dir)
    pdf_path = pdf_dir.join(document.pdf_filename)

    PdfGeneratorService.new(document).render_to(pdf_path)
    document.update!(pdf_path: pdf_path.to_s)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "[PdfRenderJob] Document #{document_id} not found: #{e.message}"
  rescue => e
    Rails.logger.error "[PdfRenderJob] PDF generation failed for document #{document_id}: #{e.message}"
    raise
  end
end
