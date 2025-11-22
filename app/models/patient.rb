class Patient < ApplicationRecord
  # Associations
  belongs_to :user
  has_many :appointments, dependent: :destroy

  # Validations
  validates :phone, presence: true
  validates :date_of_birth, presence: true
  validates :gender, inclusion: { in: %w[MALE FEMALE OTHER], allow_nil: true }
  validates :national_id, uniqueness: true, allow_nil: true
  validate :must_be_adult

  private

  def must_be_adult
    return unless date_of_birth.present?
    
    age = ((Time.zone.now - date_of_birth.to_time) / 1.year.seconds).floor
    if age < 18
      errors.add(:date_of_birth, 'must be at least 18 years old')
    end
  end
end
