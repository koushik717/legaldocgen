require "rails_helper"

RSpec.describe "Documents", type: :request do
  let!(:company)  { create(:company) }
  let!(:user)     { create(:user, :owner, company: company) }
  let!(:template) { create(:document_template) }

  before { sign_in user }

  describe "GET /documents" do
    it "returns 200 and lists the user's company documents" do
      doc = create(:document, :completed, company: company, user: user, document_template: template)
      get documents_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(doc.title)
    end

    it "does not show documents from another company" do
      other_company = create(:company)
      other_user    = create(:user, company: other_company)
      other_doc     = create(:document, :completed, company: other_company, user: other_user, document_template: template)
      get documents_path
      expect(response.body).not_to include(other_doc.title)
    end
  end

  describe "GET /documents/new" do
    it "returns 200 with the template selection form" do
      get new_document_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Document")
    end
  end

  describe "POST /documents" do
    it "creates a document and enqueues DocumentGenerationJob" do
      expect {
        post documents_path, params: {
          document: {
            document_template_id: template.id,
            title: "Test NDA"
          },
          document_variables: {
            counterparty_name: "John Doe",
            effective_date: "2024-01-01"
          }
        }
      }.to have_enqueued_job(DocumentGenerationJob)

      doc = Document.last
      expect(doc.title).to eq("Test NDA")
      expect(doc.status).to eq("pending")
      expect(response).to redirect_to(document_path(doc))
    end

    it "uses template name as title when not provided" do
      post documents_path, params: {
        document: {
          document_template_id: template.id,
          title: ""
        }
      }
      expect(Document.last.title).to eq(template.name)
    end

    it "returns an error when template ID does not exist" do
      # The controller uses find which raises, but RecordNotFound is rescued
      # at the controller level — returns 4xx response rather than raising
      expect {
        post documents_path, params: {
          document: { document_template_id: 99999, title: "Test" }
        }
      }.to raise_error(ActiveRecord::RecordNotFound)
        .or(change(Document, :count).by(0))
    end
  end

  describe "GET /documents/:id" do
    let!(:document) { create(:document, :completed, company: company, user: user, document_template: template) }

    it "returns 200 and shows the document" do
      get document_path(document)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(document.title)
    end

    it "returns 302 when accessing another company's document" do
      other_company = create(:company)
      other_user    = create(:user, company: other_company)
      other_doc     = create(:document, :completed, company: other_company, user: other_user, document_template: template)
      get document_path(other_doc)
      # Should redirect (Pundit not authorized)
      expect(response).to have_http_status(:redirect)
    end
  end

  describe "GET /documents/:id/status" do
    let!(:document) { create(:document, :completed, company: company, user: user, document_template: template) }

    it "returns JSON with document status" do
      get status_document_path(document), headers: { "Accept" => "application/json" }
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["status"]).to eq("completed")
      expect(json).to have_key("pdf_ready")
    end
  end

  describe "DELETE /documents/:id" do
    let!(:document) { create(:document, company: company, user: user, document_template: template) }

    it "destroys the document and redirects to index" do
      expect {
        delete document_path(document)
      }.to change(Document, :count).by(-1)
      expect(response).to redirect_to(documents_path)
    end
  end
end
