# spec/models/appointment_spec.rb
require 'rails_helper'

RSpec.describe Appointment, type: :model do
  describe 'associations' do
    it { should belong_to(:patient) }
    it { should belong_to(:doctor) }
  end

  describe 'validations' do
    it { should validate_presence_of(:scheduled_at) }
    it { should validate_presence_of(:status) }
    it { should validate_inclusion_of(:status).in_array(%w[PENDING CONFIRMED CANCELLED]) }
  end

  describe 'future scheduling validation' do
    it 'rejects appointments scheduled in the past' do
      appointment = build(:appointment, scheduled_at: 1.hour.ago)
      expect(appointment).not_to be_valid
      expect(appointment.errors[:scheduled_at]).to include('must be in the future')
    end

    it 'accepts appointments scheduled in the future' do
      appointment = build(:appointment, scheduled_at: 1.hour.from_now)
      expect(appointment).to be_valid
    end
  end

  describe 'doctor conflict validation' do
    let(:doctor) { create(:doctor) }
    let(:patient1) { create(:patient) }
    let(:patient2) { create(:patient) }
    let(:scheduled_time) { 2.days.from_now.change(hour: 10, min: 0) }

    context 'when doctor has a confirmed appointment' do
      before do
        create(:appointment, :confirmed, doctor: doctor, scheduled_at: scheduled_time)
      end

      it 'rejects overlapping appointment at exact same time' do
        conflicting = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time)
        expect(conflicting).not_to be_valid
        expect(conflicting.errors[:scheduled_at]).to include('doctor has a conflicting appointment at this time')
      end

      it 'rejects appointment within 30 minutes before' do
        conflicting = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time - 15.minutes)
        expect(conflicting).not_to be_valid
      end

      it 'rejects appointment within 30 minutes after' do
        conflicting = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time + 15.minutes)
        expect(conflicting).not_to be_valid
      end

      it 'allows appointment more than 30 minutes apart' do
        non_conflicting = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time + 45.minutes)
        expect(non_conflicting).to be_valid
      end
    end

    context 'when doctor has only pending appointments' do
      before do
        create(:appointment, status: 'PENDING', doctor: doctor, scheduled_at: scheduled_time)
      end

      it 'allows another appointment at the same time' do
        appointment = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time)
        expect(appointment).to be_valid
      end
    end

    context 'when doctor has cancelled appointments' do
      before do
        create(:appointment, :cancelled, doctor: doctor, scheduled_at: scheduled_time)
      end

      it 'allows another appointment at the same time' do
        appointment = build(:appointment, doctor: doctor, patient: patient2, scheduled_at: scheduled_time)
        expect(appointment).to be_valid
      end
    end
  end

  describe 'scopes' do
    let!(:confirmed_apt) { create(:appointment, :confirmed) }
    let!(:pending_apt) { create(:appointment, status: 'PENDING') }
    let!(:cancelled_apt) { create(:appointment, :cancelled) }

    describe '.confirmed' do
      it 'returns only confirmed appointments' do
        expect(Appointment.confirmed).to eq([confirmed_apt])
      end
    end

    describe '.pending' do
      it 'returns only pending appointments' do
        expect(Appointment.pending).to eq([pending_apt])
      end
    end

    describe '.cancelled' do
      it 'returns only cancelled appointments' do
        expect(Appointment.cancelled).to eq([cancelled_apt])
      end
    end

    describe '.for_date' do
      let(:target_date) { 3.days.from_now.to_date }
      let!(:apt_on_date) { create(:appointment, scheduled_at: target_date.to_time.change(hour: 10)) }
      let!(:apt_different_date) { create(:appointment, scheduled_at: 5.days.from_now) }

      it 'returns appointments on the specified date' do
        expect(Appointment.for_date(target_date)).to include(apt_on_date)
        expect(Appointment.for_date(target_date)).not_to include(apt_different_date)
      end
    end

    describe '.upcoming' do
      it 'returns only future appointments' do
        expect(Appointment.upcoming).to match_array([confirmed_apt, pending_apt, cancelled_apt])
      end
    end
  end

  describe 'status helper methods' do
    describe '#pending?' do
      it 'returns true for pending appointments' do
        apt = build(:appointment, status: 'PENDING')
        expect(apt.pending?).to be true
      end

      it 'returns false for non-pending appointments' do
        apt = build(:appointment, :confirmed)
        expect(apt.pending?).to be false
      end
    end

    describe '#confirmed?' do
      it 'returns true for confirmed appointments' do
        apt = build(:appointment, :confirmed)
        expect(apt.confirmed?).to be true
      end
    end

    describe '#cancelled?' do
      it 'returns true for cancelled appointments' do
        apt = build(:appointment, :cancelled)
        expect(apt.cancelled?).to be true
      end
    end
  end

  describe 'status transition methods' do
    let(:appointment) { create(:appointment) }

    describe '#confirm!' do
      it 'changes status to CONFIRMED' do
        expect { appointment.confirm! }.to change { appointment.status }.to('CONFIRMED')
      end
    end

    describe '#cancel!' do
      it 'changes status to CANCELLED' do
        expect { appointment.cancel! }.to change { appointment.status }.to('CANCELLED')
      end
    end
  end
end
