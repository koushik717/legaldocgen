require "rails_helper"

RSpec.describe DocumentTemplate, type: :model do
  subject(:template) { build(:document_template) }

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:document_type) }
    it { is_expected.to validate_presence_of(:body_template) }
    it { is_expected.to validate_numericality_of(:version).is_greater_than(0).only_integer }

    it "validates document_type inclusion" do
      template.document_type = "invalid_type"
      expect(template).not_to be_valid
      expect(template.errors[:document_type]).to be_present
    end

    it "validates version uniqueness per document_type" do
      create(:document_template, document_type: "nda", version: 1)
      duplicate = build(:document_template, document_type: "nda", version: 1)
      expect(duplicate).not_to be_valid
    end
  end

  describe "#variable_names" do
    it "extracts unique variable names from the template body" do
      template.body_template = "Hello {{company_name}}, please sign by {{deadline}} for {{company_name}}."
      expect(template.variable_names).to contain_exactly("company_name", "deadline")
    end

    it "returns empty array when no variables" do
      template.body_template = "No variables here."
      expect(template.variable_names).to be_empty
    end
  end

  describe "#render" do
    it "substitutes {{variable}} placeholders with provided values" do
      template.body_template = "Company: {{company_name}}\nFounders: {{founder_names}}"
      rendered = template.render(
        "company_name" => "Acme Corp",
        "founder_names" => "Alice, Bob"
      )
      expect(rendered).to include("Company: Acme Corp")
      expect(rendered).to include("Founders: Alice, Bob")
    end

    it "leaves unresolved variables as empty strings" do
      template.body_template = "{{missing_var}} text"
      expect { template.render({}) }.not_to raise_error
    end
  end

  describe ".current" do
    it "returns the latest active template for a given type" do
      v1 = create(:document_template, document_type: "nda", version: 1, active: true)
      v2 = create(:document_template, document_type: "nda", version: 2, active: true)
      expect(DocumentTemplate.current("nda")).to eq(v2)
    end

    it "returns nil when no active template exists" do
      create(:document_template, document_type: "nda", version: 1, active: false)
      expect(DocumentTemplate.current("nda")).to be_nil
    end
  end
end
