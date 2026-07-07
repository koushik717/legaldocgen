require "rails_helper"

RSpec.describe Document, type: :model do
  subject(:document) { build(:document) }

  describe "associations" do
    it { is_expected.to belong_to(:company) }
    it { is_expected.to belong_to(:document_template) }
    it { is_expected.to belong_to(:user) }
    it { is_expected.to have_many(:signing_requests).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Document::STATUSES) }
  end

  describe "status predicates" do
    %w[pending generating completed failed].each do |status|
      it "#{status}? returns true when status is #{status}" do
        document.status = status
        expect(document.public_send("#{status}?")).to be true
      end
    end
  end

  describe "#mark_generating!" do
    it "transitions status to generating" do
      document.save!
      document.mark_generating!
      expect(document.reload.status).to eq("generating")
    end
  end

  describe "#mark_completed!" do
    it "sets status to completed and stores rendered content" do
      document.save!
      document.mark_generating!
      document.mark_completed!(content: "Final text", pdf_path: "/tmp/doc.pdf")
      document.reload
      expect(document.status).to eq("completed")
      expect(document.rendered_content).to eq("Final text")
      expect(document.pdf_path).to eq("/tmp/doc.pdf")
      expect(document.generation_error).to be_nil
    end
  end

  describe "#mark_failed!" do
    it "sets status to failed and stores the error" do
      document.save!
      document.mark_failed!("Something went wrong")
      expect(document.reload.status).to eq("failed")
      expect(document.generation_error).to eq("Something went wrong")
    end
  end

  describe "#pdf_filename" do
    it "generates a parameterized filename with version" do
      document.title = "Acme Corp NDA"
      document.version = 2
      expect(document.pdf_filename).to eq("acme-corp-nda-v2.pdf")
    end
  end

  describe "scopes" do
    let!(:company) { create(:company) }
    let!(:user) { create(:user, company: company) }
    let!(:template) { create(:document_template) }

    let!(:doc_completed) { create(:document, :completed, company: company, user: user, document_template: template) }
    let!(:doc_pending)   { create(:document, company: company, user: user, document_template: template) }

    describe ".completed" do
      it "returns only completed documents" do
        expect(Document.completed).to include(doc_completed)
        expect(Document.completed).not_to include(doc_pending)
      end
    end

    describe ".for_company" do
      let!(:other_company) { create(:company) }
      let!(:other_user) { create(:user, company: other_company) }
      let!(:other_doc) { create(:document, company: other_company, user: other_user, document_template: template) }

      it "returns only documents for the specified company" do
        expect(Document.for_company(company)).to include(doc_completed, doc_pending)
        expect(Document.for_company(company)).not_to include(other_doc)
      end
    end
  end
end
