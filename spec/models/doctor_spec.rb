# spec/models/doctor_spec.rb
require 'rails_helper'

RSpec.describe Doctor, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:specialty) }
    it { should have_many(:appointments).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:specialty_id) }
    
    it 'validates user has DOCTOR role' do
      patient_user = create(:user, role: 'PATIENT')
      doctor = build(:doctor, user: patient_user)
      
      expect(doctor).not_to be_valid
      expect(doctor.errors[:user]).to include('must have DOCTOR role')
    end
    
    it 'accepts user with DOCTOR role' do
      doctor_user = create(:user, role: 'DOCTOR')
      specialty = create(:specialty)
      doctor = build(:doctor, user: doctor_user, specialty: specialty)
      
      expect(doctor).to be_valid
    end
  end
end
