# spec/factories/specialties.rb
FactoryBot.define do
  factory :specialty do
    sequence(:name) { |n| "#{Faker::Science.element} Medicine #{n}" }
    description { Faker::Lorem.paragraph }
    
    trait :cardiology do
      name { 'Cardiology' }
      description { 'Heart and cardiovascular system specialists' }
    end
    
    trait :dermatology do
      name { 'Dermatology' }
      description { 'Skin, hair, and nail care specialists' }
    end
    
    trait :pediatrics do
      name { 'Pediatrics' }
      description { "Children's health specialists" }
    end
  end
end
