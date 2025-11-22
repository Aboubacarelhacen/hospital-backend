# spec/models/patient_spec.rb
require 'rails_helper'

RSpec.describe Patient, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should have_many(:appointments).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:phone) }
    it { should validate_presence_of(:date_of_birth) }
    it { should validate_inclusion_of(:gender).in_array(%w[MALE FEMALE OTHER]).allow_nil }
    
    describe 'national_id uniqueness' do
      subject { create(:patient) }
      it { should validate_uniqueness_of(:national_id).allow_nil }
    end
  end

  describe 'age validation' do
    it 'rejects patients under 18 years old' do
      patient = build(:patient, date_of_birth: 10.years.ago.to_date)
      expect(patient).not_to be_valid
      expect(patient.errors[:date_of_birth]).to include('must be at least 18 years old')
    end

    it 'accepts patients 18 years or older' do
      patient = build(:patient, date_of_birth: 18.years.ago.to_date)
      expect(patient).to be_valid
    end

    it 'accepts patients over 18' do
      patient = build(:patient, date_of_birth: 30.years.ago.to_date)
      expect(patient).to be_valid
    end
  end
end
