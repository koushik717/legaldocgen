# Seeds: Create document templates for all three document types
# Run with: bin/rails db:seed

puts "Creating document templates..."

# 1. Delaware C-Corp Certificate of Incorporation
DocumentTemplate.find_or_create_by!(document_type: "incorporation", version: 1) do |t|
  t.name = "Delaware C-Corp Certificate of Incorporation"
  t.description = "Standard Delaware Certificate of Incorporation for a C-Corp startup"
  t.body_template = <<~ERB
    CERTIFICATE OF INCORPORATION
    OF
    {{company_name}}

    (A Delaware Corporation)

    ARTICLE I — NAME

    The name of the corporation is {{company_name}} (the "Corporation").

    ARTICLE II — REGISTERED OFFICE AND AGENT

    The address of the Corporation's registered office in the State of Delaware is {{registered_agent_address}}. The name of its registered agent at such address is {{registered_agent}}.

    ARTICLE III — PURPOSE

    The purpose of the Corporation is to engage in any lawful act or activity for which corporations may be organized under the General Corporation Law of the State of Delaware.

    ARTICLE IV — AUTHORIZED CAPITAL STOCK

    The total number of shares of all classes of capital stock which the Corporation is authorized to issue is {{authorized_shares}} shares of Common Stock, each having a par value of ${{par_value}} per share.

    ARTICLE V — INCORPORATORS

    The names and mailing addresses of the incorporators are:
    {{founder_names}}

    ARTICLE VI — BOARD OF DIRECTORS

    The number of directors which shall constitute the whole Board of Directors of the Corporation shall be fixed by, or in the manner provided in, the Bylaws.

    ARTICLE VII — LIABILITY OF DIRECTORS

    To the fullest extent permitted by the Delaware General Corporation Law, as it exists or may hereafter be amended, a director of the Corporation shall not be personally liable to the Corporation or its stockholders for monetary damages for breach of fiduciary duty as a director.

    ARTICLE VIII — AMENDMENTS

    The Corporation reserves the right to amend, alter, change, or repeal any provision contained in this Certificate of Incorporation, in the manner now or hereafter prescribed by statute, and all rights conferred upon stockholders herein are granted subject to this reservation.

    IN WITNESS WHEREOF, the undersigned, being the incorporators of the Corporation, have executed this Certificate of Incorporation this {{generated_at}}.

    ________________________________
    Authorized Signatory
    On behalf of {{company_name}}
  ERB
  t.active = true
end

# 2. Non-Disclosure Agreement (PIIA/NDA)
DocumentTemplate.find_or_create_by!(document_type: "nda", version: 1) do |t|
  t.name = "Mutual Non-Disclosure Agreement (NDA)"
  t.description = "Standard mutual NDA suitable for employee, contractor, and vendor relationships"
  t.body_template = <<~ERB
    MUTUAL NON-DISCLOSURE AGREEMENT

    This Mutual Non-Disclosure Agreement (this "Agreement") is entered into as of {{effective_date}} between {{company_name}}, a {{state}} corporation (the "Company"), and {{counterparty_name}} ("Counterparty").

    WHEREAS, Company and Counterparty desire to explore a potential business relationship (the "Purpose"), and in connection with the Purpose, each party may disclose to the other certain Confidential Information (as defined below).

    NOW, THEREFORE, in consideration of the mutual covenants and agreements set forth herein, and for other good and valuable consideration, the receipt and sufficiency of which are hereby acknowledged, the parties agree as follows:

    1. DEFINITION OF CONFIDENTIAL INFORMATION

    "Confidential Information" means any information or data disclosed by either party (the "Disclosing Party") to the other party (the "Receiving Party") that (i) is designated as confidential or that reasonably should be understood to be confidential given the nature of the information and the circumstances of disclosure, including, without limitation, technical data, trade secrets, know-how, research, product plans, products, services, customer lists, markets, software, developments, inventions, processes, formulas, technology, designs, drawings, engineering, hardware configuration information, marketing, finances, or other business information.

    2. NON-DISCLOSURE OBLIGATIONS

    Each party agrees: (a) to keep confidential and not to disclose to any third party any Confidential Information received from the Disclosing Party, using at least the same degree of care it uses to protect its own confidential information (but no less than reasonable care); (b) not to use any Confidential Information received from the Disclosing Party for any purpose other than the Purpose; and (c) to limit disclosure of Confidential Information to its employees and contractors who have a need to know such information and who have agreed to confidentiality obligations no less protective than those in this Agreement.

    3. TERM

    This Agreement shall remain in effect for a period of {{term_years}} years from the date first written above, unless earlier terminated by either party upon {{notice_days}} days' written notice to the other party. Each party's obligations with respect to Confidential Information shall survive termination of this Agreement.

    4. PROPRIETARY INFORMATION & INVENTIONS

    Any inventions, improvements, or developments made by {{counterparty_name}} during the term of this Agreement that relate to the business of {{company_name}} shall be the exclusive property of {{company_name}} and are hereby assigned to {{company_name}}.

    5. GOVERNING LAW

    This Agreement shall be governed by and construed in accordance with the laws of the State of {{state}}, without regard to its conflict of laws principles.

    6. ENTIRE AGREEMENT

    This Agreement constitutes the entire agreement between the parties with respect to the subject matter hereof and supersedes all prior agreements and understandings relating thereto.

    IN WITNESS WHEREOF, the parties have executed this Agreement as of the date first written above.

    {{company_name}}                          {{counterparty_name}}

    By: ___________________________       By: ___________________________
    Name: _________________________       Name: _________________________
    Title: ________________________       Date: _________________________
    Date: _________________________

    Generated: {{generated_at}}
  ERB
  t.active = true
end

# 3. Stock Option Grant
DocumentTemplate.find_or_create_by!(document_type: "stock_option_grant", version: 1) do |t|
  t.name = "Stock Option Grant (ISO/NSO)"
  t.description = "Incentive Stock Option or Non-Qualified Stock Option grant notice with vesting schedule"
  t.body_template = <<~ERB
    STOCK OPTION GRANT NOTICE

    {{company_name}}
    {{state}} Corporation

    NOTICE OF STOCK OPTION GRANT

    Optionee:          {{optionee_name}}
    Grant Date:        {{grant_date}}
    Exercise Price:    ${{exercise_price}} per share
    Shares Subject to Option: {{share_count}} shares of Common Stock
    Option Type:       {{option_type}} ({{option_type_long}})
    Vesting Commencement Date: {{vesting_start_date}}
    Expiration Date:   10 years from Grant Date

    VESTING SCHEDULE

    Subject to Optionee's continued service, the option shall vest and become exercisable as follows:

    Cliff Vesting: 25% of the shares ({{cliff_shares}} shares) shall vest on the one-year anniversary of the Vesting Commencement Date.

    Monthly Vesting: Thereafter, an additional 1/48th of the total shares shall vest on the same day of each calendar month for the following 36 months, such that the option shall be fully vested on the four-year anniversary of the Vesting Commencement Date.

    Total Fully-Vested Shares: {{share_count}} shares

    This grant is subject to all terms and conditions of the {{company_name}} {{plan_year}} Equity Incentive Plan (the "Plan") and the Option Agreement attached hereto. Defined terms not defined herein shall have the meanings ascribed to them in the Plan.

    By accepting this grant, Optionee acknowledges receipt of, and agrees to be bound by, the Plan and Option Agreement.

    {{company_name}}

    By: ___________________________
    Name: {{founder_names}}
    Title: Chief Executive Officer
    Date: {{generated_at}}

    OPTIONEE ACKNOWLEDGMENT:

    ___________________________
    {{optionee_name}}
    Date: _______________________
  ERB
  t.active = true
end

puts "Created #{DocumentTemplate.count} document templates."

# Create a demo company if in development
if Rails.env.development?
  puts "Creating demo company and user..."

  company = Company.find_or_create_by!(name: "Acme Corp") do |c|
    c.state_of_incorporation = "Delaware"
    c.founder_names = ["Jane Smith", "Bob Johnson"]
    c.authorized_shares = 10_000_000
    c.par_value_per_share = 0.0001
    c.registered_agent = "Registered Agents Inc."
    c.registered_agent_address = "1209 Orange Street, Wilmington, DE 19801"
    c.principal_office_address = "100 Main Street, San Francisco, CA 94102"
  end

  User.find_or_create_by!(email: "demo@legaldocgen.com") do |u|
    u.password = "password123"
    u.first_name = "Jane"
    u.last_name = "Smith"
    u.role = "owner"
    u.company = company
  end

  puts "Demo user: demo@legaldocgen.com / password123"
end

puts "Seeding complete."
