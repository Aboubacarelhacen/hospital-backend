# spec/factories/doctors.rb
FactoryBot.define do
  factory :doctor do
    association :user, factory: :user, role: 'DOCTOR'
    association :specialty
    bio { Faker::Lorem.paragraph(sentence_count: 3) }
    room_number { "#{('A'..'E').to_a.sample}-#{rand(100..599)}" }
  end
end
