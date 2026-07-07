require "rails_helper"

RSpec.describe Company, type: :model do
  subject(:company) { build(:company) }

  describe "associations" do
    it { is_expected.to have_many(:users).dependent(:destroy) }
    it { is_expected.to have_many(:documents).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:state_of_incorporation) }
    it { is_expected.to validate_presence_of(:founder_names) }
    it { is_expected.to validate_numericality_of(:authorized_shares).is_greater_than(0).only_integer }
    it { is_expected.to validate_numericality_of(:par_value_per_share).is_greater_than(0) }

    it "validates uniqueness of name (case insensitive)" do
      create(:company, name: "Acme Corp")
      duplicate = build(:company, name: "acme corp")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include("has already been taken")
    end
  end

  describe "#founder_names_sentence" do
    it "joins founder names with commas" do
      company = build(:company, founder_names: ["Alice", "Bob", "Carol"])
      expect(company.founder_names_sentence).to eq("Alice, Bob, Carol")
    end

    it "handles a single founder" do
      company = build(:company, founder_names: ["Alice"])
      expect(company.founder_names_sentence).to eq("Alice")
    end
  end

  describe "#incorporation_date" do
    it "returns nil before saving" do
      expect(company.incorporation_date).to be_nil
    end

    it "returns formatted date after saving" do
      company.save!
      expect(company.incorporation_date).to match(/\A\w+ \d+, \d{4}\z/)
    end
  end
end
