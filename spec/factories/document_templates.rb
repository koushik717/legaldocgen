FactoryBot.define do
  factory :document_template do
    name { "Test NDA Template" }
    document_type { "nda" }
    version { 1 }
    active { true }
    body_template do
      <<~ERB
        NON-DISCLOSURE AGREEMENT

        This Agreement is between {{company_name}} and {{counterparty_name}}.

        Effective Date: {{effective_date}}

        The parties agree to maintain confidentiality.

        Governing law: {{state}}.

        Signed on {{generated_at}}.
      ERB
    end

    trait :incorporation do
      name { "C-Corp Incorporation" }
      document_type { "incorporation" }
      body_template do
        <<~ERB
          CERTIFICATE OF INCORPORATION OF {{company_name}}

          Authorized Shares: {{authorized_shares}}
          Par Value: ${{par_value}}
          Founders: {{founder_names}}
          Date: {{generated_at}}
        ERB
      end
    end

    trait :stock_option_grant do
      name { "Stock Option Grant" }
      document_type { "stock_option_grant" }
      body_template do
        <<~ERB
          STOCK OPTION GRANT NOTICE

          Company: {{company_name}}
          Optionee: {{optionee_name}}
          Shares: {{share_count}}
          Exercise Price: ${{exercise_price}}
          Grant Date: {{grant_date}}
        ERB
      end
    end
  end
end
