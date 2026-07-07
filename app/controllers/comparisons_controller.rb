class ComparisonsController < ApplicationController
  def new
    @documents = Document.for_company(current_user.company)
                         .completed
                         .includes(:document_template)
                         .order(created_at: :desc)
  end

  def create
    doc_a = Document.find(params[:document_a_id])
    doc_b = Document.find(params[:document_b_id])

    # Authorization: both docs must belong to current user's company
    unless doc_a.company_id == current_user.company_id &&
           doc_b.company_id == current_user.company_id
      return redirect_to new_comparison_path, alert: "Invalid document selection."
    end

    unless doc_a.rendered_content.present? && doc_b.rendered_content.present?
      return redirect_to new_comparison_path, alert: "Both documents must be fully generated."
    end

    client = DiffServiceClient.new
    @diff_result = client.compare(
      doc_a: doc_a.rendered_content,
      doc_b: doc_b.rendered_content
    )
    @doc_a = doc_a
    @doc_b = doc_b

    render :show
  rescue DiffServiceClient::DiffServiceUnavailable => e
    redirect_to new_comparison_path,
                alert: "Diff service is currently unavailable. Please start the Go service. (#{e.message})"
  rescue DiffServiceClient::DiffServiceError => e
    redirect_to new_comparison_path, alert: "Diff failed: #{e.message}"
  end
end
