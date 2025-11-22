class Doctor < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :specialty
  has_many :appointments, dependent: :destroy

  # Validations
  validates :specialty_id, presence: true
  validate :user_must_be_doctor_role

  private

  def user_must_be_doctor_role
    return unless user.present?
    
    unless user.doctor?
      errors.add(:user, 'must have DOCTOR role')
    end
  end
end
