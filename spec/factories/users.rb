# spec/factories/users.rb
FactoryBot.define do
  factory :user do
    email { Faker::Internet.unique.email }
    password { 'SecurePass123' }
    password_confirmation { 'SecurePass123' }
    full_name { Faker::Name.name }
    role { 'PATIENT' }

    trait :patient do
      role { 'PATIENT' }
      after(:create) do |user|
        create(:patient, user: user) unless user.patient
      end
    end

    trait :doctor do
      role { 'DOCTOR' }
      after(:create) do |user|
        create(:doctor, user: user) unless user.doctor
      end
    end

    trait :admin do
      role { 'ADMIN' }
    end
  end
end
