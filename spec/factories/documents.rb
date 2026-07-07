FactoryBot.define do
  factory :document do
    company
    document_template
    user
    title { "Test NDA — #{Faker::Company.name}" }
    status { "pending" }
    variables { { "counterparty_name" => "John Smith", "effective_date" => "2024-01-01", "term_years" => "2", "notice_days" => "30" } }

    trait :completed do
      status { "completed" }
      rendered_content { "Rendered document content..." }
    end

    trait :failed do
      status { "failed" }
      generation_error { "Template rendering failed: undefined variable" }
    end

    trait :generating do
      status { "generating" }
    end

    trait :incorporation do
      association :document_template, factory: [:document_template, :incorporation]
      title { "Certificate of Incorporation" }
      variables { {} }
    end

    trait :stock_option_grant do
      association :document_template, factory: [:document_template, :stock_option_grant]
      title { "Stock Option Grant — Jane Doe" }
      variables do
        {
          "optionee_name" => "Jane Doe",
          "share_count" => "10000",
          "exercise_price" => "1.50",
          "grant_date" => "2024-01-01",
          "vesting_start_date" => "2024-01-01",
          "cliff_shares" => "2500",
          "option_type" => "ISO",
          "option_type_long" => "Incentive Stock Option",
          "plan_year" => "2024"
        }
      end
    end
  end
end
