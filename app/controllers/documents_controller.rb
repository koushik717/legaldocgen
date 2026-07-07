class DocumentsController < ApplicationController
  before_action :set_document, only: [:show, :destroy, :download_pdf, :status]

  def index
    @documents = Document.for_company(current_user.company)
                         .includes(:document_template)
                         .order(created_at: :desc)
    authorize @documents
  rescue Pundit::NotAuthorizedError
    @documents = Document.none
  end

  def show
    authorize @document
  end

  def new
    @document = Document.new
    @templates = DocumentTemplate.active.order(:document_type, :name)
    authorize @document
  end

  def create
    @template = DocumentTemplate.find(params[:document][:document_template_id])
    @document = Document.new(
      company:           current_user.company,
      document_template: @template,
      user:              current_user,
      title:             params[:document][:title].presence || @template.name,
      variables:         document_variables_param
    )
    authorize @document

    if @document.save
      DocumentGenerationJob.perform_later(@document.id)
      redirect_to @document, notice: "Document queued for generation. This usually takes a few seconds."
    else
      @templates = DocumentTemplate.active.order(:document_type, :name)
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @document
    @document.destroy
    redirect_to documents_path, notice: "Document deleted."
  end

  def download_pdf
    authorize @document, :show?
    if @document.pdf_path.present? && File.exist?(@document.pdf_path)
      send_file @document.pdf_path,
                filename: @document.pdf_filename,
                type: "application/pdf",
                disposition: "inline"
    else
      redirect_to @document, alert: "PDF not yet available. Please try again shortly."
    end
  end

  def status
    authorize @document, :show?
    render json: {
      status:    @document.status,
      pdf_ready: @document.pdf_path.present? && File.exist?(@document.pdf_path.to_s)
    }
  end

  private

  def set_document
    @document = Document.find(params[:id])
  end

  # Build the variables hash from the submitted form fields
  def document_variables_param
    params[:document_variables]&.to_unsafe_h || {}
  end
end
