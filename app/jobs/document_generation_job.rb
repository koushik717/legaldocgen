class DocumentGenerationJob < ApplicationJob
  queue_as :documents

  # Renders the ERB template and kicks off PDF rendering.
  # Deliberately separates rendering (fast, in-memory) from PDF export (slower).
  def perform(document_id)
    document = Document.find(document_id)
    return if document.completed? # idempotent guard

    document.mark_generating!

    template = document.document_template
    rendered = template.render(document.variables.merge(
      "company_name" => document.company.name,
      "state"        => document.company.state_of_incorporation,
      "authorized_shares" => document.company.authorized_shares.to_s,
      "par_value"    => document.company.par_value_per_share.to_s,
      "founder_names" => document.company.founder_names_sentence,
      "generated_at" => Time.current.strftime("%B %d, %Y")
    ))

    document.mark_completed!(content: rendered)

    # Enqueue PDF generation as a follow-on job
    PdfRenderJob.perform_later(document.id)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "[DocumentGenerationJob] Document #{document_id} not found: #{e.message}"
  rescue => e
    document&.mark_failed!(e)
    Rails.logger.error "[DocumentGenerationJob] Failed for document #{document_id}: #{e.message}"
    raise # re-raise so Sidekiq can retry
  end
end
