FactoryBot.define do
  factory :company do
    name { Faker::Company.unique.name }
    state_of_incorporation { "Delaware" }
    founder_names { [Faker::Name.name, Faker::Name.name] }
    authorized_shares { 10_000_000 }
    par_value_per_share { 0.0001 }
    registered_agent { "Registered Agents Inc." }
    registered_agent_address { "1209 Orange Street, Wilmington, DE 19801" }
    principal_office_address { Faker::Address.full_address }
  end
end
