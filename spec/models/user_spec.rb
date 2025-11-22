# spec/models/user_spec.rb
require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should have_one(:patient).dependent(:destroy) }
    it { should have_one(:doctor).dependent(:destroy) }
  end

  describe 'validations' do
    subject { build(:user) }

    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should validate_presence_of(:full_name) }
    it { should validate_presence_of(:role) }
    it { should validate_inclusion_of(:role).in_array(%w[PATIENT DOCTOR ADMIN]) }
    it { should have_secure_password }
    it { should validate_length_of(:password).is_at_least(8) }
  end

  describe 'email format validation' do
    it 'accepts valid email addresses' do
      valid_emails = %w[user@example.com USER@example.COM user+tag@example.co.uk]
      valid_emails.each do |email|
        user = build(:user, email: email)
        expect(user).to be_valid
      end
    end

    it 'rejects invalid email addresses' do
      invalid_emails = %w[user@example user.example.com @example.com user@]
      invalid_emails.each do |email|
        user = build(:user, email: email)
        expect(user).not_to be_valid
        expect(user.errors[:email]).to include('is invalid')
      end
    end
  end

  describe 'role-based helper methods' do
    describe '#patient?' do
      it 'returns true for PATIENT role' do
        user = build(:user, role: 'PATIENT')
        expect(user.patient?).to be true
      end

      it 'returns false for non-PATIENT roles' do
        user = build(:user, role: 'DOCTOR')
        expect(user.patient?).to be false
      end
    end

    describe '#doctor?' do
      it 'returns true for DOCTOR role' do
        user = build(:user, role: 'DOCTOR')
        expect(user.doctor?).to be true
      end

      it 'returns false for non-DOCTOR roles' do
        user = build(:user, role: 'PATIENT')
        expect(user.doctor?).to be false
      end
    end

    describe '#admin?' do
      it 'returns true for ADMIN role' do
        user = build(:user, role: 'ADMIN')
        expect(user.admin?).to be true
      end

      it 'returns false for non-ADMIN roles' do
        user = build(:user, role: 'PATIENT')
        expect(user.admin?).to be false
      end
    end
  end

  describe 'callbacks' do
    it 'downcases email before saving' do
      user = create(:user, email: 'USER@EXAMPLE.COM')
      expect(user.reload.email).to eq('user@example.com')
    end
  end
end
