FactoryBot.define do
  factory :user do
    email { Faker::Internet.unique.email }
    password { "password123" }
    password_confirmation { "password123" }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    role { "member" }
    company

    trait :owner do
      role { "owner" }
    end

    trait :without_company do
      company { nil }
    end
  end
end
