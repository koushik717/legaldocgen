require "rails_helper"

# System test: Full "create company → generate incorporation docs → download PDF" flow
# Uses rack_test driver (no Chromedriver required in CI).
# For browser-based testing locally, switch: driven_by :selenium, using: :chrome
RSpec.describe "Document Generation Flow", type: :system do
  before do
    driven_by :rack_test
  end

  let!(:company)  { create(:company, name: "TestFlow Corp") }
  let!(:user)     { create(:user, :owner, company: company, email: "flow@test.com", password: "password123") }
  let!(:template) { create(:document_template, :incorporation) }

  scenario "user signs in, generates an incorporation document, and sees it completed" do
    # 1. Sign in
    visit new_user_session_path
    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"

    expect(page).to have_current_path(documents_path)

    # 2. Navigate to new document form
    click_link "New Document"
    expect(page).to have_content("New Document")

    # 3. Select the incorporation template and submit
    select "#{template.name} (v#{template.version})", from: "document_document_template_id"
    fill_in "document_title", with: "TestFlow Corp Incorporation Certificate"
    click_button "Generate Document"

    # 4. We are redirected to the document show page
    expect(page).to have_content("TestFlow Corp Incorporation Certificate")
    # Status badge shows humanized status — 'Pending', 'Generating', or 'Completed'
    expect(page).to have_content("Pending")
      .or have_content("Generating")
      .or have_content("Completed")

    # 5. Simulate job completion (perform_now synchronously for system test)
    document = Document.last
    DocumentGenerationJob.perform_now(document.id)

    # 6. Reload page and verify completion
    visit document_path(document)
    expect(page).to have_content("Completed")
    expect(page).to have_content("TestFlow Corp")
  end

  scenario "user cannot see documents from another company" do
    other_company = create(:company, name: "Other Corp")
    other_user    = create(:user, company: other_company)
    other_template = create(:document_template, document_type: "nda", version: 2)
    other_doc     = create(:document, :completed, company: other_company, user: other_user,
                           document_template: other_template, title: "Secret Other Corp NDA")

    visit new_user_session_path
    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"

    visit documents_path
    expect(page).not_to have_content("Secret Other Corp NDA")
  end
end
