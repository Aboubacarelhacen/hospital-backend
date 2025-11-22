class Appointment < ApplicationRecord
  # Constants
  STATUSES = %w[PENDING CONFIRMED CANCELLED].freeze
  APPOINTMENT_DURATION = 30.minutes

  # Associations
  belongs_to :patient
  belongs_to :doctor

  # Validations
  validates :scheduled_at, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validate :scheduled_at_must_be_in_future, on: :create
  validate :no_doctor_conflicts

  # Scopes
  scope :confirmed, -> { where(status: 'CONFIRMED') }
  scope :pending, -> { where(status: 'PENDING') }
  scope :cancelled, -> { where(status: 'CANCELLED') }
  scope :for_date, ->(date) { where('DATE(scheduled_at) = ?', date) }
  scope :upcoming, -> { where('scheduled_at > ?', Time.current) }

  # Status transition methods
  def confirm!
    update!(status: 'CONFIRMED')
  end

  def cancel!
    update!(status: 'CANCELLED')
  end

  def pending?
    status == 'PENDING'
  end

  def confirmed?
    status == 'CONFIRMED'
  end

  def cancelled?
    status == 'CANCELLED'
  end

  private

  def scheduled_at_must_be_in_future
    return unless scheduled_at.present?
    
    if scheduled_at <= Time.current
      errors.add(:scheduled_at, 'must be in the future')
    end
  end

  def no_doctor_conflicts
    return unless doctor_id.present? && scheduled_at.present?
    
    # Check for overlapping confirmed appointments for this doctor
    # An appointment conflicts if it's within ±30 minutes
    conflicting = Appointment
      .where(doctor_id: doctor_id, status: 'CONFIRMED')
      .where.not(id: id) # Exclude self when updating
      .where('scheduled_at BETWEEN ? AND ?', 
             scheduled_at - APPOINTMENT_DURATION, 
             scheduled_at + APPOINTMENT_DURATION)
      .exists?

    if conflicting
      errors.add(:scheduled_at, 'doctor has a conflicting appointment at this time')
    end
  end
end
