# spec/factories/appointments.rb
FactoryBot.define do
  factory :appointment do
    association :patient
    association :doctor
    scheduled_at { 2.days.from_now.change(hour: 10, min: 0) }
    status { 'PENDING' }
    notes { Faker::Lorem.sentence }
    
    trait :pending do
      status { 'PENDING' }
    end
    
    trait :confirmed do
      status { 'CONFIRMED' }
    end
    
    trait :cancelled do
      status { 'CANCELLED' }
    end
    
    trait :future do
      scheduled_at { 2.days.from_now.change(hour: 10, min: 0) }
    end
    
    trait :past do
      scheduled_at { 2.days.ago.change(hour: 10, min: 0) }
    end
    
    trait :tomorrow do
      scheduled_at { 1.day.from_now.change(hour: 10, min: 0) }
    end
  end
end
