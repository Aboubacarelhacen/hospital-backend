# spec/factories/patients.rb
FactoryBot.define do
  factory :patient do
    association :user, factory: [:user, :patient]
    phone { Faker::PhoneNumber.phone_number }
    date_of_birth { 25.years.ago.to_date }
    gender { %w[MALE FEMALE OTHER].sample }
    national_id { Faker::Alphanumeric.unique.alphanumeric(number: 10) }
  end
end
